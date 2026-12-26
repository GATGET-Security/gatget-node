import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/proxmox/proxmox.dart';
import '../data/backups/backup_overview.dart';
import '../data/repository.dart';
import '../data/servers/server_profile.dart';
import 'providers.dart';

// -----------------------------------------------------------------------------
// Cluster-wide data
// -----------------------------------------------------------------------------

final overviewProvider = FutureProvider.autoDispose<Timestamped<ClusterOverview>>((ref) async {
  if (ref.watch(noServerProvider)) {
    final nothing = Timestamped(ClusterOverview.none, DateTime.now());
    await null;
    if (ref.mounted) ref.read(lastSeenProvider.notifier).overview(nothing);
    return nothing;
  }
  final repo = ref.watch(repositoryProvider);
  autoRefresh(ref);
  final data = Timestamped(await repo.overview(), DateTime.now());
  if (ref.mounted) ref.read(lastSeenProvider.notifier).overview(data);
  return data;
});

/// What pages loaded last from the active server, for displays that must not
/// load anything themselves: even a weak listener would start a request as
/// soon as someone reads the provider that listens.
final lastSeenProvider = NotifierProvider<LastSeen, SeenFacts>(LastSeen.new);

typedef SeenFacts = ({Timestamped<ClusterOverview>? overview, Map<String, int> updates});

class LastSeen extends Notifier<SeenFacts> {
  @override
  SeenFacts build() {
    // Not the connection: a short interruption makes nothing less true.
    ref.watch(activeServerProvider.select((s) => s?.id));
    return (overview: null, updates: const {});
  }

  void overview(Timestamped<ClusterOverview> data) => state = (overview: data, updates: state.updates);

  /// Number of updates Proxmox lists for [node].
  void updates(String node, int count) => state = (overview: state.overview, updates: {...state.updates, node: count});
}

/// Combined CPU/RAM history of all online nodes (for dashboard sparklines).
final clusterRrdProvider = FutureProvider.autoDispose<List<RrdPoint>>((ref) async {
  autoRefresh(ref, factor: 6);
  return _clusterRrd(ref, RrdTimeframe.hour);
});

/// Combined history of all online nodes for the larger history view. Longer
/// timeframes change slowly, so they refresh less often.
final clusterHistoryProvider = FutureProvider.autoDispose.family<List<RrdPoint>, RrdTimeframe>((ref, timeframe) async {
  autoRefresh(ref, factor: timeframe == RrdTimeframe.hour ? 6 : 30);
  return _clusterRrd(ref, timeframe);
});

Future<List<RrdPoint>> _clusterRrd(Ref ref, RrdTimeframe timeframe) async {
  final repo = ref.watch(repositoryProvider);
  final nodes = await ref.watch(overviewProvider.selectAsync((o) => o.value.onlineNodes.map((n) => n.name).toList()));
  if (nodes.isEmpty) return const [];
  final series = await Future.wait([
    for (final n in nodes) repo.nodeRrd(n, timeframe).catchError((Object _) => <RrdPoint>[]),
  ]);
  if (series.length == 1) return series.first;
  return mergeRrd(series);
}

/// Merges per-node series by index (same timeframe ⇒ same sample times).
///
/// Only real data: a merged value exists only where every node reported one.
/// A node without a sample (offline, freshly added) leaves a gap instead of
/// pulling the cluster value down to a made-up number.
List<RrdPoint> mergeRrd(List<List<RrdPoint>> series) {
  final valid = series.where((s) => s.isNotEmpty).toList();
  if (valid.isEmpty) return const [];
  final len = valid.map((s) => s.length).reduce((a, b) => a < b ? a : b);
  double? sum(Iterable<double?> values) {
    var total = 0.0;
    for (final v in values) {
      if (v == null) return null;
      total += v;
    }
    return total;
  }

  return [
    for (var i = 0; i < len; i++)
      () {
        final points = [for (final s in valid) s[s.length - len + i]];
        final cpu = sum(points.map((p) => p.cpu));
        return RrdPoint(
          time: points.first.time,
          cpu: cpu == null ? null : cpu / points.length,
          memUsed: sum(points.map((p) => p.memUsed)),
          memTotal: sum(points.map((p) => p.memTotal)),
          netIn: sum(points.map((p) => p.netIn)),
          netOut: sum(points.map((p) => p.netOut)),
        );
      }(),
  ];
}

final recentTasksProvider = FutureProvider.autoDispose<List<ClusterTask>>((ref) async {
  final repo = ref.watch(repositoryProvider);
  autoRefresh(ref, factor: 2);
  return repo.recentTasks();
});

final nodeStatusProvider = FutureProvider.autoDispose.family<NodeStatus, String>((ref, node) async {
  final repo = ref.watch(repositoryProvider);
  autoRefresh(ref);
  return repo.nodeStatus(node);
});

/// One node's CPU/RAM/network history (node detail page).
final nodeRrdProvider = FutureProvider.autoDispose.family<List<RrdPoint>, String>((ref, node) async {
  final repo = ref.watch(repositoryProvider);
  autoRefresh(ref, factor: 6);
  return repo.nodeRrd(node, RrdTimeframe.hour);
});

/// Interface configuration changes rarely.
final nodeNetworkProvider = FutureProvider.autoDispose.family<List<NodeInterface>, String>((ref, node) async {
  final repo = ref.watch(repositoryProvider);
  autoRefresh(ref, factor: 60);
  return repo.nodeNetwork(node);
});

/// The package index is refreshed by Proxmox once a day; polling it more
/// often than every few minutes shows nothing new.
final aptUpdatesProvider = FutureProvider.autoDispose.family<List<AptUpdate>, String>((ref, node) async {
  final repo = ref.watch(repositoryProvider);
  autoRefresh(ref, factor: 120);
  final updates = await repo.aptUpdates(node);
  if (ref.mounted) ref.read(lastSeenProvider.notifier).updates(node, updates.length);
  return updates;
});

final nodeTasksProvider = FutureProvider.autoDispose.family<List<ClusterTask>, String>((ref, node) async {
  final repo = ref.watch(repositoryProvider);
  autoRefresh(ref, factor: 3);
  return repo.nodeTasks(node);
});

// -----------------------------------------------------------------------------
// Guests
// -----------------------------------------------------------------------------

/// The guest from the latest overview (null if it vanished).
final guestProvider = Provider.autoDispose.family<AsyncValue<Guest?>, int>((ref, vmid) {
  return ref.watch(overviewProvider).whenData((o) => o.value.guestById(vmid));
});

final guestDetailsProvider = FutureProvider.autoDispose.family<GuestDetails, int>((ref, vmid) async {
  final repo = ref.watch(repositoryProvider);
  final guest = await ref.watch(overviewProvider.selectAsync((o) => o.value.guestById(vmid)));
  if (guest == null) {
    throw ProxmoxApiException('Guest $vmid not found', statusCode: 404);
  }
  autoRefresh(ref);
  return repo.guestDetails(guest);
});

final guestRrdProvider = FutureProvider.autoDispose.family<List<RrdPoint>, GuestRef>((ref, guest) async {
  final repo = ref.watch(repositoryProvider);
  autoRefresh(ref, factor: 3);
  return repo.guestRrd(guest, RrdTimeframe.hour);
});

final guestInterfacesProvider = FutureProvider.autoDispose.family<List<GuestInterface>, GuestRef>((ref, guest) async {
  final repo = ref.watch(repositoryProvider);
  autoRefresh(ref, factor: 6);
  return repo.guestInterfaces(guest);
});

final guestTasksProvider = FutureProvider.autoDispose.family<List<ClusterTask>, GuestRef>((ref, guest) async {
  final repo = ref.watch(repositoryProvider);
  autoRefresh(ref, factor: 3);
  return repo.guestTasks(guest);
});

final guestBackupsProvider = FutureProvider.autoDispose.family<List<BackupEntry>, GuestRef>((ref, guest) async {
  final repo = ref.watch(repositoryProvider);
  return repo.guestBackups(guest);
});

/// Every SMART value of one drive, read when the user opens it.
final diskSmartProvider = FutureProvider.autoDispose.family<DiskSmart, ({String node, String disk})>(
  (ref, d) => ref.watch(repositoryProvider).diskSmart(d.node, d.disk),
);

final taskLogProvider = FutureProvider.autoDispose.family<List<TaskLogLine>, ({String node, String upid})>((
  ref,
  task,
) async {
  final repo = ref.watch(repositoryProvider);
  final lines = await repo.taskLog(task.node, task.upid);
  final status = await repo.taskStatus(task.node, task.upid);
  if (status.running) {
    final t = Timer(const Duration(seconds: 2), ref.invalidateSelf);
    ref.onDispose(t.cancel);
  }
  return lines;
});

// -----------------------------------------------------------------------------
// Storage
// -----------------------------------------------------------------------------

final storageOverviewProvider = FutureProvider.autoDispose.family<StorageOverview, String>((ref, node) async {
  final repo = ref.watch(repositoryProvider);
  autoRefresh(ref, factor: 6);
  return repo.storageOverview(node);
});

/// Cluster-wide backup data. Archive lists and jobs change at most a few
/// times a day, so this refreshes far less often than live metrics.
final backupOverviewProvider = FutureProvider.autoDispose<Timestamped<BackupOverview>>((ref) async {
  final repo = ref.watch(repositoryProvider);
  autoRefresh(ref, factor: 12);
  return Timestamped(await repo.backupOverview(), DateTime.now());
});

/// Backup status of one guest; `null` value for guests that are gone.
final guestBackupStatusProvider = Provider.autoDispose.family<AsyncValue<GuestBackupStatus?>, int>((ref, vmid) {
  final guest = ref.watch(guestProvider(vmid)).value;
  return ref.watch(backupOverviewProvider).whenData((o) {
    if (guest == null) return null;
    return guestBackupStatuses([guest], o.value, DateTime.now()).firstOrNull;
  });
});

/// Refreshes everything a backup action can change.
void invalidateBackups(ProviderContainer c) {
  c
    ..invalidate(backupOverviewProvider)
    ..invalidate(storageOverviewProvider)
    ..invalidate(guestBackupsProvider)
    ..invalidate(recentTasksProvider);
}

// -----------------------------------------------------------------------------
// Favorites (per server, by vmid – stable across migrations)
// -----------------------------------------------------------------------------

/// Favorite vmids in the order the user arranged them.
final favoritesProvider = NotifierProvider<FavoritesController, List<int>>(FavoritesController.new);

class FavoritesController extends Notifier<List<int>> {
  static const demoDefaults = [100, 101, 103, 106];
  String? _serverId;

  @override
  List<int> build() {
    final server = ref.watch(activeServerProvider);
    _serverId = server?.id;
    if (server == null) return const [];
    final raw = ref.read(keyValueStoreProvider).getString('favorites.${server.id}');
    if (raw == null) return server.isDemo ? demoDefaults : const [];
    try {
      final seen = <int>{};
      // v0.1 stored a sorted set; the order is kept as the initial order.
      return [
        for (final v in jsonDecode(raw) as List<dynamic>)
          if (v is int && seen.add(v)) v,
      ];
    } on Object {
      return const [];
    }
  }

  Future<void> toggle(int vmid) {
    final next = [...state];
    if (!next.remove(vmid)) next.add(vmid);
    return _save(next);
  }

  Future<void> remove(int vmid) async {
    if (state.contains(vmid)) await _save([...state]..remove(vmid));
  }

  /// Moves an entry like [ReorderableListView.onReorderItem] (new index
  /// already adjusted for the removed item).
  Future<void> move(int from, int to) async {
    if (from < 0 || from >= state.length) return;
    final next = [...state];
    final item = next.removeAt(from);
    next.insert(to.clamp(0, next.length), item);
    await _save(next);
  }

  /// Replaces the order with [ordered] (unknown ids are ignored).
  Future<void> reorder(List<int> ordered) => _save([
    for (final v in ordered)
      if (state.contains(v)) v,
    for (final v in state)
      if (!ordered.contains(v)) v,
  ]);

  Future<void> _save(List<int> next) async {
    final id = _serverId;
    if (id == null) return;
    state = List.unmodifiable(next);
    await ref.read(keyValueStoreProvider).setString('favorites.$id', jsonEncode(next));
  }
}

// -----------------------------------------------------------------------------
// Actions
// -----------------------------------------------------------------------------

/// vmid → running action, for inline progress indicators.
final pendingActionsProvider = NotifierProvider<PendingActionsController, Map<int, String>>(
  PendingActionsController.new,
);

class PendingActionsController extends Notifier<Map<int, String>> {
  @override
  Map<int, String> build() {
    ref.watch(activeServerProvider);
    return const {};
  }

  void start(int vmid, String action) => state = {...state, vmid: action};
  void finish(int vmid) => state = {...state}..remove(vmid);
}

/// Runs a power action as a tracked task. Takes the [ProviderContainer] (not a
/// WidgetRef) because it outlives the widget that started it.
Future<TaskStatus> runPowerAction(ProviderContainer container, Guest guest, PowerAction action) =>
    _runTracked(container, guest, action.name, (repo) => repo.powerAction(guest.ref, action));

Future<TaskStatus> _runTracked(
  ProviderContainer container,
  Guest guest,
  String label,
  Future<String> Function(ProxmoxRepository repo) start,
) async {
  final repo = container.read(repositoryProvider);
  final pending = container.read(pendingActionsProvider.notifier);
  pending.start(guest.vmid, label);
  try {
    final upid = await start(repo);
    return await waitForTask(repo, guest.node, upid);
  } finally {
    pending.finish(guest.vmid);
    container
      ..invalidate(overviewProvider)
      ..invalidate(guestDetailsProvider(guest.vmid))
      ..invalidate(guestTasksProvider(guest.ref))
      ..invalidate(guestBackupsProvider(guest.ref))
      ..invalidate(recentTasksProvider);
  }
}

/// Whether [profile] may open a text console for [guest] (LXC, or nodes).
bool supportsTextConsole(Guest guest) => guest.type == GuestType.lxc && guest.isRunning;

extension ServerProfileX on ServerProfile {
  String get displayName => name.isNotEmpty ? name : endpoint.display;
}
