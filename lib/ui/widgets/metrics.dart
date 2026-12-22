import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../context_ext.dart';

/// Color for a usage fraction: primary normally, warning > 85 %, danger > 95 %.
Color usageColor(BuildContext context, double fraction) {
  if (fraction >= 0.95) return context.colors.danger;
  if (fraction >= 0.85) return context.colors.warning;
  return context.theme.colorScheme.primary;
}

/// Rounded progress bar.
class UsageBar extends StatelessWidget {
  const UsageBar({super.key, required this.fraction, this.height = 8, this.color});

  final double fraction;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final f = fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: context.colors.track),
            FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: f == 0 ? 0 : math.max(f, 0.015),
              child: ColoredBox(color: color ?? usageColor(context, f)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Icon + label + value + bar, optionally with a sparkline (dashboard style).
class MetricRow extends StatelessWidget {
  const MetricRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.fraction,
    this.history,
    this.semanticValue,
    this.onTap,
    this.tapHint,
  });

  final IconData icon;
  final String label;
  final String value;
  final double fraction;

  /// Values in 0–1 for a sparkline; null hides it.
  final List<double>? history;
  final String? semanticValue;

  /// Opens a larger view (e.g. the history); adds a chevron.
  final VoidCallback? onTap;
  final String? tapHint;

  @override
  Widget build(BuildContext context) {
    // Next to another app the window can be narrower than any phone.
    final showSpark = history != null && MediaQuery.sizeOf(context).width >= 300;
    return TappableRow(
      onTap: onTap,
      label: '$label ${semanticValue ?? value}',
      hint: tapHint,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 24, color: context.colors.textMuted),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(label, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
                      ),
                      Text(value, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  UsageBar(fraction: fraction),
                ],
              ),
            ),
            if (showSpark) ...[
              const SizedBox(width: 18),
              SizedBox(
                width: 76,
                height: 34,
                child: history!.length < 2
                    ? null
                    : Sparkline(values: history!, color: context.theme.colorScheme.primary),
              ),
            ],
            if (onTap != null) Icon(Icons.chevron_right_rounded, size: 20, color: context.colors.textMuted),
          ],
        ),
      ),
    );
  }
}

/// A row that reads as one element to screen readers and, with [onTap],
/// as a button with a ripple across the card's width.
class TappableRow extends StatelessWidget {
  const TappableRow({super.key, required this.child, required this.label, this.onTap, this.hint});

  final Widget child;
  final String label;
  final String? hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final semantics = Semantics(label: label, hint: hint, button: onTap != null, excludeSemantics: true, child: child);
    if (onTap == null) return semantics;
    return InkWell(borderRadius: BorderRadius.circular(10), onTap: onTap, child: semantics);
  }
}

/// Minimal line chart with a soft gradient fill.
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, required this.color, this.minRange = 0.04});

  final List<double> values;
  final Color color;

  /// Minimum vertical range, so flat series don't look dramatic.
  final double minRange;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _SparkPainter(values, color, minRange), size: Size.infinite);
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color, this.minRange);

  final List<double> values;
  final Color color;
  final double minRange;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.isEmpty) return;
    var lo = values.reduce(math.min);
    var hi = values.reduce(math.max);
    if (hi - lo < minRange) {
      final mid = (hi + lo) / 2;
      lo = mid - minRange / 2;
      hi = mid + minRange / 2;
    }
    final dx = size.width / (values.length - 1);
    double y(double v) => size.height - ((v - lo) / (hi - lo)) * (size.height - 4) - 2;

    final line = Path()..moveTo(0, y(values.first));
    for (var i = 1; i < values.length; i++) {
      final x0 = (i - 1) * dx;
      final x1 = i * dx;
      final cx = (x0 + x1) / 2;
      line.cubicTo(cx, y(values[i - 1]), cx, y(values[i]), x1, y(values[i]));
    }
    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.color != color || old.values.length != values.length || !_same(old.values, values);

  static bool _same(List<double> a, List<double> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Labeled resource bar used on detail pages: "RAM   420 MiB / 1 GiB".
class ResourceBar extends StatelessWidget {
  const ResourceBar({super.key, required this.icon, required this.label, required this.value, required this.fraction});

  final IconData icon;
  final String label;
  final String value;
  final double fraction;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$label $value',
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 24, color: context.colors.textMuted),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Label left, value right; on narrow screens or with a large
                // system font the value drops to its own line instead of
                // overflowing.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    Text(label, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                    Text(value, style: context.text.bodyMedium),
                  ],
                ),
                const SizedBox(height: 8),
                UsageBar(fraction: fraction),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
