import 'package:material_ui/material_ui.dart';

import '../context_ext.dart';

/// Bottom sheet for picking one of a few options. Returns the picked value or
/// null when dismissed.
Future<T?> showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<(T, String)> options,
  required T selected,
  String? footer,
}) => showModalBottomSheet<T>(
  context: context,
  showDragHandle: true,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (context) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Text(title, style: context.text.titleLarge),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final (value, label) in options)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  title: Text(label),
                  selected: value == selected,
                  trailing: value == selected ? const Icon(Icons.check_rounded) : null,
                  onTap: () => Navigator.of(context).pop(value),
                ),
            ],
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
            child: Text(footer, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
          ),
        const SizedBox(height: 8),
      ],
    ),
  ),
);
