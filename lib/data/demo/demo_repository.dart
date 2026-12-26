import 'dart:async';
import 'dart:math' as math;

import '../../core/proxmox/json.dart';
import '../../core/proxmox/proxmox.dart';
import '../../core/vnc/vnc.dart';
import '../backups/backup_overview.dart';
import '../maintenance/target.dart';
import '../repository.dart';
import 'demo_data.dart';
import 'demo_maintenance.dart';
import 'demo_prune.dart';
import 'demo_shell.dart';
import 'demo_systems.dart';

typedef DemoClock = DateTime Function();

/// Thrown inside a simulated task to make it end with an error.
final class _DemoTaskFailure implements Exception {
  const _DemoTaskFailure(this.message);
  final String message;
}

const _mib = 1024 * 1024;

final class _DemoGuest {
  _DemoGuest({
    required this.spec,
    required this.vmid,
    required this.type,
    required this.name,
    required this.config,
    bool running = false,
    this.template = false,
  }) : state = running ? GuestState.running : GuestState.stopped;

  /// Simulation parameters (load profile, IP address).
  final DemoGuestSpec spec;
  final int vmid;
  final GuestType type;
  String name;
  bool template;
  GuestState state;
  DateTime? bootedAt;
  String? lock;

  /// Current configuration as `GET …/config?current=1` would return it.
  JsonMap config;

  /// Changes waiting for the next restart (VM CPU and memory are not
  /// hot-pluggable by default).
  final pending = <String, String>{};
  final snapshots = <GuestSnapshot>[];

  GuestRef get ref => GuestRef(node: DemoData.node, type: type, vmid: vmid);
  bool get isLxc => type == GuestType.lxc;
  int get cores => asInt(config['cores']) ?? 1;
  int get memory => (asInt(config['memory']) ?? 512) * _mib;

  int get disk {
    final pattern = isLxc ? RegExp(r'^(rootfs)$') : RegExp(r'^(scsi|virtio|sata|ide)\d+$');
    var total = 0;
    for (final e in config.entries) {
      if (!pattern.hasMatch(e.key)) continue;
      final p = parsePropertyString(asString(e.value), firstKey: 'volume');
      if (p['media'] == 'cdrom') continue;
      total += parseSize(p['size']) ?? 0;
    }
    return total;
  }

  /// Configuration with pending values applied (PVE default for GET config).
  JsonMap get effectiveConfig => {...config, ...pending};

  void applyPending() {
    config = {...config, ...pending};
    pending.clear();
  }
}

final class _DemoTask {
  _DemoTask({
    required this.upid,
    required this.type,
    required this.id,
    required this.start,
    this.end,
    this.status,
    this.log = const [],
  });

  final String upid;
  final String type;
  final String id;
  final DateTime start;
  DateTime? end;
  String? status;
  List<String> log;

  ClusterTask toClusterTask() => ClusterTask(
    upid: upid,
    node: DemoData.node,
    type: type,
    id: id,
    user: 'root@pam',
    startTime: start,
    endTime: end,
    status: status,
  );

  TaskStatus toStatus() => TaskStatus(
    upid: upid,
    node: DemoData.node,
    type: type,
    running: end == null,
    exitStatus: status,
    id: id,
    user: 'root@pam',
    startTime: start,
  );
}

/// A believable, self-contained Proxmox homelab for demo mode, screenshots
/// and widget tests. Metrics move smoothly over time, power actions and
/// backups run as tasks and change state – all in memory, no network.
base class DemoProxmoxRepository implements ProxmoxRepository {
  DemoProxmoxRepository({
    DemoClock? clock,
    this.taskDuration = const Duration(milliseconds: 1800),
    this.latency = const Duration(milliseconds: 250),
  }) : _clock = clock ?? DateTime.now {
    final now = _clock();
    for (final spec in DemoData.guests) {
      final g = _DemoGuest(
        spec: spec,
        vmid: spec.vmid,
        type: spec.type,
        name: spec.name,
        config: _initialConfig(spec),
        running: spec.running,
        template: spec.template,
      );
      if (g.state == GuestState.running) {
        g.bootedAt = now.subtract(DemoData.nodeUptime - Duration(minutes: spec.vmid % 7));
      }
      _guests[spec.vmid] = g;
    }
    // 105 was restarted recently – makes the activity list more interesting.
    _guests[105]!.bootedAt = now.subtract(const Duration(hours: 2, minutes: 4));
    _guests[200]!.snapshots.add(
      GuestSnapshot(
        name: 'before-update',
        description: 'Home Assistant 2026.12 update',
        time: now.subtract(const Duration(days: 3, hours: 2)),
        includesRam: true,
      ),
    );
    _guests[103]!.snapshots.addAll([
      GuestSnapshot(name: 'clean-install', time: now.subtract(const Duration(days: 41))),
      GuestSnapshot(
        name: 'pre-hwaccel',
        description: 'Before enabling VA-API',
        time: now.subtract(const Duration(days: 9)),
        parent: 'clean-install',
      ),
    ]);
    _isos.addAll(DemoData.isoImages);
    _templates.addAll(DemoData.containerTemplates);
    _seedTasks(now);
    _seedBackups(now);
    _bootTime = now;
  }

  static JsonMap _initialConfig(DemoGuestSpec s) {
    final mib = s.memory ~/ _mib;
    final gib = s.disk ~/ (1024 * 1024 * 1024);
    final mac = _mac(s.vmid);
    return {
      'cores': s.cores,
      'memory': mib,
      'ostype': s.os,
      'onboot': s.running ? 1 : 0,
      'tags': s.tags.join(';'),
      'digest': _digestFor(s.vmid, 0),
      'description': ?s.description,
      if (s.type == GuestType.lxc) ...{
        'hostname': s.name.toLowerCase(),
        'arch': 'amd64',
        'swap': 512,
        'unprivileged': 1,
        'features': 'nesting=1',
        'rootfs': 'local-zfs:subvol-${s.vmid}-disk-0,size=${gib}G',
        'net0': 'name=eth0,bridge=vmbr0,firewall=1,hwaddr=$mac,ip=dhcp,type=veth',
        if (s.vmid == 100) 'mp0': 'local-zfs:subvol-100-disk-1,mp=/srv/share,size=1500G,backup=0',
      } else ...{
        'name': s.name,
        'sockets': 1,
        'agent': s.vmid == 200 ? 'enabled=1' : '0',
        'machine': 'q35',
        'bios': 'ovmf',
        'efidisk0': 'local-zfs:vm-${s.vmid}-disk-0,efitype=4m,size=1M',
        'scsi0': 'local-zfs:vm-${s.vmid}-disk-1,discard=on,iothread=1,size=${gib}G',
        'net0': 'virtio=$mac,bridge=vmbr0,firewall=1',
        if (s.vmid == 201) 'ide2': 'local:iso/Win11_24H2_German_x64.iso,media=cdrom,size=5683M',
      },
    };
  }

  static String _mac(int vmid, [int nic = 0]) {
    String hex(int v) => v.toRadixString(16).padLeft(2, '0').toUpperCase();
    return 'BC:24:11:${hex(vmid ~/ 256)}:${hex(vmid % 256)}:${hex(nic * 16 + vmid % 10)}';
  }

  static String _digestFor(int vmid, int revision) =>
      (vmid * 2654435761 + revision * 40503).toUnsigned(32).toRadixString(16).padLeft(8, '0') * 5;

  final DemoClock _clock;
  final Duration taskDuration;
  final Duration latency;
  final _guests = <int, _DemoGuest>{};
  final _isos = <String>[];
  final _templates = <String>[];
  final _tasks = <_DemoTask>[];
  final _backups = <BackupEntry>[];

  /// Set by tests: backups end with an error.
  bool failBackups = false;
  final _jobs = [...DemoData.backupJobs];

  /// Set by a simulated node reboot/shutdown.
  DateTime? _nodeBootedAt;
  DateTime? _nodeDownUntil;
  bool get _nodeDown => _nodeDownUntil != null && _clock().isBefore(_nodeDownUntil!);
  Duration get _nodeUptime => _nodeBootedAt == null ? DemoData.nodeUptime : _clock().difference(_nodeBootedAt!);
  int _jobCounter = 0;
  final _timers = <Timer>[];
  final _sessions = <DemoShellSession>[];
  int _pidCounter = 0x1A2B0;
  int _revision = 0;

  @override
  bool get isDemo => true;

  /// Software state of the node and guests (updates, releases).
  late final Map<String, DemoSystem> systems = demoSystems(_clock());

  DateTime get now => _clock();

  /// [factor] times the usual latency, for slower operations.
  Future<void> simulateDelay([double factor = 1]) =>
      latency == Duration.zero ? Future.value() : Future<void>.delayed(latency * factor);

  Future<void> _delay() => latency == Duration.zero ? Future.value() : Future<void>.delayed(latency);

  // ---------------------------------------------------------------------------
  // Simulation helpers
  // ---------------------------------------------------------------------------

  /// Smooth pseudo-random signal in [-1, 1].
  static double _wave(int seed, double t) =>
      math.sin(t / 47 + seed) * 0.6 + math.sin(t / 11.3 + seed * 2.1) * 0.3 + math.sin(t / 3.7 + seed * 0.7) * 0.1;

  double _t(DateTime at) => at.millisecondsSinceEpoch / 1000 / 10;

  double _guestCpu(_DemoGuest g, DateTime at) {
    if (g.state != GuestState.running) return 0;
    return math.max(0.0005, g.spec.cpuBase * (1 + 0.55 * _wave(g.vmid, _t(at))));
  }

  int _guestMem(_DemoGuest g, DateTime at) {
    if (g.state == GuestState.stopped) return 0;
    final f = g.spec.memBase * (1 + 0.04 * _wave(g.vmid + 31, _t(at)));
    return (g.memory * f).round();
  }

  int _guestDisk(_DemoGuest g) => (g.disk * g.spec.diskUsed).round();

  double _nodeCpu(DateTime at) {
    var used = 0.0;
    for (final g in _guests.values) {
      used += _guestCpu(g, at) * g.cores;
    }
    final host = 0.068 * (1 + 0.25 * _wave(7, _t(at)));
    return (host + used / DemoData.nodeCores).clamp(0, 1).toDouble();
  }

  int _nodeMem(DateTime at) {
    var guests = 0;
    for (final g in _guests.values) {
      guests += _guestMem(g, at);
    }
    // Host + ZFS ARC on top of guest memory.
    final base = DemoData.nodeMemory * (0.33 + 0.01 * _wave(3, _t(at)));
    return (base + guests).round().clamp(0, DemoData.nodeMemory);
  }

  Guest _toGuest(_DemoGuest g, DateTime now) => Guest(
    ref: g.ref,
    name: g.name,
    state: g.state,
    cpu: _guestCpu(g, now),
    cpus: g.cores,
    mem: _guestMem(g, now),
    maxmem: g.memory,
    disk: g.isLxc ? _guestDisk(g) : 0,
    maxdisk: g.disk,
    uptime: g.bootedAt == null ? Duration.zero : now.difference(g.bootedAt!),
    tags: parseTags(g.config['tags']),
    template: g.template,
    lock: g.lock,
  );

  List<Guest> _snapshot() {
    final now = _clock();
    final list = _guests.values.toList()..sort((a, b) => a.vmid.compareTo(b.vmid));
    return [for (final g in list) _toGuest(g, now)];
  }

  _DemoGuest _guest(int vmid) {
    final g = _guests[vmid];
    if (g == null) {
      throw ProxmoxApiException(
        "Configuration file 'nodes/pve/qemu-server/$vmid.conf' does not exist",
        statusCode: 500,
      );
    }
    return g;
  }

  String _upid(String type, String id, DateTime start) {
    _pidCounter += 0x13;
    String hex(int v) => v.toRadixString(16).toUpperCase().padLeft(8, '0');
    final epoch = start.millisecondsSinceEpoch ~/ 1000;
    return 'UPID:${DemoData.node}:${hex(_pidCounter)}:${hex(_pidCounter * 7)}:${hex(epoch)}:$type:$id:root@pam:';
  }

  DateTime _lastNightly(DateTime now) {
    var t = DateTime(now.year, now.month, now.day, 3);
    if (now.isBefore(t)) t = t.subtract(const Duration(days: 1));
    return t;
  }

  void _seedTasks(DateTime now) {
    final nightly = _lastNightly(now);
    void add(String type, String id, DateTime start, Duration took, String status, List<String> log) {
      _tasks.add(
        _DemoTask(
          upid: _upid(type, id, start),
          type: type,
          id: id,
          start: start,
          end: start.add(took),
          status: status,
          log: log,
        ),
      );
    }

    add('vzdump', '100', now.subtract(const Duration(minutes: 36)), const Duration(seconds: 48), 'OK', [
      'INFO: starting new backup job: vzdump 100 --storage nas-backup --mode snapshot --compress zstd',
      'INFO: Starting Backup of VM 100 (lxc)',
      'INFO: creating vzdump archive',
      'INFO: Total bytes written: 1849436160 (1.8GiB, 41MiB/s)',
      'INFO: Finished Backup of VM 100 (00:00:47)',
      'INFO: Backup job finished successfully',
      'TASK OK',
    ]);
    add('vzstart', '105', now.subtract(const Duration(hours: 2, minutes: 4)), const Duration(seconds: 3), 'OK', [
      'TASK OK',
    ]);
    add('vzshutdown', '105', now.subtract(const Duration(hours: 2, minutes: 5)), const Duration(seconds: 6), 'OK', [
      'TASK OK',
    ]);
    add('qmshutdown', '201', now.subtract(const Duration(hours: 5, minutes: 12)), const Duration(seconds: 21), 'OK', [
      'TASK OK',
    ]);
    add('vzdump', '', nightly, const Duration(minutes: 9, seconds: 12), 'job errors', [
      'INFO: starting new backup job: vzdump --all 1 --storage nas-backup --mode snapshot',
      'INFO: Starting Backup of VM 100 (lxc)',
      'INFO: Finished Backup of VM 100 (00:00:44)',
      'INFO: Starting Backup of VM 101 (lxc)',
      'INFO: Finished Backup of VM 101 (00:00:12)',
      'INFO: Starting Backup of VM 103 (lxc)',
      'INFO: Finished Backup of VM 103 (00:01:58)',
      'INFO: Starting Backup of VM 106 (lxc)',
      'WARN: skipped: guest 106 locked by "backup" from previous job',
      'INFO: Starting Backup of VM 200 (qemu)',
      'INFO: Finished Backup of VM 200 (00:02:31)',
      'INFO: Backup job finished with errors',
      'TASK ERROR: job errors',
    ]);
    add('vzdump', '', _lastWeekly(now), const Duration(minutes: 14, seconds: 3), 'OK', [
      'INFO: starting new backup job: vzdump 103 200 --storage pbs-offsite --mode snapshot',
      'INFO: Finished Backup of VM 103 (00:06:12)',
      'INFO: Finished Backup of VM 200 (00:07:49)',
      'INFO: Backup job finished successfully',
      'TASK OK',
    ]);
    add('aptupdate', '', nightly.subtract(const Duration(hours: 1, minutes: 21)), const Duration(seconds: 14), 'OK', [
      'starting apt-get update',
      'Hit:1 http://download.proxmox.com/debian/pve trixie InRelease',
      'TASK OK',
    ]);
    add(
      'vzdump',
      '',
      nightly.subtract(const Duration(days: 1)),
      const Duration(minutes: 8, seconds: 41),
      'job errors',
      [
        'INFO: Starting Backup of VM 106 (lxc)',
        'WARN: skipped: guest 106 locked by "backup" from previous job',
        'INFO: Backup job finished with errors',
        'TASK ERROR: job errors',
      ],
    );
    add(
      'qmstart',
      '201',
      nightly.subtract(const Duration(hours: 10)),
      const Duration(seconds: 2),
      'start failed: QEMU exited with code 1',
      [
        'kvm: -device vfio-pci,host=0000:03:00.0: vfio 0000:03:00.0: failed to open /dev/vfio/12: Device or resource busy',
        'TASK ERROR: start failed: QEMU exited with code 1',
      ],
    );
    _tasks.sort((a, b) => b.start.compareTo(a.start));
  }

  void _seedBackups(DateTime now) {
    final nightly = _lastNightly(now);
    for (final g in _guests.values) {
      final s = g.spec;
      if (g.template || s.vmid == 201) continue;
      for (var day = 0; day < 5; day++) {
        // Nextcloud's backup was skipped the last two nights (see task log).
        if (s.vmid == 106 && day < 2) continue;
        final t = nightly.subtract(Duration(days: day)).add(Duration(minutes: s.vmid % 9));
        _backups.add(_backupEntry(g, t));
      }
    }
    // The manual backup from 36 minutes ago.
    _backups.add(_backupEntry(_guests[100]!, now.subtract(const Duration(minutes: 35))));
    // The oldest Home Assistant archive is kept on purpose.
    final ha = _backups.where((b) => b.vmid == 200).reduce((a, b) => a.created.isBefore(b.created) ? a : b);
    _backups[_backups.indexOf(ha)] = ha.copyWith(protected: true);

    // Weekly off-site copies on Proxmox Backup Server: the newest is not
    // verified yet, one older Jellyfin snapshot failed verification.
    final sunday = _lastWeekly(now);
    for (final vmid in const [103, 200]) {
      for (var week = 0; week < 4; week++) {
        final t = sunday.subtract(Duration(days: 7 * week)).add(Duration(minutes: vmid % 7));
        final verify = week == 0
            ? VerifyState.none
            : vmid == 103 && week == 2
            ? VerifyState.failed
            : VerifyState.ok;
        _backups.add(_backupEntry(_guests[vmid]!, t, storage: 'pbs-offsite').copyWith(verify: verify));
      }
    }
  }

  /// Last Sunday 01:30 (the off-site job's schedule).
  DateTime _lastWeekly(DateTime now) {
    var t = DateTime(now.year, now.month, now.day - (now.weekday % 7), 1, 30);
    if (now.isBefore(t)) t = t.subtract(const Duration(days: 7));
    return t;
  }

  /// Configuration captured in each backup, for restores.
  final _archiveConfigs = <String, (GuestType, String, JsonMap)>{};

  BackupEntry _backupEntry(_DemoGuest g, DateTime t, {String storage = 'nas-backup'}) {
    String two(int v) => v.toString().padLeft(2, '0');
    final pbs = storage == 'pbs-offsite';
    final kind = g.isLxc ? 'lxc' : 'qemu';
    final String volid;
    final String ext;
    if (pbs) {
      final u = t.toUtc();
      ext = g.isLxc ? 'pbs-ct' : 'pbs-vm';
      volid =
          '$storage:backup/${g.isLxc ? 'ct' : 'vm'}/${g.vmid}/'
          '${u.year}-${two(u.month)}-${two(u.day)}T${two(u.hour)}:${two(u.minute)}:${two(u.second)}Z';
    } else {
      final stamp = '${t.year}_${two(t.month)}_${two(t.day)}-${two(t.hour)}_${two(t.minute)}_${two(t.second)}';
      ext = g.isLxc ? 'tar.zst' : 'vma.zst';
      volid = '$storage:backup/vzdump-$kind-${g.vmid}-$stamp.$ext';
    }
    _archiveConfigs[volid] = (g.type, g.name, {...g.config});
    return BackupEntry(
      volid: volid,
      storage: storage,
      created: t,
      vmid: g.vmid,
      size: (g.disk * g.spec.diskUsed * 0.55).round(),
      format: ext,
      notes: g.name,
      verify: pbs ? VerifyState.none : VerifyState.notSupported,
      node: DemoData.node,
    );
  }

  /// Runs a simulated task: visible as running, then completes and applies
  /// [onDone]. If [onDone] throws, the task fails with that message and
  /// nothing changes – exactly what the app sees from a failing PVE task.
  String _runTask(String type, String id, List<String> log, void Function() onDone, {double factor = 1}) {
    final now = _clock();
    final task = _DemoTask(upid: _upid(type, id, now), type: type, id: id, start: now, log: log);
    _tasks.insert(0, task);
    _timers.add(
      Timer(taskDuration * factor, () {
        try {
          onDone();
          task.status = 'OK';
          if (!task.log.contains('TASK OK')) task.log = [...task.log, 'TASK OK'];
        } on _DemoTaskFailure catch (e) {
          task
            ..status = e.message
            ..log = [...task.log.where((l) => l != 'TASK OK'), 'TASK ERROR: ${e.message}'];
        }
        task.end = _clock();
      }),
    );
    return task.upid;
  }

  String _prefix(_DemoGuest g) => g.isLxc ? 'vz' : 'qm';
  String _kind(_DemoGuest g) => g.isLxc ? 'CT' : 'VM';

  void _bumpDigest(_DemoGuest g) => g.config['digest'] = _digestFor(g.vmid, ++_revision);

  static ProxmoxApiException _error(String message) => ProxmoxApiException(message, statusCode: 500);

  static ProxmoxApiException _paramError(String field, String message) =>
      ProxmoxApiException('Parameter verification failed.', statusCode: 400, fieldErrors: {field: message});

  // ---------------------------------------------------------------------------
  // ProxmoxRepository
  // ---------------------------------------------------------------------------

  @override
  Future<ClusterOverview> overview() async {
    await _delay();
    final now = _clock();
    var rootUsed = 13.0 * 1024 * 1024 * 1024;
    rootUsed += 0.2 * 1024 * 1024 * 1024 * _wave(11, _t(now) / 50);
    return ClusterOverview(
      clusterName: null,
      nodes: [
        NodeSummary(
          name: DemoData.node,
          online: !_nodeDown,
          cpu: _nodeCpu(now),
          cpus: DemoData.nodeCores,
          mem: _nodeMem(now),
          maxmem: DemoData.nodeMemory,
          disk: rootUsed.round(),
          maxdisk: DemoData.nodeRoot,
          uptime: _nodeDown ? Duration.zero : _nodeUptime,
        ),
      ],
      guests: _snapshot(),
      storages: [
        for (final s in DemoData.storages)
          StorageSummary(
            storage: s.storage,
            node: DemoData.node,
            plugin: s.type,
            content: s.content,
            used: s.used,
            total: s.total,
            active: true,
            shared: s.shared,
          ),
      ],
    );
  }

  @override
  Future<NodeStatus> nodeStatus(String node) async {
    await _delay();
    if (_nodeDown) throw const ProxmoxConnectionException('node is restarting');
    final now = _clock();
    return NodeStatus(
      node: node,
      cpu: _nodeCpu(now),
      cpuModel: DemoData.cpuModel,
      cpus: DemoData.nodeCores,
      sockets: 1,
      memTotal: DemoData.nodeMemory,
      memUsed: _nodeMem(now),
      swapTotal: 8 * 1024 * 1024 * 1024,
      rootTotal: DemoData.nodeRoot,
      rootUsed: 13 * 1024 * 1024 * 1024,
      uptime: _nodeUptime,
      loadAvg: const [0.06, 0.08, 0.05],
      ioWait: 0.0012,
      kernel: DemoData.kernel,
      pveVersion: DemoData.pveVersion,
    );
  }

  @override
  Future<List<NodeInterface>> nodeNetwork(String node) async {
    await _delay();
    return DemoData.interfaces;
  }

  @override
  Future<List<AptUpdate>> aptUpdates(String node) async {
    await _delay();
    return demoAptUpdates(systems[MaintenanceTarget.nodeKey(node)]!);
  }

  @override
  Future<String> aptRefresh(String node) async {
    await _delay();
    return _runTask('aptupdate', '', const [
      'starting apt-get update',
      'Hit:1 http://download.proxmox.com/debian/pve trixie InRelease',
      'Hit:2 http://deb.debian.org/debian trixie InRelease',
      'Reading package lists...',
    ], () => systems[MaintenanceTarget.nodeKey(node)]!.lastRefresh = _clock());
  }

  @override
  Future<String> aptChangelog(String node, String package, {String? version}) async {
    await _delay();
    return demoChangelog(package, version ?? '');
  }

  @override
  Future<NodePackages> nodePackages(String node) async {
    await _delay();
    return const NodePackages(
      managerVersion: '9.1.2',
      runningKernel: DemoData.kernel,
      kernels: [DemoData.kernel],
      containerVersion: '6.0.18',
    );
  }

  @override
  Future<AptRepositories> aptRepositories(String node) async {
    await _delay();
    return const AptRepositories(
      repositories: [
        AptRepository(
          path: '/etc/apt/sources.list.d/debian.sources',
          enabled: true,
          uris: ['http://deb.debian.org/debian/'],
          suites: ['trixie', 'trixie-updates'],
          components: ['main', 'contrib'],
        ),
        AptRepository(
          path: '/etc/apt/sources.list.d/debian.sources',
          enabled: true,
          uris: ['http://security.debian.org/debian-security/'],
          suites: ['trixie-security'],
          components: ['main', 'contrib'],
        ),
        AptRepository(
          path: '/etc/apt/sources.list.d/proxmox.sources',
          enabled: true,
          uris: ['http://download.proxmox.com/debian/pve'],
          suites: ['trixie'],
          components: ['pve-no-subscription'],
        ),
        AptRepository(
          path: '/etc/apt/sources.list.d/pve-enterprise.sources',
          enabled: false,
          uris: ['https://enterprise.proxmox.com/debian/pve'],
          suites: ['trixie'],
          components: ['pve-enterprise'],
        ),
      ],
    );
  }

  @override
  Future<bool> hasSubscription(String node) async => false;

  @override
  Future<List<NodeCertificate>> nodeCertificates(String node) async {
    await _delay();
    final now = _clock();
    return [
      NodeCertificate(
        fileName: 'pve-root-ca.pem',
        fingerprint: 'c' * 64,
        subject: '/CN=Proxmox Virtual Environment',
        notAfter: now.add(const Duration(days: 3100)),
      ),
      NodeCertificate(
        fileName: 'pve-ssl.pem',
        fingerprint: 'd' * 64,
        subject: '/CN=pve.example',
        notAfter: now.add(const Duration(days: 511)),
      ),
      // An own certificate nobody renews: the app points it out.
      NodeCertificate(
        fileName: 'pveproxy-ssl.pem',
        fingerprint: 'e' * 64,
        subject: '/CN=pve.example',
        issuer: '/CN=Example CA',
        notAfter: now.add(const Duration(days: 19)),
      ),
    ];
  }

  @override
  bool get canUseUpgradeConsole => true;

  @override
  bool get hasRootShell => true;

  @override
  Future<TfaChallenge?> signInRoot(String password) async => null;

  @override
  Future<void> completeRootTfa(TfaChallenge challenge, String code, {TfaMethod method = TfaMethod.totp}) async {}

  @override
  Future<TerminalSession> openRootShell(String node) =>
      throw UnsupportedError('the demo simulates maintenance without a shell');

  @override
  Future<int> agentExec(GuestRef ref, List<String> command, {String? input}) =>
      throw UnsupportedError('the demo simulates maintenance without the agent');

  @override
  Future<AgentExecStatus> agentExecStatus(GuestRef ref, int pid) =>
      throw UnsupportedError('the demo simulates maintenance without the agent');

  @override
  Future<AgentOsInfo> agentOsInfo(GuestRef ref) async {
    await _delay();
    final os = systems['guest/${ref.vmid}']?.os;
    if (os == null) throw _error('QEMU guest agent is not running');
    return AgentOsInfo(id: os.id, name: os.displayName, versionId: os.version);
  }

  @override
  Future<List<ClusterTask>> nodeTasks(String node) async {
    await _delay();
    return [for (final t in _tasks.take(50)) t.toClusterTask()];
  }

  /// Simulates a node reboot or shutdown: running guests stop, the node is
  /// offline for a moment, then comes back and starts its "start at boot"
  /// guests (a real shut-down node would need someone to power it on).
  @override
  Future<void> nodePower(String node, NodePowerAction action) async {
    await _delay();
    if (node != DemoData.node) throw _error("no such node '$node'");
    if (_nodeDown) throw const ProxmoxConnectionException('node is restarting');
    final now = _clock();
    for (final g in _guests.values) {
      if (g.state != GuestState.stopped) {
        g
          ..state = GuestState.stopped
          ..bootedAt = null;
      }
    }
    final downtime = taskDuration * (action == NodePowerAction.reboot ? 4 : 6);
    _nodeDownUntil = now.add(downtime);
    _timers.add(
      Timer(downtime, () {
        final up = _clock();
        _nodeBootedAt = up;
        for (final s in systems.values) {
          s.restarted(up);
        }
        for (final g in _guests.values) {
          if (!g.template && '${g.config['onboot']}' == '1') {
            g
              ..state = GuestState.running
              ..bootedAt = up;
          }
        }
        _tasks.insert(
          0,
          _DemoTask(upid: _upid('startall', '', up), type: 'startall', id: '', start: up, end: up, status: 'OK'),
        );
      }),
    );
  }

  List<DateTime> _rrdTimes(RrdTimeframe timeframe) {
    final span = switch (timeframe) {
      RrdTimeframe.hour => const Duration(hours: 1),
      RrdTimeframe.day => const Duration(days: 1),
      RrdTimeframe.week => const Duration(days: 7),
      RrdTimeframe.month => const Duration(days: 30),
      RrdTimeframe.year => const Duration(days: 365),
    };
    const points = 70;
    final now = _clock();
    final step = span ~/ points;
    return [for (var i = points - 1; i >= 0; i--) now.subtract(step * i)];
  }

  @override
  Future<List<RrdPoint>> nodeRrd(String node, RrdTimeframe timeframe) async {
    await _delay();
    return [
      for (final t in _rrdTimes(timeframe))
        RrdPoint(
          time: t,
          cpu: _nodeCpu(t),
          memUsed: _nodeMem(t).toDouble(),
          memTotal: DemoData.nodeMemory.toDouble(),
          diskUsed: 13.0 * 1024 * 1024 * 1024,
          diskTotal: DemoData.nodeRoot.toDouble(),
          netIn: 180000 + 90000 * _wave(5, _t(t)),
          netOut: 95000 + 60000 * _wave(9, _t(t)),
        ),
    ];
  }

  @override
  Future<GuestDetails> guestDetails(Guest guest) async {
    await _delay();
    final g = _guest(guest.vmid);
    final now = _clock();
    final base = _toGuest(g, now);
    final status = <String, dynamic>{
      'status': g.state == GuestState.paused ? 'running' : g.state.name,
      if (g.state == GuestState.paused) 'qmpstatus': 'paused',
      'cpu': base.cpu,
      'mem': base.mem,
      'disk': base.disk,
      'uptime': base.uptime.inSeconds,
      'name': g.name,
      'lock': ?g.lock,
      if (g.state == GuestState.running) 'pid': 4000 + g.vmid,
    };
    return GuestDetails.fromJson(base, status, g.effectiveConfig);
  }

  @override
  Future<List<RrdPoint>> guestRrd(GuestRef ref, RrdTimeframe timeframe) async {
    await _delay();
    final g = _guest(ref.vmid);
    return [
      for (final t in _rrdTimes(timeframe))
        RrdPoint(
          time: t,
          cpu: _guestCpu(g, t),
          memUsed: _guestMem(g, t).toDouble(),
          memTotal: g.spec.memory.toDouble(),
          diskUsed: _guestDisk(g).toDouble(),
          diskTotal: g.spec.disk.toDouble(),
          netIn: g.state == GuestState.running ? 12000 + 8000 * _wave(ref.vmid, _t(t)) : 0,
          netOut: g.state == GuestState.running ? 6000 + 5000 * _wave(ref.vmid + 1, _t(t)) : 0,
        ),
    ];
  }

  @override
  Future<List<GuestInterface>> guestInterfaces(GuestRef ref) async {
    await _delay();
    final g = _guest(ref.vmid);
    final ip = g.spec.ip;
    if (g.state != GuestState.running || ip == null) return const [];
    if (g.type == GuestType.qemu && g.vmid != 200) return const [];
    return [
      const GuestInterface(name: 'lo', ipv4: ['127.0.0.1/8'], ipv6: ['::1/128']),
      GuestInterface(
        name: g.isLxc ? 'eth0' : 'enp6s18',
        mac: 'bc:24:11:00:${(ref.vmid % 256).toRadixString(16).padLeft(2, '0')}:0${ref.vmid % 10}',
        ipv4: ['$ip/24'],
        ipv6: ['fd00::${ref.vmid}/64', 'fe80::be24:11ff:fe00:${ref.vmid}/64'],
      ),
    ];
  }

  @override
  Future<String> powerAction(GuestRef ref, PowerAction action) async {
    await _delay();
    final g = _guest(ref.vmid);
    if (g.template) {
      throw _error('you can\'t start a vm if it\'s a template');
    }
    if (g.lock != null) throw _error('${_kind(g)} is locked (${g.lock})');
    if (!action.appliesTo(g.type, g.state)) {
      throw _error('${_kind(g)} ${ref.vmid} is ${g.state.name}');
    }
    return _runTask('${_prefix(g)}${action.apiName}', '${ref.vmid}', ['TASK OK'], () {
      final now = _clock();
      switch (action) {
        case PowerAction.start:
        case PowerAction.reboot:
          systems['guest/${g.vmid}']?.restarted(now);
          g
            ..applyPending()
            ..state = GuestState.running
            ..bootedAt = now;
        case PowerAction.shutdown:
        case PowerAction.stop:
          g
            ..applyPending()
            ..state = GuestState.stopped
            ..bootedAt = null;
        case PowerAction.suspend:
          g.state = GuestState.paused;
        case PowerAction.resume:
          g.state = GuestState.running;
      }
    });
  }

  @override
  Future<String> forceContainerReboot(GuestRef ref) => powerAction(ref, PowerAction.reboot);

  @override
  Future<void> stopTask(String node, String upid) => _delay();

  @override
  Future<TaskStatus> taskStatus(String node, String upid) async {
    await _delay();
    for (final t in _tasks) {
      if (t.upid == upid) return t.toStatus();
    }
    throw const ProxmoxApiException('no such task', statusCode: 500);
  }

  @override
  Future<List<TaskLogLine>> taskLog(String node, String upid) async {
    await _delay();
    for (final t in _tasks) {
      if (t.upid == upid) {
        final lines = t.end == null ? t.log.where((l) => !l.startsWith('TASK')).toList() : t.log;
        return [for (var i = 0; i < lines.length; i++) TaskLogLine(i + 1, lines[i])];
      }
    }
    return const [];
  }

  @override
  Future<List<ClusterTask>> recentTasks() async {
    await _delay();
    return [for (final t in _tasks) t.toClusterTask()];
  }

  @override
  Future<List<ClusterTask>> guestTasks(GuestRef ref) async {
    await _delay();
    return [
      for (final t in _tasks)
        if (t.id == '${ref.vmid}') t.toClusterTask(),
    ];
  }

  @override
  Future<StorageOverview> storageOverview(String node) async {
    await _delay();
    return StorageOverview(node: node, storages: DemoData.storages, zfsPools: DemoData.zfsPools, disks: DemoData.disks);
  }

  @override
  Future<DiskSmart> diskSmart(String node, String devPath) async {
    await _delay();
    return DemoData.smart(devPath);
  }

  @override
  Future<List<BackupEntry>> guestBackups(GuestRef ref) async {
    await _delay();
    return _backups.where((b) => b.vmid == ref.vmid).toList()..sort((a, b) => b.created.compareTo(a.created));
  }

  @override
  Future<String> createBackup(GuestRef ref, {required String storage}) async {
    await _delay();
    final g = _guest(ref.vmid);
    if (g.lock != null) throw _error('${_kind(g)} is locked (${g.lock})');
    g.lock = 'backup';
    return _runTask(
      'vzdump',
      '${ref.vmid}',
      [
        'INFO: starting new backup job: vzdump ${ref.vmid} --storage $storage --mode snapshot --compress zstd',
        'INFO: Starting Backup of VM ${ref.vmid} (${g.type.apiName})',
        'INFO: Backup job finished successfully',
        'TASK OK',
      ],
      () {
        g.lock = null;
        if (failBackups) throw const _DemoTaskFailure('job errors: storage is not online');
        _backups.add(_backupEntry(g, _clock(), storage: storage));
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Backup management
  // ---------------------------------------------------------------------------

  @override
  Future<BackupOverview> backupOverview() async {
    await _delay();
    final guests = _snapshot().where((g) => !g.template);
    final enabled = _jobs.where((j) => j.enabled);
    return BackupOverview(
      jobs: List.unmodifiable(_jobs),
      storages: [
        for (final s in DemoData.storages)
          if (s.holdsBackups) BackupStorage(node: DemoData.node, storage: _withUsage(s)),
      ],
      archives: List.unmodifiable(_backups),
      uncovered: [
        for (final g in guests)
          if (!enabled.any((j) => j.covers(g.vmid))) UncoveredGuest(vmid: g.vmid, name: g.name, type: g.type.apiName),
      ],
      tasks: [
        for (final t in _tasks)
          if (t.type == 'vzdump') t.toClusterTask(),
      ],
      nodes: const [DemoData.node],
      nodeTimes: {DemoData.node: NodeTime(timezone: 'Europe/Berlin', offset: _clock().timeZoneOffset)},
    );
  }

  /// The storage with its fill level following the simulated archives.
  NodeStorage _withUsage(NodeStorage s) {
    final extra = _backups
        .where((b) => b.storage == s.storage && b.created.isAfter(_bootTime))
        .fold(0, (a, b) => a + b.size);
    final used = (s.used + extra).clamp(0, s.total);
    return NodeStorage(
      storage: s.storage,
      type: s.type,
      content: s.content,
      total: s.total,
      used: used,
      available: s.total - used,
      shared: s.shared,
    );
  }

  /// Archives newer than this were made in the running demo.
  late final DateTime _bootTime;

  BackupJob _job(String id) => _jobs.where((j) => j.id == id).firstOrNull ?? (throw _error("job '$id' does not exist"));

  static BackupJob _jobFromSpec(String id, BackupJobSpec spec) => BackupJob(
    id: id,
    schedule: spec.schedule.trim(),
    storage: spec.storage,
    enabled: spec.enabled,
    all: spec.selection == BackupSelection.all,
    vmids: spec.selection == BackupSelection.include ? spec.vmids : const [],
    exclude: spec.selection == BackupSelection.all ? spec.exclude : const [],
    pool: spec.selection == BackupSelection.pool ? spec.pool : null,
    node: spec.node,
    mode: spec.mode,
    compress: spec.compress,
    retention: spec.retention,
    comment: spec.comment?.trim().isEmpty ?? true ? null : spec.comment!.trim(),
  );

  void _checkSpec(BackupJobSpec spec) {
    if (CalendarSchedule.tryParse(spec.schedule) == null && !_dateSchedule.hasMatch(spec.schedule.trim())) {
      throw _paramError('schedule', 'value does not match the regex pattern');
    }
    if (!DemoData.storages.any((s) => s.storage == spec.storage && s.holdsBackups)) {
      throw _paramError('storage', "storage '${spec.storage}' does not exist");
    }
    if (!spec.isValid) throw _paramError('vmid', 'no guests selected');
  }

  static final _dateSchedule = RegExp(r'^(monthly|weekly|yearly|annually|quarterly|semiannually)$');

  @override
  Future<void> createBackupJob(BackupJobSpec spec) async {
    await _delay();
    _checkSpec(spec);
    _jobs.add(_jobFromSpec('backup-demo${++_jobCounter}', spec));
  }

  @override
  Future<void> updateBackupJob(String id, BackupJobSpec spec) async {
    await _delay();
    _checkSpec(spec);
    final i = _jobs.indexOf(_job(id));
    _jobs[i] = _jobFromSpec(id, spec);
  }

  @override
  Future<void> setBackupJobEnabled(String id, {required bool enabled}) async {
    await _delay();
    final i = _jobs.indexOf(_job(id));
    _jobs[i] = _jobFromSpec(id, _jobs[i].toSpec()).withEnabled(enabled);
  }

  @override
  Future<BackupJobRun> runBackupJob(String id, List<String> nodes) async {
    await _delay();
    final job = _job(id);
    final storage = job.storage ?? 'nas-backup';
    final started = <String, String>{};
    for (final node in nodes) {
      if (node != DemoData.node) continue;
      final targets = [
        for (final g in _guests.values)
          if (!g.template && (job.includes(g.vmid) ?? false) && g.lock == null) g,
      ];
      for (final g in targets) {
        g.lock = 'backup';
      }
      started[node] = _runTask(
        'vzdump',
        '',
        [
          'INFO: starting new backup job: vzdump ${job.all ? '--all 1' : job.vmids.join(' ')} --storage $storage',
          for (final g in targets) 'INFO: Finished Backup of VM ${g.vmid}',
          'INFO: Backup job finished successfully',
        ],
        () {
          for (final g in targets) {
            g.lock = null;
            _backups.add(_backupEntry(g, _clock(), storage: storage));
          }
        },
        factor: 1.5,
      );
    }
    return BackupJobRun(
      started: started,
      failed: [
        for (final n in nodes)
          if (!started.containsKey(n)) n,
      ],
    );
  }

  BackupEntry _archive(String volid) =>
      _backups.where((b) => b.volid == volid).firstOrNull ?? (throw _error("volume '$volid' does not exist"));

  @override
  Future<String?> deleteBackup(BackupEntry entry) async {
    await _delay();
    final current = _archive(entry.volid);
    if (current.protected) throw _error('backup is protected');
    _backups.remove(current);
    _archiveConfigs.remove(current.volid);
    return null;
  }

  @override
  Future<void> setBackupProtected(BackupEntry entry, {required bool protected}) async {
    await _delay();
    final current = _archive(entry.volid);
    _backups[_backups.indexOf(current)] = current.copyWith(protected: protected);
  }

  List<BackupEntry> _pruneScope(PruneRequest r) => [
    for (final b in _backups)
      if (b.storage == r.storage && (r.vmid == null || b.vmid == r.vmid)) b,
  ];

  RetentionPolicy? _policyFor(PruneRequest r) =>
      r.policy ?? _jobs.where((j) => j.storage == r.storage && j.retention != null).firstOrNull?.retention;

  @override
  Future<List<PruneCandidate>> pruneSimulation(PruneRequest request) async {
    await _delay();
    final policy = _policyFor(request);
    final scope = _pruneScope(request);
    final marks = policy == null ? {for (final b in scope) b.volid: PruneMark.keep} : simulatePrune(scope, policy);
    return [
      for (final b in scope)
        PruneCandidate(
          volid: b.volid,
          created: b.created,
          mark: marks[b.volid] ?? PruneMark.keep,
          vmid: b.vmid,
          type: _guests[b.vmid]?.type.apiName,
        ),
    ]..sort((a, b) => b.created.compareTo(a.created));
  }

  @override
  Future<String?> prune(PruneRequest request) async {
    await _delay();
    final policy = _policyFor(request);
    if (policy == null) return null;
    final marks = simulatePrune(_pruneScope(request), policy);
    _backups.removeWhere((b) => marks[b.volid] == PruneMark.remove && !b.protected);
    return null;
  }

  @override
  Future<TerminalSession> openTerminal(TerminalTarget target) async {
    await _delay();
    final session = switch (target) {
      NodeShellTarget(:final node) || NodeUpgradeTarget(:final node) => DemoShellSession(
        hostname: node,
        isNode: true,
        guests: _snapshot,
        clock: _clock,
        system: systems[MaintenanceTarget.nodeKey(node)],
      ),
      GuestConsoleTarget(:final guest) => DemoShellSession(
        hostname: guest.name.toLowerCase().replaceAll(' ', '-'),
        isNode: false,
        guests: _snapshot,
        clock: _clock,
        system: systems['guest/${guest.vmid}'],
        // The demo file server shows only a cursor until Enter, like a real
        // container whose getty printed its prompt at boot.
        silentUntilEnter: guest.vmid == 100,
      ),
      SshTarget() => throw UnsupportedError('SSH sessions are opened by the SSH connector'),
    };
    _sessions.add(session);
    return session;
  }

  // ---------------------------------------------------------------------------
  // Provisioning and management
  // ---------------------------------------------------------------------------

  @override
  Future<int> nextVmid() async {
    await _delay();
    var id = minVmid;
    while (_guests.containsKey(id)) {
      id++;
    }
    return id;
  }

  @override
  Future<bool> isVmidFree(int vmid) async {
    await _delay();
    return !_guests.containsKey(vmid);
  }

  @override
  Future<List<NodeStorage>> storagesFor(String node, String content) async {
    await _delay();
    return DemoData.storages.where((s) => s.content.contains(content)).toList();
  }

  @override
  Future<List<StorageContent>> storageContent(String node, String storage, String content) async {
    await _delay();
    if (storage != 'local') return const [];
    final files = switch (content) {
      'iso' => _isos,
      'vztmpl' => _templates,
      _ => const <String>[],
    };
    final now = _clock();
    return [
      for (final f in files)
        StorageContent(
          volid: 'local:$content/$f',
          content: content,
          format: content == 'iso' ? 'iso' : f.split('.').last,
          size: content == 'iso' ? (600 + f.length * 97) * _mib : (120 + f.length * 3) * _mib,
          created: now.subtract(Duration(days: 3 + f.length)),
        ),
    ]..sort((a, b) => a.fileName.toLowerCase().compareTo(b.fileName.toLowerCase()));
  }

  @override
  Future<List<NetworkBridge>> bridges(String node) async {
    await _delay();
    return DemoData.bridges;
  }

  @override
  Future<List<ApplianceTemplate>> applianceTemplates(String node) async {
    await _delay();
    return DemoData.appliances;
  }

  @override
  Future<String> downloadAppliance(String node, String storage, String template) async {
    await _delay();
    if (!DemoData.appliances.any((a) => a.template == template)) {
      throw _paramError('template', 'no such template');
    }
    return _runTask(
      'download',
      template,
      [
        'starting template download from: http://download.proxmox.com/images/system/$template',
        'target file: /var/lib/vz/template/cache/$template',
        'download of $template finished',
      ],
      () {
        if (!_templates.contains(template)) _templates.add(template);
      },
      factor: 2,
    );
  }

  @override
  Future<String> downloadUrl(DownloadSpec spec) async {
    await _delay();
    final url = Uri.parse(spec.url);
    final list = spec.content == DownloadContent.iso ? _isos : _templates;
    if (list.contains(spec.fileName)) {
      throw _error("refusing to override existing file '${spec.fileName}'");
    }
    return _runTask(
      'download',
      spec.fileName,
      [
        'downloading ${spec.url} to /var/lib/vz/template/${spec.content == DownloadContent.iso ? 'iso' : 'cache'}/${spec.fileName}.tmp',
        'download finished',
        if (spec.checksum != null && spec.checksum!.isNotEmpty) 'calculating checksum...',
      ],
      () {
        // The demo cannot reach the internet: a host called "fail.example"
        // or a checksum of zeros shows how a failed download looks.
        if (url.host == 'fail.example') throw const _DemoTaskFailure('download failed: 404 Not Found');
        final sum = spec.checksum ?? '';
        if (sum.isNotEmpty && RegExp(r'^0+$').hasMatch(sum)) {
          throw const _DemoTaskFailure('checksum mismatch: got different checksum');
        }
        list.add(spec.fileName);
      },
      factor: 3,
    );
  }

  void _checkNewVmid(int vmid) {
    if (_guests.containsKey(vmid)) {
      throw _paramError('vmid', "VM $vmid already exists on node '${DemoData.node}'");
    }
  }

  DemoGuestSpec _newSpec(int vmid, String name, GuestType type, {double diskUsed = 0.08}) => DemoGuestSpec(
    vmid: vmid,
    name: name,
    type: type,
    cores: 1,
    memory: 512 * _mib,
    disk: 0,
    cpuBase: 0.004,
    memBase: 0.22,
    diskUsed: diskUsed,
    running: false,
  );

  @override
  Future<String> createContainer(LxcCreateSpec spec) async {
    await _delay();
    _checkNewVmid(spec.vmid);
    final fileName = spec.template.split('/').last;
    if (!_templates.contains(fileName)) {
      throw _error("volume '${spec.template}' does not exist");
    }
    final p = spec.toParams();
    final g = _DemoGuest(
      spec: _newSpec(spec.vmid, spec.hostname, GuestType.lxc),
      vmid: spec.vmid,
      type: GuestType.lxc,
      name: spec.hostname,
      config: {
        'hostname': spec.hostname,
        'arch': 'amd64',
        'ostype': fileName.split('-').first,
        'cores': spec.cores,
        'memory': spec.memoryMiB,
        'swap': spec.swapMiB,
        'unprivileged': spec.unprivileged ? 1 : 0,
        'features': ?p['features'],
        'onboot': spec.onBoot ? 1 : 0,
        'rootfs': '${spec.storage}:subvol-${spec.vmid}-disk-0,size=${spec.diskGiB}G',
        'net0': p['net0']!.replaceFirst('name=eth0,', 'name=eth0,hwaddr=${_mac(spec.vmid)},'),
        'digest': _digestFor(spec.vmid, ++_revision),
      },
    );
    g.lock = 'create';
    _guests[spec.vmid] = g;
    return _runTask(
      'vzcreate',
      '${spec.vmid}',
      [
        'extracting archive \'/var/lib/vz/template/cache/$fileName\'',
        'Total bytes read: 512102400 (489MiB, 172MiB/s)',
        'Detected container architecture: amd64',
        'Creating SSH host key \'ssh_host_ed25519_key\' - this may take some time ...',
        'done: SHA256:demo-host-key-fingerprint root@${spec.hostname}',
      ],
      () {
        g.lock = null;
        if (spec.start) {
          g
            ..state = GuestState.running
            ..bootedAt = _clock();
        }
      },
      factor: 2.5,
    );
  }

  @override
  Future<String> createVm(VmCreateSpec spec) async {
    await _delay();
    _checkNewVmid(spec.vmid);
    if (spec.iso != null && !_isos.contains(spec.iso!.split('/').last)) {
      throw _error("volume '${spec.iso}' does not exist");
    }
    final p = spec.toParams();
    final config = <String, dynamic>{
      for (final e in p.entries)
        if (!const {'vmid', 'start'}.contains(e.key)) e.key: e.value,
    };
    config[spec.diskKey] =
        '${spec.storage}:vm-${spec.vmid}-disk-0,${spec.osType.diskBus == 'scsi' ? 'iothread=1,' : ''}size=${spec.diskGiB}G';
    if (config.containsKey('efidisk0')) {
      config['efidisk0'] = '${spec.storage}:vm-${spec.vmid}-disk-1,efitype=4m,pre-enrolled-keys=1,size=1M';
    }
    if (config.containsKey('tpmstate0')) {
      config['tpmstate0'] = '${spec.storage}:vm-${spec.vmid}-disk-2,size=4M,version=v2.0';
    }
    config['net0'] = (p['net0']!).replaceFirst(RegExp(r'^(\w+)'), '\$1=${_mac(spec.vmid)}');
    config['digest'] = _digestFor(spec.vmid, ++_revision);
    final g = _DemoGuest(
      spec: _newSpec(spec.vmid, spec.name, GuestType.qemu, diskUsed: 0),
      vmid: spec.vmid,
      type: GuestType.qemu,
      name: spec.name,
      config: config,
    );
    g.lock = 'create';
    _guests[spec.vmid] = g;
    return _runTask(
      'qmcreate',
      '${spec.vmid}',
      [
        "${spec.storage}: allocated volume 'vm-${spec.vmid}-disk-0' (${spec.diskGiB} GiB)",
        if (config.containsKey('efidisk0')) 'efidisk0: successfully created disk',
      ],
      () {
        g.lock = null;
        if (spec.start) {
          g
            ..state = GuestState.running
            ..bootedAt = _clock();
        }
      },
    );
  }

  @override
  Future<String> cloneGuest(GuestRef ref, CloneSpec spec) async {
    await _delay();
    final src = _guest(ref.vmid);
    _checkNewVmid(spec.newId);
    if (!spec.full && !src.template) {
      throw _paramError('full', 'Linked clone feature is only available for templates');
    }
    if (src.isLxc && src.state == GuestState.running && spec.full) {
      throw _error('unable to clone a running container without snapshot support');
    }
    final name = spec.name.trim().isEmpty ? 'Copy-of-${src.name}' : spec.name.trim();
    final config = <String, dynamic>{...src.config};
    final storage = spec.storage;
    for (final e in src.config.entries) {
      final v = asString(e.value) ?? '';
      if (RegExp(r'^(rootfs|mp\d+|scsi\d+|virtio\d+|sata\d+|ide\d+|efidisk\d+|tpmstate\d+)$').hasMatch(e.key) &&
          !v.contains('media=cdrom')) {
        var nv = v.replaceAll('-${src.vmid}-', '-${spec.newId}-');
        if (storage != null && spec.full) nv = nv.replaceFirst(RegExp(r'^[^:]+:'), '$storage:');
        config[e.key] = nv;
      } else if (RegExp(r'^net\d+$').hasMatch(e.key)) {
        config[e.key] = v.replaceAll(_mac(src.vmid), _mac(spec.newId));
      }
    }
    config[src.isLxc ? 'hostname' : 'name'] = name;
    config['digest'] = _digestFor(spec.newId, ++_revision);
    src.lock = 'clone';
    final copy = _DemoGuest(
      spec: _newSpec(spec.newId, name, src.type, diskUsed: src.spec.diskUsed),
      vmid: spec.newId,
      type: src.type,
      name: name,
      config: config,
    );
    copy.lock = 'clone';
    _guests[spec.newId] = copy;
    return _runTask(
      '${_prefix(src)}clone',
      '${ref.vmid}',
      ['create ${spec.full ? 'full' : 'linked'} clone of drive(s)', if (spec.full) 'transferred 100% of data'],
      () {
        src.lock = null;
        copy.lock = null;
      },
      factor: spec.full ? 2 : 1,
    );
  }

  @override
  Future<String> deleteGuest(GuestRef ref) async {
    await _delay();
    final g = _guest(ref.vmid);
    if (g.state != GuestState.stopped) throw _error('${_kind(g)} ${ref.vmid} is running - destroy failed');
    if (g.lock != null) throw _error('${_kind(g)} is locked (${g.lock})');
    g.lock = 'destroyed';
    return _runTask('${_prefix(g)}destroy', '${ref.vmid}', [
      'Removing image: 100% complete...done.',
      'purging ${_kind(g)} ${ref.vmid} from related configurations..',
    ], () => _guests.remove(ref.vmid));
  }

  @override
  Future<EditableConfig> editableConfig(GuestRef ref) async {
    await _delay();
    final g = _guest(ref.vmid);
    return EditableConfig(type: g.type, raw: g.effectiveConfig, pending: g.pending.keys.toList()..sort());
  }

  static const _coldKeys = {'cores', 'sockets', 'memory', 'cpu'};

  @override
  Future<void> updateConfig(
    GuestRef ref,
    Map<String, String> changes, {
    List<String> delete = const [],
    String? digest,
  }) async {
    await _delay();
    final g = _guest(ref.vmid);
    if (digest != null && digest != g.config['digest']) {
      throw _error('detected modified configuration - file changed by other user? Try again.');
    }
    if (g.lock != null) throw _error('${_kind(g)} is locked (${g.lock})');
    final memory = asInt(changes['memory']) ?? asInt(g.effectiveConfig['memory']) ?? 0;
    final balloon = asInt(changes['balloon']) ?? asInt(g.effectiveConfig['balloon']);
    if (!g.isLxc && balloon != null && balloon > memory) {
      throw _paramError('balloon', 'balloon value is greater than memory');
    }
    for (final e in changes.entries) {
      final cold = !g.isLxc && g.state != GuestState.stopped && _coldKeys.contains(e.key);
      if (cold) {
        g.pending[e.key] = e.value;
      } else {
        g.config[e.key] = e.value;
      }
    }
    for (final k in delete) {
      g.config.remove(k);
      g.pending.remove(k);
    }
    if (changes.containsKey('hostname')) g.name = changes['hostname']!;
    if (changes.containsKey('name')) g.name = changes['name']!;
    _bumpDigest(g);
  }

  @override
  Future<String?> resizeDisk(GuestRef ref, String disk, String size, {String? digest}) async {
    await _delay();
    final g = _guest(ref.vmid);
    final raw = asString(g.config[disk]);
    if (raw == null) throw _paramError('disk', 'unable to parse drive options');
    final m = RegExp(r'^\+(\d+)G$').firstMatch(size);
    if (m == null) throw _paramError('size', 'invalid size');
    final current = parseSize(parsePropertyString(raw, firstKey: 'volume')['size']) ?? 0;
    final next = current ~/ (1024 * 1024 * 1024) + int.parse(m.group(1)!);
    final upid = _runTask('resize', '${ref.vmid}', ['Image resized.'], () {
      g.config[disk] = raw.contains('size=')
          ? raw.replaceFirst(RegExp(r'size=[^,]+'), 'size=${next}G')
          : '$raw,size=${next}G';
      _bumpDigest(g);
    }, factor: 0.5);
    return upid;
  }

  @override
  Future<List<GuestSnapshot>> snapshots(GuestRef ref) async {
    await _delay();
    final g = _guest(ref.vmid);
    final list = [...g.snapshots]..sort((a, b) => (a.time ?? DateTime(0)).compareTo(b.time ?? DateTime(0)));
    return [
      ...list,
      GuestSnapshot(name: 'current', description: 'You are here!', parent: list.isEmpty ? null : list.last.name),
    ];
  }

  @override
  Future<String> createSnapshot(GuestRef ref, String name, {String? description, bool includeRam = false}) async {
    await _delay();
    final g = _guest(ref.vmid);
    if (g.snapshots.any((s) => s.name == name)) throw _error("snapshot name '$name' already used");
    if (g.lock != null) throw _error('${_kind(g)} is locked (${g.lock})');
    g.lock = 'snapshot';
    final parent = g.snapshots.isEmpty ? null : g.snapshots.last.name;
    final ram = includeRam && !g.isLxc && g.state == GuestState.running;
    return _runTask(
      '${_prefix(g)}snapshot',
      '${ref.vmid}',
      [
        if (ram) 'saving VM state and RAM using storage \'local-zfs\'',
        'snapshotting \'drive-scsi0\' (local-zfs:vm-${ref.vmid}-disk-1)',
      ],
      () {
        g.lock = null;
        g.snapshots.add(
          GuestSnapshot(name: name, description: description, time: _clock(), parent: parent, includesRam: ram),
        );
      },
    );
  }

  @override
  Future<String> deleteSnapshot(GuestRef ref, String name) async {
    await _delay();
    final g = _guest(ref.vmid);
    if (!g.snapshots.any((s) => s.name == name)) throw _error("snapshot '$name' does not exist");
    if (g.lock != null) throw _error('${_kind(g)} is locked (${g.lock})');
    g.lock = 'snapshot-delete';
    return _runTask('${_prefix(g)}delsnapshot', '${ref.vmid}', ['removing snapshot $name'], () {
      g.lock = null;
      g.snapshots.removeWhere((s) => s.name == name);
    });
  }

  @override
  Future<String> rollbackSnapshot(GuestRef ref, String name) async {
    await _delay();
    final g = _guest(ref.vmid);
    final index = g.snapshots.indexWhere((s) => s.name == name);
    if (index < 0) throw _error("snapshot '$name' does not exist");
    if (g.lock != null) throw _error('${_kind(g)} is locked (${g.lock})');
    final snap = g.snapshots[index];
    g.lock = 'rollback';
    return _runTask('${_prefix(g)}rollback', '${ref.vmid}', ['rolling back to snapshot $name'], () {
      g.lock = null;
      // Newer snapshots stay, like in PVE; the guest runs again only if the
      // snapshot contains RAM.
      if (snap.includesRam) {
        g
          ..state = GuestState.running
          ..bootedAt = _clock();
      } else {
        g
          ..state = GuestState.stopped
          ..bootedAt = null;
      }
    });
  }

  @override
  Future<String> restoreBackup(RestoreSpec spec) async {
    await _delay();
    final archived = _archiveConfigs[spec.archive];
    if (archived == null) throw _error("volume '${spec.archive}' does not exist");
    final (type, name, config) = archived;
    if (type != spec.type) throw _error('archive is not a ${spec.type == GuestType.lxc ? 'container' : 'VM'} backup');
    final existing = _guests[spec.vmid];
    if (existing != null) {
      if (!spec.overwrite) {
        throw _error(
          "unable to restore ${_kind(existing)} ${spec.vmid} - ${_kind(existing)} ${spec.vmid} already exists on node 'pve'",
        );
      }
      if (existing.state != GuestState.stopped) {
        throw _error('unable to restore ${_kind(existing)} ${spec.vmid} - ${_kind(existing)} is running');
      }
      if (existing.lock != null) throw _error('${_kind(existing)} is locked (${existing.lock})');
      existing.lock = 'create';
    }
    final g =
        existing ??
        _DemoGuest(
          spec: _newSpec(spec.vmid, name, type, diskUsed: 0.3),
          vmid: spec.vmid,
          type: type,
          name: name,
          config: const {},
        );
    if (existing == null) {
      g.lock = 'create';
      _guests[spec.vmid] = g;
    }
    return _runTask(
      '${_prefix(g)}restore',
      '${spec.vmid}',
      ['restore vma archive: ${spec.archive}', 'progress 100% (read 4294967296 bytes)'],
      () {
        final restored = <String, dynamic>{};
        for (final e in config.entries) {
          var v = e.value;
          if (v is String) {
            final sourceId = RegExp(r'vzdump-\w+-(\d+)-').firstMatch(spec.archive)?.group(1);
            if (sourceId != null) v = v.replaceAll('-$sourceId-', '-${spec.vmid}-');
            if (spec.storage != null && RegExp(r'^(rootfs|scsi\d+|efidisk\d+)$').hasMatch(e.key)) {
              v = v.replaceFirst(RegExp(r'^[^:]+:'), '${spec.storage}:');
            }
          }
          restored[e.key] = v;
        }
        g
          ..config = {...restored, 'digest': _digestFor(spec.vmid, ++_revision)}
          ..name = name
          ..lock = null;
        g.pending.clear();
        if (spec.start) {
          g
            ..state = GuestState.running
            ..bootedAt = _clock();
        }
      },
      factor: 2.5,
    );
  }

  @override
  Future<PermissionSet> permissions(String path) async {
    await _delay();
    return PermissionSet.all;
  }

  @override
  Future<RfbClient>? vmConsole(GuestRef vm) => null;

  @override
  Uri? webUiUri({GuestRef? guest}) => null;

  @override
  void resetConnections() {}

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    for (final s in _sessions) {
      unawaited(s.close());
    }
  }
}
