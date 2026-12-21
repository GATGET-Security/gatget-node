import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// One option of a [ChoiceSegments] selector.
class Choice<T> {
  const Choice(this.value, this.label, {this.icon, this.enabled = true});
  final T value;
  final String label;
  final IconData? icon;
  final bool enabled;
}

/// Single-choice selector that looks like a [SegmentedButton] when every label
/// fits on one line, and falls back to a wrapping row of [ChoiceChip]s on
/// narrow phones or with a large system font.
///
/// A plain [SegmentedButton] gives every segment the same width and wraps
/// labels mid-word when space runs out ("SLAA / C"). This widget measures the
/// labels with the current text scaler first, so labels are never broken.
class ChoiceSegments<T> extends StatelessWidget {
  const ChoiceSegments({
    super.key,
    required this.choices,
    required this.selected,
    required this.onChanged,
    this.showSelectedIcon = true,
  });

  final List<Choice<T>> choices;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool showSelectedIcon;

  /// Horizontal space a segment needs besides its label: padding and border.
  static const double _segmentChrome = 26;

  /// Extra width of an icon or the check mark of the selected segment.
  static const double _icon = 26;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final style = Theme.of(context).textTheme.labelLarge;
      final scaler = MediaQuery.textScalerOf(context);
      final direction = Directionality.of(context);

      // Segments share one width, so the widest one decides. The check mark is
      // counted for every segment: picking another option must not make the
      // layout jump between segments and chips.
      double widest({required bool check}) {
        var result = 0.0;
        for (final c in choices) {
          final painter = TextPainter(
            text: TextSpan(text: c.label, style: style),
            textDirection: direction,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final icon = c.icon != null || check ? _icon : 0;
          result = math.max(result, painter.width + _segmentChrome + icon);
          painter.dispose();
        }
        return result;
      }

      bool fits({required bool check}) =>
          !constraints.maxWidth.isFinite || widest(check: check) * choices.length <= constraints.maxWidth;

      // 1. Segments with check mark, 2. segments without it (the filled
      // segment still marks the choice), 3. wrapping chips.
      final bool? check = showSelectedIcon && fits(check: true)
          ? true
          : fits(check: false)
          ? false
          : null;
      if (check != null) {
        return SizedBox(
          width: constraints.maxWidth.isFinite ? constraints.maxWidth : null,
          child: SegmentedButton<T>(
            showSelectedIcon: check,
            segments: [
              for (final c in choices)
                ButtonSegment<T>(
                  value: c.value,
                  enabled: c.enabled,
                  icon: c.icon == null ? null : Icon(c.icon, size: 18),
                  label: Text(c.label, maxLines: 1, softWrap: false),
                ),
            ],
            selected: {selected},
            onSelectionChanged: (s) => onChanged(s.first),
          ),
        );
      }
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final c in choices)
            ChoiceChip(
              avatar: c.icon == null || (showSelectedIcon && c.value == selected) ? null : Icon(c.icon, size: 18),
              label: Text(c.label),
              selected: c.value == selected,
              showCheckmark: showSelectedIcon,
              onSelected: c.enabled ? (_) => onChanged(c.value) : null,
            ),
        ],
      );
    },
  );
}
