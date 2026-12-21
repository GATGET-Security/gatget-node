import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/proxmox/proxmox.dart';
import 'data_providers.dart';

enum AlertSeverity { critical, warning, info }

/// One entry of the dashboard's alert area. Texts are produced by the UI;
/// alerts only carry the facts.
sealed class HealthAlert {
  const HealthAlert(this.severity);
  final AlertSeverity severity;

  /// Stable identity, used to de-duplicate and as a widget key.
  String get id;
}

final class ConnectionAlert extends HealthAlert {
  const ConnectionAlert({required this.lastUpdate, required this.error}) : super(AlertSeverity.critical);
  final DateTime lastUpdate;
  final Object error;
  @override
  String get id => 'connection';
}

final class NodeOfflineAlert extends HealthAlert {
  const NodeOfflineAlert(this.node) : super(AlertSeverity.critical);
  final String node;
  @override
  String get id => 'node:$node';
}

final class StorageFullAlert extends HealthAlert {
  const StorageFullAlert({required this.storage, required this.node, required this.fraction, required this.shared})
    : super(fraction >= storageCriticalFraction ? AlertSeverity.critical : AlertSeverity.warning);
  final String storage;
  final String node;
  final double fraction;
  final bool shared;
  @override
  String get id => 'storage:${shared ? '' : node}:$storage';
}

final class BackupFailedAlert extends HealthAlert {
  const BackupFailedAlert(this.task) : super(AlertSeverity.warning);
  final ClusterTask task;
  @override
  String get id => 'backup-failed:${task.upid}';
}

final class BackupOverdueAlert extends HealthAlert {
  const BackupOverdueAlert({required this.guest, required this.lastBackup, required this.expectedInterval})
    : super(AlertSeverity.warning);
  final Guest guest;
  final DateTime lastBackup;
  final Duration expectedInterval;
  @override
  String get id => 'backup-overdue:${guest.vmid}';
}

final class DiskAlert extends HealthAlert {
  DiskAlert({required this.node, required this.disk})
    : super(disk.healthLevel == HealthLevel.critical ? AlertSeverity.critical : AlertSeverity.warning);
  final String node;
  final PhysicalDisk disk;
  @override
  String get id => 'disk:$node:${disk.devPath}';
}

final class ZfsAlert extends HealthAlert {
  ZfsAlert({required this.node, required this.pool})
    : super(pool.healthLevel == HealthLevel.critical ? AlertSeverity.critical : AlertSeverity.warning);
  final String node;
  final ZfsPool pool;
  @override
  String get id => 'zfs:$node:${pool.name}';
}

const storageWarningFraction = 0.85;
const storageCriticalFraction = 0.95;

/// Failed backup tasks older than this are no longer reported.
const backupFailureWindow = Duration(days: 7);

/// Derives the alerts from data the app loads anyway.
///
/// Rules (documented in docs/architecture.md):
/// * storage ≥ 85 % used is a warning, ≥ 95 % critical; shared storages count once;
/// * a failed `vzdump` task of the last 7 days, unless a later backup on the
///   same node (job) or of the same guest succeeded;
/// * a guest covered by an enabled backup job whose newest backup is older
///   than 1.5 × its usual interval (median of the recent gaps, at least
///   +6 h). Guests without backup history are not flagged: their interval is
///   unknown, and guessing would raise false alarms;
/// * SMART `FAILED`, life used ≥ 80 % (warning) / ≥ 90 % (critical);
///   unknown wear data never raises an alert;
/// * ZFS pools that are not `ONLINE`;
/// * offline nodes, and a failed refresh while older data is shown.
List<HealthAlert> computeAlerts({
  required ClusterOverview overview,
  List<ClusterTask> tasks = const [],
  List<StorageOverview> storage = const [],
  DateTime? lastUpdate,
  Object? refreshError,
  DateTime? now,
}) {
  final at = now ?? DateTime.now();
  final alerts = <HealthAlert>[];

  if (refreshError != null && lastUpdate != null) {
    alerts.add(ConnectionAlert(lastUpdate: lastUpdate, error: refreshError));
  }
  for (final n in overview.nodes) {
    if (!n.online) alerts.add(NodeOfflineAlert(n.name));
  }

  final seenShared = <String>{};
  for (final s in overview.storages) {
    if (!s.active || s.total <= 0) continue;
    if (s.shared && !seenShared.add(s.storage)) continue;
    final fraction = s.used / s.total;
    if (fraction >= storageWarningFraction) {
      alerts.add(StorageFullAlert(storage: s.storage, node: s.node, fraction: fraction, shared: s.shared));
    }
  }

  alerts.addAll(_failedBackups(tasks, at));
  alerts.addAll(_overdueBackups(overview, storage, at));

  for (final so in storage) {
    for (final d in so.disks) {
      final level = d.healthLevel;
      if (level == HealthLevel.warning || level == HealthLevel.critical) {
        alerts.add(DiskAlert(node: so.node, disk: d));
      }
    }
    for (final p in so.zfsPools) {
      final level = p.healthLevel;
      if (level == HealthLevel.warning || level == HealthLevel.critical) {
        alerts.add(ZfsAlert(node: so.node, pool: p));
      }
    }
  }

  final unique = <String, HealthAlert>{for (final a in alerts) a.id: a};
  return unique.values.toList()..sort(compareAlerts);
}

/// Most urgent first: severity, then the kind of problem (reachability before
/// hardware before backups), then the fuller storage, then a stable id order,
/// so the list does not reshuffle between refreshes.
int compareAlerts(HealthAlert a, HealthAlert b) {
  final bySeverity = a.severity.index.compareTo(b.severity.index);
  if (bySeverity != 0) return bySeverity;
  final byKind = _kindRank(a).compareTo(_kindRank(b));
  if (byKind != 0) return byKind;
  if (a is StorageFullAlert && b is StorageFullAlert) {
    final byFill = b.fraction.compareTo(a.fraction);
    if (byFill != 0) return byFill;
  }
  return a.id.compareTo(b.id);
}

int _kindRank(HealthAlert a) => switch (a) {
  ConnectionAlert() => 0,
  NodeOfflineAlert() => 1,
  ZfsAlert() => 2,
  DiskAlert() => 3,
  StorageFullAlert() => 4,
  BackupFailedAlert() => 5,
  BackupOverdueAlert() => 6,
};

/// The most urgent severity among [alerts], or `null` without alerts.
AlertSeverity? highestSeverity(Iterable<HealthAlert> alerts) {
  AlertSeverity? best;
  for (final a in alerts) {
    if (best == null || a.severity.index < best.index) best = a.severity;
  }
  return best;
}

Iterable<HealthAlert> _failedBackups(List<ClusterTask> tasks, DateTime now) sync* {
  final backups = tasks.where((t) => t.type == 'vzdump' && !t.isRunning).toList()
    ..sort((a, b) => b.startTime.compareTo(a.startTime));
  for (final t in backups) {
    if (t.outcome != TaskOutcome.failed) continue;
    if (now.difference(t.startTime) > backupFailureWindow) continue;
    // Only a later successful backup of exactly the same guest on the same
    // node resolves it. Multi-guest runs carry no guest id, and different
    // jobs on one node cannot be told apart from their tasks, so such a
    // failure stays listed until it leaves the window.
    final resolved =
        t.vmid != null &&
        backups.any(
          (o) => o.startTime.isAfter(t.startTime) && o.outcome.succeeded && o.node == t.node && o.vmid == t.vmid,
        );
    if (!resolved) yield BackupFailedAlert(t);
  }
}

Iterable<HealthAlert> _overdueBackups(ClusterOverview overview, List<StorageOverview> storage, DateTime now) sync* {
  final jobs = [
    for (final s in storage)
      for (final j in s.backupJobs)
        if (j.enabled) j,
  ];
  if (jobs.isEmpty) return;
  final byGuest = <int, Set<DateTime>>{};
  for (final s in storage) {
    for (final b in s.backups) {
      final id = b.vmid;
      if (id != null) (byGuest[id] ??= {}).add(b.created);
    }
  }
  for (final g in overview.realGuests) {
    if (!jobs.any((j) => j.covers(g.vmid))) continue;
    final times = (byGuest[g.vmid] ?? const <DateTime>{}).toList()..sort((a, b) => b.compareTo(a));
    final interval = expectedBackupInterval(times);
    if (interval == null) continue;
    final age = now.difference(times.first);
    final threshold = _max(interval * 1.5, interval + const Duration(hours: 6));
    if (age > threshold) {
      yield BackupOverdueAlert(guest: g, lastBackup: times.first, expectedInterval: interval);
    }
  }
}

/// Median gap between the newest backups (newest first); null with fewer
/// than two backups.
Duration? expectedBackupInterval(List<DateTime> newestFirst) {
  if (newestFirst.length < 2) return null;
  final gaps = <Duration>[
    for (var i = 0; i < newestFirst.length - 1 && i < 6; i++) newestFirst[i].difference(newestFirst[i + 1]),
  ]..sort();
  final median = gaps[gaps.length ~/ 2];
  return median < const Duration(hours: 1) ? const Duration(hours: 1) : median;
}

Duration _max(Duration a, Duration b) => a > b ? a : b;

/// Storage details of every online node, as far as they loaded.
final nodeStorageProvider = Provider.autoDispose<List<StorageOverview>>((ref) {
  final nodes = ref.watch(overviewProvider).value?.value.onlineNodes.map((n) => n.name).toList() ?? const [];
  return [for (final n in nodes) ?ref.watch(storageOverviewProvider(n)).value];
});

final alertsProvider = Provider.autoDispose<List<HealthAlert>>((ref) {
  final overview = ref.watch(overviewProvider);
  final data = overview.value;
  if (data == null) return const [];
  return computeAlerts(
    overview: data.value,
    tasks: ref.watch(recentTasksProvider).value ?? const [],
    storage: ref.watch(nodeStorageProvider),
    lastUpdate: data.at,
    refreshError: overview.hasError ? overview.error : null,
  );
});
