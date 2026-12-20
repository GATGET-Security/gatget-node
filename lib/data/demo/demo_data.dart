import '../../core/proxmox/proxmox.dart';

const _gib = 1024 * 1024 * 1024;
const _mib = 1024 * 1024;
const _tib = 1024 * _gib;

/// Static description of one simulated guest.
final class DemoGuestSpec {
  const DemoGuestSpec({
    required this.vmid,
    required this.name,
    required this.type,
    required this.cores,
    required this.memory,
    required this.disk,
    required this.cpuBase,
    required this.memBase,
    this.diskUsed = 0.4,
    this.running = true,
    this.template = false,
    this.tags = const [],
    this.ip,
    this.os = 'debian',
    this.description,
  });

  final int vmid;
  final String name;
  final GuestType type;
  final int cores;

  /// Bytes.
  final int memory;
  final int disk;

  /// Typical CPU usage fraction and memory usage fraction when running.
  final double cpuBase;
  final double memBase;
  final double diskUsed;
  final bool running;
  final bool template;
  final List<String> tags;
  final String? ip;
  final String os;
  final String? description;
}

/// The simulated homelab shown in demo mode. Mirrors the design mockups:
/// a single node "pve" called "Homeserver" with a handful of typical
/// self-hosted services.
abstract final class DemoData {
  static const serverName = 'Homeserver';
  static const node = 'pve';
  static const pveVersion = 'pve-manager/9.1.2/7b9a0e3c5d2f4a18';
  static const kernel = '6.14.11-4-pve';
  static const cpuModel = 'AMD Ryzen 7 5700G with Radeon Graphics';
  static const nodeCores = 16;
  static const nodeMemory = 64 * _gib;
  static const nodeRoot = 94 * _gib;
  static const nodeUptime = Duration(days: 12, hours: 3, minutes: 17);

  static const guests = <DemoGuestSpec>[
    DemoGuestSpec(
      vmid: 100,
      name: 'Fileserver',
      type: GuestType.lxc,
      cores: 2,
      memory: 1 * _gib,
      disk: 8 * _gib,
      cpuBase: 0.002,
      memBase: 0.41,
      tags: ['nas', 'samba'],
      ip: '192.168.178.11',
      description: 'Samba + NFS shares for the household.',
    ),
    DemoGuestSpec(
      vmid: 101,
      name: 'Pi-hole',
      type: GuestType.lxc,
      cores: 1,
      memory: 512 * _mib,
      disk: 4 * _gib,
      cpuBase: 0.005,
      memBase: 0.25,
      tags: ['dns'],
      ip: '192.168.178.12',
    ),
    DemoGuestSpec(
      vmid: 103,
      name: 'Jellyfin',
      type: GuestType.lxc,
      cores: 4,
      memory: 4 * _gib,
      disk: 32 * _gib,
      cpuBase: 0.013,
      memBase: 0.19,
      tags: ['media'],
      ip: '192.168.178.13',
    ),
    DemoGuestSpec(
      vmid: 105,
      name: 'Jellyfin-App',
      type: GuestType.lxc,
      cores: 2,
      memory: 1 * _gib,
      disk: 8 * _gib,
      cpuBase: 0.007,
      memBase: 0.25,
      tags: ['media'],
      ip: '192.168.178.15',
    ),
    DemoGuestSpec(
      vmid: 106,
      name: 'Nextcloud',
      type: GuestType.lxc,
      cores: 2,
      memory: 2 * _gib,
      disk: 64 * _gib,
      cpuBase: 0.009,
      memBase: 0.25,
      diskUsed: 0.62,
      tags: ['cloud'],
      ip: '192.168.178.16',
    ),
    DemoGuestSpec(
      vmid: 200,
      name: 'Home Assistant',
      type: GuestType.qemu,
      cores: 2,
      memory: 4 * _gib,
      disk: 32 * _gib,
      cpuBase: 0.031,
      memBase: 0.52,
      tags: ['smarthome'],
      ip: '192.168.178.20',
      os: 'l26',
    ),
    DemoGuestSpec(
      vmid: 201,
      name: 'Windows 11',
      type: GuestType.qemu,
      cores: 4,
      memory: 8 * _gib,
      disk: 64 * _gib,
      cpuBase: 0.06,
      memBase: 0.48,
      running: false,
      ip: '192.168.178.21',
      os: 'win11',
    ),
    DemoGuestSpec(
      vmid: 9000,
      name: 'debian-13-cloud',
      type: GuestType.qemu,
      cores: 2,
      memory: 2 * _gib,
      disk: 8 * _gib,
      cpuBase: 0,
      memBase: 0,
      running: false,
      template: true,
      os: 'l26',
    ),
  ];

  static const storages = <NodeStorage>[
    NodeStorage(
      storage: 'local',
      type: 'dir',
      content: ['iso', 'vztmpl', 'snippets'],
      total: nodeRoot,
      used: 13 * _gib,
      available: 81 * _gib,
    ),
    NodeStorage(
      storage: 'local-zfs',
      type: 'zfspool',
      content: ['images', 'rootdir'],
      total: 3958241859993,
      used: 2418925581107,
      available: 1539316278886,
    ),
    NodeStorage(
      storage: 'nas-backup',
      type: 'cifs',
      content: ['backup'],
      total: 8 * _tib,
      used: 3 * _tib + 400 * _gib,
      available: 4 * _tib + 624 * _gib,
      shared: true,
    ),
  ];

  static const zfsPools = <ZfsPool>[
    ZfsPool(
      name: 'rpool',
      size: 3958241859993,
      alloc: 2418925581107,
      free: 1539316278886,
      health: 'ONLINE',
      fragmentation: 7,
      dedup: 1.0,
    ),
  ];

  static const disks = <PhysicalDisk>[
    PhysicalDisk(
      devPath: '/dev/nvme0n1',
      model: 'Samsung SSD 990 PRO 4TB',
      serial: 'S7DPNJ0X000000A',
      size: 4000787030016,
      kind: DiskKind.nvme,
      health: 'PASSED',
      wearout: 3,
      usedBy: 'ZFS',
      temperature: 36,
    ),
  ];

  static const backupJob = BackupJob(
    id: 'backup-nightly',
    schedule: '03:00',
    storage: 'nas-backup',
    all: true,
    mode: 'snapshot',
    comment: 'Nightly backup',
  );
}
