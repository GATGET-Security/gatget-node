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
