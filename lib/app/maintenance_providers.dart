import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/docker/docker.dart';
import '../core/maintenance/maintenance.dart';
import '../core/proxmox/proxmox.dart';
import '../data/demo/demo_maintenance.dart';
import '../data/demo/demo_repository.dart';
import '../data/maintenance/backend.dart';
import '../data/maintenance/live_backend.dart';
import '../data/maintenance/records.dart';
import '../data/maintenance/target.dart';
import '../data/repository.dart';
import '../data/servers/server_profile.dart';
import '../data/ssh/ssh_host.dart';
import '../data/ssh/ssh_session.dart';
import 'data_providers.dart';
import 'docker_providers.dart';
import 'network_watch.dart';
import 'providers.dart';
import 'restart_providers.dart';
import 'ssh_providers.dart';

// -----------------------------------------------------------------------------
// Records (persisted per server, independent of the active one)
// -----------------------------------------------------------------------------

final maintenanceStoreProvider = Provider<MaintenanceStore>(
  (ref) => MaintenanceStore(ref.watch(keyValueStoreProvider)),
);

/// Remembered results, jobs and links of one server (its id), or of the
/// SSH hosts ([MaintenanceStore.sshScope]). Stays loaded when the active
/// server changes, so an answer that arrives late still finds its place.
final maintenanceRecordsProvider = NotifierProvider.family<RecordsController, MaintenanceRecords, String>(
  RecordsController.new,
);

class RecordsController extends Notifier<MaintenanceRecords> {
  RecordsController(this.scope);
  final String scope;

  /// The demo homelab starts fresh with every app start, and so do its
  /// records.
  bool get _persistent => scope != ServerProfile.demo.id;

  @override
  MaintenanceRecords build() {
    if (_persistent) return ref.read(maintenanceStoreProvider).load(scope);
    final repo = ref.read(sessionProvider);
    if (repo is! SessionConnected || repo.repository is! DemoProxmoxRepository) return const MaintenanceRecords();
    final demo = DemoMaintenanceBackend(repo.repository as DemoProxmoxRepository);
    return MaintenanceRecords(reports: demo.seedReports(), docker: demo.seedDocker());
  }

  Future<void> change(MaintenanceRecords Function(MaintenanceRecords) f) async {
    // A check that ends after its server was removed has nowhere to go.
    if (!ref.mounted) return;
    state = f(state);
    if (_persistent) await ref.read(maintenanceStoreProvider).save(scope, state);
  }

  /// Drops everything about one system.
  Future<void> forget(String key) => change(
    (r) => MaintenanceRecords(
      reports: {...r.reports}..remove(key),
      failures: {...r.failures}..remove(key),
      jobs: r.jobs.where((j) => j.targetKey != key).toList(),
      links: {...r.links}..removeWhere((k, host) => k == key || 'ssh/$host' == key),
      fileLinks: {...r.fileLinks}..removeWhere((k, link) => k == key || 'ssh/${link.host}' == key),
      docker: {...r.docker}..remove(key),
    ),
  );
}

/// Deletes the records of a removed server.
Future<void> deleteMaintenanceRecords(Ref ref, String scope) async {
  await ref.read(maintenanceStoreProvider).delete(scope);
  ref.invalidate(maintenanceRecordsProvider(scope));
}

/// Where the records of a system are kept.
String recordsScope(String serverId, String key) => key.startsWith('ssh/') ? MaintenanceStore.sshScope : serverId;

/// Records of the active server and the SSH hosts; the demo has only its own.
final maintenanceViewProvider = Provider<MaintenanceRecords>((ref) {
  final server = ref.watch(activeServerProvider);
  if (server == null) return ref.watch(maintenanceRecordsProvider(MaintenanceStore.sshScope));
  final own = ref.watch(maintenanceRecordsProvider(server.id));
  if (server.isDemo) return own;
  final ssh = ref.watch(maintenanceRecordsProvider(MaintenanceStore.sshScope));
  return MaintenanceRecords(
    reports: {...own.reports, ...ssh.reports},
    failures: {...own.failures, ...ssh.failures},
    jobs: [...own.jobs, ...ssh.jobs]..sort((a, b) => b.startedAt.compareTo(a.startedAt)),
    links: own.links,
    fileLinks: own.fileLinks,
    docker: {...own.docker, ...ssh.docker},
  );
});

// -----------------------------------------------------------------------------
// Backend and targets
// -----------------------------------------------------------------------------

/// SSH host that is the system behind a target key.
SshHost? linkedHost(Ref ref, String serverId, String key) {
  final hosts = ref.read(sshHostsProvider.notifier);
  if (key.startsWith('ssh/')) return hosts.byId(key.substring(4));
  final id = ref.read(maintenanceRecordsProvider(serverId)).links[key];
  return id == null ? null : hosts.byId(id);
}

final maintenanceBackendProvider = Provider<MaintenanceBackend>((ref) {
  final repo = ref.watch(noServerProvider) ? null : ref.watch(repositoryProvider);
  final serverId = ref.watch(activeServerProvider.select((s) => s?.id)) ?? '';
  final MaintenanceBackend backend = repo is DemoProxmoxRepository
      ? DemoMaintenanceBackend(repo)
      : LiveMaintenanceBackend(
          repository: repo,
          openSsh: (host, prompter) => ref.read(sshConnectorProvider).openExec(host, prompter: prompter),
          hostFor: (key) => linkedHost(ref, serverId, key),
        );
  ref.onDispose(backend.dispose);
  return backend;
});

/// Id of the SSH host assigned to a node or VM, `null` if there is none
/// (or it was deleted). The demo counts as set up.
final maintenanceLinkProvider = Provider.autoDispose.family<SshHost?, String>((ref, key) {
  final id = ref.watch(maintenanceViewProvider.select((r) => r.links[key]));
  final hosts = ref.watch(sshHostsProvider);
  if (ref.watch(demoModeProvider)) return key.startsWith('node/') ? hosts.firstOrNull : null;
  return hosts.where((h) => h.id == id).firstOrNull;
});

/// Whether Proxmox opens root shells for the current sign-in: signed in as
/// `root@pam`, or an extra root sign-in kept in memory for this session.
final rootSessionProvider = NotifierProvider<RootSessionController, bool>(RootSessionController.new);

class RootSessionController extends Notifier<bool> {
  @override
  bool build() => ref.watch(connectedRepositoryProvider)?.hasRootShell ?? false;

  /// The password is meant for one server only: the one the user saw.
  ProxmoxRepository _on(String? serverId) {
    if (serverId == null || ref.read(activeServerProvider)?.id != serverId) throw const ServerChangedException();
    return ref.read(repositoryProvider);
  }

  /// Signs in as `root@pam` for this session only. The password is sent to
  /// [serverId] – never to another server that became active meanwhile –
  /// and not kept.
  Future<TfaChallenge?> signIn(String password, {required String? serverId}) async {
    final challenge = await _on(serverId).signInRoot(password);
    refresh();
    return challenge;
  }

  Future<void> completeTfa(
    TfaChallenge challenge,
    String code, {
    required String? serverId,
    TfaMethod method = TfaMethod.totp,
  }) async {
    await _on(serverId).completeRootTfa(challenge, code, method: method);
    refresh();
  }

  /// A sign-in may have run out in the meantime.
  void refresh() {
    if (ref.mounted && ref.read(sessionConnectedProvider)) state = ref.read(repositoryProvider).hasRootShell;
  }
}

/// Whether the app can run its scripts on a node (and in its containers).
final nodeReachableProvider = Provider.autoDispose.family<bool, String>((ref, node) {
  ref
    ..watch(maintenanceLinkProvider(MaintenanceTarget.nodeKey(node)))
    ..watch(rootSessionProvider);
  return ref.watch(maintenanceBackendProvider).canReachNode(node);
});

/// Systems of the overview: nodes, guests (no templates), then SSH hosts
/// that are not one of them already.
final maintenanceTargetsProvider = Provider.autoDispose<AsyncValue<List<MaintenanceTarget>>>((ref) {
  final links = ref.watch(maintenanceViewProvider.select((r) => r.links.values.toSet()));
  final hosts = ref.watch(sshHostsProvider);
  return ref.watch(overviewProvider).whenData((o) => maintenanceTargets(o.value, hosts, links));
});

List<MaintenanceTarget> maintenanceTargets(ClusterOverview overview, List<SshHost> hosts, Set<String> links) {
  final guests = overview.guests.where((g) => !g.template).toList()..sort((a, b) => a.vmid.compareTo(b.vmid));
  return [
    for (final n in overview.nodes) MaintenanceTarget.node(n.name),
    for (final g in guests) MaintenanceTarget.guest(g),
    for (final h in hosts)
      if (!h.demo && !links.contains(h.id)) MaintenanceTarget.ssh(h),
  ];
}

/// What is already known to prevent a check, without connecting.
AccessProblem? knownProblem(MaintenanceTarget target, ClusterOverview? overview, {required bool nodeReachable}) {
  if (!target.isGuest) return null;
  final guest = overview?.guests.where((g) => g.vmid == target.vmid).firstOrNull;
  if (guest == null) return overview == null ? null : AccessProblem.guestMissing;
  if (!guest.isRunning) return AccessProblem.guestStopped;
  if (target.kind == SystemKind.lxc && !nodeReachable) return AccessProblem.nodeNotLinked;
  return null;
}

final knownProblemProvider = Provider.autoDispose.family<AccessProblem?, MaintenanceTarget>((ref, target) {
  final overview = ref.watch(overviewProvider).value?.value;
  final node = target.node;
  return knownProblem(target, overview, nodeReachable: node != null && ref.watch(nodeReachableProvider(node)));
});

// -----------------------------------------------------------------------------
// Activity
// -----------------------------------------------------------------------------

/// Progress of "check all".
final class BatchCheck {
  const BatchCheck({required this.total, this.done = 0, this.cancelled = false});
  final int total;
  final int done;
  final bool cancelled;
}

final class MaintenanceActivity {
  const MaintenanceActivity({this.checking = const {}, this.starting = const {}, this.batch});

  /// Target keys being checked or started right now.
  final Set<String> checking;
  final Set<String> starting;
  final BatchCheck? batch;

  bool isBusy(String key) => checking.contains(key) || starting.contains(key);
}

final maintenanceProvider = NotifierProvider<MaintenanceController, MaintenanceActivity>(MaintenanceController.new);

/// Checks systems and starts updates on the active server.
///
/// Rebuilt when the active server changes: running requests of the old
/// server end without touching the new one, but what they learn is still
/// stored under the server they belong to.
class MaintenanceController extends Notifier<MaintenanceActivity> {
  @override
  MaintenanceActivity build() {
    ref.watch(activeServerProvider.select((s) => s?.id));
    ref.watch(sessionConnectedProvider);
    return const MaintenanceActivity();
  }

  /// Two systems at a time: enough to be quick, gentle to small servers.
  static const parallelChecks = 2;

  /// While a start request may still be on its way, "no such job" is not
  /// taken as an answer.
  static const startGrace = Duration(seconds: 90);

  String get _serverId => ref.read(activeServerProvider)?.id ?? '';

  RecordsController _records(String serverId, String key) =>
      ref.read(maintenanceRecordsProvider(recordsScope(serverId, key)).notifier);

  void _set({Set<String>? checking, Set<String>? starting, BatchCheck? batch, bool clearBatch = false}) {
    if (!ref.mounted) return;
    state = MaintenanceActivity(
      checking: checking ?? state.checking,
      starting: starting ?? state.starting,
      batch: clearBatch ? null : batch ?? state.batch,
    );
  }

  /// Checks one system. Never throws: problems are kept as the system's
  /// state. A second call while one runs is ignored.
  Future<SystemReport?> check(MaintenanceTarget target, {bool refresh = true, SshPrompter? prompter}) async {
    if (state.checking.contains(target.key) || ref.read(restartProvider.notifier).affects(target)) return null;
    final records = _records(_serverId, target.key);
    final backend = ref.read(maintenanceBackendProvider);
    _set(checking: {...state.checking, target.key});
    try {
      // No refresh next to a running installation.
      final busy = ref.read(maintenanceRecordsProvider(records.scope)).openJobOf(target.key) != null;
      final report = await backend.check(target, refresh: refresh && !busy, prompter: prompter);
      await records.change(
        (r) => r.copyWith(reports: {...r.reports, target.key: report}, failures: {...r.failures}..remove(target.key)),
      );
      if (target.kind == SystemKind.node && ref.mounted) ref.invalidate(aptUpdatesProvider(target.node!));
      if (ref.mounted) await _checkDocker(target, report, records, updates: refresh && !busy, prompter: prompter);
      return report;
    } on Object catch (e) {
      final failure = CheckFailure(
        at: DateTime.now(),
        problem: e is MaintenanceException ? e.problem : null,
        message: e,
      );
      await records.change((r) => r.copyWith(failures: {...r.failures, target.key: failure}));
      return null;
    } finally {
      if (ref.mounted) {
        _set(checking: {...state.checking}..remove(target.key));
        ref.read(rootSessionProvider.notifier).refresh();
        // The check may have found that a console gives no usable shell.
        if (target.node case final node?) ref.invalidate(nodeReachableProvider(node));
      }
    }
  }

  /// Container images are part of a check where Docker runs. What goes
  /// wrong there is shown with Docker and does not spoil the check.
  Future<void> _checkDocker(
    MaintenanceTarget target,
    SystemReport report,
    RecordsController records, {
    required bool updates,
    SshPrompter? prompter,
  }) async {
    if (report.docker) {
      await ref.read(dockerProvider.notifier).load(target, updates: updates, prompter: prompter);
    } else if (!report.viaApi) {
      // The API of Proxmox says nothing about Docker, a script does.
      await records.change(
        (r) => r.copyWith(
          docker: {
            ...r.docker,
            target.key: DockerSummary(at: DateTime.now(), state: DockerState.none),
          },
        ),
      );
    }
  }

  /// Checks [targets] with limited parallelism. Hosts without a stored
  /// password are not asked for one here.
  Future<void> checkAll(List<MaintenanceTarget> targets, {bool refresh = true}) async {
    if (state.batch != null || targets.isEmpty) return;
    _set(batch: BatchCheck(total: targets.length));
    final queue = [...targets];
    Future<void> worker() async {
      while (queue.isNotEmpty && ref.mounted && !(state.batch?.cancelled ?? true)) {
        await check(queue.removeAt(0), refresh: refresh);
        final b = ref.mounted ? state.batch : null;
        if (b != null) {
          _set(
            batch: BatchCheck(total: b.total, done: b.done + 1, cancelled: b.cancelled),
          );
        }
      }
    }

    await Future.wait([for (var i = 0; i < parallelChecks; i++) worker()]);
    _set(clearBatch: true);
  }

  /// Lets the running checks finish and starts no further ones.
  void cancelBatch() {
    final b = state.batch;
    if (b != null) {
      _set(
        batch: BatchCheck(total: b.total, done: b.done, cancelled: true),
      );
    }
  }

  /// Starts installing exactly the updates of [report]. Sent once: the job
  /// is stored first, and a lost answer leaves it as "unknown" for the job
  /// page to look up.
  ///
  /// Returns the job to follow, or throws if nothing was started.
  Future<UpdateJob> startUpdate(
    MaintenanceTarget target,
    SystemReport report, {
    required String serverId,
    SshPrompter? prompter,
  }) async {
    final digest = report.planDigest;
    if (serverId != _serverId) throw const UpdateNotStarted(NotStartedReason.serverChanged);
    if (digest == null || !report.packageManager.installable) throw const UpdateNotStarted(NotStartedReason.checkAgain);
    final backend = ref.read(maintenanceBackendProvider);
    return _launch(
      target,
      UpdateJob(
        id: newJobId(),
        targetKey: target.key,
        targetName: target.name,
        startedAt: DateTime.now(),
        ident: report.ident,
        packages: report.updateCount,
        security: report.securityCount,
      ),
      (jobId) => backend.start(target, jobId: jobId, ident: report.ident, planDigest: digest, prompter: prompter),
    );
  }

  /// Starts updating a container or Compose project exactly as [plan] says,
  /// or with [restore] going back. The same guarantees as [startUpdate].
  Future<UpdateJob> startDocker(
    MaintenanceTarget target,
    DockerUnit unit,
    DockerPlan plan, {
    required String name,
    required String serverId,
    bool restore = false,
    SshPrompter? prompter,
  }) async {
    if (serverId != _serverId) throw const UpdateNotStarted(NotStartedReason.serverChanged);
    if (!plan.possible) throw const UpdateNotStarted(NotStartedReason.checkAgain);
    final backend = ref.read(dockerBackendProvider);
    return _launch(
      target,
      UpdateJob(
        id: newJobId(),
        targetKey: target.key,
        targetName: target.name,
        startedAt: DateTime.now(),
        ident: plan.ident,
        kind: restore ? JobKind.dockerRestore : JobKind.dockerUpdate,
        subject: name,
        packages: plan.changes.length,
      ),
      (jobId) => backend.start(target, unit, jobId: jobId, plan: plan, restore: restore, prompter: prompter),
    );
  }

  Future<UpdateJob> _launch(
    MaintenanceTarget target,
    UpdateJob job,
    Future<StartResult> Function(String jobId) send,
  ) async {
    final records = _records(_serverId, target.key);
    final open = ref.read(maintenanceRecordsProvider(records.scope)).openJobOf(target.key);
    // Whoever asks for packages must not be led to a container, and the
    // other way round.
    if (open != null) {
      if (open.kind == job.kind && open.subject == job.subject) return open;
      throw const UpdateNotStarted(NotStartedReason.inProgress);
    }
    if (state.isBusy(target.key) ||
        ref.read(dockerProvider.notifier).isBusy(target) ||
        ref.read(restartProvider.notifier).affects(target)) {
      throw const UpdateNotStarted(NotStartedReason.inProgress);
    }

    _set(starting: {...state.starting, target.key});
    Future<void> discard() => records.change((r) => r.copyWith(jobs: r.jobs.where((j) => j.id != job.id).toList()));
    try {
      await records.change((r) => r.putJob(job));
      final StartResult result;
      try {
        result = await send(job.id);
      } on Object {
        // Thrown only before the request was sent.
        await discard();
        rethrow;
      }
      switch (result.outcome) {
        case StartOutcome.started || StartOutcome.duplicate:
          final running = job.copyWith(result: JobResult.running);
          await records.change((r) => r.putJob(running));
          return running;
        case StartOutcome.unknown:
          return job;
        case StartOutcome.active when result.activeJobId != null:
          // Started from another device, or before the app was reinstalled:
          // follow that job instead.
          await discard();
          final other = UpdateJob(
            id: result.activeJobId!,
            targetKey: target.key,
            targetName: target.name,
            startedAt: DateTime.now(),
            ident: job.ident,
            result: JobResult.running,
          );
          await records.change((r) => r.job(other.id) == null ? r.putJob(other) : r);
          return other;
        case StartOutcome.active:
          await discard();
          throw const UpdateNotStarted(NotStartedReason.inProgress);
        case StartOutcome.wrongSystem:
          await discard();
          throw const UpdateNotStarted(NotStartedReason.wrongSystem);
        case StartOutcome.notRoot:
          await discard();
          throw const MaintenanceException(AccessProblem.notRoot);
        case StartOutcome.unsupported || StartOutcome.refused:
          await discard();
          throw const UpdateNotStarted(NotStartedReason.refused);
      }
    } finally {
      if (ref.mounted) _set(starting: {...state.starting}..remove(target.key));
    }
  }

  /// Reads a job's state and remembers it. When the job just ended, the
  /// system is checked again, so the overview shows what is left.
  Future<JobStatus> refreshJob(MaintenanceTarget target, String jobId, {SshPrompter? prompter}) async {
    final records = _records(_serverId, target.key);
    final backend = ref.read(maintenanceBackendProvider);
    var status = await backend.status(target, jobId, prompter: prompter);
    final job = ref.mounted ? ref.read(maintenanceRecordsProvider(records.scope)).job(jobId) : null;
    if (job == null) return status;
    // Another machine answers, for example because the address of the SSH
    // host was changed. It cannot say anything about this job.
    if (job.ident != null && status.ident != null && status.ident != job.ident) {
      return job.isOpen ? JobStatus.unknown : job.lastStatus;
    }
    // The result is known already; its files may have been removed from the
    // system since. That does not turn it into something else.
    final known = status.result.isFinal || (status.result == JobResult.running && job.result == JobResult.lost);
    if (!job.isOpen && (!known || status.result == JobResult.notStarted)) return job.lastStatus;
    if (status.result == JobResult.notStarted) {
      if (job.result == JobResult.running) {
        // It did start: the system had confirmed it.
        status = JobStatus(result: JobResult.lost, startedAt: job.startedAt);
      } else if (DateTime.now().difference(job.startedAt) < startGrace) {
        status = JobStatus.unknown;
      }
    }
    if (status.result != job.result) await records.change((r) => r.putJob(job.withStatus(status)));
    if (job.isOpen && status.result.isFinal && ref.mounted) {
      unawaited(
        job.kind.isDocker || status.docker
            ? ref.read(dockerProvider.notifier).load(target, updates: true)
            : check(target, refresh: false),
      );
    }
    return status;
  }

  Future<void> markSeen(UpdateJob job) async {
    if (job.seen || job.isOpen) return;
    await _records(_serverId, job.targetKey).change((r) => r.putJob((r.job(job.id) ?? job).copyWith(seen: true)));
  }

  /// Stops looking for the outcome of a job, on request of the user. Changes
  /// nothing on the system; should the job still run there, the system
  /// itself refuses to start another one.
  Future<void> giveUpJob(UpdateJob job) => _records(_serverId, job.targetKey).change((r) {
    final current = r.job(job.id);
    if (current == null || !current.isOpen) return r;
    return r.putJob(
      current.withStatus(JobStatus(result: JobResult.lost, startedAt: job.startedAt)).copyWith(seen: true),
    );
  });

  /// Assigns [host] to a node or VM after the machine proved to be it.
  Future<void> link(MaintenanceTarget target, SshHost host, {SshPrompter? prompter}) async {
    final records = _records(_serverId, target.key);
    await ref.read(maintenanceBackendProvider).verifyHost(target, host, prompter: prompter);
    await records.change(
      (r) => r.copyWith(links: {...r.links, target.key: host.id}, failures: {...r.failures}..remove(target.key)),
    );
  }

  Future<void> unlink(MaintenanceTarget target) =>
      _records(_serverId, target.key).change((r) => r.copyWith(links: {...r.links}..remove(target.key)));
}

/// The active server changed since the user decided. Nothing was sent.
final class ServerChangedException implements Exception {
  const ServerChangedException();
}

enum NotStartedReason {
  /// The active server changed since the user saw the updates.
  serverChanged,

  /// The list is not (or no longer) installable as shown.
  checkAgain,

  /// Another update or check of this system is running.
  inProgress,
  wrongSystem,
  refused,
}

/// Nothing was installed or changed.
final class UpdateNotStarted implements Exception {
  const UpdateNotStarted(this.reason);
  final NotStartedReason reason;
}

// -----------------------------------------------------------------------------
// Following a job
// -----------------------------------------------------------------------------

/// Looks up jobs whose outcome is open while a maintenance page is shown,
/// so an update that ended in the meantime does not keep being "running".
/// Does nothing without such jobs, and waits longer after each failure.
final openJobsProvider = Provider.autoDispose<void>((ref) {
  ref.watch(maintenanceBackendProvider);
  Timer? timer;
  var failures = 0;
  var running = false;

  Future<void> lookUp() async {
    timer?.cancel();
    if (running) return;
    running = true;
    var failed = false;
    try {
      final targets = ref.read(maintenanceTargetsProvider).value ?? const <MaintenanceTarget>[];
      final jobs = ref.read(maintenanceViewProvider).jobs.where((j) => j.isOpen).toList();
      for (final job in jobs) {
        final target = targets.where((t) => t.key == job.targetKey).firstOrNull;
        if (target == null || !ref.read(appForegroundProvider).value) continue;
        try {
          await ref.read(maintenanceProvider.notifier).refreshJob(target, job.id);
        } on Object {
          // The job page shows why; here the outcome simply stays open.
          failed = true;
        }
        if (!ref.mounted) return;
      }
    } finally {
      running = false;
    }
    failures = failed ? failures + 1 : 0;
    if (ref.read(maintenanceViewProvider).jobs.any((j) => j.isOpen)) {
      timer = Timer(openJobsInterval * (1 << failures.clamp(0, 5)), () => unawaited(lookUp()));
    }
  }

  ref
    ..listen(maintenanceTargetsProvider.select((t) => t.hasValue), (_, ready) {
      if (ready) unawaited(lookUp());
    })
    ..listen(maintenanceViewProvider.select((r) => r.jobs.where((j) => j.isOpen).length), (before, now) {
      if (now > (before ?? 0)) unawaited(lookUp());
    })
    ..onDispose(() => timer?.cancel());
  scheduleMicrotask(() {
    if (ref.mounted) unawaited(lookUp());
  });
});

const openJobsInterval = Duration(seconds: 10);

final class JobView {
  const JobView({this.status, this.error, this.lastContact});

  /// Last known state; `null` before the first answer.
  final JobStatus? status;

  /// Why the state cannot be read right now. Says nothing about the job.
  final Object? error;
  final DateTime? lastContact;

  bool get isFinal => status?.result.isFinal ?? false;
}

/// Follows one job while someone watches: polls in the foreground, backs
/// off without connection, stops when the job ended.
final jobWatchProvider = NotifierProvider.autoDispose
    .family<JobWatcher, JobView, ({MaintenanceTarget target, String jobId})>(JobWatcher.new);

class JobWatcher extends Notifier<JobView> {
  JobWatcher(this.arg);
  final ({MaintenanceTarget target, String jobId}) arg;

  Timer? _timer;
  int _errors = 0;
  bool _polling = false;

  static const interval = Duration(milliseconds: 2500);

  @override
  JobView build() {
    ref.watch(maintenanceBackendProvider);
    final foreground = ref.read(appForegroundProvider);
    void resumed() {
      if (foreground.value) unawaited(poll());
    }

    foreground.addListener(resumed);
    ref.listen(networkStatusProvider, (_, s) {
      if (s.online) unawaited(poll());
    });
    ref.onDispose(() {
      _timer?.cancel();
      foreground.removeListener(resumed);
    });
    scheduleMicrotask(poll);
    return const JobView();
  }

  /// Reads the state now; [prompter] allows asking for a password.
  Future<void> poll({SshPrompter? prompter}) async {
    if (_polling || !ref.mounted || state.isFinal) return;
    _timer?.cancel();
    if (!ref.read(appForegroundProvider).value) return;
    _polling = true;
    try {
      final status = await ref.read(maintenanceProvider.notifier).refreshJob(arg.target, arg.jobId, prompter: prompter);
      if (!ref.mounted) return;
      _errors = 0;
      state = JobView(status: status, lastContact: DateTime.now());
    } on Object catch (e) {
      if (!ref.mounted) return;
      _errors++;
      state = JobView(status: state.status, error: e, lastContact: state.lastContact);
    } finally {
      _polling = false;
    }
    if (state.isFinal) return;
    // Missing sign-ins or rights do not come back on their own. A guest
    // that restarts, or its agent during its own update, does.
    if (state.error case MaintenanceException(:final problem)
        when problem != AccessProblem.agentNotRunning && problem != AccessProblem.guestStopped) {
      return;
    }
    _timer = Timer(interval * (_errors == 0 ? 1 : (1 << _errors.clamp(1, 4))), poll);
  }
}
