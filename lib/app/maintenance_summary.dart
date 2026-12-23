import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/docker/docker.dart';
import '../core/maintenance/maintenance.dart';
import '../core/proxmox/proxmox.dart';
import '../data/maintenance/records.dart';
import '../data/maintenance/target.dart';
import 'data_providers.dart';
import 'maintenance_providers.dart';
import 'providers.dart';
import 'ssh_providers.dart';

/// How a system is doing, most urgent first. Decides order and colour in
/// the overview.
enum MaintenanceStatus {
  /// An update runs, or its outcome is not known yet.
  working,

  /// The last update failed or packages are half configured.
  failed,
  updates,
  restart,

  /// The last check did not work.
  problem,
  notChecked,
  upToDate,

  /// Recognised, but the app cannot manage its packages.
  unsupported,

  /// Not running: nothing can be said, nothing is started for it.
  stopped,
}

/// Checks older than this are called outdated.
const reportStaleAfter = Duration(days: 7);

/// Everything the app knows about one system without asking it.
final class SystemState {
  const SystemState({
    required this.target,
    this.report,
    this.failure,
    this.lastJob,
    this.known,
    this.apiUpdates,
    this.restartedSince = false,
    this.docker,
  });

  final MaintenanceTarget target;
  final SystemReport? report;

  /// Newer than [report], otherwise `null`.
  final CheckFailure? failure;
  final UpdateJob? lastJob;

  /// What prevents a check, known without connecting.
  final AccessProblem? known;

  /// Updates Proxmox lists for a node that was never checked here.
  final int? apiUpdates;

  /// Whether the system started after the last check, so what [report] says
  /// about a restart is outdated.
  final bool restartedSince;

  /// Docker as last seen; `null` when nobody looked yet.
  final DockerSummary? docker;

  UpdateJob? get openJob => lastJob?.isOpen ?? false ? lastJob : null;
  int get updateCount => report?.updateCount ?? apiUpdates ?? 0;
  int get securityCount => report?.securityCount ?? 0;

  bool get hasDocker => docker?.isPresent ?? false;

  /// Containers with a newer image. Nothing can be done about them while
  /// the system is switched off.
  int get imageUpdates => known == AccessProblem.guestStopped ? 0 : docker?.updates ?? 0;

  /// Whether [updateCount] says something: "0" without a check does not.
  bool get updatesKnown => report != null || apiUpdates != null;

  /// The API of Proxmox does not tell which updates are security updates.
  bool get securityKnown => report != null && !report!.viaApi && report!.packageManager.managed;
  AccessProblem? get problem => known ?? failure?.problem;

  RebootNeed get reboot {
    final r = report;
    if (r == null) return RebootNeed.unknown;
    return restartedSince && r.reboot != RebootNeed.none ? RebootNeed.unknown : r.reboot;
  }

  /// Confirmed. A recommendation or an unknown state is not one of these.
  bool get needsRestart => reboot.advice == RestartAdvice.required;
  bool get suggestsRestart => reboot.advice == RestartAdvice.recommended;

  /// Checking needs a one-time setup, which the app offers when asked to.
  bool get needsSetup => known == AccessProblem.nodeNotLinked;
  bool get broken => report?.problems.contains(CheckProblem.brokenPackages) ?? false;

  bool isStale(DateTime now) => report != null && now.difference(report!.checkedAt) > reportStaleAfter;

  SupportPhase support(DateTime now) => report == null ? SupportPhase.unknown : osSupportPhase(report!.os, now);

  /// The last update ended without a known outcome, and no check since.
  bool get _outcomeLost {
    final job = lastJob;
    return job?.result == JobResult.lost && !(report?.checkedAt.isAfter(job!.endedAt ?? job.startedAt) ?? false);
  }

  /// Whether the user has something to do here: updates to install, a
  /// confirmed restart, or an update that failed or got lost. The one
  /// definition behind the badge, the numbers and the list. A system that
  /// merely cannot be checked, or is switched off, does not count.
  bool get needsAttention => switch (status) {
    MaintenanceStatus.failed || MaintenanceStatus.updates || MaintenanceStatus.restart => true,
    MaintenanceStatus.problem => updateCount > 0 || imageUpdates > 0 || needsRestart || _outcomeLost,
    _ => false,
  };

  /// Packages and containers together. A restart that is due comes first: it
  /// completes updates that are installed already.
  MaintenanceStatus get status => switch (packageStatus) {
    MaintenanceStatus.upToDate ||
    MaintenanceStatus.unsupported ||
    MaintenanceStatus.notChecked when imageUpdates > 0 => MaintenanceStatus.updates,
    final s => s,
  };

  /// Without the containers, for the page about packages.
  MaintenanceStatus get packageStatus {
    if (openJob != null) return MaintenanceStatus.working;
    if (problem == AccessProblem.guestStopped) return MaintenanceStatus.stopped;
    final job = lastJob;
    final failedAfterCheck =
        job != null &&
        const {JobResult.failed, JobResult.interrupted, JobResult.lost}.contains(job.result) &&
        !(report?.checkedAt.isAfter(job.endedAt ?? job.startedAt) ?? false);
    if (failedAfterCheck && job.result == JobResult.lost && !broken) return MaintenanceStatus.problem;
    if (broken || failedAfterCheck) return MaintenanceStatus.failed;
    if (failure != null || (known != null && !needsSetup && report == null)) return MaintenanceStatus.problem;
    final r = report;
    if (r == null) return (apiUpdates ?? 0) > 0 ? MaintenanceStatus.updates : MaintenanceStatus.notChecked;
    if (!r.packageManager.managed) return MaintenanceStatus.unsupported;
    if (r.updateCount > 0) return MaintenanceStatus.updates;
    if (r.problems.isNotEmpty) return MaintenanceStatus.problem;
    return needsRestart ? MaintenanceStatus.restart : MaintenanceStatus.upToDate;
  }
}

SystemState systemState(
  MaintenanceTarget target,
  MaintenanceRecords records, {
  AccessProblem? known,
  int? apiUpdates,
  DateTime? bootedAt,
}) {
  final report = records.reports[target.key];
  final failure = records.failures[target.key];
  return SystemState(
    target: target,
    report: report,
    failure: failure != null && (report == null || failure.at.isAfter(report.checkedAt)) ? failure : null,
    lastJob: records.jobsOf(target.key).firstOrNull,
    known: known,
    apiUpdates: report == null ? apiUpdates : null,
    restartedSince: report != null && bootedAt != null && bootedAt.isAfter(report.checkedAt),
    docker: records.docker[target.key],
  );
}

final systemStateProvider = Provider.autoDispose.family<SystemState, MaintenanceTarget>((ref, target) {
  final records = ref.watch(maintenanceViewProvider);
  final known = ref.watch(knownProblemProvider(target));
  int? api;
  if (target.kind == SystemKind.node && records.reports[target.key] == null) {
    final online = ref.watch(
      overviewProvider.select((o) => o.value?.value.nodes.any((n) => n.name == target.node && n.online) ?? false),
    );
    if (online) api = ref.watch(aptUpdatesProvider(target.node!)).value?.length;
  }
  final checkedAt = records.reports[target.key]?.checkedAt;
  final bootedAt = checkedAt == null
      ? null
      : ref.watch(
          // Only whether it lies after the check matters, so a new overview
          // does not rebuild everything.
          overviewProvider.select((o) => _bootedAfter(o.value, target, checkedAt)),
        );
  return systemState(target, records, known: known, apiUpdates: api, bootedAt: bootedAt);
});

/// When [target] started, if that was after [checkedAt]; rounded to minutes.
DateTime? _bootedAfter(Timestamped<ClusterOverview>? overview, MaintenanceTarget target, DateTime checkedAt) {
  if (overview == null) return null;
  final uptime = target.kind == SystemKind.node
      ? overview.value.onlineNodes.where((n) => n.name == target.node).firstOrNull?.uptime
      : guestOf(target, overview.value)?.uptime;
  if (uptime == null || uptime <= Duration.zero) return null;
  final at = overview.at.subtract(uptime);
  if (!at.isAfter(checkedAt)) return null;
  final minute = DateTime(at.year, at.month, at.day, at.hour, at.minute);
  return minute.isAfter(checkedAt) ? minute : checkedAt.add(const Duration(seconds: 1));
}

/// Looks a system up by its key; `null` once it is gone.
final maintenanceTargetProvider = Provider.autoDispose.family<AsyncValue<MaintenanceTarget?>, String>((ref, key) {
  return ref.watch(maintenanceTargetsProvider).whenData((targets) => targets.where((t) => t.key == key).firstOrNull);
});

/// Numbers for the dashboard card.
final class MaintenanceSummary {
  const MaintenanceSummary(this.systems);
  final List<SystemState> systems;

  int count(MaintenanceStatus s) => systems.where((e) => e.status == s).length;
  int get attention => systems.where((s) => s.needsAttention).length;
  int get withUpdates => count(MaintenanceStatus.updates);
  int get withSecurity => systems.where((s) => s.securityCount > 0).length;
  int get restarts => systems.where((s) => s.needsRestart && s.status != MaintenanceStatus.stopped).length;
  int get suggestedRestarts => systems.where((s) => s.suggestsRestart && s.status != MaintenanceStatus.stopped).length;
  int get checked => systems.where((s) => s.report != null).length;
  int unsupportedReleases(DateTime now) => systems.where((s) => s.support(now) == SupportPhase.ended).length;

  /// Systems with Docker, and the containers with newer images on them.
  Iterable<SystemState> get withDocker => systems.where((s) => s.hasDocker);
  int get imageUpdates => systems.fold(0, (n, s) => n + s.imageUpdates);

  int get upgradable => systems.where((s) => s.target.kind != SystemKind.node && s.report?.upgradePath != null).length;

  /// The most recent check of any system.
  DateTime? get lastCheck {
    DateTime? newest;
    for (final s in systems) {
      final at = s.report?.checkedAt;
      if (at != null && (newest == null || at.isAfter(newest))) newest = at;
    }
    return newest;
  }
}

final maintenanceSummaryProvider = Provider.autoDispose<AsyncValue<MaintenanceSummary>>((ref) {
  return ref
      .watch(maintenanceTargetsProvider)
      .whenData((targets) => MaintenanceSummary([for (final t in targets) ref.watch(systemStateProvider(t))]));
});

/// Number of systems that need maintenance, for the badge in the navigation
/// bar; `null` until the overview was loaded once.
///
/// The bar is always visible, so this uses only what the pages loaded anyway
/// ([lastSeenProvider]) and remembered results: it starts no request and
/// keeps nothing alive.
final maintenanceBadgeProvider = Provider<int?>((ref) {
  final (:overview, :updates) = ref.watch(lastSeenProvider);
  if (overview == null) return null;
  final records = ref.watch(maintenanceViewProvider);
  final targets = maintenanceTargets(overview.value, ref.watch(sshHostsProvider), records.links.values.toSet());
  return targets.where((t) {
    final checkedAt = records.reports[t.key]?.checkedAt;
    final online = overview.value.onlineNodes.any((n) => n.name == t.node);
    return systemState(
      t,
      records,
      // A missing way to the system does not change what is due there.
      known: knownProblem(t, overview.value, nodeReachable: true),
      apiUpdates: t.kind == SystemKind.node && online ? updates[t.node] : null,
      bootedAt: checkedAt == null ? null : _bootedAfter(overview, t, checkedAt),
    ).needsAttention;
  }).length;
});

/// Order in lists: what needs attention first, then nodes, guests, SSH.
int compareSystems(SystemState a, SystemState b) {
  final byStatus = a.status.index.compareTo(b.status.index);
  if (byStatus != 0) return byStatus;
  final byKind = a.target.kind.index.compareTo(b.target.kind.index);
  return byKind != 0 ? byKind : (a.target.vmid ?? 0).compareTo(b.target.vmid ?? 0);
}

/// Guest behind a target, for power actions and backups.
Guest? guestOf(MaintenanceTarget target, ClusterOverview? overview) =>
    target.vmid == null ? null : overview?.guestById(target.vmid!);
