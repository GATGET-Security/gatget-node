import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../core/proxmox/proxmox.dart';

final editableConfigProvider = FutureProvider.autoDispose.family<EditableConfig, GuestRef>((ref, g) {
  return ref.watch(repositoryProvider).editableConfig(g);
});

/// Snapshots, newest first, without the `current` pseudo entry.
final snapshotsProvider = FutureProvider.autoDispose.family<List<GuestSnapshot>, GuestRef>((ref, g) async {
  final list = await ref.watch(repositoryProvider).snapshots(g);
  return list.where((s) => !s.isCurrent).toList()
    ..sort((a, b) => (b.time ?? DateTime(0)).compareTo(a.time ?? DateTime(0)));
});

/// Name of the snapshot the live state is based on, if any.
final currentSnapshotParentProvider = FutureProvider.autoDispose.family<String?, GuestRef>((ref, g) async {
  final list = await ref.watch(repositoryProvider).snapshots(g);
  return list.where((s) => s.isCurrent).firstOrNull?.parent;
});

/// Refreshes everything that shows state of [guest] after a change.
void invalidateGuest(ProviderContainer c, Guest guest) {
  c
    ..invalidate(overviewProvider)
    ..invalidate(guestDetailsProvider(guest.vmid))
    ..invalidate(editableConfigProvider(guest.ref))
    ..invalidate(snapshotsProvider(guest.ref))
    ..invalidate(currentSnapshotParentProvider(guest.ref))
    ..invalidate(guestBackupsProvider(guest.ref))
    ..invalidate(guestTasksProvider(guest.ref));
}
