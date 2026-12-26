import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/maintenance/maintenance.dart';
import '../core/proxmox/json.dart' show asBool;
import '../core/proxmox/proxmox.dart';
import '../data/maintenance/backend.dart';
import '../data/maintenance/target.dart';
import '../data/repository.dart';
import '../data/ssh/ssh_session.dart';
import 'data_providers.dart';
import 'maintenance_providers.dart';
import 'maintenance_summary.dart';
import 'network_watch.dart';
import 'providers.dart';

// -----------------------------------------------------------------------------
// Before: what a restart would affect
// -----------------------------------------------------------------------------

/// Everything worth knowing before restarting a system, read fresh.
///
/// What could not be read is reported as such; it never counts as "nothing
/// is running".
final class RestartPreflight {
  const RestartPreflight({
    this.access = Access.unknown,
    this.running = const [],
    this.staysOff = const [],
    this.startUnknown = const [],
    this.managed = const [],
    this.tasks = const [],
    this.tasksComplete = false,
    this.updating = const [],
    this.busyWith,
    this.blockedBy,
    this.guestsBusy = false,
    this.lock,
    this.stopped = false,
    this.waiting,
    this.otherRestart = false,
    this.quorumAtRisk = false,
    this.losesConnection = false,
    this.boot,
    this.uptime,
    required this.checkedAt,
  });

  /// Older checks are repeated before anything is sent.
  static const maxAge = Duration(minutes: 1);

  final DateTime checkedAt;
  bool get isOutdated => DateTime.now().difference(checkedAt).abs() > maxAge;

  final Access access;

  /// Running guests of a node.
  final List<Guest> running;

  /// Those of [running] that Proxmox does not start again by itself.
  final List<Guest> staysOff;

  /// Those of [running] whose configuration could not be read in time.
  final List<Guest> startUnknown;

  /// Those of [running] under high availability.
  final List<Guest> managed;

  /// Backups, migrations and other tasks at work, without consoles.
  final List<ClusterTask> tasks;

  /// Whether all tasks were visible, not only the user's own.
  final bool tasksComplete;

  /// Names of affected systems with an update of this app under way.
  final List<String> updating;

  /// Package manager running on the system itself.
  final String? busyWith;

  /// Program that asked the system not to shut down.
  final String? blockedBy;

  /// Software is being installed in a container on the system.
  final bool guestsBusy;

  /// Proxmox lock of a guest, e.g. `backup`.
  final String? lock;
  final bool stopped;

  /// A restart of this guest that Proxmox is already working on, e.g. one
  /// that still waits for the shutdown since the app was closed.
  final ClusterTask? waiting;

  /// This system, its node or one of its guests restarts already.
  final bool otherRestart;

  /// Without this node, less than half of the cluster stays online.
  final bool quorumAtRisk;
  final bool losesConnection;
  final BootState? boot;

  /// Before the restart, to recognise it afterwards.
  final Duration? uptime;

  /// Not even with a confirmation.
  bool get blocked =>
      access == Access.denied ||
      updating.isNotEmpty ||
      busyWith != null ||
      lock != null ||
      stopped ||
      waiting != null ||
      otherRestart;

  /// Something would be cut off; the user has to accept that explicitly.
  bool get needsConsent => tasks.isNotEmpty || blockedBy != null || guestsBusy;

  /// Whether someone who agreed to [seen] would be surprised by this.
  bool isWorseThan(RestartPreflight seen) {
    bool more(Iterable<Object?> now, Iterable<Object?> before) => now.toSet().difference(before.toSet()).isNotEmpty;
    return blocked ||
        more(running.map((g) => g.vmid), seen.running.map((g) => g.vmid)) ||
        more(staysOff.map((g) => g.vmid), seen.staysOff.map((g) => g.vmid)) ||
        more(startUnknown.map((g) => g.vmid), seen.startUnknown.map((g) => g.vmid)) ||
        more(tasks.map((t) => t.upid), seen.tasks.map((t) => t.upid)) ||
        (blockedBy != null && blockedBy != seen.blockedBy) ||
        (guestsBusy && !seen.guestsBusy) ||
        (quorumAtRisk && !seen.quorumAtRisk) ||
        (!tasksComplete && seen.tasksComplete);
  }
}

/// Tasks a restart does not hurt: consoles, and what only shows a screen.
const _harmlessTasks = {'vncshell', 'vncproxy', 'spiceproxy', 'spiceshell', 'termproxy'};

const _restartTasks = {'vzreboot', 'qmreboot'};

/// The privilege Proxmox asks for, and where.
({String path, String privilege}) restartPrivilege(MaintenanceTarget target) => target.isGuest
    ? (path: '/vms/${target.vmid}', privilege: Privilege.vmPowerMgmt)
    : (path: '/nodes/${target.node}', privilege: Privilege.sysPowerMgmt);

/// Whether losing one node leaves the cluster without a majority. Judged by
/// what is visible; extra votes (QDevice) are not.
bool losesQuorum(ClusterOverview overview) {
  final total = overview.nodes.length;
  return total > 1 && overview.onlineNodes.length - 1 < total ~/ 2 + 1;
}

// -----------------------------------------------------------------------------
// During and after
// -----------------------------------------------------------------------------

enum RestartPhase {
  /// The request is on its way.
  requesting,

  /// Accepted; the system shuts down.
  stopping,

  /// Not reachable – expected during a restart.
  offline,

  /// Proven: the system started after the request.
  done,

  /// Refused, or Proxmox reported a failure. Nothing is forced.
  failed,

  /// The user took the request back; the container kept running.
  withdrawn,

  /// The request got no answer, and the system simply kept running.
  notRestarted,

  /// A guest that shut down and was not started again.
  stayedOff,

  /// Went away and did not come back while the app was watching.
  unreachable,

  /// Only a sign-in can tell how it went.
  signInNeeded;

  bool get isActive => this == requesting || this == stopping || this == offline;
}

final class RestartProgress {
  const RestartProgress({
    required this.target,
    required this.requestedAt,
    this.phase = RestartPhase.requesting,
    this.overdue = false,
    this.task,
    this.error,
    this.message,
    this.endedAt,
  });

  final MaintenanceTarget target;
  final DateTime requestedAt;
  final RestartPhase phase;

  /// Takes longer than usual; still being watched.
  final bool overdue;

  /// Task of Proxmox that still works on the request.
  final String? task;
  final Object? error;

  /// The container has not shut down although it was asked to. It keeps
  /// running until the user decides what happens.
  bool get hangs => target.kind == SystemKind.lxc && phase == RestartPhase.stopping && overdue && task != null;

  /// Text Proxmox ended the task with.
  final String? message;
  final DateTime? endedAt;

  /// [task] is not kept: only while it is followed there is one.
  RestartProgress _with({
    RestartPhase? phase,
    bool? overdue,
    String? task,
    Object? error,
    String? message,
    DateTime? endedAt,
  }) => RestartProgress(
    target: target,
    requestedAt: requestedAt,
    phase: phase ?? this.phase,
    overdue: overdue ?? this.overdue,
    task: task,
    error: error ?? this.error,
    message: message ?? this.message,
    endedAt: endedAt ?? this.endedAt,
  );
}

/// How long things may take. Shorter in tests.
final class RestartTiming {
  const RestartTiming({
    this.poll = const Duration(seconds: 4),
    this.slowPoll = const Duration(seconds: 20),
    this.overdueAfter = const Duration(minutes: 10),
    this.hangsAfter = const Duration(minutes: 2),
    this.giveUpAfter = const Duration(minutes: 5),
    this.stopWatchingAfter = const Duration(hours: 1),
    this.offAfter = const Duration(seconds: 90),
    this.settle = const Duration(seconds: 5),
  });

  final Duration poll;
  final Duration slowPoll;
  final Duration overdueAfter;

  /// A guest that has not shut down by then probably will not.
  final Duration hangsAfter;

  /// A request without an answer counts as not arrived when the system runs
  /// on for this long.
  final Duration giveUpAfter;
  final Duration stopWatchingAfter;

  /// A guest that is off for this long is not about to start any more.
  final Duration offAfter;
  final Duration settle;
}

final restartTimingProvider = Provider<RestartTiming>((_) => const RestartTiming());

/// Restarts of the active server's systems, by target key.
final restartProvider = NotifierProvider<RestartController, Map<String, RestartProgress>>(RestartController.new);

/// Restarts systems and watches until each has proven that it did.
///
/// Every restart needs the user's confirmation, is sent exactly once, and
/// forces nothing. Only for a container that does not shut down, [force]
/// exists as a decision of its own. A lost connection says nothing about the outcome: only the
/// uptime (or boot id) of the system does.
class RestartController extends Notifier<Map<String, RestartProgress>> {
  final _wake = <String, Completer<void>>{};
  final _uptimes = <String, Duration?>{};
  final _boots = <String, BootState?>{};

  /// Who follows a target. Taking a request back or forcing it hands over.
  final _runs = <String, Object>{};
  final _deciding = <String>{};

  @override
  Map<String, RestartProgress> build() {
    ref.watch(activeServerProvider.select((s) => s?.id));
    final foreground = ref.read(appForegroundProvider);
    void resumed() {
      if (foreground.value) _wakeAll();
    }

    foreground.addListener(resumed);
    ref.listen(networkStatusProvider, (_, s) {
      if (s.online) _wakeAll();
    });
    ref.onDispose(() {
      foreground.removeListener(resumed);
      _wakeAll();
    });
    return const {};
  }

  RestartTiming get _timing => ref.read(restartTimingProvider);

  /// Empty without a Proxmox server.
  String get _serverId => ref.read(activeServerProvider)?.id ?? '';

  void _wakeAll() {
    for (final c in _wake.values.toList()) {
      if (!c.isCompleted) c.complete();
    }
  }

  /// Whether a restart of [target], its node or – for a node – one of its
  /// guests is under way.
  bool affects(MaintenanceTarget target) => state.values.any(
    (p) =>
        p.phase.isActive &&
        (p.target.key == target.key ||
            (p.target.kind == SystemKind.node && target.isGuest && p.target.node == target.node) ||
            (target.kind == SystemKind.node && p.target.isGuest && p.target.node == target.node)),
  );

  Future<RestartPreflight> preflight(MaintenanceTarget target, {SshPrompter? prompter}) async {
    final records = ref.read(maintenanceViewProvider);
    final backend = ref.read(maintenanceBackendProvider);
    final other = affects(target);

    if (target.kind == SystemKind.ssh) {
      final boot = await backend.bootState(target, prompter: prompter);
      return RestartPreflight(
        access: boot.isRoot ? Access.granted : Access.denied,
        updating: [if (records.openJobOf(target.key) != null) target.name],
        // The script refuses both, so there is nothing to consent to.
        busyWith: boot.busyWith ?? boot.blockedBy,
        guestsBusy: boot.guestsBusy,
        otherRestart: other,
        tasksComplete: true,
        boot: boot,
        checkedAt: DateTime.now(),
      );
    }

    final at = DateTime.now();
    final repo = ref.read(repositoryProvider);
    final node = target.node!;
    final need = restartPrivilege(target);
    final overview = await repo.overview();
    final guest = guestOf(target, overview);
    final running = target.kind == SystemKind.node
        ? overview.guests.where((g) => g.node == node && g.isRunning && !g.template).toList()
        : const <Guest>[];
    final affected = {target.key, for (final g in running) MaintenanceTarget.guest(g).key};
    final (access, audit, tasks, boot, uptime, start) = await (
      _access(repo, need.path, need.privilege),
      _access(repo, '/nodes/$node', Privilege.sysAudit),
      _tasks(repo, target),
      _boot(backend, target),
      _uptime(repo, target, guest).catchError((Object _) => null),
      _notStartedAgain(repo, running),
    ).wait;
    final waiting = tasks?.where((t) => target.isGuest && _restartTasks.contains(t.type)).firstOrNull;
    return RestartPreflight(
      access: access,
      running: running,
      staysOff: start.off,
      startUnknown: start.unknown,
      managed: running.where((g) => g.haState != null && g.haState != 'ignored').toList(),
      tasks: [...?tasks]..remove(waiting),
      waiting: waiting,
      tasksComplete: tasks != null && audit == Access.granted,
      updating: [
        for (final j in records.jobs)
          if (j.isOpen && affected.contains(j.targetKey)) j.targetName,
      ],
      busyWith: boot?.busyWith,
      blockedBy: boot?.blockedBy,
      guestsBusy: boot?.guestsBusy ?? false,
      lock: guest?.lock,
      stopped: target.isGuest ? !(guest?.isRunning ?? false) : !overview.onlineNodes.any((n) => n.name == node),
      otherRestart: other,
      quorumAtRisk: target.kind == SystemKind.node && losesQuorum(overview),
      losesConnection: target.kind == SystemKind.node && overview.nodes.length <= 1,
      boot: boot,
      uptime: uptime == Duration.zero ? null : uptime,
      checkedAt: at,
    );
  }

  Future<Access> _access(ProxmoxRepository repo, String path, String privilege) async {
    try {
      return (await repo.permissions(path)).accessAll([privilege]);
    } on ProxmoxException {
      return Access.unknown;
    }
  }

  Future<List<ClusterTask>?> _tasks(ProxmoxRepository repo, MaintenanceTarget target) async {
    try {
      return [
        for (final t in await repo.recentTasks())
          if (t.isRunning &&
              !_harmlessTasks.contains(t.type) &&
              t.node == target.node &&
              (!target.isGuest || t.id == '${target.vmid}'))
            t,
      ];
    } on ProxmoxException {
      return null;
    }
  }

  /// Asks the system itself, if there is a proven way to it. The task list
  /// of Proxmox does not show an upgrade typed into a console.
  Future<BootState?> _boot(MaintenanceBackend backend, MaintenanceTarget target) async {
    final s = ref.read(systemStateProvider(target));
    final way = target.kind == SystemKind.node
        ? backend.canReachNode(target.node!)
        : s.problem == null && s.report != null;
    if (!way) return null;
    try {
      return await backend.bootState(target).timeout(const Duration(seconds: 15));
    } on Object {
      return null;
    }
  }

  /// Guests without "start at boot", and those that did not answer. Those
  /// under HA are started by it.
  Future<({List<Guest> off, List<Guest> unknown})> _notStartedAgain(ProxmoxRepository repo, List<Guest> running) async {
    final off = <Guest>[];
    final unknown = running.where((g) => g.haState == null || g.haState == 'ignored').toList();
    final queue = [...unknown];
    Future<void> worker() async {
      while (queue.isNotEmpty) {
        final g = queue.removeAt(0);
        try {
          final config = await repo.editableConfig(g.ref);
          unknown.remove(g);
          if (!asBool(config.raw['onboot'])) off.add(g);
        } on Object {
          // Stays unknown.
        }
      }
    }

    await Future.wait([for (var i = 0; i < 6; i++) worker()])
        .timeout(const Duration(seconds: 15), onTimeout: () => const []);
    int byId(Guest a, Guest b) => a.vmid.compareTo(b.vmid);
    return (off: [...off]..sort(byId), unknown: [...unknown]..sort(byId));
  }

  Future<Duration?> _uptime(ProxmoxRepository repo, MaintenanceTarget target, Guest? guest) async {
    if (target.kind == SystemKind.node) return (await repo.nodeStatus(target.node!)).uptime;
    return guest == null ? null : (await repo.guestDetails(guest)).guest.uptime;
  }

  /// Restarts [target] after the user confirmed [checked]. Returns `false`
  /// without sending anything if the situation changed: another server is
  /// active, a restart or update started in the meantime, or the check is
  /// too old to rely on.
  bool restart(MaintenanceTarget target, RestartPreflight checked, {required String serverId, SshPrompter? prompter}) {
    if (serverId != _serverId || checked.blocked || checked.isOutdated || affects(target)) return false;
    final starting = ref.read(maintenanceProvider).starting;
    final records = ref.read(maintenanceViewProvider);
    final keys = [target.key, for (final g in checked.running) MaintenanceTarget.guest(g).key];
    if (keys.any((k) => starting.contains(k) || records.openJobOf(k) != null)) return false;
    _uptimes[target.key] = checked.uptime;
    _boots[target.key] = checked.boot;
    _put(RestartProgress(target: target, requestedAt: DateTime.now()));
    unawaited(_run(target, serverId, prompter));
    return true;
  }

  /// Follows a restart Proxmox is already working on. Sends nothing.
  void follow(MaintenanceTarget target, RestartPreflight checked, {required String serverId}) {
    final task = checked.waiting;
    if (task == null || serverId != _serverId || affects(target)) return;
    _uptimes[target.key] = checked.uptime;
    final since = DateTime.now().difference(task.startTime);
    _put(
      RestartProgress(
        target: target,
        requestedAt: DateTime.now(),
        phase: RestartPhase.stopping,
        overdue: since > _timing.hangsAfter,
        task: task.upid,
      ),
    );
    unawaited(_run(target, serverId, null, task: task.upid));
  }

  /// Takes the request back from a container that does not shut down. It was
  /// already asked to, so it may still go off later.
  Future<void> withdraw(MaintenanceTarget target) => _decide(target, (serverId) async {
    _end(target, serverId, RestartPhase.withdrawn);
  });

  /// Switches a container off that does not shut down, and starts it again.
  /// Only after the user explicitly agreed to that; nothing in the app calls
  /// this by itself.
  Future<void> force(MaintenanceTarget target) => _decide(target, (serverId) async {
    _put(RestartProgress(target: target, requestedAt: DateTime.now()));
    unawaited(_run(target, serverId, null, force: true));
  });

  /// Ends the waiting task, which also holds the lock of the container, and
  /// goes on with [then] if the container still runs as before. If the task
  /// cannot be ended this throws, and everything stays as it was.
  Future<void> _decide(MaintenanceTarget target, Future<void> Function(String serverId) then) async {
    final p = state[target.key];
    final serverId = _serverId;
    if (p == null || !p.hangs || !_deciding.add(target.key)) return;
    try {
      final repo = ref.read(repositoryProvider);
      await repo.stopTask(target.node!, p.task!);
      if (!_current(serverId)) return;
      _runs[target.key] = Object();
      ref.read(pendingActionsProvider.notifier).finish(target.vmid!);
      _update(target, serverId, (p) => p._with(overdue: false));
      _Seen? seen;
      try {
        await waitForTask(repo, target.node!, p.task!, interval: _pollTask, timeout: _timing.settle * 3);
        seen = await _look(target, p.requestedAt);
      } on ProxmoxException {
        // Not known; the request below would be refused if it does not fit.
      }
      if (!_current(serverId)) return;
      switch (seen) {
        case _Seen.restarted:
          _finish(target, serverId);
        case _Seen.off:
          _end(target, serverId, RestartPhase.stayedOff);
        case _:
          await then(serverId);
      }
    } finally {
      _deciding.remove(target.key);
    }
  }

  /// Removes a finished entry from view.
  void dismiss(String key) {
    if (state[key]?.phase.isActive ?? true) return;
    state = {...state}..remove(key);
  }

  /// Looks again, now that the user can sign in.
  Future<void> look(MaintenanceTarget target, {SshPrompter? prompter}) async {
    final p = state[target.key];
    final serverId = _serverId;
    if (p == null || p.phase != RestartPhase.signInNeeded) return;
    _put(RestartProgress(target: target, requestedAt: p.requestedAt, phase: RestartPhase.stopping));
    try {
      // One question per tap; afterwards the open connection is enough.
      final seen = await _look(target, p.requestedAt, prompter: prompter);
      if (!_current(serverId)) return;
      if (seen == _Seen.restarted) return _finish(target, serverId);
    } on MaintenanceException catch (e) {
      final cancelled = e.problem == AccessProblem.signInNeeded;
      return _end(target, serverId, RestartPhase.signInNeeded, error: cancelled ? null : e);
    } on Object catch (e) {
      return _end(target, serverId, RestartPhase.signInNeeded, error: e);
    }
    await _watch(target, serverId, uncertain: true);
  }

  void _put(RestartProgress p) => state = {...state, p.target.key: p};

  bool _current(String serverId) => ref.mounted && _serverId == serverId;

  void _update(MaintenanceTarget target, String serverId, RestartProgress Function(RestartProgress) f) {
    if (!_current(serverId)) return;
    final p = state[target.key];
    if (p != null) _put(f(p));
  }

  void _end(MaintenanceTarget target, String serverId, RestartPhase phase, {Object? error, String? message}) {
    _update(
      target,
      serverId,
      (p) => p._with(phase: phase, overdue: false, error: error, message: message, endedAt: DateTime.now()),
    );
    if (_current(serverId)) _refresh(target);
  }

  void _refresh(MaintenanceTarget target) {
    ref
      ..invalidate(overviewProvider)
      ..invalidate(recentTasksProvider);
    if (target.kind == SystemKind.node) ref.invalidate(nodeStatusProvider(target.node!));
    if (target.vmid case final vmid?) {
      ref
        ..invalidate(guestDetailsProvider(vmid))
        ..invalidate(guestTasksProvider(target.guestRef!));
    }
  }

  Duration get _pollTask => _timing.poll < const Duration(seconds: 1) ? _timing.poll : const Duration(seconds: 1);

  /// Waits for the task of a guest restart, however long it takes. Returns
  /// `null` when someone else took over.
  Future<TaskStatus?> _followTask(MaintenanceTarget target, String serverId, Object run, String upid) async {
    final repo = ref.read(repositoryProvider);
    bool mine() => _current(serverId) && identical(_runs[target.key], run);
    var timeout = _timing.hangsAfter;
    DateTime? silent;
    while (mine()) {
      try {
        final status = await waitForTask(repo, target.node!, upid, interval: _pollTask, timeout: timeout);
        if (!mine()) return null;
        if (!status.running) return status;
        silent = null;
        timeout = _timing.slowPoll;
        _update(target, serverId, (p) => p._with(overdue: true, task: upid));
      } on ProxmoxConnectionException {
        // The task goes on without us; only the phone has no connection.
        silent ??= DateTime.now();
        if (DateTime.now().difference(silent) > _timing.stopWatchingAfter) rethrow;
      }
      await _pause(target.key, _timing.poll);
    }
    return null;
  }

  /// Sends the request – or follows [task], which someone sent before – and
  /// watches what becomes of it.
  Future<void> _run(
    MaintenanceTarget target,
    String serverId,
    SshPrompter? prompter, {
    bool force = false,
    String? task,
  }) async {
    var uncertain = false;
    final run = _runs[target.key] = Object();
    final pending = ref.read(pendingActionsProvider.notifier);
    if (target.vmid case final vmid?) pending.start(vmid, PowerAction.reboot.name);
    try {
      switch (target.kind) {
        case SystemKind.node:
          try {
            await ref.read(repositoryProvider).nodePower(target.node!, NodePowerAction.reboot);
          } on ProxmoxException catch (e) {
            if (!e.mayHaveArrived) rethrow;
            uncertain = true;
          }
        case SystemKind.lxc || SystemKind.qemu:
          final repo = ref.read(repositoryProvider);
          var upid = task;
          try {
            upid ??= force
                ? await repo.forceContainerReboot(target.guestRef!)
                : await repo.powerAction(target.guestRef!, PowerAction.reboot);
          } on ProxmoxException catch (e) {
            if (!e.mayHaveArrived) rethrow;
            uncertain = true;
          }
          _update(target, serverId, (p) => p._with(phase: RestartPhase.stopping, task: upid));
          if (upid != null) {
            try {
              final task = await _followTask(target, serverId, run, upid);
              if (task == null) return;
              if (task.outcome == TaskOutcome.failed) {
                return _end(target, serverId, RestartPhase.failed, message: task.exitStatus);
              }
              uncertain = !task.outcome.succeeded;
            } on ProxmoxException {
              uncertain = true;
            }
          }
        case SystemKind.ssh:
          final outcome = await ref
              .read(maintenanceBackendProvider)
              .restart(target, _boots[target.key]!, prompter: prompter);
          switch (outcome) {
            case RestartOutcome.accepted || RestartOutcome.alreadyRestarted:
              break;
            case RestartOutcome.unknown:
              uncertain = true;
            case RestartOutcome.busy || RestartOutcome.notRoot || RestartOutcome.wrongSystem:
              return _end(target, serverId, RestartPhase.failed, error: RestartRefused(outcome));
          }
      }
      _update(target, serverId, (p) => p._with(phase: RestartPhase.stopping));
      if (!_current(serverId)) return;
      ref.read(maintenanceBackendProvider).dropConnections(target);
      await _watch(target, serverId, uncertain: uncertain);
    } on Object catch (e) {
      // Refused before anything happened (rights, lock, sign-in).
      _end(target, serverId, RestartPhase.failed, error: e);
    } finally {
      if (target.vmid case final vmid? when _current(serverId) && identical(_runs[target.key], run)) {
        pending.finish(vmid);
      }
    }
  }

  /// What the system says about itself. Throws while it cannot be reached.
  Future<_Seen> _look(MaintenanceTarget target, DateTime since, {SshPrompter? prompter}) async {
    if (target.kind == SystemKind.ssh) {
      final before = _boots[target.key]!;
      final state = ref.read(maintenanceBackendProvider).bootState(target, prompter: prompter);
      // Someone typing a password may take as long as they like.
      final now = await (prompter == null ? state.timeout(const Duration(seconds: 40)) : state);
      // Another machine at this address proves nothing.
      if (now.ident != before.ident) return _Seen.unclear;
      return now.boot == before.boot ? _Seen.running : _Seen.restarted;
    }
    final repo = ref.read(repositoryProvider);
    final Duration uptime;
    if (target.isGuest) {
      final known = guestOf(target, await repo.overview());
      if (known == null) return _Seen.unclear;
      // The overview lags behind; the details are read from the guest itself.
      final guest = (await repo.guestDetails(known)).guest;
      if (!guest.isRunning) return _Seen.off;
      uptime = guest.uptime;
    } else {
      uptime = (await repo.nodeStatus(target.node!)).uptime;
    }
    // Zero also stands for "not reported".
    if (uptime <= Duration.zero) return _Seen.unclear;
    final before = _uptimes[target.key];
    if (before != null && uptime < before) return _Seen.restarted;
    final elapsed = DateTime.now().difference(since);
    return uptime + const Duration(seconds: 2) < elapsed ? _Seen.restarted : _Seen.running;
  }

  /// Follows the system. Time limits are judged only right after a look:
  /// while the app is in the background nobody looks, and that says nothing
  /// about the system.
  Future<void> _watch(MaintenanceTarget target, String serverId, {required bool uncertain}) async {
    // Looks without an answer in a row; the first ones after a pause often
    // only mean that the phone has no network yet.
    var misses = 0;
    DateTime? offSince;
    while (_current(serverId)) {
      final p = state[target.key];
      if (p == null || !p.phase.isActive) return;
      var overdue = p.overdue;
      if (!ref.read(appForegroundProvider).value) {
        misses = 0;
      } else {
        _Seen? seen;
        try {
          seen = await _look(target, p.requestedAt);
          misses = 0;
        } on Object catch (e) {
          if (!_current(serverId)) return;
          if (e is MaintenanceException && e.problem == AccessProblem.signInNeeded) {
            return _end(target, serverId, RestartPhase.signInNeeded);
          }
          misses++;
          ref.read(maintenanceBackendProvider).dropConnections(target);
        }
        if (!_current(serverId)) return;
        if (seen == _Seen.restarted) return _finish(target, serverId);
        final phase = seen == null || seen == _Seen.off ? RestartPhase.offline : RestartPhase.stopping;
        final now = DateTime.now();
        offSince = seen == _Seen.off ? offSince ?? now : null;
        final elapsed = now.difference(p.requestedAt);
        overdue = elapsed > _timing.overdueAfter;
        _update(target, serverId, (p) => p._with(phase: phase, overdue: overdue));

        if (offSince != null && now.difference(offSince) > _timing.offAfter) {
          return _end(target, serverId, RestartPhase.stayedOff);
        }
        if (seen != null && seen != _Seen.off) {
          if (elapsed > (uncertain ? _timing.giveUpAfter : _timing.stopWatchingAfter)) {
            return _end(target, serverId, RestartPhase.notRestarted);
          }
        } else if (misses >= 3 && elapsed > _timing.stopWatchingAfter) {
          return _end(target, serverId, RestartPhase.unreachable);
        }
      }
      await _pause(target.key, overdue ? _timing.slowPoll : _timing.poll);
    }
  }

  void _finish(MaintenanceTarget target, String serverId) {
    _end(target, serverId, RestartPhase.done);
    unawaited(_checkAgain(target, serverId));
  }

  /// Waits, or less when the app comes back or the network changes.
  Future<void> _pause(String key, Duration time) async {
    final c = _wake[key] = Completer<void>();
    final timer = Timer(time, () {
      if (!c.isCompleted) c.complete();
    });
    await c.future;
    timer.cancel();
  }

  /// Renews the stored result once the system answers again, so a restart
  /// that is no longer needed disappears. Asks nothing of the user and
  /// leaves the old result alone if there is no way to the system.
  Future<void> _checkAgain(MaintenanceTarget target, String serverId) async {
    final backend = ref.read(maintenanceBackendProvider);
    if (ref.read(maintenanceViewProvider).reports[target.key] == null) return;
    final apiOnly = target.kind == SystemKind.node && !backend.canReachNode(target.node!);
    for (var i = 0; i < 24 && _current(serverId); i++) {
      await Future<void>.delayed(_timing.settle);
      if (!_current(serverId) || state[target.key]?.phase.isActive == true) return;
      try {
        if (!apiOnly) await backend.bootState(target);
      } on Object catch (e) {
        if (e is MaintenanceException && e.problem == AccessProblem.signInNeeded) return;
        continue;
      }
      if (!_current(serverId)) return;
      await ref.read(maintenanceProvider.notifier).check(target, refresh: false);
      return;
    }
  }
}

enum _Seen {
  /// Started after the request.
  restarted,

  /// Answers, and has been running since before the request.
  running,

  /// A guest that is shut down.
  off,

  /// Answers, but not about how long it has been running.
  unclear,
}

/// The system declined to restart; nothing happened.
final class RestartRefused implements Exception {
  const RestartRefused(this.outcome);
  final RestartOutcome outcome;
}
