import 'dart:async';
import 'dart:math' as math;

import '../../core/proxmox/proxmox.dart';
import '../repository.dart';
import 'demo_data.dart';
import 'demo_shell.dart';

typedef DemoClock = DateTime Function();

final class _DemoGuest {
  _DemoGuest(this.spec) : state = spec.running ? GuestState.running : GuestState.stopped;

  final DemoGuestSpec spec;
  GuestState state;
  DateTime? bootedAt;
  String? lock;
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
final class DemoProxmoxRepository implements ProxmoxRepository {
  DemoProxmoxRepository({
    DemoClock? clock,
    this.taskDuration = const Duration(milliseconds: 1800),
    this.latency = const Duration(milliseconds: 250),
  }) : _clock = clock ?? DateTime.now {
    final now = _clock();
    for (final spec in DemoData.guests) {
      final g = _DemoGuest(spec);
      if (g.state == GuestState.running) {
        g.bootedAt = now.subtract(DemoData.nodeUptime - Duration(minutes: spec.vmid % 7));
      }
      _guests[spec.vmid] = g;
    }
    // 105 was restarted recently – makes the activity list more interesting.
    _guests[105]!.bootedAt = now.subtract(const Duration(hours: 2, minutes: 4));
    _seedTasks(now);
    _seedBackups(now);
  }

  final DemoClock _clock;
  final Duration taskDuration;
  final Duration latency;
  final _guests = <int, _DemoGuest>{};
  final _tasks = <_DemoTask>[];
  final _backups = <BackupEntry>[];
  final _timers = <Timer>[];
  final _sessions = <DemoShellSession>[];
  int _pidCounter = 0x1A2B0;

  @override
  bool get isDemo => true;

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
    return math.max(0.0005, g.spec.cpuBase * (1 + 0.55 * _wave(g.spec.vmid, _t(at))));
  }

  int _guestMem(_DemoGuest g, DateTime at) {
    if (g.state == GuestState.stopped) return 0;
    final f = g.spec.memBase * (1 + 0.04 * _wave(g.spec.vmid + 31, _t(at)));
    return (g.spec.memory * f).round();
  }

  int _guestDisk(_DemoGuest g) => (g.spec.disk * g.spec.diskUsed).round();

  double _nodeCpu(DateTime at) {
    var used = 0.0;
    for (final g in _guests.values) {
      used += _guestCpu(g, at) * g.spec.cores;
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

  Guest _toGuest(_DemoGuest g, DateTime now) {
    final s = g.spec;
    return Guest(
      ref: GuestRef(node: DemoData.node, type: s.type, vmid: s.vmid),
      name: s.name,
      state: g.state,
      cpu: _guestCpu(g, now),
      cpus: s.cores,
      mem: _guestMem(g, now),
      maxmem: s.memory,
      disk: s.type == GuestType.lxc ? _guestDisk(g) : 0,
      maxdisk: s.disk,
      uptime: g.bootedAt == null ? Duration.zero : now.difference(g.bootedAt!),
      tags: s.tags,
      template: s.template,
      lock: g.lock,
    );
  }

  List<Guest> _snapshot() {
    final now = _clock();
    return [for (final g in _guests.values) _toGuest(g, now)];
  }

  _DemoGuest _guest(int vmid) {
    final g = _guests[vmid];
    if (g == null) {
      throw ProxmoxApiException('Configuration file for $vmid does not exist', statusCode: 500);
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
    add('vzdump', '', nightly, const Duration(minutes: 9, seconds: 12), 'OK', [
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
      'INFO: Backup job finished successfully',
      'TASK OK',
    ]);
    add('aptupdate', '', nightly.subtract(const Duration(hours: 1, minutes: 21)), const Duration(seconds: 14), 'OK', [
      'starting apt-get update',
      'Hit:1 http://download.proxmox.com/debian/pve trixie InRelease',
      'TASK OK',
    ]);
    add('vzdump', '', nightly.subtract(const Duration(days: 1)), const Duration(minutes: 8, seconds: 41), 'OK', [
      'INFO: Backup job finished successfully',
      'TASK OK',
    ]);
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
      if (s.template || s.vmid == 201) continue;
      for (var day = 0; day < 5; day++) {
        // Nextcloud's backup was skipped tonight (see task log).
        if (s.vmid == 106 && day == 0) continue;
        final t = nightly.subtract(Duration(days: day)).add(Duration(minutes: s.vmid % 9));
        _backups.add(_backupEntry(s, t));
      }
    }
    // The manual backup from 36 minutes ago.
    _backups.add(_backupEntry(_guests[100]!.spec, now.subtract(const Duration(minutes: 35))));
  }

  BackupEntry _backupEntry(DemoGuestSpec s, DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    final stamp = '${t.year}_${two(t.month)}_${two(t.day)}-${two(t.hour)}_${two(t.minute)}_${two(t.second)}';
    final kind = s.type == GuestType.lxc ? 'lxc' : 'qemu';
    final ext = s.type == GuestType.lxc ? 'tar.zst' : 'vma.zst';
    return BackupEntry(
      volid: 'nas-backup:backup/vzdump-$kind-${s.vmid}-$stamp.$ext',
      storage: 'nas-backup',
      created: t,
      vmid: s.vmid,
      size: (s.disk * s.diskUsed * 0.55).round(),
      format: ext,
      notes: s.name,
      verified: true,
    );
  }

  /// Runs a simulated task: visible as running, then completes and applies
  /// [onDone].
  String _runTask(String type, String id, List<String> log, void Function() onDone) {
    final now = _clock();
    final task = _DemoTask(upid: _upid(type, id, now), type: type, id: id, start: now, log: log);
    _tasks.insert(0, task);
    _timers.add(
      Timer(taskDuration, () {
        onDone();
        task
          ..end = _clock()
          ..status = 'OK';
      }),
    );
    return task.upid;
  }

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
          online: true,
          cpu: _nodeCpu(now),
          cpus: DemoData.nodeCores,
          mem: _nodeMem(now),
          maxmem: DemoData.nodeMemory,
          disk: rootUsed.round(),
          maxdisk: DemoData.nodeRoot,
          uptime: DemoData.nodeUptime,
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
      uptime: DemoData.nodeUptime,
      loadAvg: const [0.06, 0.08, 0.05],
      ioWait: 0.0012,
      kernel: DemoData.kernel,
      pveVersion: DemoData.pveVersion,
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
    final s = g.spec;
    final now = _clock();
    final base = _toGuest(g, now);
    final mib = s.memory ~/ (1024 * 1024);
    final gib = s.disk ~/ (1024 * 1024 * 1024);
    final mac =
        'BC:24:11:${(s.vmid ~/ 256).toRadixString(16).padLeft(2, '0').toUpperCase()}:'
        '${(s.vmid % 256).toRadixString(16).padLeft(2, '0').toUpperCase()}:0${s.vmid % 10}';
    final config = <String, dynamic>{
      'cores': s.cores,
      'memory': mib,
      'ostype': s.os,
      'onboot': s.running ? 1 : 0,
      'tags': s.tags.join(';'),
      if (s.description != null) 'description': s.description,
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
    final status = <String, dynamic>{
      'status': g.state == GuestState.paused ? 'running' : g.state.name,
      if (g.state == GuestState.paused) 'qmpstatus': 'paused',
      'cpu': base.cpu,
      'mem': base.mem,
      'disk': base.disk,
      'uptime': base.uptime.inSeconds,
      'name': s.name,
      if (g.lock != null) 'lock': g.lock,
      if (g.state == GuestState.running) 'pid': 4000 + s.vmid,
    };
    return GuestDetails.fromJson(base, status, config);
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
    if (g.spec.type == GuestType.qemu && g.spec.vmid != 200) return const [];
    return [
      const GuestInterface(name: 'lo', ipv4: ['127.0.0.1/8'], ipv6: ['::1/128']),
      GuestInterface(
        name: g.spec.type == GuestType.lxc ? 'eth0' : 'enp6s18',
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
    if (g.spec.template) {
      throw const ProxmoxApiException('Cannot start a template', statusCode: 500);
    }
    if (!action.appliesTo(g.spec.type, g.state)) {
      throw ProxmoxApiException(
        '${g.spec.type == GuestType.lxc ? 'CT' : 'VM'} ${ref.vmid} is ${g.state.name}',
        statusCode: 500,
      );
    }
    final prefix = g.spec.type == GuestType.lxc ? 'vz' : 'qm';
    g.lock = null;
    return _runTask('$prefix${action.apiName}', '${ref.vmid}', ['TASK OK'], () {
      final now = _clock();
      switch (action) {
        case PowerAction.start:
        case PowerAction.reboot:
          g
            ..state = GuestState.running
            ..bootedAt = now;
        case PowerAction.shutdown:
        case PowerAction.stop:
          g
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
    return StorageOverview(
      node: node,
      storages: DemoData.storages,
      zfsPools: DemoData.zfsPools,
      disks: DemoData.disks,
      backups: List.unmodifiable(_backups),
      backupJobs: const [DemoData.backupJob],
    );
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
    g.lock = 'backup';
    return _runTask(
      'vzdump',
      '${ref.vmid}',
      [
        'INFO: starting new backup job: vzdump ${ref.vmid} --storage $storage --mode snapshot --compress zstd',
        'INFO: Starting Backup of VM ${ref.vmid} (${g.spec.type.apiName})',
        'INFO: Backup job finished successfully',
        'TASK OK',
      ],
      () {
        g.lock = null;
        _backups.add(_backupEntry(g.spec, _clock()));
      },
    );
  }

  @override
  Future<TerminalSession> openTerminal(TerminalTarget target) async {
    await _delay();
    final session = switch (target) {
      NodeShellTarget(:final node) => DemoShellSession(hostname: node, isNode: true, guests: _snapshot, clock: _clock),
      GuestConsoleTarget(:final guest) => DemoShellSession(
        hostname: guest.name.toLowerCase().replaceAll(' ', '-'),
        isNode: false,
        guests: _snapshot,
        clock: _clock,
      ),
    };
    _sessions.add(session);
    return session;
  }

  @override
  Uri? webUiUri({GuestRef? guest}) => null;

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
