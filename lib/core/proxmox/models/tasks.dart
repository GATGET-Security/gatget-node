import '../json.dart';

/// Parsed Proxmox task id, e.g.
/// `UPID:pve:0000A1B2:00C3D4E5:6765A1F0:vzdump:100:root@pam:`.
final class Upid {
  const Upid({
    required this.raw,
    required this.node,
    required this.type,
    required this.id,
    required this.user,
    required this.startTime,
  });

  static Upid? tryParse(String raw) {
    final parts = raw.split(':');
    if (parts.length < 8 || parts[0] != 'UPID') return null;
    final start = int.tryParse(parts[4], radix: 16);
    return Upid(
      raw: raw,
      node: parts[1],
      type: parts[5],
      id: parts[6],
      user: parts[7],
      startTime: start == null
          ? DateTime.fromMillisecondsSinceEpoch(0)
          : DateTime.fromMillisecondsSinceEpoch(start * 1000),
    );
  }

  final String raw;
  final String node;
  final String type;
  final String id;
  final String user;
  final DateTime startTime;
}

/// Result of a Proxmox task. `unknown`: the task ended but reported no
/// exit status (e.g. the node lost track of it) – neither success nor a
/// confirmed failure.
enum TaskOutcome {
  running,
  ok,
  warning,
  failed,
  unknown;

  /// Finished as intended (possibly with warnings).
  bool get succeeded => this == ok || this == warning;
}

/// Maps a task's exit status: `OK`, `WARNINGS: n`, an error text, or
/// nothing (unknown).
TaskOutcome taskOutcome({required bool running, String? exitStatus}) {
  if (running) return TaskOutcome.running;
  final s = (exitStatus ?? '').trim();
  if (s.isEmpty) return TaskOutcome.unknown;
  if (s == 'OK') return TaskOutcome.ok;
  if (s.startsWith('WARNINGS')) return TaskOutcome.warning;
  return TaskOutcome.failed;
}

/// `/nodes/{node}/tasks/{upid}/status`.
final class TaskStatus {
  const TaskStatus({
    required this.upid,
    required this.node,
    required this.type,
    required this.running,
    this.exitStatus,
    this.id,
    this.user,
    this.startTime,
  });

  factory TaskStatus.fromJson(JsonMap j) => TaskStatus(
    upid: asString(j['upid']) ?? '',
    node: asString(j['node']) ?? '',
    type: asString(j['type']) ?? '',
    running: asString(j['status']) == 'running',
    exitStatus: asString(j['exitstatus']),
    id: asString(j['id']),
    user: asString(j['user']),
    startTime: asEpoch(j['starttime']),
  );

  final String upid;
  final String node;
  final String type;
  final bool running;
  final String? exitStatus;
  final String? id;
  final String? user;
  final DateTime? startTime;

  TaskOutcome get outcome => taskOutcome(running: running, exitStatus: exitStatus);
}

/// Entry of `/cluster/tasks` (recent tasks of all nodes).
final class ClusterTask {
  const ClusterTask({
    required this.upid,
    required this.node,
    required this.type,
    required this.startTime,
    this.endTime,
    this.id,
    this.user,
    this.status,
  });

  factory ClusterTask.fromJson(JsonMap j) {
    final upid = asString(j['upid']) ?? '';
    final parsed = Upid.tryParse(upid);
    return ClusterTask(
      upid: upid,
      node: asString(j['node']) ?? parsed?.node ?? '',
      type: asString(j['type']) ?? parsed?.type ?? '',
      id: asString(j['id']) ?? parsed?.id,
      user: asString(j['user']) ?? parsed?.user,
      startTime: asEpoch(j['starttime']) ?? parsed?.startTime ?? DateTime.fromMillisecondsSinceEpoch(0),
      endTime: asEpoch(j['endtime']),
      status: asString(j['status']),
    );
  }

  final String upid;
  final String node;
  final String type;
  final String? id;
  final String? user;
  final DateTime startTime;
  final DateTime? endTime;

  /// `OK`, `WARNINGS: n`, an error message, or null while running.
  final String? status;

  bool get isRunning => endTime == null && (status == null || status!.isEmpty);
  TaskOutcome get outcome => taskOutcome(running: isRunning, exitStatus: status);
  int? get vmid => int.tryParse(id ?? '');
}

final class TaskLogLine {
  const TaskLogLine(this.number, this.text);

  factory TaskLogLine.fromJson(JsonMap j) => TaskLogLine(asInt(j['n']) ?? 0, asString(j['t']) ?? '');

  final int number;
  final String text;
}
