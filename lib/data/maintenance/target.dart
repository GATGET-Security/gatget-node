import '../../core/maintenance/maintenance.dart';
import '../../core/proxmox/proxmox.dart';
import '../ssh/ssh_host.dart';

enum SystemKind { node, lxc, qemu, ssh }

/// One system the app can check and update. Bound to the active server;
/// [key] is unique within it. Guests keep their key when they migrate.
final class MaintenanceTarget {
  const MaintenanceTarget._(this.kind, this.name, {this.node, this.vmid, this.sshHostId});

  factory MaintenanceTarget.node(String node) => MaintenanceTarget._(SystemKind.node, node, node: node);

  factory MaintenanceTarget.guest(Guest g) => MaintenanceTarget._(
    g.type == GuestType.lxc ? SystemKind.lxc : SystemKind.qemu,
    g.name,
    node: g.node,
    vmid: g.vmid,
  );

  factory MaintenanceTarget.ssh(SshHost h) => MaintenanceTarget._(SystemKind.ssh, h.displayName, sshHostId: h.id);

  final SystemKind kind;
  final String name;

  /// Node the system is, or runs on; `null` for SSH hosts.
  final String? node;
  final int? vmid;
  final String? sshHostId;

  bool get isGuest => kind == SystemKind.lxc || kind == SystemKind.qemu;

  String get key => switch (kind) {
    SystemKind.node => nodeKey(node!),
    SystemKind.lxc || SystemKind.qemu => 'guest/$vmid',
    SystemKind.ssh => 'ssh/$sshHostId',
  };

  static String nodeKey(String node) => 'node/$node';

  GuestRef? get guestRef => isGuest
      ? GuestRef(node: node!, type: kind == SystemKind.lxc ? GuestType.lxc : GuestType.qemu, vmid: vmid!)
      : null;

  /// Proxmox nodes are only ever updated with `dist-upgrade`, the way
  /// Proxmox does it itself; everything else never loses a package.
  UpdateMode get updateMode => kind == SystemKind.node ? UpdateMode.system : UpdateMode.regular;

  @override
  bool operator ==(Object other) =>
      other is MaintenanceTarget && other.key == key && other.node == node && other.kind == kind;

  @override
  int get hashCode => Object.hash(key, node, kind);
}

/// Why a system cannot be checked or updated right now. Each one names
/// something the user can look at; nothing is worked around.
enum AccessProblem {
  /// No SSH host is assigned to the Proxmox node.
  nodeNotLinked,

  /// The SSH host is not the machine it was assigned to.
  wrongMachine,

  /// Signed in without root rights, and `sudo` asks for a password.
  notRoot,
  guestStopped,

  /// The node does not know the container (moved or deleted).
  guestMissing,

  /// The QEMU guest agent is switched off in the VM's options.
  agentDisabled,

  /// The agent does not answer (not installed or not started).
  agentNotRunning,

  /// The server sign-in may not run commands through the agent.
  agentForbidden,

  /// The guest's agent configuration forbids running commands.
  agentExecDisabled,

  /// The guest runs Windows.
  windows,

  /// No shell in the container.
  noShell,

  /// Password or passphrase is not stored; the user has to sign in.
  signInNeeded,
}

final class MaintenanceException implements Exception {
  const MaintenanceException(this.problem, [this.detail]);

  final AccessProblem problem;

  /// Technical text for the details; never contains credentials.
  final String? detail;

  @override
  String toString() => 'MaintenanceException(${problem.name})';
}

/// The machine shows nothing it could be compared by. For maintenance that
/// is as bad as a wrong one.
final class UnprovenMachineException extends MaintenanceException {
  const UnprovenMachineException([String? detail]) : super(AccessProblem.wrongMachine, detail);
}
