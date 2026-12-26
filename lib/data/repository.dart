import 'dart:async';

import '../core/proxmox/proxmox.dart';
import '../core/vnc/vnc.dart';
import 'backups/backup_overview.dart';
import 'ssh/ssh_host.dart';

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

/// The official upgrade console of a node: an interactive
/// `apt-get dist-upgrade` started by Proxmox itself.
final class NodeUpgradeTarget extends TerminalTarget {
  const NodeUpgradeTarget(this.node);

  @override
  final String node;

  @override
  String get key => 'upgrade:$node';
}

final class GuestConsoleTarget extends TerminalTarget {
  const GuestConsoleTarget(this.guest);

  final Guest guest;

  @override
  String get node => guest.node;

  @override
  String get key => 'guest:${guest.vmid}';
}

/// Direct SSH connection; opened by the SSH connector, not the repository.
final class SshTarget extends TerminalTarget {
  const SshTarget(this.host, {this.directory});

  final SshHost host;

  /// Where the shell starts; the home directory without it.
  final String? directory;

  /// Whether a path can be put into a command without any doubt: absolute,
  /// without control characters, characters that could not be read, and
  /// what not all shells take literally in quotes: backslashes, and in csh
  /// exclamation marks. `cmd` of Windows knows no such quotes at all.
  static bool canStartIn(String path) =>
      path.startsWith('/') &&
      path.length <= 4096 &&
      !RegExp('^/[A-Za-z]:').hasMatch(path) &&
      !path.runes.any((r) => r < 0x20 || r >= 0x7f && r < 0xa0 || r == 0x21 || r == 0x5c || r == 0xfffd);

  @override
  String get node => host.host;

  @override
  String get key => 'ssh:${host.id}${directory ?? ''}';
}

/// A live text terminal (Proxmox `termproxy` or the demo shell).
abstract interface class TerminalSession {
  /// Terminal output, already UTF-8 decoded.
  Stream<String> get output;

  /// Completes when the remote side closed the session.
  Future<void> get done;

  /// Whether the server confirmed the session (termproxy: the "OK" frame
  /// after the ticket was accepted). A confirmed session that stays silent
  /// is a property of the target, not a connection problem.
  bool get confirmed;

  /// Whether the session ended because the connection broke (network
  /// change, timeout) rather than a regular close, e.g. `exit`.
  bool get lostConnection;

  /// Sends a keep-alive now, so a connection broken by a network change is
  /// detected quickly.
  void checkAlive();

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

  /// Configured interfaces of [node] (read-only).
  Future<List<NodeInterface>> nodeNetwork(String node);

  /// Available package updates from the node's last index refresh.
  Future<List<AptUpdate>> aptUpdates(String node);

  /// Refreshes the node's package index; returns the task id. Installs
  /// nothing.
  Future<String> aptRefresh(String node);
  Future<String> aptChangelog(String node, String package, {String? version});
  Future<NodePackages> nodePackages(String node);
  Future<AptRepositories> aptRepositories(String node);
  Future<bool> hasSubscription(String node);
  Future<List<NodeCertificate>> nodeCertificates(String node);

  /// Whether Proxmox offers its upgrade console to this sign-in
  /// (`root@pam` with password; never API tokens).
  bool get canUseUpgradeConsole;

  /// Whether Proxmox opens a root shell for this session without further
  /// sign-in: `root@pam` with password, either as the server's own sign-in
  /// or through [signInRoot].
  bool get hasRootShell;

  /// Signs in as `root@pam` next to the server's own sign-in, only to open
  /// [openRootShell]. Kept in memory until the server is switched, the app
  /// ends or the ticket runs out; the password itself is not kept at all.
  /// Returns the second factor Proxmox asks for, if any.
  Future<TfaChallenge?> signInRoot(String password);
  Future<void> completeRootTfa(TfaChallenge challenge, String code, {TfaMethod method});

  /// A new root shell on [node]. Only with [hasRootShell].
  Future<TerminalSession> openRootShell(String node);

  /// Starts a command in a VM through the QEMU guest agent; [agentExecStatus]
  /// returns its output. Used by the maintenance channel only.
  Future<int> agentExec(GuestRef ref, List<String> command, {String? input});
  Future<AgentExecStatus> agentExecStatus(GuestRef ref, int pid);
  Future<AgentOsInfo> agentOsInfo(GuestRef ref);

  Future<List<ClusterTask>> nodeTasks(String node);

  /// Reboots or shuts down a node. Synchronous: completes once Proxmox
  /// accepted the command.
  Future<void> nodePower(String node, NodePowerAction action);

  Future<GuestDetails> guestDetails(Guest guest);
  Future<List<RrdPoint>> guestRrd(GuestRef ref, RrdTimeframe timeframe);
  Future<List<GuestInterface>> guestInterfaces(GuestRef ref);

  /// Starts a power action; returns the task id (UPID).
  Future<String> powerAction(GuestRef ref, PowerAction action);

  /// Switches a container off and starts it again. See
  /// [ProxmoxClient.forceContainerReboot].
  Future<String> forceContainerReboot(GuestRef ref);

  /// Ends a running task of Proxmox.
  Future<void> stopTask(String node, String upid);

  Future<TaskStatus> taskStatus(String node, String upid);
  Future<List<TaskLogLine>> taskLog(String node, String upid);
  Future<List<ClusterTask>> recentTasks();
  Future<List<ClusterTask>> guestTasks(GuestRef ref);

  Future<StorageOverview> storageOverview(String node);

  /// All SMART values of a drive. Reads them from it, so only on request.
  Future<DiskSmart> diskSmart(String node, String devPath);
  Future<List<BackupEntry>> guestBackups(GuestRef ref);

  /// Starts a backup; returns the task id (UPID).
  Future<String> createBackup(GuestRef ref, {required String storage});

  // ---------------------------------------------------------------------------
  // Backup management (cluster-wide). Nothing here deletes or restores on
  // its own: every destructive call is a single, explicitly confirmed step.
  // ---------------------------------------------------------------------------

  /// Jobs, backup storages, archives (shared storages once), uncovered
  /// guests and recent backup tasks. Parts that cannot be read are marked
  /// as unknown instead of looking empty.
  Future<BackupOverview> backupOverview();

  Future<void> createBackupJob(BackupJobSpec spec);
  Future<void> updateBackupJob(String id, BackupJobSpec spec);
  Future<void> setBackupJobEnabled(String id, {required bool enabled});

  /// Runs job [id] once, now, on exactly [nodes] (Proxmox has no "run job"
  /// call: this starts `vzdump` with the job's stored options per node).
  Future<BackupJobRun> runBackupJob(String id, List<String> nodes);

  /// Deletes one archive. Proxmox refuses protected archives; the app
  /// refuses them before asking.
  Future<String?> deleteBackup(BackupEntry entry);
  Future<void> setBackupProtected(BackupEntry entry, {required bool protected});

  /// Which archives [request] would keep or remove. Deletes nothing.
  Future<List<PruneCandidate>> pruneSimulation(PruneRequest request);

  /// Prunes with exactly the arguments of a previewed [pruneSimulation].
  Future<String?> prune(PruneRequest request);

  Future<TerminalSession> openTerminal(TerminalTarget target);

  // ---------------------------------------------------------------------------
  // Provisioning and management. Every call that changes something returns
  // the Proxmox task id; success is only known once that task finished OK.
  // ---------------------------------------------------------------------------

  Future<int> nextVmid();
  Future<bool> isVmidFree(int vmid);

  /// Active, enabled storages of [node] that accept [content].
  Future<List<NodeStorage>> storagesFor(String node, String content);
  Future<List<StorageContent>> storageContent(String node, String storage, String content);
  Future<List<NetworkBridge>> bridges(String node);
  Future<List<ApplianceTemplate>> applianceTemplates(String node);
  Future<String> downloadAppliance(String node, String storage, String template);
  Future<String> downloadUrl(DownloadSpec spec);

  Future<String> createContainer(LxcCreateSpec spec);
  Future<String> createVm(VmCreateSpec spec);
  Future<String> cloneGuest(GuestRef ref, CloneSpec spec);
  Future<String> deleteGuest(GuestRef ref);

  Future<EditableConfig> editableConfig(GuestRef ref);

  /// Applies changes synchronously; completes once Proxmox accepted them.
  Future<void> updateConfig(GuestRef ref, Map<String, String> changes, {List<String> delete, String? digest});

  /// Grows a disk by `+NG`. Returns a task id if Proxmox runs it as a task.
  Future<String?> resizeDisk(GuestRef ref, String disk, String size, {String? digest});

  Future<List<GuestSnapshot>> snapshots(GuestRef ref);
  Future<String> createSnapshot(GuestRef ref, String name, {String? description, bool includeRam});
  Future<String> deleteSnapshot(GuestRef ref, String name);
  Future<String> rollbackSnapshot(GuestRef ref, String name);
  Future<String> restoreBackup(RestoreSpec spec);

  /// Effective privileges on an ACL path such as `/vms/100`.
  Future<PermissionSet> permissions(String path);

  /// Screen, keyboard and mouse of a running VM. `null` in the demo, which
  /// has no VMs to show.
  Future<RfbClient>? vmConsole(GuestRef vm);

  /// Web UI URL (e.g. for the noVNC console of a VM), if available.
  Uri? webUiUri({GuestRef? guest});

  /// Forget pooled connections, e.g. after switching between Wi-Fi, mobile
  /// data and VPN. Cheap; safe to call at any time.
  void resetConnections();

  void dispose();
}

/// Polls a task until it finished (or [timeout] passes).
///
/// Transient connection errors while polling (network switch, VPN
/// reconnect) are retried: the task keeps running on the server either way.
Future<TaskStatus> waitForTask(
  ProxmoxRepository repo,
  String node,
  String upid, {
  Duration interval = const Duration(seconds: 1),
  Duration timeout = const Duration(minutes: 5),
  int maxConnectionErrors = 20,
}) async {
  final deadline = DateTime.now().add(timeout);
  var errors = 0;
  while (true) {
    try {
      final status = await repo.taskStatus(node, upid);
      errors = 0;
      if (!status.running) return status;
      if (DateTime.now().isAfter(deadline)) return status;
    } on ProxmoxConnectionException {
      if (++errors >= maxConnectionErrors || DateTime.now().isAfter(deadline)) rethrow;
    }
    await Future<void>.delayed(interval);
  }
}
