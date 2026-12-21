import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/alerts.dart';
import 'package:gatget_node/app/data_providers.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/backups/backup_overview.dart';

final now = DateTime(2026, 12, 21, 12);

Guest guest(int vmid, {bool template = false}) => Guest(
  ref: GuestRef(node: 'pve', type: GuestType.lxc, vmid: vmid),
  name: 'g$vmid',
  state: GuestState.running,
  template: template,
);

ClusterOverview overview({
  List<NodeSummary> nodes = const [NodeSummary(name: 'pve', online: true)],
  List<Guest> guests = const [],
  List<StorageSummary> storages = const [],
}) => ClusterOverview(nodes: nodes, guests: guests, storages: storages);

StorageSummary storage(String name, int used, int total, {bool shared = false, String node = 'pve'}) => StorageSummary(
  storage: name,
  node: node,
  plugin: 'dir',
  content: const ['images'],
  used: used,
  total: total,
  active: true,
  shared: shared,
);

ClusterTask backupTask(DateTime start, String status, {String? vmid, String node = 'pve'}) => ClusterTask(
  upid: 'UPID:$node:${start.millisecondsSinceEpoch}:vzdump:${vmid ?? ''}:root@pam:',
  node: node,
  type: 'vzdump',
  id: vmid,
  startTime: start,
  endTime: start.add(const Duration(minutes: 5)),
  status: status,
);

BackupEntry backup(int vmid, DateTime at) => BackupEntry(
  volid: 'local:backup/vzdump-lxc-$vmid-${at.millisecondsSinceEpoch}.tar.zst',
  storage: 'local',
  created: at,
  vmid: vmid,
);

void main() {
  test('storage thresholds: 85 % warns, 95 % is critical, shared counted once', () {
    final alerts = computeAlerts(
      overview: overview(
        storages: [
          storage('ok', 80, 100),
          storage('busy', 86, 100),
          storage('full', 96, 100),
          storage('nfs', 90, 100, shared: true, node: 'a'),
          storage('nfs', 90, 100, shared: true, node: 'b'),
        ],
      ),
      now: now,
    );
    final storageAlerts = alerts.whereType<StorageFullAlert>().toList();
    // Critical first, then the fuller of the warnings.
    expect(storageAlerts.map((a) => a.storage), ['full', 'nfs', 'busy']);
    expect(storageAlerts.first.severity, AlertSeverity.critical);
    expect(storageAlerts[1].severity, AlertSeverity.warning);
  });

  test('a failed backup is resolved only by a later success of the same guest', () {
    Iterable<BackupFailedAlert> failures(List<ClusterTask> tasks) =>
        computeAlerts(overview: overview(), tasks: tasks, now: now).whereType<BackupFailedAlert>();
    final failed = backupTask(now.subtract(const Duration(hours: 9)), 'job errors', vmid: '100');
    expect(failures([failed]), hasLength(1));
    expect(failures([failed, backupTask(now.subtract(const Duration(hours: 1)), 'OK', vmid: '100')]), isEmpty);
    expect(failures([failed, backupTask(now.subtract(const Duration(hours: 1)), 'WARNINGS: 1', vmid: '100')]), isEmpty);
    // Another guest, another node, an earlier run or a multi-guest run say
    // nothing about this guest.
    expect(failures([failed, backupTask(now.subtract(const Duration(hours: 1)), 'OK', vmid: '101')]), hasLength(1));
    expect(
      failures([failed, backupTask(now.subtract(const Duration(hours: 1)), 'OK', vmid: '100', node: 'pve2')]),
      hasLength(1),
    );
    expect(failures([failed, backupTask(now.subtract(const Duration(hours: 10)), 'OK', vmid: '100')]), hasLength(1));
    expect(failures([failed, backupTask(now.subtract(const Duration(hours: 1)), 'OK')]), hasLength(1));

    // A failed multi-guest run cannot be matched to a later run reliably.
    final job = backupTask(now.subtract(const Duration(hours: 9)), 'job errors');
    expect(failures([job, backupTask(now.subtract(const Duration(hours: 1)), 'OK')]), hasLength(1));
    expect(failures([job, backupTask(now.subtract(const Duration(hours: 1)), 'OK', vmid: '100')]), hasLength(1));

    // A task that ended without a status is not a failure.
    expect(failures([backupTask(now.subtract(const Duration(hours: 2)), '')]), isEmpty);

    final old = backupTask(now.subtract(const Duration(days: 9)), 'job errors');
    expect(computeAlerts(overview: overview(), tasks: [old], now: now).whereType<BackupFailedAlert>(), isEmpty);
  });

  test('overdue backups use the guest history and never guess without it', () {
    final job = const BackupJob(id: 'daily', all: true);
    List<BackupEntry> daily(int vmid, int skipDays) => [
      for (var d = skipDays; d < skipDays + 5; d++) backup(vmid, now.subtract(Duration(days: d, hours: 9))),
    ];
    final backups = BackupOverview(
      jobs: [job],
      archives: [...daily(100, 0), ...daily(101, 2), backup(102, now.subtract(const Duration(days: 30)))],
    );
    final alerts = computeAlerts(
      overview: overview(guests: [guest(100), guest(101), guest(102), guest(103), guest(9000, template: true)]),
      backups: backups,
      now: now,
    ).whereType<BackupOverdueAlert>();
    // 101 missed two daily runs; 102 has a single backup (interval unknown),
    // 103 none, the template is ignored.
    expect(alerts.map((a) => a.guest.vmid), [101]);
  });

  test('no enabled backup job means no overdue alerts', () {
    final backups = BackupOverview(
      jobs: const [BackupJob(id: 'off', all: true, enabled: false)],
      archives: [
        backup(100, now.subtract(const Duration(days: 20))),
        backup(100, now.subtract(const Duration(days: 21))),
      ],
    );
    expect(
      computeAlerts(
        overview: overview(guests: [guest(100)]),
        backups: backups,
        now: now,
      ).whereType<BackupOverdueAlert>(),
      isEmpty,
    );
  });

  test('disk wear uses life used; unknown wear raises nothing', () {
    final storage = StorageOverview(
      node: 'pve',
      disks: const [
        PhysicalDisk(devPath: '/dev/nvme0n1', model: 'Samsung SSD 990 PRO 2TB', health: 'PASSED', lifeRemaining: 100),
        PhysicalDisk(devPath: '/dev/nvme1n1', model: 'worn', health: 'PASSED', lifeRemaining: 15),
        PhysicalDisk(devPath: '/dev/sda', model: 'unknown', health: 'UNKNOWN'),
        PhysicalDisk(devPath: '/dev/sdb', model: 'broken', health: 'FAILED'),
      ],
      zfsPools: const [ZfsPool(name: 'rpool', size: 1, alloc: 0, free: 1, health: 'DEGRADED')],
    );
    final alerts = computeAlerts(overview: overview(), storage: [storage], now: now);
    final disks = alerts.whereType<DiskAlert>().map((a) => a.disk.model).toSet();
    expect(disks, {'worn', 'broken'});
    expect(alerts.whereType<ZfsAlert>().single.pool.name, 'rpool');
  });

  test('offline nodes and refresh errors are reported, critical first', () {
    final alerts = computeAlerts(
      overview: overview(
        nodes: const [
          NodeSummary(name: 'pve', online: true),
          NodeSummary(name: 'pve2', online: false),
        ],
        storages: [storage('busy', 86, 100)],
      ),
      lastUpdate: now.subtract(const Duration(minutes: 3)),
      refreshError: const ProxmoxConnectionException('timeout'),
      now: now,
    );
    expect(alerts.first.severity, AlertSeverity.critical);
    expect(alerts.whereType<ConnectionAlert>(), hasLength(1));
    expect(alerts.whereType<NodeOfflineAlert>().single.node, 'pve2');
    expect(alerts.last, isA<StorageFullAlert>());
  });

  test('expected interval is the median of recent gaps', () {
    final times = [
      for (final h in [0, 24, 48, 72, 168]) now.subtract(Duration(hours: h)),
    ];
    expect(expectedBackupInterval(times), const Duration(hours: 24));
    expect(expectedBackupInterval([now]), isNull);
  });

  test('merged node RRD sums network rates and keeps unknown samples unknown', () {
    final t = DateTime(2026);
    final merged = mergeRrd([
      [RrdPoint(time: t, netIn: 100, netOut: 10), RrdPoint(time: t)],
      [RrdPoint(time: t, netIn: 50, netOut: 5), RrdPoint(time: t)],
    ]);
    expect(merged.first.netIn, 150);
    expect(merged.first.netOut, 15);
    expect(merged.last.netIn, isNull);
  });

  test('merged RRD only has a value where every node reported one', () {
    final t = DateTime(2026);
    final merged = mergeRrd([
      [RrdPoint(time: t, cpu: 0.2, memUsed: 1, memTotal: 4), RrdPoint(time: t, cpu: 0.4, memUsed: 2, memTotal: 4)],
      [RrdPoint(time: t, cpu: 0.6, memUsed: 3, memTotal: 4), RrdPoint(time: t, memUsed: 1, memTotal: 4)],
    ]);
    expect(merged.first.cpu, closeTo(0.4, 1e-9));
    expect(merged.first.memFraction, 0.5);
    expect(merged.last.cpu, isNull, reason: 'one node has no CPU sample: gap, not a lower average');
    expect(merged.last.memUsed, 3);
  });

  group('alert order', () {
    test('most urgent first, then by kind, fuller storage first, stable otherwise', () {
      final failed = BackupFailedAlert(backupTask(now, 'error', vmid: '100'));
      final alerts = [
        BackupOverdueAlert(guest: guest(101), lastBackup: now, expectedInterval: const Duration(days: 1)),
        failed,
        const StorageFullAlert(storage: 'a', node: 'pve', fraction: 0.86, shared: false),
        const StorageFullAlert(storage: 'b', node: 'pve', fraction: 0.91, shared: false),
        const StorageFullAlert(storage: 'c', node: 'pve', fraction: 0.99, shared: false),
        const NodeOfflineAlert('pve2'),
        ConnectionAlert(lastUpdate: now, error: Exception('x')),
      ]..sort(compareAlerts);
      expect(alerts.map((a) => a.id), [
        'connection',
        'node:pve2',
        'storage:pve:c',
        'storage:pve:b',
        'storage:pve:a',
        failed.id,
        'backup-overdue:101',
      ]);
      expect(alerts.take(3).every((a) => a.severity == AlertSeverity.critical), isTrue);
    });

    test('highest severity', () {
      expect(highestSeverity(const []), isNull);
      expect(highestSeverity([BackupFailedAlert(backupTask(now, 'error'))]), AlertSeverity.warning);
      expect(
        highestSeverity([BackupFailedAlert(backupTask(now, 'error')), const NodeOfflineAlert('pve')]),
        AlertSeverity.critical,
      );
    });
  });
}
