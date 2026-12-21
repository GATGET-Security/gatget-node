import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/guest_icon.dart';

/// Lets the user drag the favorites into their preferred order.
Future<void> showFavoritesOrderSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (_) => const _FavoritesOrderSheet(),
);

class _FavoritesOrderSheet extends ConsumerWidget {
  const _FavoritesOrderSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final favorites = ref.watch(favoritesProvider);
    final overview = ref.watch(overviewProvider).value?.value;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(l.sortFavorites, style: context.text.titleLarge),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                l.sortFavoritesHint,
                style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
              ),
            ),
            Flexible(
              child: ReorderableListView.builder(
                shrinkWrap: true,
                buildDefaultDragHandles: false,
                itemCount: favorites.length,
                onReorderStart: (_) => Haptics.selection(ref),
                onReorderItem: (from, to) => ref.read(favoritesProvider.notifier).move(from, to),
                itemBuilder: (context, i) {
                  final id = favorites[i];
                  final g = overview?.guestById(id);
                  return ListTile(
                    key: ValueKey(id),
                    leading: g == null ? const Icon(LucideIcons.circleHelp) : GuestIcon(g),
                    title: Text(g?.name ?? 'ID $id', maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: g == null ? Text(l.favoriteMissing) : Text(context.guestCode(g)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: l.moveUp,
                          icon: const Icon(LucideIcons.chevronUp),
                          onPressed: i == 0 ? null : () => ref.read(favoritesProvider.notifier).move(i, i - 1),
                        ),
                        ReorderableDragStartListener(
                          index: i,
                          child: const Padding(padding: EdgeInsets.all(8), child: Icon(LucideIcons.gripVertical)),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
