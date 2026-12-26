import '../json.dart';

enum GuestType {
  qemu('qemu'),
  lxc('lxc');

  const GuestType(this.apiName);
  final String apiName;

  static GuestType? fromApi(String? s) => switch (s) {
    'qemu' => GuestType.qemu,
    'lxc' => GuestType.lxc,
    _ => null,
  };
}

/// Identifies a VM or container. `vmid` is unique within a cluster; `node` is
/// where it currently runs (it changes on migration).
final class GuestRef {
  const GuestRef({required this.node, required this.type, required this.vmid});

  final String node;
  final GuestType type;
  final int vmid;

  /// API path prefix, e.g. `/nodes/pve/lxc/100`.
  String get path => '/nodes/${pathSegment(node)}/${type.apiName}/$vmid';

  @override
  bool operator ==(Object other) => other is GuestRef && other.node == node && other.type == type && other.vmid == vmid;

  @override
  int get hashCode => Object.hash(node, type, vmid);

  @override
  String toString() => '${type.apiName}/$vmid@$node';
}

enum GuestState {
  running,
  stopped,
  paused,
  unknown;

  static GuestState fromApi(String? status, {String? qmpStatus}) {
    if (qmpStatus == 'paused' || qmpStatus == 'suspended') return paused;
    return switch (status) {
      'running' => running,
      'stopped' => stopped,
      'paused' || 'suspended' => paused,
      _ => unknown,
    };
  }
}

/// A guest as listed by `/cluster/resources` – everything the list and
/// dashboard need, in one call for the whole cluster.
final class Guest {
  const Guest({
    required this.ref,
    required this.name,
    required this.state,
    this.cpu = 0,
    this.cpus = 0,
    this.mem = 0,
    this.maxmem = 0,
    this.disk = 0,
    this.maxdisk = 0,
    this.uptime = Duration.zero,
    this.netin = 0,
    this.netout = 0,
    this.tags = const [],
    this.template = false,
    this.lock,
    this.haState,
  });

  factory Guest.fromResource(JsonMap j) {
    final type = GuestType.fromApi(asString(j['type'])) ?? GuestType.qemu;
    final vmid = asInt(j['vmid']) ?? 0;
    return Guest(
      ref: GuestRef(node: asString(j['node']) ?? '', type: type, vmid: vmid),
      name: asString(j['name']) ?? '${type == GuestType.lxc ? 'CT' : 'VM'} $vmid',
      state: GuestState.fromApi(asString(j['status'])),
      cpu: asDouble(j['cpu']) ?? 0,
      cpus: asInt(j['maxcpu']) ?? 0,
      mem: asInt(j['mem']) ?? 0,
      maxmem: asInt(j['maxmem']) ?? 0,
      disk: asInt(j['disk']) ?? 0,
      maxdisk: asInt(j['maxdisk']) ?? 0,
      uptime: Duration(seconds: asInt(j['uptime']) ?? 0),
      netin: asInt(j['netin']) ?? 0,
      netout: asInt(j['netout']) ?? 0,
      tags: parseTags(j['tags']),
      template: asBool(j['template']),
      lock: asString(j['lock']),
      haState: asString(j['hastate']),
    );
  }

  final GuestRef ref;
  final String name;
  final GuestState state;

  /// CPU usage as fraction of [cpus] (0.0 – 1.0).
  final double cpu;
  final int cpus;
  final int mem;
  final int maxmem;
  final int disk;
  final int maxdisk;
  final Duration uptime;
  final int netin;
  final int netout;
  final List<String> tags;
  final bool template;
  final String? lock;
  final String? haState;

  int get vmid => ref.vmid;
  GuestType get type => ref.type;
  String get node => ref.node;
  bool get isRunning => state == GuestState.running;

  double get memFraction => maxmem > 0 ? (mem / maxmem).clamp(0, 1) : 0;
  double get diskFraction => maxdisk > 0 ? (disk / maxdisk).clamp(0, 1) : 0;

  Guest copyWith({
    GuestRef? ref,
    String? name,
    GuestState? state,
    double? cpu,
    int? mem,
    int? disk,
    Duration? uptime,
    List<String>? tags,
    String? lock,
    bool clearLock = false,
  }) => Guest(
    ref: ref ?? this.ref,
    name: name ?? this.name,
    state: state ?? this.state,
    cpu: cpu ?? this.cpu,
    cpus: cpus,
    mem: mem ?? this.mem,
    maxmem: maxmem,
    disk: disk ?? this.disk,
    maxdisk: maxdisk,
    uptime: uptime ?? this.uptime,
    netin: netin,
    netout: netout,
    tags: tags ?? this.tags,
    template: template,
    lock: clearLock ? null : (lock ?? this.lock),
    haState: haState,
  );
}

/// A cluster node as listed by `/cluster/resources`.
final class NodeSummary {
  const NodeSummary({
    required this.name,
    required this.online,
    this.cpu = 0,
    this.cpus = 0,
    this.mem = 0,
    this.maxmem = 0,
    this.disk = 0,
    this.maxdisk = 0,
    this.uptime = Duration.zero,
  });

  factory NodeSummary.fromResource(JsonMap j) => NodeSummary(
    name: asString(j['node']) ?? asString(j['name']) ?? '',
    online: asString(j['status']) == 'online',
    cpu: asDouble(j['cpu']) ?? 0,
    cpus: asInt(j['maxcpu']) ?? 0,
    mem: asInt(j['mem']) ?? 0,
    maxmem: asInt(j['maxmem']) ?? 0,
    disk: asInt(j['disk']) ?? 0,
    maxdisk: asInt(j['maxdisk']) ?? 0,
    uptime: Duration(seconds: asInt(j['uptime']) ?? 0),
  );

  final String name;
  final bool online;
  final double cpu;
  final int cpus;
  final int mem;
  final int maxmem;
  final int disk;
  final int maxdisk;
  final Duration uptime;

  double get memFraction => maxmem > 0 ? (mem / maxmem).clamp(0, 1) : 0;
  double get diskFraction => maxdisk > 0 ? (disk / maxdisk).clamp(0, 1) : 0;
}

/// A storage as listed by `/cluster/resources` (one entry per node, shared
/// storages appear once per node).
final class StorageSummary {
  const StorageSummary({
    required this.storage,
    required this.node,
    required this.plugin,
    required this.content,
    required this.used,
    required this.total,
    required this.active,
    required this.shared,
  });

  factory StorageSummary.fromResource(JsonMap j) => StorageSummary(
    storage: asString(j['storage']) ?? '',
    node: asString(j['node']) ?? '',
    plugin: asString(j['plugintype']) ?? asString(j['type']) ?? '',
    content: (asString(j['content']) ?? '').split(',').where((c) => c.isNotEmpty).toList(growable: false),
    used: asInt(j['disk']) ?? 0,
    total: asInt(j['maxdisk']) ?? 0,
    active: asString(j['status']) == 'available',
    shared: asBool(j['shared']),
  );

  final String storage;
  final String node;
  final String plugin;
  final List<String> content;
  final int used;
  final int total;
  final bool active;
  final bool shared;

  /// Holds VM disks or container volumes.
  bool get holdsGuests => content.contains('images') || content.contains('rootdir');
  bool get holdsBackups => content.contains('backup');
  double get fraction => total > 0 ? (used / total).clamp(0, 1) : 0;
}

/// Snapshot of a whole cluster (or single node) from one
/// `/cluster/resources` call.
final class ClusterOverview {
  const ClusterOverview({required this.nodes, required this.guests, required this.storages, this.clusterName});

  factory ClusterOverview.fromResources(List<JsonMap> items, {String? clusterName}) {
    final nodes = <NodeSummary>[];
    final guests = <Guest>[];
    final storages = <StorageSummary>[];
    for (final j in items) {
      switch (asString(j['type'])) {
        case 'node':
          nodes.add(NodeSummary.fromResource(j));
        case 'qemu':
        case 'lxc':
          guests.add(Guest.fromResource(j));
        case 'storage':
          storages.add(StorageSummary.fromResource(j));
      }
    }
    nodes.sort((a, b) => a.name.compareTo(b.name));
    guests.sort((a, b) => a.vmid.compareTo(b.vmid));
    return ClusterOverview(nodes: nodes, guests: guests, storages: storages, clusterName: clusterName);
  }

  /// Nothing at all, for those who use no Proxmox VE.
  static const none = ClusterOverview(nodes: [], guests: [], storages: []);

  final List<NodeSummary> nodes;
  final List<Guest> guests;
  final List<StorageSummary> storages;
  final String? clusterName;

  bool get isCluster => nodes.length > 1;
  Iterable<NodeSummary> get onlineNodes => nodes.where((n) => n.online);
  Iterable<Guest> get realGuests => guests.where((g) => !g.template);
  int get runningCount => realGuests.where((g) => g.isRunning).length;
  int get stoppedCount => realGuests.where((g) => !g.isRunning).length;

  Guest? guestById(int vmid) {
    for (final g in guests) {
      if (g.vmid == vmid) return g;
    }
    return null;
  }

  /// CPU usage across online nodes, weighted by core count.
  double get cpuFraction {
    var used = 0.0;
    var total = 0;
    for (final n in onlineNodes) {
      used += n.cpu * n.cpus;
      total += n.cpus;
    }
    return total > 0 ? (used / total).clamp(0, 1) : 0;
  }

  int get memUsed => onlineNodes.fold(0, (s, n) => s + n.mem);
  int get memTotal => onlineNodes.fold(0, (s, n) => s + n.maxmem);
  int get cpuCores => onlineNodes.fold(0, (s, n) => s + n.cpus);
  double get memFraction => memTotal > 0 ? (memUsed / memTotal).clamp(0, 1) : 0;

  /// Guest storage usage (VM disks / CT volumes), shared storages counted
  /// once. Backup-only and ISO storages are excluded on purpose: a large
  /// backup NAS would otherwise hide a nearly full VM pool.
  ({int used, int total}) get guestStorage {
    var used = 0;
    var total = 0;
    final seenShared = <String>{};
    for (final s in storages) {
      if (!s.active || !s.holdsGuests || s.total <= 0) continue;
      if (s.shared && !seenShared.add(s.storage)) continue;
      used += s.used;
      total += s.total;
    }
    return (used: used, total: total);
  }

  double get storageFraction {
    final s = guestStorage;
    return s.total > 0 ? (s.used / s.total).clamp(0, 1) : 0;
  }
}
