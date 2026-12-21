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

  /// Connects to [host] and proves that it is [target]. Throws
  /// [AccessProblem.wrongMachine] if not.
  Future<void> verifyHost(MaintenanceTarget target, SshHost host, {SshPrompter? prompter});

  /// Drops pooled connections (network change).
  void resetConnections();
  void dispose();
}
