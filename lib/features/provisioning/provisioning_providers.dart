import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../core/proxmox/proxmox.dart';

typedef StorageQuery = ({String node, String content});
typedef ContentQuery = ({String node, String storage, String content});

/// Storages of a node accepting a content type (`images`, `rootdir`, `iso`,
/// `vztmpl`, `backup`).
final storagesForProvider = FutureProvider.autoDispose.family<List<NodeStorage>, StorageQuery>((ref, q) {
  return ref.watch(repositoryProvider).storagesFor(q.node, q.content);
});

final storageContentProvider = FutureProvider.autoDispose.family<List<StorageContent>, ContentQuery>((ref, q) {
  return ref.watch(repositoryProvider).storageContent(q.node, q.storage, q.content);
});

/// All ISO images or templates of a node, across every storage holding them.
final nodeContentProvider = FutureProvider.autoDispose.family<List<StorageContent>, StorageQuery>((ref, q) async {
  final storages = await ref.watch(storagesForProvider(q).future);
  final lists = await Future.wait([
    for (final s in storages)
      ref.watch(storageContentProvider((node: q.node, storage: s.storage, content: q.content)).future),
  ]);
  return [for (final l in lists) ...l]..sort((a, b) => a.fileName.toLowerCase().compareTo(b.fileName.toLowerCase()));
});

final bridgesProvider = FutureProvider.autoDispose.family<List<NetworkBridge>, String>((ref, node) {
  return ref.watch(repositoryProvider).bridges(node);
});

final appliancesProvider = FutureProvider.autoDispose.family<List<ApplianceTemplate>, String>((ref, node) {
  return ref.watch(repositoryProvider).applianceTemplates(node);
});

final nextVmidProvider = FutureProvider.autoDispose<int>((ref) => ref.watch(repositoryProvider).nextVmid());

/// Online nodes, the one with the most free memory first.
final onlineNodesProvider = Provider.autoDispose<List<NodeSummary>>((ref) {
  final o = ref.watch(overviewProvider).value?.value;
  if (o == null) return const [];
  return o.onlineNodes.toList()..sort((a, b) => (b.maxmem - b.mem).compareTo(a.maxmem - a.mem));
});

/// Refreshes the lists a download or deletion changes.
void invalidateContent(ProviderContainer c) {
  c
    ..invalidate(storageContentProvider)
    ..invalidate(nodeContentProvider)
    ..invalidate(storagesForProvider);
}
