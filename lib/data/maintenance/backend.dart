import '../../core/maintenance/maintenance.dart';
import '../ssh/ssh_host.dart';
import '../ssh/ssh_session.dart';
import 'target.dart';

/// Runs maintenance on managed systems. Implemented for real systems and
/// for the demo mode.
///
/// Reading calls may be repeated freely. [start] must be called exactly
/// once per job id: if its answer is lost, only [status] tells what
/// happened.
///
/// Throws a [MaintenanceException] for conditions the user can fix, plus
/// the usual SSH and Proxmox exceptions for connection problems.
abstract interface class MaintenanceBackend {
  /// Inspects [target]; with [refresh] the package index is updated first.
  Future<SystemReport> check(MaintenanceTarget target, {required bool refresh, SshPrompter? prompter});

  Future<StartResult> start(
    MaintenanceTarget target, {
    required String jobId,
    required String ident,
    required String planDigest,
    SshPrompter? prompter,
  });

  Future<JobStatus> status(MaintenanceTarget target, String jobId, {SshPrompter? prompter});

  /// What changed in a package, as published by the distribution.
  Future<List<String>> changelog(MaintenanceTarget target, PackageUpdate update);

  Future<ReadinessFacts> readiness(MaintenanceTarget target, {SshPrompter? prompter});

  /// The official Proxmox VE upgrade checklist of a node.
  Future<ProxmoxChecklist> checklist(MaintenanceTarget target, {SshPrompter? prompter});

  /// Which start of the system this is, and what speaks against a restart.
  Future<BootState> bootState(MaintenanceTarget target, {SshPrompter? prompter});

  /// Restarts an SSH host in an orderly way; nodes and guests are restarted
  /// by Proxmox. Like [start], sent exactly once: without an answer the
  /// outcome is unknown, and only [bootState] tells what happened.
  Future<RestartOutcome> restart(MaintenanceTarget target, BootState state, {SshPrompter? prompter});

  /// Closes connections to [target], which do not survive its restart.
  void dropConnections(MaintenanceTarget target);

  /// Connects to [host] and proves that it is [target]. Throws
  /// [AccessProblem.wrongMachine] if not.
  Future<void> verifyHost(MaintenanceTarget target, SshHost host, {SshPrompter? prompter});

  /// Whether acting as root over [exec] takes `sudo`, after the machine at its
  /// end proved to be [node]. Throws [AccessProblem.wrongMachine] if it is
  /// not, and [AccessProblem.notRoot] if a password would be needed.
  Future<bool> nodeNeedsSudo(String node, SshExec exec);

  /// Looks inside [target] whether it has an SSH server and how that is set
  /// up. Changes nothing.
  Future<SshServerFacts> sshServer(MaintenanceTarget target, {SshPrompter? prompter});

  /// Whether updates of [node] and its containers can be installed as
  /// things are: an SSH host is assigned, or the sign-in opens a root shell.
  bool canReachNode(String node);

  /// Drops pooled connections (network change).
  void resetConnections();
  void dispose();
}
