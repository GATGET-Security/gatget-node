import 'dart:async';

import '../core/proxmox/proxmox.dart';

/// What a terminal session is attached to.
sealed class TerminalTarget {
  const TerminalTarget();

  String get node;

  /// Stable key to find an already open session for this target.
  String get key;
}

final class NodeShellTarget extends TerminalTarget {
  const NodeShellTarget(this.node);

  @override
  final String node;

  @override
  String get key => 'node:$node';
}

final class GuestConsoleTarget extends TerminalTarget {
  const GuestConsoleTarget(this.guest);

  final Guest guest;

  @override
  String get node => guest.node;

  @override
  String get key => 'guest:${guest.vmid}';
}

/// A live text terminal (Proxmox `termproxy` or the demo shell).
abstract interface class TerminalSession {
  /// Terminal output, already UTF-8 decoded.
  Stream<String> get output;

  /// Completes when the remote side closed the session.
  Future<void> get done;

  void write(String data);
  void resize(int cols, int rows);
  Future<void> close();
}

/// Everything the UI needs from one Proxmox server/cluster.
///
/// Implemented by [LiveProxmoxRepository] (real API) and
/// [DemoProxmoxRepository] (simulated homelab). Screens never talk to the
/// API client directly – this seam is what makes the demo mode and widget
/// tests possible.
abstract interface class ProxmoxRepository {
  bool get isDemo;

  Future<ClusterOverview> overview();
  Future<NodeStatus> nodeStatus(String node);
  Future<List<RrdPoint>> nodeRrd(String node, RrdTimeframe timeframe);

  Future<GuestDetails> guestDetails(Guest guest);
  Future<List<RrdPoint>> guestRrd(GuestRef ref, RrdTimeframe timeframe);
  Future<List<GuestInterface>> guestInterfaces(GuestRef ref);

  /// Starts a power action; returns the task id (UPID).
  Future<String> powerAction(GuestRef ref, PowerAction action);

  Future<TaskStatus> taskStatus(String node, String upid);
  Future<List<TaskLogLine>> taskLog(String node, String upid);
  Future<List<ClusterTask>> recentTasks();
  Future<List<ClusterTask>> guestTasks(GuestRef ref);

  Future<StorageOverview> storageOverview(String node);
  Future<List<BackupEntry>> guestBackups(GuestRef ref);

  /// Starts a backup; returns the task id (UPID).
  Future<String> createBackup(GuestRef ref, {required String storage});

  Future<TerminalSession> openTerminal(TerminalTarget target);

  /// Web UI URL (e.g. for the noVNC console of a VM), if available.
  Uri? webUiUri({GuestRef? guest});

  void dispose();
}

/// Polls a task until it finished (or [timeout] passes).
Future<TaskStatus> waitForTask(
  ProxmoxRepository repo,
  String node,
  String upid, {
  Duration interval = const Duration(seconds: 1),
  Duration timeout = const Duration(minutes: 5),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (true) {
    final status = await repo.taskStatus(node, upid);
    if (!status.running) return status;
    if (DateTime.now().isAfter(deadline)) return status;
    await Future<void>.delayed(interval);
  }
}
