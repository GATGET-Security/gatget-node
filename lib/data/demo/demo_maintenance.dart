import 'dart:async';

import '../../core/docker/docker.dart';
import '../../core/maintenance/maintenance.dart';
import '../../core/proxmox/proxmox.dart';
import '../maintenance/backend.dart';
import '../maintenance/target.dart';
import '../ssh/ssh_host.dart';
import '../ssh/ssh_session.dart';
import 'demo_repository.dart';
import 'demo_systems.dart';

/// Simulated maintenance. Never connects to anything; job progress follows
/// the clock, so it continues while no one watches – like the real thing.
final class DemoMaintenanceBackend implements MaintenanceBackend {
  DemoMaintenanceBackend(this._repository, {this.jobDuration = const Duration(seconds: 14)});

  final DemoProxmoxRepository _repository;
  Duration jobDuration;

  /// Set by tests: the connection is gone until it is cleared.
  bool offline = false;

  DateTime get _now => _repository.now;

  /// Results of an earlier check, so the demo starts with a filled
  /// overview. The remaining systems count as never checked.
  Map<String, SystemReport> seedReports() => {
    for (final (key, age) in [
      (MaintenanceTarget.nodeKey('pve'), const Duration(hours: 2)),
      ('guest/100', const Duration(hours: 2)),
      ('guest/101', const Duration(hours: 2)),
      ('guest/103', const Duration(days: 9)),
    ])
      key: _repository.systems[key]!.report(_now.subtract(age)),
  };

  /// What an earlier look at Docker found, for the same systems.
  Map<String, DockerSummary> seedDocker() => {
    for (final (key, age) in [('guest/100', const Duration(hours: 2)), ('guest/103', const Duration(days: 9))])
      if (_repository.systems[key] case DemoSystem(:final docker?, :final ident))
        key: docker.summary(ident, _now.subtract(age)),
  };

  Future<DemoSystem> system(MaintenanceTarget target, {double delay = 1}) async {
    await _repository.simulateDelay(delay);
    if (offline) throw const SshException(SshFailure.timeout);
    if (target.isGuest) {
      final guest = (await _repository.overview()).guests.where((g) => g.vmid == target.vmid).firstOrNull;
      if (guest == null) throw const MaintenanceException(AccessProblem.guestMissing);
      if (!guest.isRunning) throw const MaintenanceException(AccessProblem.guestStopped);
    }
    // Containers created in the demo come from a current template.
    final system = target.kind == SystemKind.lxc
        ? _repository.systems.putIfAbsent(
            target.key,
            () => DemoSystem(key: target.key, os: releaseOf('debian', '13', 'trixie'), lastRefresh: _now),
          )
        : _repository.systems[target.key];
    if (system == null) throw const MaintenanceException(AccessProblem.agentNotRunning);
    _advance(system);
    return system;
  }

  /// Applies the results of jobs that ended in the meantime.
  void _advance(DemoSystem s) {
    for (final job in s.jobs.values) {
      if (job.finishedAt != null) continue;
      final end = job.startedAt.add(jobDuration);
      if (_now.isBefore(end)) continue;
      job.finishedAt = end;
      if (job.planChanged) continue;
      if (job.docker case final docker?) {
        docker.apply(end);
        continue;
      }
      if (job.fails) {
        s
          ..broken =
              'The following packages are only half configured, probably due to problems\n'
              'configuring them the first time:\n ${job.packages.first.name}'
          ..installFails = false;
        continue;
      }
      s
        ..broken = null
        ..updates = const []
        ..rebootFlag = s.needsRestartAfterUpdate
        ..newestKernel = s.inContainer ? null : '6.14.11-5-pve';
    }
  }

  @override
  Future<SystemReport> check(MaintenanceTarget target, {required bool refresh, SshPrompter? prompter}) async =>
      (await system(target, delay: refresh ? 4 : 2)).report(_now, refreshed: refresh);

  @override
  Future<StartResult> start(
    MaintenanceTarget target, {
    required String jobId,
    required String ident,
    required String planDigest,
    SshPrompter? prompter,
  }) async {
    final s = await system(target);
    if (ident != s.ident) return const StartResult(StartOutcome.wrongSystem);
    if (s.jobs.containsKey(jobId)) return const StartResult(StartOutcome.duplicate);
    final active = s.jobs.values.where((j) => j.finishedAt == null).firstOrNull;
    if (active != null) return StartResult(StartOutcome.active, activeJobId: active.id);
    s.jobs[jobId] = DemoJob(
      id: jobId,
      startedAt: _now,
      packages: s.updates,
      fails: s.installFails,
      planChanged: planDigest != s.planDigest,
    );
    return const StartResult(StartOutcome.started);
  }

  @override
  Future<JobStatus> status(MaintenanceTarget target, String jobId, {SshPrompter? prompter}) async {
    final s = await system(target);
    final job = s.jobs[jobId];
    if (job == null) return const JobStatus(result: JobResult.notStarted);
    final elapsed = _now.difference(job.startedAt);
    final progress = jobDuration == Duration.zero
        ? 1.0
        : (elapsed.inMilliseconds / jobDuration.inMilliseconds).clamp(0.0, 1.0);
    if (job.finishedAt case final end? when job.planChanged) {
      return JobStatus(
        result: JobResult.planChanged,
        startedAt: job.startedAt,
        endedAt: end,
        docker: job.docker != null,
      );
    }
    if (job.docker case final docker?) return docker.status(job, progress);
    final log = _log(s, job, progress);
    if (job.finishedAt case final end?) {
      return JobStatus(
        result: job.fails ? JobResult.failed : JobResult.succeeded,
        phase: JobPhase.checking,
        startedAt: job.startedAt,
        endedAt: end,
        log: log,
        failure: job.fails ? JobFailure.package : null,
        broken: job.fails ? s.broken : null,
        remaining: job.fails ? job.packages.length : 0,
        keptConfigs: job.fails ? const [] : s.keptConfigs,
        reboot: job.fails ? RebootNeed.none : s.rebootNeed,
        staleProcesses: job.fails ? const [] : s.stale,
      );
    }
    final (phase, percent) = switch (progress) {
      < 0.08 => (JobPhase.verifying, null),
      < 0.35 => (JobPhase.downloading, (progress - 0.08) / 0.27 * 100),
      < 0.95 => (JobPhase.installing, (progress - 0.35) / 0.6 * 100),
      _ => (JobPhase.checking, null),
    };
    final index = ((percent ?? 0) / 100 * job.packages.length).floor().clamp(0, job.packages.length - 1);
    return JobStatus(
      result: JobResult.running,
      phase: phase,
      percent: percent,
      currentPackage: phase == JobPhase.installing ? job.packages[index].name : null,
      startedAt: job.startedAt,
      log: log,
    );
  }

  List<String> _log(DemoSystem s, DemoJob job, double progress) {
    final lines = [
      'Reading package lists...',
      'Building dependency tree...',
      'Calculating upgrade...',
      'The following packages will be upgraded:',
      '  ${job.packages.map((p) => p.name).join(' ')}',
      '${job.packages.length} upgraded, 0 newly installed, 0 to remove and 0 not upgraded.',
      for (final (i, p) in job.packages.indexed) 'Get:${i + 1} ${p.origin ?? ''} ${p.name} ${p.to}',
      for (final p in job.packages) 'Unpacking ${p.name} (${p.to}) over (${p.from}) ...',
      for (final p in job.packages) 'Setting up ${p.name} (${p.to}) ...',
      if (job.fails) ...[
        'dpkg: error processing package ${job.packages.first.name} (--configure):',
        ' installed ${job.packages.first.name} package post-installation script subprocess returned error exit status 1',
        'E: Sub-process /usr/bin/dpkg returned an error code (1)',
      ] else
        'Processing triggers for libc-bin ...',
    ];
    return lines.sublist(0, (lines.length * progress).ceil().clamp(1, lines.length));
  }

  @override
  Future<List<String>> changelog(MaintenanceTarget target, PackageUpdate update) async {
    await _repository.simulateDelay(2);
    return demoChangelog(update.name, update.to ?? '').split('\n');
  }

  @override
  Future<ReadinessFacts> readiness(MaintenanceTarget target, {SshPrompter? prompter}) async =>
      (await system(target, delay: 3)).readiness();

  @override
  Future<ProxmoxChecklist> checklist(MaintenanceTarget target, {SshPrompter? prompter}) async {
    final s = await system(target, delay: 3);
    // The demo node already runs the current release: no checklist exists.
    return ProxmoxChecklist(ident: s.ident, pveVersion: s.os.version, finished: true);
  }

  @override
  Future<BootState> bootState(MaintenanceTarget target, {SshPrompter? prompter}) async {
    final s = await system(target);
    final busy = s.jobs.values.any((j) => j.finishedAt == null);
    return BootState(ident: s.ident, boot: s.bootId, busyWith: busy ? 'gatget-node' : null);
  }

  @override
  Future<SshServerFacts> sshServer(MaintenanceTarget target, {SshPrompter? prompter}) async => const SshServerFacts(
    program: SshProgram.openssh,
    running: true,
    enabled: true,
    ports: {22},
    password: true,
    keys: true,
    root: RootLogin.keysOnly,
    sftp: true,
  );

  /// The demo lists no systems outside Proxmox.
  @override
  Future<RestartOutcome> restart(MaintenanceTarget target, BootState state, {SshPrompter? prompter}) =>
      throw UnsupportedError('restarted by the simulated Proxmox');

  @override
  Future<void> verifyHost(MaintenanceTarget target, SshHost host, {SshPrompter? prompter}) => Future.value();

  @override
  Future<bool> nodeNeedsSudo(String node, SshExec exec) async => false;

  @override
  bool canReachNode(String node) => true;

  @override
  void dropConnections(MaintenanceTarget target) {}

  @override
  void resetConnections() {}

  @override
  void dispose() {}
}

String demoChangelog(String package, String version) =>
    '$package ($version) stable; urgency=medium\n\n'
    '  * Demo entry: fixes and improvements.\n'
    '  * Update translations.\n\n'
    ' -- Example Maintainer <maintainer@example.invalid>  Mon, 14 Dec 2026 09:12:00 +0100\n';

/// What the demo node reports through the Proxmox API.
List<AptUpdate> demoAptUpdates(DemoSystem node) => [
  for (final u in node.updates)
    AptUpdate(package: u.name, title: u.title, oldVersion: u.from, version: u.to, origin: u.origin?.split(' ').first),
];
