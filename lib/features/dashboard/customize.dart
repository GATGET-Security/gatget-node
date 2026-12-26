import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/settings/dashboard_layout.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/widgets/app_sheet.dart';

(IconData, String) _describe(BuildContext context, DashboardCard card) {
  final l = context.l10n;
  return switch (card) {
    DashboardCard.load => (LucideIcons.gauge, l.load),
    DashboardCard.instances => (LucideIcons.layers, l.instances),
    DashboardCard.favorites => (LucideIcons.star, l.favorites),
    DashboardCard.activity => (LucideIcons.history, l.recentActivity),
  };
}

/// Order and visibility of the cards. Changes show at once behind the sheet.
Future<void> showDashboardCustomize(BuildContext context) =>
    showAppSheet<void>(context: context, showDragHandle: true, builder: (_) => const _CustomizeSheet());

class _CustomizeSheet extends ConsumerWidget {
  const _CustomizeSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final layout = ref.watch(settingsProvider.select((s) => s.dashboard));
    void save(DashboardLayout next) {
      Haptics.selection(ref);
      unawaited(ref.read(settingsProvider.notifier).update((s) => s.copyWith(dashboard: next)));
    }

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: ReorderableListView(
          shrinkWrap: true,
          buildDefaultDragHandles: false,
          onReorderStart: (_) => Haptics.selection(ref),
          onReorderItem: (from, to) => save(layout.move(from, to)),
          header: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.dashCustomize, style: context.text.titleLarge),
                const SizedBox(height: 4),
                Text(l.dashCustomizeHint, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
              ],
            ),
          ),
          footer: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: TextButton.icon(
              onPressed: layout.isStandard ? null : () => save(DashboardLayout.standard),
              icon: const Icon(LucideIcons.rotateCcw, size: 18),
              label: Text(l.dashReset),
            ),
          ),
          children: [
            for (final (i, card) in layout.order.indexed)
              _CardRow(
                key: ValueKey(card),
                index: i,
                card: card,
                visible: !layout.hidden.contains(card),
                onUp: i == 0 ? null : () => save(layout.move(i, i - 1)),
                onVisible: (v) => save(layout.show(card, visible: v)),
              ),
          ],
        ),
      ),
    );
  }
}

class _CardRow extends StatelessWidget {
  const _CardRow({
    super.key,
    required this.index,
    required this.card,
    required this.visible,
    required this.onUp,
    required this.onVisible,
  });

  final int index;
  final DashboardCard card;
  final bool visible;
  final VoidCallback? onUp;
  final ValueChanged<bool> onVisible;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (icon, name) = _describe(context, card);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 20, end: 4),
      child: Row(
        children: [
          Icon(icon, size: 21, color: visible ? null : context.colors.textMuted),
          const SizedBox(width: 12),
          // The switch says the name.
          Expanded(
            child: ExcludeSemantics(
              child: Text(
                name,
                style: context.text.bodyLarge?.copyWith(color: visible ? null : context.colors.textMuted),
              ),
            ),
          ),
          // Without dragging, for those who cannot.
          IconButton(
            tooltip: '${l.moveUp}: $name',
            visualDensity: VisualDensity.compact,
            icon: const Icon(LucideIcons.chevronUp),
            onPressed: onUp,
          ),
          Semantics(
            label: l.dashShowCard(name),
            child: Switch(value: visible, onChanged: onVisible),
          ),
          ReorderableDragStartListener(
            index: index,
            child: const Padding(padding: EdgeInsets.fromLTRB(8, 12, 12, 12), child: Icon(LucideIcons.gripVertical)),
          ),
        ],
      ),
    );
  }
}
