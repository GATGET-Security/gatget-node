import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/maintenance/maintenance.dart';
import '../core/proxmox/proxmox.dart';
import '../data/maintenance/records.dart';
import '../data/maintenance/target.dart';
import 'data_providers.dart';
import 'maintenance_providers.dart';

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
  const SystemState({required this.target, this.report, this.failure, this.lastJob, this.known, this.apiUpdates});

  final MaintenanceTarget target;
  final SystemReport? report;

  /// Newer than [report], otherwise `null`.
  final CheckFailure? failure;
  final UpdateJob? lastJob;

  /// What prevents a check, known without connecting.
  final AccessProblem? known;

  /// Updates Proxmox lists for a node that was never checked here.
  final int? apiUpdates;

  UpdateJob? get openJob => lastJob?.isOpen ?? false ? lastJob : null;
  int get updateCount => report?.updateCount ?? apiUpdates ?? 0;
  int get securityCount => report?.securityCount ?? 0;
  AccessProblem? get problem => known ?? failure?.problem;

  bool get needsRestart => (report?.reboot ?? RebootNeed.none) != RebootNeed.none;
  bool get broken => report?.problems.contains(CheckProblem.brokenPackages) ?? false;

  bool isStale(DateTime now) => report != null && now.difference(report!.checkedAt) > reportStaleAfter;

  SupportPhase support(DateTime now) => report == null ? SupportPhase.unknown : osSupportPhase(report!.os, now);

  MaintenanceStatus get status {
    if (openJob != null) return MaintenanceStatus.working;
    if (problem == AccessProblem.guestStopped) return MaintenanceStatus.stopped;
    final job = lastJob;
    final failedAfterCheck =
        job != null &&
        const {JobResult.failed, JobResult.interrupted, JobResult.lost}.contains(job.result) &&
        !(report?.checkedAt.isAfter(job.endedAt ?? job.startedAt) ?? false);
    if (failedAfterCheck && job.result == JobResult.lost && !broken) return MaintenanceStatus.problem;
    if (broken || failedAfterCheck) return MaintenanceStatus.failed;
    if (failure != null || (known != null && report == null)) return MaintenanceStatus.problem;
    final r = report;
    if (r == null) return (apiUpdates ?? 0) > 0 ? MaintenanceStatus.updates : MaintenanceStatus.notChecked;
    if (!r.packageManager.managed) return MaintenanceStatus.unsupported;
    if (r.updateCount > 0) return MaintenanceStatus.updates;
    if (r.problems.isNotEmpty) return MaintenanceStatus.problem;
    return needsRestart ? MaintenanceStatus.restart : MaintenanceStatus.upToDate;
  }
}

SystemState systemState(MaintenanceTarget target, MaintenanceRecords records, {AccessProblem? known, int? apiUpdates}) {
  final report = records.reports[target.key];
  final failure = records.failures[target.key];
  return SystemState(
    target: target,
    report: report,
    failure: failure != null && (report == null || failure.at.isAfter(report.checkedAt)) ? failure : null,
    lastJob: records.jobsOf(target.key).firstOrNull,
    known: known,
    apiUpdates: report == null ? apiUpdates : null,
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
  return systemState(target, records, known: known, apiUpdates: api);
});

/// Looks a system up by its key; `null` once it is gone.
final maintenanceTargetProvider = Provider.autoDispose.family<AsyncValue<MaintenanceTarget?>, String>((ref, key) {
  return ref.watch(maintenanceTargetsProvider).whenData((targets) => targets.where((t) => t.key == key).firstOrNull);
});

/// Numbers for the dashboard card.
final class MaintenanceSummary {
  const MaintenanceSummary(this.systems);
  final List<SystemState> systems;

  int count(MaintenanceStatus s) => systems.where((e) => e.status == s).length;
  int get withUpdates => count(MaintenanceStatus.updates);
  int get withSecurity => systems.where((s) => s.securityCount > 0).length;
  int get restarts => systems.where((s) => s.needsRestart && s.status != MaintenanceStatus.stopped).length;
  int get checked => systems.where((s) => s.report != null).length;
  int unsupportedReleases(DateTime now) => systems.where((s) => s.support(now) == SupportPhase.ended).length;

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
