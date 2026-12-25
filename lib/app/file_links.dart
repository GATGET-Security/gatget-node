import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/proxmox/proxmox.dart';
import '../data/maintenance/records.dart';
import '../data/maintenance/target.dart';
import '../data/ssh/ssh_host.dart';
import '../data/ssh/ssh_session.dart';
import 'container_files.dart';
import 'file_connections.dart';
import 'maintenance_providers.dart';
import 'providers.dart';
import 'ssh_providers.dart';

/// The SSH host that shows the files of a node or guest (its
/// `MaintenanceTarget.key`): the one chosen for files, otherwise the one
/// maintenance uses. `null` if there is none. Only a proposal: before its
/// files are shown, [FileLinks.check] has to agree.
final fileHostProvider = Provider.autoDispose.family<SshHost?, String>((ref, key) {
  final server = key.startsWith('guest/') ? ref.watch(activeServerProvider.select((s) => s?.id)) : null;
  if (server != null) {
    final id = ref.watch(
      containerFilesProvider(server).select((c) => (c.known[key]?.chosen ?? false) ? c.known[key]!.id : null),
    );
    if (id != null) {
      if (ref.watch(containerHostsProvider).byId(id) case final host?) return host;
    }
  }
  final hosts = ref.watch(sshHostsProvider);
  if (ref.watch(demoModeProvider)) {
    final id = SshHost.demoSystems[key];
    return hosts.where((h) => h.id == id).firstOrNull;
  }
  final own = ref.watch(maintenanceViewProvider.select((r) => r.fileLinks[key]));
  // A host that leads elsewhere now is not found again by maintenance.
  if (own != null && hosts.any((h) => h.id == own.host)) return _linked(hosts, own);
  return ref.watch(maintenanceLinkProvider(key));
});

/// Not if the host was changed to lead to another machine since.
SshHost? _linked(List<SshHost> hosts, FileLink? link) =>
    hosts.where((h) => h.id == link?.host && h.place == link?.place).firstOrNull;

/// Which systems of the active server were chosen for each host: name by
/// key, as in `MaintenanceTarget.key`. The names are those of the time of
/// the choice, `null` in the demo.
final fileSystemsProvider = Provider.autoDispose<Map<String, Map<String, String?>>>((ref) {
  final systems = <String, Map<String, String?>>{};
  void add(String hostId, String key, String? name) => systems.putIfAbsent(hostId, () => {})[key] = name;
  if (ref.watch(demoModeProvider)) {
    SshHost.demoSystems.forEach((key, hostId) => add(hostId, key, null));
    return systems;
  }
  final hosts = ref.watch(sshHostsProvider);
  for (final MapEntry(:key, :value) in ref.watch(maintenanceViewProvider).fileLinks.entries) {
    if (_linked(hosts, value) != null) add(value.host, key, value.name);
  }
  return systems;
});

/// How sure it is that a host is a certain system.
enum LinkState {
  /// The host proved it just now.
  proven,

  /// Nobody can tell, but the user said so, and nothing has changed since.
  confirmed,

  /// Nobody can tell, and the system looks different from the one the user
  /// chose the host for: a renewed certificate, new network devices – or
  /// another guest with the same number.
  changed,

  /// Nobody can tell, and nothing is known.
  unknown,
}

/// The [host] as it is saved after the check, and what identified the system.
typedef LinkCheck = ({LinkState state, SshHost host, Set<String> marks});

final fileLinksProvider = Provider<FileLinks>(FileLinks.new);

/// Which SSH host shows the files of which system. The account of that host
/// decides what may be read and changed: root rights are neither needed nor
/// asked for, and maintenance does not use this assignment.
final class FileLinks {
  const FileLinks(this._ref);
  final Ref _ref;

  /// What identifies [target] on the server right now. Empty if it does
  /// not tell.
  Future<Set<String>> _marks(MaintenanceTarget target) async {
    try {
      final repo = _ref.read(repositoryProvider);
      if (target.guestRef case final guest?) {
        return (await repo.editableConfig(guest).timeout(_patience)).identityMarks;
      }
      return {
        for (final c in await repo.nodeCertificates(target.node!).timeout(_patience))
          if (c.fileName == 'pve-ssl.pem' && c.fingerprint.isNotEmpty) c.fingerprint,
      };
    } on Object {
      return const {};
    }
  }

  static const _patience = Duration(seconds: 8);

  /// Whether [host] is [target]. Asked each time before its files are shown:
  /// the number of a guest and the address of a host can both belong to
  /// another machine since the last time, and clones often share a host key.
  /// Throws if it is another machine, or if its files cannot be reached.
  Future<LinkCheck> check(String serverId, MaintenanceTarget target, SshHost host, SshPrompter prompter) async {
    // Before the proof: a guest exchanged in between is noticed next time.
    final marks = await _marks(target);
    final proven = await _proves(target, host, prompter);
    // Signing in may have saved the host key. Edits in the meantime are
    // about a machine nobody has looked at.
    final now = _ref.read(sshHostsProvider.notifier).byId(host.id);
    if (now == null ||
        now.credentialBinding != host.credentialBinding ||
        host.hostKeyFingerprint != null && now.hostKeyFingerprint != host.hostKeyFingerprint) {
      throw const SshException(SshFailure.connection, 'host was changed');
    }
    LinkState state() {
      if (proven) return LinkState.proven;
      final link = _ref.read(maintenanceRecordsProvider(serverId)).fileLinks[target.key];
      if (link == null || _linked([now], link) == null || link.marks.isEmpty || marks.isEmpty) return LinkState.unknown;
      if (!marks.any(link.marks.contains)) return LinkState.changed;
      final key = link.confirmedKey;
      return key != null && key == now.hostKeyFingerprint ? LinkState.confirmed : LinkState.unknown;
    }

    return (state: state(), host: now, marks: marks);
  }

  /// `false` means that nobody can tell: the account has no shell, or may
  /// not see what it takes. Its files can be reached then.
  Future<bool> _proves(MaintenanceTarget target, SshHost host, SshPrompter prompter) async {
    try {
      await _ref.read(maintenanceBackendProvider).verifyHost(target, host, prompter: prompter);
      return true;
    } on UnprovenMachineException {
      // Shows nothing to compare.
    } on FormatException {
      // Lacks a tool the check needs.
    } on MaintenanceException catch (e) {
      if (e.problem != AccessProblem.notRoot && e.problem != AccessProblem.noShell) rethrow;
    } on SshException catch (e) {
      // A server that serves only files ends the attempt to run something.
      if (e.kind != SshFailure.connection && e.kind != SshFailure.timeout) rethrow;
    } on ProxmoxException {
      // Its sign-in may not read the configuration of the system.
    }
    final connections = _ref.read(fileConnectionsProvider)..hold(host.id);
    try {
      final fs = await connections.open(host.id, prompter: prompter);
      unawaited(fs.close());
      return false;
    } finally {
      connections.release(host.id);
    }
  }

  /// Remembers the host of [checked] for [target] of [serverId]. If it is not
  /// proven, the user has confirmed it.
  Future<void> assign(String serverId, MaintenanceTarget target, LinkCheck checked) {
    final host = checked.host;
    final link = FileLink(
      host: host.id,
      place: host.place,
      name: target.name,
      marks: checked.marks,
      confirmedKey: checked.state == LinkState.proven ? null : host.hostKeyFingerprint,
    );
    return _ref
        .read(maintenanceRecordsProvider(serverId).notifier)
        .change((r) => r.copyWith(fileLinks: {...r.fileLinks, target.key: link}));
  }

  Future<void> remove(String serverId, MaintenanceTarget target) => _ref
      .read(maintenanceRecordsProvider(serverId).notifier)
      .change((r) => r.copyWith(fileLinks: {...r.fileLinks}..remove(target.key)));
}
