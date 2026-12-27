import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/context_ext.dart';
import '../../ui/validation.dart';
import '../../ui/widgets/app_sheet.dart';

/// Titled group of form fields.
class FormSection extends StatelessWidget {
  const FormSection({super.key, this.title, this.hint, required this.children});

  final String? title;
  final String? hint;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 8),
            child: Text(title!, style: context.text.titleSmall),
          ),
        // A single text field would take in the heading and all other text of
        // the section: screen readers would announce, and tap, all of it.
        for (final c in children) c is TextFormField ? Semantics(container: true, child: c) : c,
        if (hint != null)
          Padding(
            padding: const EdgeInsets.only(left: 2, top: 6),
            child: Text(hint!, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
          ),
      ],
    ),
  );
}

/// Integer field with − / + buttons for one-handed adjustments.
class NumberField extends StatelessWidget {
  const NumberField({
    super.key,
    required this.controller,
    required this.label,
    required this.min,
    required this.max,
    this.step = 1,
    this.suffix,
    this.helper,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final int min;
  final int max;
  final int step;
  final String? suffix;
  final String? helper;
  final ValueChanged<int>? onChanged;

  void _add(int delta) {
    final current = int.tryParse(controller.text) ?? min;
    final next = (current + delta).clamp(min, max);
    controller.text = '$next';
    onChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // Its own place for screen readers, see [FormSection].
    return Semantics(
      container: true,
      child: TextFormField(
        controller: controller,
        // Plain digit keypad (no sign, no decimal separator): CPU cores, RAM,
        // swap and disk sizes are whole numbers.
        keyboardType: const TextInputType.numberWithOptions(),
        textInputAction: TextInputAction.done,
        autocorrect: false,
        enableSuggestions: false,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)],
        validator: rangeValidator(context, min, max),
        autovalidateMode: AutovalidateMode.onUserInteraction,
        onChanged: (v) {
          final n = int.tryParse(v);
          if (n != null) onChanged?.call(n);
        },
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          helperMaxLines: 3,
          suffixText: suffix,
          prefixIcon: IconButton(
            tooltip: l.decrease,
            icon: const Icon(LucideIcons.minus, size: 18),
            onPressed: () => _add(-step),
          ),
          suffixIcon: IconButton(
            tooltip: l.increase,
            icon: const Icon(LucideIcons.plus, size: 18),
            onPressed: () => _add(step),
          ),
        ),
      ),
    );
  }
}

/// Row of preset chips that fill a [NumberField] (e.g. RAM sizes).
class PresetChips extends StatelessWidget {
  const PresetChips({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final List<int> values;
  final int? selected;
  final String Function(int) label;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final v in values)
          ChoiceChip(
            visualDensity: VisualDensity.compact,
            label: Text(label(v)),
            selected: v == selected,
            onSelected: (_) => onSelected(v),
          ),
      ],
    ),
  );
}

/// Switch with title and explanation, sized for thumbs.
class SwitchRow extends StatelessWidget {
  const SwitchRow({super.key, required this.title, this.subtitle, required this.value, required this.onChanged});

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 2),
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle!),
    value: value,
    onChanged: onChanged,
  );
}

/// Read-only field that opens a picker (bottom sheet) when tapped.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.icon,
    this.helper,
    this.error,
  });

  final String label;
  final String? value;
  final VoidCallback? onTap;
  final IconData? icon;
  final String? helper;
  final String? error;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: onTap,
    child: InputDecorator(
      isEmpty: value == null,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 3,
        errorText: error,
        prefixIcon: icon == null ? null : Icon(icon, size: 20),
        suffixIcon: const Icon(Icons.expand_more_rounded),
        enabled: onTap != null,
      ),
      child: Text(value ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
    ),
  );
}

/// Label/value line in a summary.
class SummaryRow extends StatelessWidget {
  const SummaryRow(this.label, this.value, {super.key});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(label, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
        ),
        Expanded(
          child: Text(value, style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
        ),
      ],
    ),
  );
}

/// Inline notice (info or warning) inside forms.
class FormNotice extends StatelessWidget {
  const FormNotice({super.key, required this.text, this.warning = false, this.icon});
  final String text;
  final bool warning;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final color = warning ? context.colors.warning : context.theme.colorScheme.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? (warning ? LucideIcons.triangleAlert : LucideIcons.info), size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: context.text.bodySmall?.copyWith(height: 1.35))),
        ],
      ),
    );
  }
}

/// Bottom sheet listing options with a subtitle each; returns the chosen one.
Future<T?> showOptionSheet<T>(
  BuildContext context, {
  required String title,
  required List<T> options,
  required String Function(T) label,
  String Function(T)? subtitle,
  T? selected,
  Widget? footer,
}) => showAppSheet<T>(
  context: context,
  builder: (context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: options.length > 6 ? 0.7 : 0.45,
    maxChildSize: 0.95,
    builder: (context, controller) => ListView(
      controller: controller,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(title, style: context.text.titleLarge),
        ),
        for (final o in options)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            title: Text(label(o)),
            subtitle: subtitle == null ? null : Text(subtitle(o)),
            selected: o == selected,
            trailing: o == selected ? const Icon(Icons.check_rounded) : null,
            onTap: () => Navigator.of(context).pop(o),
          ),
        ?footer,
        const SizedBox(height: 16),
      ],
    ),
  ),
);
