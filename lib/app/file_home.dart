import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/proxmox/proxmox.dart';
import '../data/maintenance/target.dart';
import '../data/servers/server_profile.dart';
import '../data/ssh/ssh_host.dart';
import 'data_providers.dart';
import 'file_connections.dart';
import 'file_links.dart';
import 'maintenance_providers.dart';
import 'providers.dart';
import 'ssh_providers.dart';

/// A node or guest as the start page of the file manager lists it.
final class KnownSystem {
  const KnownSystem(this.target, {this.guest, this.running});
  final MaintenanceTarget target;

  /// With what Proxmox said about it, only on the active server.
  final Guest? guest;

  /// `null` if nobody knows right now.
  final bool? running;

  String get key => target.key;
}

/// What a system was, remembered without anything about its state.
typedef _Entry = ({String kind, String name, String? node, int? vmid});

/// Names and numbers of all nodes and guests, for each server as they were
/// last seen. They let the start page list the systems of servers the app is
/// not connected to, without asking them.
final systemInventoryProvider = NotifierProvider<SystemInventory, Map<String, List<MaintenanceTarget>>>(
  SystemInventory.new,
);

class SystemInventory extends Notifier<Map<String, List<MaintenanceTarget>>> {
  static String keyOf(String serverId) => 'files.systems.$serverId';

  @override
  Map<String, List<MaintenanceTarget>> build() {
    ref.listen(lastSeenProvider, (_, seen) {
      final overview = seen.overview?.value;
      final server = ref.read(activeServerProvider);
      if (overview == null || server == null || server.isDemo) return;
      final now = systemsOf(overview);
      if (_same(state[server.id], now)) return;
      state = {...state, server.id: now};
      unawaited(ref.read(keyValueStoreProvider).setString(keyOf(server.id), jsonEncode([...now.map(_toJson)])));
    });
    final servers = ref.watch(serversProvider.select((s) => [for (final p in s.profiles) p.id].join('\n')));
    return {for (final id in servers.split('\n')) id: _load(id)};
  }

  List<MaintenanceTarget> _load(String id) {
    try {
      final saved = jsonDecode(ref.read(keyValueStoreProvider).getString(keyOf(id)) ?? '[]') as List;
      return [for (final j in saved) ?_fromJson(j)];
    } on Object {
      return const [];
    }
  }

  static bool _same(List<MaintenanceTarget>? a, List<MaintenanceTarget> b) =>
      a != null &&
      a.length == b.length &&
      Iterable<int>.generate(b.length).every((i) => a[i] == b[i] && a[i].name == b[i].name);

  static Map<String, Object> _toJson(MaintenanceTarget t) => {
    'kind': t.kind.name,
    'name': t.name,
    'node': ?t.node,
    'id': ?t.vmid,
  };

  static MaintenanceTarget? _fromJson(Object? raw) {
    final _Entry? e = switch (raw) {
      {'kind': final String kind, 'name': final String name} => (
        kind: kind,
        name: name,
        node: raw['node'] as String?,
        vmid: raw['id'] as int?,
      ),
      _ => null,
    };
    if (e == null) return null;
    if (e.kind == SystemKind.node.name) return MaintenanceTarget.node(e.name);
    final (:vmid, :node, :name, :kind) = e;
    if (vmid == null || node == null) return null;
    return MaintenanceTarget.guest(
      Guest(
        ref: GuestRef(node: node, type: kind == SystemKind.lxc.name ? GuestType.lxc : GuestType.qemu, vmid: vmid),
        name: name,
        state: GuestState.unknown,
      ),
    );
  }

  /// Without templates: nothing runs in them.
  static List<MaintenanceTarget> systemsOf(ClusterOverview o) => [
    for (final n in o.nodes) MaintenanceTarget.node(n.name),
    for (final g in o.realGuests) MaintenanceTarget.guest(g),
  ];
}

/// The systems of a server, nodes first.
final knownSystemsProvider = Provider.autoDispose.family<List<KnownSystem>, String>((ref, serverId) {
  if (ref.watch(activeServerProvider.select((s) => s?.id)) == serverId) {
    if (ref.watch(lastSeenProvider).overview case final seen?) {
      // The state of the last few minutes, as long as the server answers.
      final fresh =
          ref.watch(sessionConnectedProvider) && DateTime.now().difference(seen.at) < const Duration(minutes: 10);
      final guests = {for (final g in seen.value.guests) g.vmid: g};
      final nodes = {for (final n in seen.value.nodes) n.name: n};
      return [
        for (final t in SystemInventory.systemsOf(seen.value))
          KnownSystem(
            t,
            guest: guests[t.vmid],
            running: !fresh
                ? null
                : t.isGuest
                ? guests[t.vmid]!.isRunning
                : nodes[t.node]!.online,
          ),
      ];
    }
  }
  return [for (final t in ref.watch(systemInventoryProvider)[serverId] ?? const <MaintenanceTarget>[]) KnownSystem(t)];
});

/// The SSH host of each system of a server, by the key of the system.
final systemHostsProvider = Provider.autoDispose.family<Map<String, SshHost>, String>((ref, serverId) {
  final hosts = ref.watch(sshHostsProvider);
  final systems = ref.watch(knownSystemsProvider(serverId));
  if (ref.watch(activeServerProvider.select((s) => s?.id)) == serverId) {
    return {for (final s in systems) s.key: ?ref.watch(fileHostProvider(s.key))};
  }
  if (serverId == ServerProfile.demo.id) return const {};
  final links = ref.watch(maintenanceRecordsProvider(serverId)).fileLinks;
  return {
    for (final s in systems)
      if (links[s.key] case final link?)
        s.key: ?hosts.where((h) => h.id == link.host && h.place == link.place).firstOrNull,
  };
});

/// Hosts with an open connection of the file manager. Nothing is opened to
/// find out.
final connectedHostsProvider = NotifierProvider<ConnectedHosts, Set<String>>(ConnectedHosts.new);

class ConnectedHosts extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final connections = ref.watch(fileConnectionsProvider);
    connections.onChanged = () => scheduleMicrotask(() {
      if (ref.mounted && identical(connections, ref.read(fileConnectionsProvider))) state = connections.connected;
    });
    return connections.connected;
  }

  @override
  bool updateShouldNotify(Set<String> previous, Set<String> next) =>
      previous.length != next.length || !previous.containsAll(next);
}

/// What the user arranged on the start page.
final class FileHome {
  const FileHome({this.pinned = const [], this.recent = const [], this.toggled = const {}});

  /// SSH hosts that stay on top, in the order they were pinned.
  final List<String> pinned;

  /// Hosts used last, newest first.
  final List<String> recent;

  /// Groups that were opened or closed other than they are at first.
  final Set<String> toggled;
}

final fileHomeProvider = NotifierProvider<FileHomeController, FileHome>(FileHomeController.new);

class FileHomeController extends Notifier<FileHome> {
  static const _key = 'files.home';
  static const _limit = 8;

  bool get _demo => ref.read(demoModeProvider);

  @override
  FileHome build() {
    if (ref.watch(demoModeProvider)) return const FileHome();
    try {
      final j = jsonDecode(ref.read(keyValueStoreProvider).getString(_key) ?? '{}') as Map<String, dynamic>;
      List<String> list(String key) => [...(j[key] as List? ?? const []).whereType<String>()];
      return FileHome(pinned: list('pinned'), recent: list('recent'), toggled: {...list('toggled')});
    } on Object {
      return const FileHome();
    }
  }

  void _set(FileHome next) {
    state = next;
    if (_demo) return;
    final json = {
      'pinned': next.pinned,
      'recent': next.recent,
      'toggled': [...next.toggled],
    };
    unawaited(ref.read(keyValueStoreProvider).setString(_key, jsonEncode(json)));
  }

  void togglePin(String hostId) => _set(
    FileHome(
      pinned: state.pinned.contains(hostId) ? [...state.pinned.where((id) => id != hostId)] : [...state.pinned, hostId],
      recent: state.recent,
      toggled: state.toggled,
    ),
  );

  /// There was a connection to [hostId].
  void used(String hostId) {
    if (state.recent.firstOrNull == hostId) return;
    _set(
      FileHome(
        pinned: state.pinned,
        recent: [hostId, ...state.recent.where((id) => id != hostId)].take(_limit).toList(),
        toggled: state.toggled,
      ),
    );
  }

  void toggleGroup(String id) => _set(
    FileHome(
      pinned: state.pinned,
      recent: state.recent,
      toggled: state.toggled.contains(id) ? ({...state.toggled}..remove(id)) : {...state.toggled, id},
    ),
  );

  void forgetHost(String id) => _set(
    FileHome(
      pinned: [...state.pinned.where((p) => p != id)],
      recent: [...state.recent.where((p) => p != id)],
      toggled: state.toggled,
    ),
  );
}
