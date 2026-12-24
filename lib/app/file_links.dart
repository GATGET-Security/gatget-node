import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/proxmox/proxmox.dart';
import '../data/maintenance/records.dart';
import '../data/maintenance/target.dart';
import '../data/ssh/ssh_host.dart';
import '../data/ssh/ssh_session.dart';
import 'file_connections.dart';
import 'maintenance_providers.dart';
import 'ssh_providers.dart';

/// The SSH host that shows the files of a node or guest (its
/// `MaintenanceTarget.key`): the one chosen for files, otherwise the one
/// maintenance uses. `null` if there is none.
final fileHostProvider = Provider.autoDispose.family<SshHost?, String>((ref, key) {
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

/// Systems of the active server whose files a host shows, by the id of the
/// host: keys as in `MaintenanceTarget.key`.
final fileSystemsProvider = Provider.autoDispose<Map<String, Set<String>>>((ref) {
  final Map<String, String> links;
  if (ref.watch(demoModeProvider)) {
    links = SshHost.demoSystems;
  } else {
    final r = ref.watch(maintenanceViewProvider);
    final hosts = ref.watch(sshHostsProvider);
    links = {
      for (final MapEntry(:key, :value) in r.links.entries)
        if (!hosts.any((h) => h.id == r.fileLinks[key]?.host)) key: value,
      for (final MapEntry(:key, :value) in r.fileLinks.entries) key: ?_linked(hosts, value)?.id,
    };
  }
  final systems = <String, Set<String>>{};
  for (final MapEntry(:key, :value) in links.entries) {
    systems.putIfAbsent(value, () => {}).add(key);
  }
  return systems;
});

final fileLinksProvider = Provider<FileLinks>(FileLinks.new);

/// Which SSH host shows the files of which system. The account of that host
/// decides what may be read and changed: root rights are neither needed nor
/// asked for, and maintenance does not use this assignment.
final class FileLinks {
  const FileLinks(this._ref);
  final Ref _ref;

  /// Whether [host] proved to be [target]. `false` means that nobody can
  /// tell: the account has no shell, or may not see what it takes. Throws
  /// if it is another machine, or if its files cannot be reached.
  Future<bool> verify(MaintenanceTarget target, SshHost host, SshPrompter prompter) async {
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

  /// Remembers [host] for [target] of [serverId], after [verify].
  Future<void> assign(String serverId, MaintenanceTarget target, SshHost host) => _ref
      .read(maintenanceRecordsProvider(serverId).notifier)
      .change((r) => r.copyWith(fileLinks: {...r.fileLinks, target.key: (host: host.id, place: host.place)}));

  Future<void> remove(String serverId, MaintenanceTarget target) => _ref
      .read(maintenanceRecordsProvider(serverId).notifier)
      .change((r) => r.copyWith(fileLinks: {...r.fileLinks}..remove(target.key)));
}
