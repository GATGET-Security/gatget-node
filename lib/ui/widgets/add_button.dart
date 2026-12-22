import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../haptics.dart';

/// The "+" at the bottom right of a list to which the user can add. Lists
/// below it end with [clearance], so the last entry can be scrolled free.
class AddButton extends ConsumerWidget {
  const AddButton({super.key, required this.tooltip, required this.onPressed});
  final String tooltip;
  final VoidCallback onPressed;

  static const clearance = 88.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) => FloatingActionButton(
    // Several tabs have one, and all of them stay alive.
    heroTag: null,
    tooltip: tooltip,
    onPressed: () {
      Haptics.tap(ref);
      onPressed();
    },
    child: const Icon(LucideIcons.plus),
  );
}
