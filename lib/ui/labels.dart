import 'package:material_ui/material_ui.dart';

import '../core/proxmox/proxmox.dart';
import 'context_ext.dart';
import 'format.dart';

/// Localized, human-friendly labels for Proxmox concepts.
extension Labels on BuildContext {
  String uptime(Duration d) {
    final l = l10n;
    if (d.inDays >= 1) return l.durationDaysHours(d.inDays, d.inHours % 24);
    if (d.inHours >= 1) return l.durationHoursMinutes(d.inHours, d.inMinutes % 60);
    return l.durationMinutes(d.inMinutes);
  }

  /// "Heute, 09:48" / "Gestern, 03:00" / "12.12., 03:00".
  String when(DateTime t) {
    final f = fmt;
    final days = daysAgo(t, DateTime.now());
    if (days == 0) return l10n.todayAt(f.time(t));
    if (days == 1) return l10n.yesterdayAt(f.time(t));
    return l10n.dateAt(f.shortDate(t), f.time(t));
  }

  String guestTypeLabel(GuestType type) => type == GuestType.lxc ? 'LXC' : 'VM';

  /// "LXC 100" – how Proxmox users refer to guests.
  String guestCode(Guest g) => '${guestTypeLabel(g.type)} ${g.vmid}';

  String taskTitle(String type) {
    final l = l10n;
    final t = type.replaceFirst(RegExp('^(qm|vz)'), '');
    return switch (type) {
      'vzdump' => l.taskBackup,
      'aptupdate' => l.taskAptUpdate,
      'vncproxy' || 'vncshell' || 'termproxy' || 'spiceproxy' => l.taskConsole,
      'startall' => l.taskStartAll,
      'stopall' => l.taskStopAll,
      _ => switch (t) {
        'start' => l.taskStart,
        'shutdown' => l.taskShutdown,
        'stop' => l.taskStop,
        'reboot' => l.taskReboot,
        'suspend' => l.taskSuspend,
        'resume' => l.taskResume,
        'migrate' || 'igrate' => l.taskMigrate,
        'clone' => l.taskClone,
        'create' => l.taskCreate,
        'destroy' => l.taskDestroy,
        'snapshot' => l.taskSnapshot,
        'rollback' => l.taskRollback,
        'restore' => l.taskRestore,
        _ => type,
      },
    };
  }

  String outcomeLabel(TaskOutcome o) => switch (o) {
    TaskOutcome.ok => l10n.outcomeOk,
    TaskOutcome.warning => l10n.outcomeWarning,
    TaskOutcome.failed => l10n.outcomeFailed,
    TaskOutcome.running => l10n.outcomeRunning,
    TaskOutcome.unknown => l10n.outcomeUnknown,
  };

  String powerActionLabel(PowerAction a) => switch (a) {
    PowerAction.start => l10n.actionStart,
    PowerAction.shutdown => l10n.actionShutdown,
    PowerAction.reboot => l10n.actionReboot,
    PowerAction.stop => l10n.actionStop,
    PowerAction.suspend => l10n.actionSuspend,
    PowerAction.resume => l10n.actionResume,
  };

  /// Label while an action is running ("Startet …").
  String pendingLabel(String action) => switch (action) {
    'start' => l10n.pendingStart,
    'shutdown' => l10n.pendingShutdown,
    'reboot' => l10n.pendingReboot,
    'stop' => l10n.pendingStop,
    'suspend' => l10n.pendingSuspend,
    'resume' => l10n.pendingResume,
    'backup' => l10n.pendingBackup,
    'clone' => l10n.pendingClone,
    'delete' => l10n.pendingDelete,
    'restore' => l10n.pendingRestore,
    'resize' => l10n.pendingGeneric,
    _ => l10n.pendingGeneric,
  };

  String storageTypeLabel(String plugin) => switch (plugin) {
    'zfspool' => 'ZFS',
    'dir' => l10n.storageTypeDir,
    'lvmthin' => 'LVM-Thin',
    'lvm' => 'LVM',
    'nfs' => 'NFS',
    'cifs' => 'SMB',
    'pbs' => 'Proxmox Backup Server',
    'rbd' => 'Ceph RBD',
    'cephfs' => 'CephFS',
    'btrfs' => 'Btrfs',
    'iscsi' || 'iscsidirect' => 'iSCSI',
    _ => plugin.toUpperCase(),
  };

  String diskKindLabel(DiskKind k) => switch (k) {
    DiskKind.nvme => 'NVMe',
    DiskKind.ssd => 'SSD',
    DiskKind.hdd => 'HDD',
    DiskKind.unknown => l10n.diskUnknown,
  };

  String healthLabel(HealthLevel h) => switch (h) {
    HealthLevel.good => l10n.healthGood,
    HealthLevel.warning => l10n.healthWarning,
    HealthLevel.critical => l10n.healthCritical,
    HealthLevel.unknown => l10n.healthUnknown,
  };

  String osLabel(String? os) => switch (os) {
    null => '–',
    'l26' => 'Linux 6.x / 2.6',
    'l24' => 'Linux 2.4',
    'win11' => 'Windows 11 / 2022 / 2025',
    'win10' => 'Windows 10 / 2016 / 2019',
    'win8' => 'Windows 8 / 2012',
    'win7' => 'Windows 7 / 2008 R2',
    'other' => l10n.osOther,
    'debian' => 'Debian',
    'ubuntu' => 'Ubuntu',
    'alpine' => 'Alpine',
    'archlinux' => 'Arch Linux',
    'centos' => 'CentOS',
    'fedora' => 'Fedora',
    'opensuse' => 'openSUSE',
    'nixos' => 'NixOS',
    'unmanaged' => l10n.osUnmanaged,
    _ => os,
  };
}
