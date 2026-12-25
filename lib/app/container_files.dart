import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/proxmox/proxmox.dart';
import '../data/files/container_command.dart';
import '../data/maintenance/target.dart';
import '../data/ssh/ssh_host.dart';
import 'file_browser.dart' show FileFavorites;
import 'file_connections.dart' show FileConnections;
import 'file_home.dart';
import 'file_links.dart';
import 'file_places.dart';
import 'maintenance_providers.dart';
import 'providers.dart';
import 'recent_files.dart';
import 'ssh_providers.dart';

/// A container whose files were opened through its node.
final class KnownContainer {
  const KnownContainer({required this.id, required this.name, required this.marks, this.chosen = true});

  static KnownContainer? tryParse(Object? raw) => switch (raw) {
    {'id': final String id, 'name': final String name, 'marks': final List<dynamic> marks}
        when id.startsWith(_prefix) =>
      KnownContainer(
        id: id,
        name: name,
        marks: {
          for (final m in marks)
            if (m is String && ContainerCommand.isMark(m)) m,
        },
        chosen: raw['chosen'] != false,
      ),
    _ => null,
  };

  static const _prefix = 'ct-';

  /// Id of the place in the file manager. A new one for every container: a
  /// later container with the same number gets neither tabs nor history nor
  /// favorites of the one before.
  final String id;
  final String name;

  /// See [ContainerPlace.marks].
  final Set<String> marks;

  /// Whether its files open this way, and not over an SSH connection of its
  /// own.
  final bool chosen;

  /// Without a network card nothing but its disk tells it apart, and the name
  /// of a disk is used again with the number.
  bool get isSure => marks.any((m) => !m.startsWith('rootfs='));

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'marks': [...marks],
    if (!chosen) 'chosen': false,
  };
}

/// Files of containers through their node, for one server.
final class ContainerFilesState {
  const ContainerFilesState({this.enabled = false, this.known = const {}});

  /// The user switched it on, after reading what it means.
  final bool enabled;

  /// By the key of the system (`guest/105`).
  final Map<String, KnownContainer> known;
}

final containerFilesProvider = NotifierProvider.family<ContainerFiles, ContainerFilesState, String>(ContainerFiles.new);

class ContainerFiles extends Notifier<ContainerFilesState> {
  ContainerFiles(this.serverId);
  final String serverId;

  static String keyOf(String serverId) => 'files.containers.$serverId';

  bool get _demo => ref.read(serversProvider).profiles.any((p) => p.id == serverId && p.isDemo);

  @override
  ContainerFilesState build() {
    if (_demo) return const ContainerFilesState();
    try {
      final j = jsonDecode(ref.read(keyValueStoreProvider).getString(keyOf(serverId)) ?? '{}') as Map<String, dynamic>;
      return ContainerFilesState(
        enabled: j['on'] == true,
        known: {
          for (final e in (j['known'] as Map? ?? const {}).cast<String, dynamic>().entries)
            e.key: ?KnownContainer.tryParse(e.value),
        },
      );
    } on Object {
      return const ContainerFilesState();
    }
  }

  Future<void> _set(ContainerFilesState next) async {
    state = next;
    if (_demo) return;
    final json = {
      'on': next.enabled,
      'known': {for (final e in next.known.entries) e.key: e.value.toJson()},
    };
    await ref.read(keyValueStoreProvider).setString(keyOf(serverId), jsonEncode(json));
  }

  /// Switched off, tabs and connections end. History and favorites stay for
  /// the next time.
  Future<void> setEnabled({required bool enabled}) => _set(ContainerFilesState(enabled: enabled, known: state.known));

  /// Its files open through the node from now on. [marks] is what tells it
  /// from others right now. `isNew` if nothing was known of it, `replaced` if
  /// another container had its number before.
  Future<({String id, bool replaced})> use(MaintenanceTarget target, Set<String> marks) async {
    final before = state.known[target.key];
    final same = before != null && before.marks.any(marks.contains);
    if (before != null && !same) await _forget(before.id);
    final r = Random.secure();
    final id = same
        ? before.id
        : '${KnownContainer._prefix}${List.generate(12, (_) => r.nextInt(36).toRadixString(36)).join()}';
    await _set(
      ContainerFilesState(
        enabled: state.enabled,
        known: {
          ...state.known,
          target.key: KnownContainer(id: id, name: target.name, marks: marks),
        },
      ),
    );
    return (id: id, replaced: before != null && !same);
  }

  /// Its files open over an SSH connection of its own from now on.
  Future<void> leave(String key) async {
    final k = state.known[key];
    if (k == null || !k.chosen) return;
    await _set(
      ContainerFilesState(
        enabled: state.enabled,
        known: {
          ...state.known,
          key: KnownContainer(id: k.id, name: k.name, marks: k.marks, chosen: false),
        },
      ),
    );
  }

  Future<void> _forget(String id) async {
    await ref.read(recentFilesProvider.notifier).forgetHost(id);
    await ref.read(filePlacesProvider(id).notifier).forget();
    ref.read(fileHomeProvider.notifier).forgetHost(id);
    final kv = ref.read(keyValueStoreProvider);
    await kv.remove(FileFavorites.keyOf(id));
    await kv.remove(FileConnections.leftoversKey(id));
  }

  /// The server was removed from the app.
  Future<void> forget() async {
    for (final k in state.known.values) {
      await _forget(k.id);
    }
    state = const ContainerFilesState();
    await ref.read(keyValueStoreProvider).remove(keyOf(serverId));
  }
}

/// What tells a container from another one that gets its number later: the
/// addresses of its network cards, or its disk if it has none.
Set<String> containerMarks(EditableConfig config) {
  if (config.macAddresses case final macs when macs.isNotEmpty) return macs;
  final volume = (config.raw['rootfs'] as String? ?? '').split(',').first.trim();
  final mark = 'rootfs=$volume';
  return volume.isEmpty || !ContainerCommand.isMark(mark) ? const {} : {mark};
}

/// The SSH host that leads into the containers of a node: the one updates
/// use, or the one for its files. It has to prove both, that it is the node
/// and that it may act as root, each time.
final nodeHostProvider = Provider.autoDispose.family<SshHost?, String>((ref, node) {
  final key = MaintenanceTarget.nodeKey(node);
  return ref.watch(maintenanceLinkProvider(key)) ?? ref.watch(fileHostProvider(key));
});

/// The SSH host of the node, for a container that can be opened through it.
/// `null` for everything else, and as long as the user has not switched it on.
final containerWayProvider = Provider.autoDispose.family<SshHost?, MaintenanceTarget>((ref, target) {
  final server = ref.watch(activeServerProvider.select((s) => s?.id));
  if (server == null || target.kind != SystemKind.lxc) return null;
  if (!ref.watch(containerFilesProvider(server).select((c) => c.enabled))) return null;
  return ref.watch(nodeHostProvider(target.node!));
});

/// Containers of the active server as places of the file manager.
final containerHostsProvider = NotifierProvider<ContainerHosts, List<SshHost>>(ContainerHosts.new);

class ContainerHosts extends Notifier<List<SshHost>> {
  @override
  List<SshHost> build() {
    final server = ref.watch(activeServerProvider.select((s) => s?.id));
    if (server == null) return const [];
    final files = ref.watch(containerFilesProvider(server));
    if (!files.enabled || files.known.isEmpty) return const [];
    return [
      for (final s in ref.watch(knownSystemsProvider(server)))
        if (s.target case MaintenanceTarget(kind: SystemKind.lxc, :final node!, :final vmid!, :final name, :final key))
          if (files.known[key] case final k?)
            if (ref.watch(nodeHostProvider(node)) case final host?)
              SshHost.container(
                id: k.id,
                name: name,
                container: ContainerPlace(vmid: vmid, node: node, nodeHost: host, marks: k.marks),
              ),
    ];
  }

  /// Every look at the server makes new objects; only a difference counts.
  @override
  bool updateShouldNotify(List<SshHost> previous, List<SshHost> next) => _facts(previous) != _facts(next);

  static String _facts(List<SshHost> hosts) =>
      [for (final h in hosts) '${h.id}|${h.name}|${h.credentialBinding}|${h.hostKeyFingerprint}|${h.container!.marks}']
          .join('\n');
}

/// Everything the file manager can open: SSH hosts, and containers through
/// their node. Terminal and maintenance know only `sshHostsProvider`.
final fileHostsProvider = Provider<List<SshHost>>(
  (ref) => [...ref.watch(sshHostsProvider), ...ref.watch(containerHostsProvider)],
);
