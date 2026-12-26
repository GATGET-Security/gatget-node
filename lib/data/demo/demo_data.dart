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
    // Off-site Proxmox Backup Server: deduplicated, verifies archives, and
    // nearly full – the backup screens warn about it.
    NodeStorage(
      storage: 'pbs-offsite',
      type: 'pbs',
      content: ['backup'],
      total: 2 * _tib,
      used: 1 * _tib + 830 * _gib,
      available: 194 * _gib,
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
      lifeRemaining: 97,
      usedBy: 'ZFS',
      temperature: 36,
    ),
    // Brand-new drive: Proxmox reports wearout 100 (= 100 % life left).
    PhysicalDisk(
      devPath: '/dev/nvme1n1',
      model: 'Samsung SSD 990 PRO 2TB',
      serial: 'S7DNNJ0X000000B',
      size: 2000398934016,
      kind: DiskKind.nvme,
      health: 'PASSED',
      lifeRemaining: 100,
      usedBy: 'ZFS',
      temperature: 34,
    ),
    // Spinning disk: no wear indicator ("N/A"), must not raise a warning.
    PhysicalDisk(
      devPath: '/dev/sda',
      model: 'WDC WD40EFPX-68C6CN0',
      serial: 'WD-WX00000000',
      size: 4000787030016,
      kind: DiskKind.hdd,
      health: 'PASSED',
      temperature: 38,
    ),
  ];

  static DiskSmart smart(String devPath) => switch (devPath) {
    '/dev/sda' => const DiskSmart(
      health: 'PASSED',
      attributes: [
        SmartAttribute(id: 1, name: 'Raw Read Error Rate', value: 200, worst: 200, threshold: 51, raw: '0'),
        SmartAttribute(id: 5, name: 'Reallocated Sector Ct', value: 200, worst: 200, threshold: 140, raw: '0'),
        SmartAttribute(id: 9, name: 'Power On Hours', value: 83, worst: 83, threshold: 0, raw: '12843'),
        SmartAttribute(id: 12, name: 'Power Cycle Count', value: 100, worst: 100, threshold: 0, raw: '41'),
        SmartAttribute(id: 194, name: 'Temperature Celsius', value: 112, worst: 104, threshold: 0, raw: '38'),
        SmartAttribute(id: 197, name: 'Current Pending Sector', value: 200, worst: 200, threshold: 0, raw: '0'),
      ],
    ),
    '/dev/nvme0n1' || '/dev/nvme1n1' => DiskSmart(
      health: 'PASSED',
      lines: [
        ('Critical Warning', '0x00'),
        ('Temperature', devPath == '/dev/nvme0n1' ? '36 Celsius' : '34 Celsius'),
        ('Available Spare', '100%'),
        ('Available Spare Threshold', '10%'),
        ('Percentage Used', devPath == '/dev/nvme0n1' ? '3%' : '0%'),
        ('Data Units Written', '41,250,118 [21.1 TB]'),
        ('Power On Hours', '4,310'),
        ('Unsafe Shutdowns', '3'),
        ('Media and Data Integrity Errors', '0'),
      ],
    ),
    _ => const DiskSmart(),
  };

  static const isoImages = <String>[
    'debian-13.2.0-amd64-netinst.iso',
    'ubuntu-24.04.3-live-server-amd64.iso',
    'Win11_24H2_German_x64.iso',
    'virtio-win-0.1.271.iso',
  ];

  static const containerTemplates = <String>[
    'debian-13-standard_13.1-2_amd64.tar.zst',
    'ubuntu-24.04-standard_24.04-2_amd64.tar.zst',
    'alpine-3.22-default_20250617_amd64.tar.xz',
  ];

  static const appliances = <ApplianceTemplate>[
    ApplianceTemplate(
      template: 'debian-13-standard_13.1-2_amd64.tar.zst',
      headline: 'Debian 13 (standard)',
      os: 'debian-13',
      version: '13.1-2',
      section: 'system',
      type: 'lxc',
    ),
    ApplianceTemplate(
      template: 'debian-12-standard_12.12-1_amd64.tar.zst',
      headline: 'Debian 12 (standard)',
      os: 'debian-12',
      version: '12.12-1',
      section: 'system',
      type: 'lxc',
    ),
    ApplianceTemplate(
      template: 'ubuntu-24.04-standard_24.04-2_amd64.tar.zst',
      headline: 'Ubuntu 24.04 (standard)',
      os: 'ubuntu-24.04',
      version: '24.04-2',
      section: 'system',
      type: 'lxc',
    ),
    ApplianceTemplate(
      // Newer than the downloaded one.
      template: 'alpine-3.22-default_20251016_amd64.tar.xz',
      headline: 'Alpine Linux 3.22',
      os: 'alpine-3.22',
      version: '20251016',
      section: 'system',
      type: 'lxc',
    ),
    ApplianceTemplate(
      template: 'rockylinux-9-default_20240912_amd64.tar.xz',
      headline: 'Rocky Linux 9',
      os: 'rockylinux-9',
      version: '20240912',
      section: 'system',
      type: 'lxc',
    ),
    ApplianceTemplate(
      template: 'archlinux-base_20240911-1_amd64.tar.zst',
      headline: 'Arch Linux (base)',
      os: 'archlinux',
      version: '20240911-1',
      section: 'system',
      type: 'lxc',
    ),
    ApplianceTemplate(
      template: 'debian-12-turnkey-nextcloud_18.1-1_amd64.tar.gz',
      headline: 'TurnKey Nextcloud',
      os: 'debian-12',
      version: '18.1-1',
      section: 'turnkeylinux',
      type: 'lxc',
      description: 'File sharing and collaboration platform.',
    ),
    ApplianceTemplate(
      template: 'debian-12-turnkey-wordpress_18.2-1_amd64.tar.gz',
      headline: 'TurnKey WordPress',
      os: 'debian-12',
      version: '18.2-1',
      section: 'turnkeylinux',
      type: 'lxc',
      description: 'Blog and website publishing.',
    ),
  ];

  static const interfaces = <NodeInterface>[
    NodeInterface(
      iface: 'vmbr0',
      type: 'bridge',
      active: true,
      autostart: true,
      method: 'static',
      cidr: '192.168.178.2/24',
      gateway: '192.168.178.1',
      cidr6: 'fd00::2/64',
      bridgePorts: ['eno1'],
      comments: 'LAN',
    ),
    NodeInterface(
      iface: 'vmbr1',
      type: 'bridge',
      active: true,
      autostart: true,
      method: 'manual',
      bridgePorts: ['enp2s0'],
      vlanAware: true,
      comments: 'Lab',
    ),
    NodeInterface(
      iface: 'vmbr1.30',
      type: 'vlan',
      active: true,
      autostart: true,
      method: 'static',
      cidr: '10.30.0.2/24',
      vlanId: 30,
      vlanRawDevice: 'vmbr1',
      comments: 'IoT VLAN',
    ),
    NodeInterface(iface: 'eno1', type: 'eth', active: true, method: 'manual'),
    NodeInterface(iface: 'enp2s0', type: 'eth', active: true, method: 'manual', mtu: 9000),
  ];

  static const bridges = <NetworkBridge>[
    NetworkBridge(iface: 'vmbr0', cidr: '192.168.178.2/24', comments: 'LAN'),
    NetworkBridge(iface: 'vmbr1', comments: 'Lab', vlanAware: true),
  ];

  static const backupJobs = <BackupJob>[
    BackupJob(
      id: 'backup-nightly',
      schedule: '03:00',
      storage: 'nas-backup',
      all: true,
      // The Windows test VM is deliberately left out.
      exclude: [201],
      mode: 'snapshot',
      compress: 'zstd',
      retention: RetentionPolicy(daily: 7, weekly: 4),
      comment: 'Nightly backup',
    ),
    BackupJob(
      id: 'backup-offsite',
      schedule: 'sun 01:30',
      storage: 'pbs-offsite',
      vmids: [103, 200],
      mode: 'snapshot',
      retention: RetentionPolicy(weekly: 4, monthly: 3),
      comment: 'Weekly off-site copy',
    ),
  ];
}
