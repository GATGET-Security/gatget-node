import '../json.dart';

final class ProxmoxVersion {
  const ProxmoxVersion({required this.version, this.release, this.repoId});

  factory ProxmoxVersion.fromJson(JsonMap j) => ProxmoxVersion(
    version: asString(j['version']) ?? '?',
    release: asString(j['release']),
    repoId: asString(j['repoid']),
  );

  final String version;
  final String? release;
  final String? repoId;

  int get major => int.tryParse(version.split('.').first) ?? 0;
}

/// `/cluster/status`: cluster name and quorum (absent on single nodes).
final class ClusterInfo {
  const ClusterInfo({this.name, this.quorate = true, this.nodeCount = 1});

  factory ClusterInfo.fromStatus(List<JsonMap> items) {
    for (final j in items) {
      if (asString(j['type']) == 'cluster') {
        return ClusterInfo(
          name: asString(j['name']),
          quorate: asBool(j['quorate'], fallback: true),
          nodeCount: asInt(j['nodes']) ?? 1,
        );
      }
    }
    final nodes = items.where((j) => asString(j['type']) == 'node').length;
    return ClusterInfo(nodeCount: nodes == 0 ? 1 : nodes);
  }

  final String? name;
  final bool quorate;
  final int nodeCount;
}

/// `/nodes/{node}/status`.
final class NodeStatus {
  const NodeStatus({
    required this.node,
    this.cpu = 0,
    this.cpuModel,
    this.cpus = 0,
    this.sockets = 0,
    this.memTotal = 0,
    this.memUsed = 0,
    this.swapTotal = 0,
    this.swapUsed = 0,
    this.rootTotal = 0,
    this.rootUsed = 0,
    this.uptime = Duration.zero,
    this.loadAvg = const [],
    this.ioWait = 0,
    this.kernel,
    this.machine,
    this.pveVersion,
  });

  factory NodeStatus.fromJson(String node, JsonMap j) {
    final cpuinfo = asMap(j['cpuinfo']);
    final memory = asMap(j['memory']);
    final swap = asMap(j['swap']);
    final rootfs = asMap(j['rootfs']);
    final load = j['loadavg'];
    return NodeStatus(
      node: node,
      cpu: asDouble(j['cpu']) ?? 0,
      cpuModel: asString(cpuinfo['model']),
      cpus: asInt(cpuinfo['cpus']) ?? 0,
      sockets: asInt(cpuinfo['sockets']) ?? 0,
      memTotal: asInt(memory['total']) ?? 0,
      memUsed: asInt(memory['used']) ?? 0,
      swapTotal: asInt(swap['total']) ?? 0,
      swapUsed: asInt(swap['used']) ?? 0,
      rootTotal: asInt(rootfs['total']) ?? 0,
      rootUsed: asInt(rootfs['used']) ?? 0,
      uptime: Duration(seconds: asInt(j['uptime']) ?? 0),
      loadAvg: load is List ? [for (final v in load) asDouble(v) ?? 0] : const <double>[],
      ioWait: asDouble(j['wait']) ?? 0,
      machine: asString(asMap(j['current-kernel'])['machine']),
      kernel: asString(asMap(j['current-kernel'])['release']) ?? asString(j['kversion']),
      pveVersion: asString(j['pveversion']),
    );
  }

  final String node;
  final double cpu;
  final String? cpuModel;
  final int cpus;
  final int sockets;
  final int memTotal;
  final int memUsed;
  final int swapTotal;
  final int swapUsed;
  final int rootTotal;
  final int rootUsed;
  final Duration uptime;
  final List<double> loadAvg;
  final double ioWait;
  final String? kernel;

  /// Architecture as in `uname -m`, e.g. `x86_64`.
  final String? machine;
  final String? pveVersion;
}

enum RrdTimeframe {
  hour,
  day,
  week,
  month,
  year;

  String get apiName => name;
}

/// One sample of `/nodes/{node}/rrddata` or `/…/{vmid}/rrddata`.
///
/// Nodes report `memused/memtotal` and `rootused/roottotal`; guests report
/// `mem/maxmem` and `disk/maxdisk`. Both are normalized here.
final class RrdPoint {
  const RrdPoint({
    required this.time,
    this.cpu,
    this.memUsed,
    this.memTotal,
    this.diskUsed,
    this.diskTotal,
    this.netIn,
    this.netOut,
  });

  factory RrdPoint.fromJson(JsonMap j) => RrdPoint(
    time: asEpoch(j['time']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    cpu: asDouble(j['cpu']),
    memUsed: asDouble(j['memused'] ?? j['mem']),
    memTotal: asDouble(j['memtotal'] ?? j['maxmem']),
    diskUsed: asDouble(j['rootused'] ?? j['disk']),
    diskTotal: asDouble(j['roottotal'] ?? j['maxdisk']),
    netIn: asDouble(j['netin']),
    netOut: asDouble(j['netout']),
  );

  final DateTime time;
  final double? cpu;
  final double? memUsed;
  final double? memTotal;
  final double? diskUsed;
  final double? diskTotal;
  final double? netIn;
  final double? netOut;

  double? get memFraction {
    final u = memUsed;
    final t = memTotal;
    if (u == null || t == null || t <= 0) return null;
    return (u / t).clamp(0, 1).toDouble();
  }

  double? get diskFraction {
    final u = diskUsed;
    final t = diskTotal;
    if (u == null || t == null || t <= 0) return null;
    return (u / t).clamp(0, 1).toDouble();
  }
}

/// `/nodes/{node}/network` entry: a configured interface (read-only view).
final class NodeInterface {
  const NodeInterface({
    required this.iface,
    required this.type,
    this.active = false,
    this.autostart = false,
    this.method,
    this.cidr,
    this.gateway,
    this.cidr6,
    this.gateway6,
    this.bridgePorts = const [],
    this.bondSlaves = const [],
    this.bondMode,
    this.vlanId,
    this.vlanRawDevice,
    this.vlanAware = false,
    this.mtu,
    this.comments,
    this.pendingChanges = false,
  });

  factory NodeInterface.fromJson(JsonMap j) {
    final address = asString(j['address']);
    final netmask = asString(j['netmask']);
    List<String> words(Object? v) =>
        (asString(v) ?? '').split(RegExp(r'[\s,]+')).where((s) => s.isNotEmpty).toList(growable: false);
    return NodeInterface(
      iface: asString(j['iface']) ?? '',
      type: asString(j['type']) ?? 'unknown',
      active: asBool(j['active']),
      autostart: asBool(j['autostart']),
      method: asString(j['method']),
      cidr:
          asString(j['cidr']) ??
          (address == null
              ? null
              : netmask == null
              ? address
              : '$address/$netmask'),
      gateway: asString(j['gateway']),
      cidr6: asString(j['cidr6']) ?? asString(j['address6']),
      gateway6: asString(j['gateway6']),
      bridgePorts: words(j['bridge_ports']),
      bondSlaves: words(j['slaves']),
      bondMode: asString(j['bond_mode']),
      vlanId: asInt(j['vlan-id']),
      vlanRawDevice: asString(j['vlan-raw-device']),
      vlanAware: asBool(j['bridge_vlan_aware']),
      mtu: asInt(j['mtu']),
      comments: asString(j['comments'])?.trim(),
      // Changes written but not applied yet (`/etc/network/interfaces.new`).
      pendingChanges: j['pending'] is Map && (j['pending'] as Map).isNotEmpty,
    );
  }

  final String iface;

  /// `bridge`, `bond`, `eth`, `vlan`, `alias`, `OVSBridge`, …
  final String type;
  final bool active;
  final bool autostart;

  /// `static`, `manual`, `dhcp`.
  final String? method;
  final String? cidr;
  final String? gateway;
  final String? cidr6;
  final String? gateway6;
  final List<String> bridgePorts;
  final List<String> bondSlaves;
  final String? bondMode;
  final int? vlanId;
  final String? vlanRawDevice;
  final bool vlanAware;
  final int? mtu;
  final String? comments;
  final bool pendingChanges;

  bool get isBridge => type == 'bridge' || type == 'OVSBridge';
  bool get isVlan => type == 'vlan' || vlanId != null || RegExp(r'\.\d+$').hasMatch(iface);

  /// Address without prefix length, for matching the app's own connection.
  String? get ipv4 => cidr?.split('/').first;
  String? get ipv6 => cidr6?.split('/').first;

  /// Sort order: bridges, bonds, VLANs, physical ports, everything else.
  int get rank => isBridge
      ? 0
      : type == 'bond' || type == 'OVSBond'
      ? 1
      : isVlan
      ? 2
      : type == 'eth'
      ? 3
      : 4;
}

/// `/nodes/{node}/apt/update` entry: an available package update (read
/// from the node's last package index refresh; nothing is installed).
final class AptUpdate {
  const AptUpdate({required this.package, this.title, this.oldVersion, this.version, this.priority, this.origin});

  factory AptUpdate.fromJson(JsonMap j) => AptUpdate(
    package: asString(j['Package']) ?? '',
    title: asString(j['Title']),
    oldVersion: asString(j['OldVersion']),
    version: asString(j['Version']),
    priority: asString(j['Priority']),
    origin: asString(j['Origin']),
  );

  final String package;
  final String? title;
  final String? oldVersion;
  final String? version;
  final String? priority;
  final String? origin;
}

/// `POST /nodes/{node}/status` commands.
enum NodePowerAction {
  reboot,
  shutdown;

  String get apiName => name;
}
