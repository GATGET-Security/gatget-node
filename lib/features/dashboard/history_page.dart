import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/choice_segments.dart';
import 'history_data.dart';

/// Opens the larger history of the cluster's CPU, memory or network load.
Future<void> openHistoryPage(BuildContext context, HistoryMetric metric) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute(builder: (_) => HistoryPage(initialMetric: metric)));

/// CPU, memory and network history from the Proxmox RRD data of the online
/// nodes, for the timeframes Proxmox keeps (hour to year). Shows only what
/// Proxmox returned: missing samples are gaps, nothing is interpolated.
class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key, this.initialMetric = HistoryMetric.cpu});

  final HistoryMetric initialMetric;

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  late HistoryMetric _metric = widget.initialMetric;
  RrdTimeframe _timeframe = RrdTimeframe.hour;
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final data = ref.watch(clusterHistoryProvider(_timeframe));
    final nodes = ref.watch(overviewProvider).value?.value.onlineNodes.map((n) => n.name).toList() ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(l.historyTitle)),
      body: PageList(
        storageKey: 'history',
        onRefresh: () => refreshProvider(ref, clusterHistoryProvider(_timeframe).future),
        children: [
          ChoiceSegments<HistoryMetric>(
            showSelectedIcon: false,
            choices: [
              Choice(HistoryMetric.cpu, l.cpu),
              Choice(HistoryMetric.memory, l.ram),
              Choice(HistoryMetric.network, l.network),
            ],
            selected: _metric,
            onChanged: (m) => setState(() {
              _metric = m;
              _selected = null;
            }),
          ),
          const SizedBox(height: 10),
          ChoiceSegments<RrdTimeframe>(
            showSelectedIcon: false,
            choices: [
              Choice(RrdTimeframe.hour, l.historyHour),
              Choice(RrdTimeframe.day, l.historyDay),
              Choice(RrdTimeframe.week, l.historyWeek),
              Choice(RrdTimeframe.month, l.historyMonth),
              Choice(RrdTimeframe.year, l.historyYear),
            ],
            selected: _timeframe,
            onChanged: (t) => setState(() {
              _timeframe = t;
              _selected = null;
            }),
          ),
          const SizedBox(height: 16),
          data.when(
            skipLoadingOnReload: true,
            loading: () => const SizedBox(height: 280, child: Center(child: CircularProgressIndicator())),
            error: (e, _) => ErrorPanel(error: e, onRetry: () => ref.invalidate(clusterHistoryProvider(_timeframe))),
            data: (points) => _HistoryCard(
              points: points,
              metric: _metric,
              timeframe: _timeframe,
              nodes: nodes,
              selected: _selected != null && _selected! < points.length ? _selected : null,
              onSelect: (i) => setState(() => _selected = i),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.points,
    required this.metric,
    required this.timeframe,
    required this.nodes,
    required this.selected,
    required this.onSelect,
  });

  final List<RrdPoint> points;
  final HistoryMetric metric;
  final RrdTimeframe timeframe;
  final List<String> nodes;
  final int? selected;
  final ValueChanged<int?> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final c = context.colors;
    final lines = historyLines(points, metric);
    final primary = context.theme.colorScheme.primary;
    final colors = [primary, c.success];
    final hasData = lines.any((line) => line.hasData);
    final title = switch (metric) {
      HistoryMetric.cpu => l.historyCpu,
      HistoryMetric.memory => l.historyMemory,
      HistoryMetric.network => l.historyNetwork,
    };

    String format(double v) => metric == HistoryMetric.network ? f.rate(v) : f.percent(v);
    final peak = lines.map((line) => SeriesStats.of(line.values)?.peak ?? 0).fold<double>(0, math.max);
    final maxY = metric == HistoryMetric.network ? niceCeiling(peak) : 1.0;

    final step = sampleStep(points);
    final stepText = step == null ? null : _duration(context, step);

    return SectionCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!hasData)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: EmptyHint(icon: LucideIcons.chartLine, text: l.historyNoData),
            )
          else ...[
            _Readout(points: points, lines: lines, colors: colors, index: selected, metric: metric, format: format),
            const SizedBox(height: 8),
            _HistoryChart(
              lines: lines,
              colors: colors,
              times: [for (final p in points) p.time],
              maxY: maxY,
              timeframe: timeframe,
              formatY: format,
              selected: selected,
              onSelect: onSelect,
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < lines.length; i++)
              if (SeriesStats.of(lines[i].values) case final stats?)
                _StatsRow(
                  label: metric == HistoryMetric.network ? (i == 0 ? l.historyIn : l.historyOut) : null,
                  color: colors[i],
                  stats: stats,
                  format: format,
                ),
          ],
          if (stepText != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                nodes.length == 1 ? l.historySource(nodes.single, stepText) : l.historyClusterSource(stepText),
                style: context.text.bodySmall?.copyWith(color: c.textMuted),
              ),
            ),
        ],
      ),
    );
  }

  static String _duration(BuildContext context, Duration d) {
    final l = context.l10n;
    if (d.inDays >= 1) return l.durationDays(d.inDays);
    if (d.inHours >= 1) return l.durationHours(d.inHours);
    return l.durationMinutes(math.max(1, d.inMinutes));
  }
}

/// Values at the touched sample, or the latest sample.
class _Readout extends StatelessWidget {
  const _Readout({
    required this.points,
    required this.lines,
    required this.colors,
    required this.index,
    required this.metric,
    required this.format,
  });

  final List<RrdPoint> points;
  final List<HistoryLine> lines;
  final List<Color> colors;
  final int? index;
  final HistoryMetric metric;
  final String Function(double) format;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    // The touched sample, else the newest one with data.
    var i = index;
    if (i == null) {
      for (var k = points.length - 1; k >= 0; k--) {
        if (lines.any((line) => line.values[k] != null)) {
          i = k;
          break;
        }
      }
    }
    if (i == null) return const SizedBox.shrink();
    final point = points[i];
    final values = <Widget>[];
    for (var n = 0; n < lines.length; n++) {
      final v = lines[n].values[i];
      final label = metric == HistoryMetric.network ? (n == 0 ? '↓ ' : '↑ ') : '';
      values.add(
        Text(
          v == null ? '$label–' : '$label${format(v)}',
          style: context.text.titleMedium?.copyWith(
            color: colors[n],
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    }
    final memory = metric == HistoryMetric.memory && point.memUsed != null && point.memTotal != null
        ? l.historyMemoryOf(f.bytes(point.memUsed!), f.bytes(point.memTotal!))
        : null;
    return Wrap(
      spacing: 12,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ...values,
        if (memory != null) Text(memory, style: context.text.bodyMedium),
        Text(
          '${index == null ? '${l.historyLatest} · ' : ''}${f.dateTime(point.time)}',
          style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
        ),
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.label, required this.color, required this.stats, required this.format});

  final String? label;
  final Color color;
  final SeriesStats stats;
  final String Function(double) format;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final muted = context.text.bodySmall?.copyWith(color: context.colors.textMuted);
    Widget cell(String name, double v) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: muted, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(
            format(v),
            style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Text(label!, style: context.text.labelLarge),
                ],
              ),
            ),
          Row(
            children: [
              cell(l.historyLatest, stats.latest),
              cell(l.historyAverage, stats.average),
              cell(l.historyPeak, stats.peak),
            ],
          ),
        ],
      ),
    );
  }
}

/// Line chart with gaps for missing samples, a y-axis from zero and a
/// touch readout (tap or drag to select a sample).
class _HistoryChart extends StatelessWidget {
  const _HistoryChart({
    required this.lines,
    required this.colors,
    required this.times,
    required this.maxY,
    required this.timeframe,
    required this.formatY,
    required this.selected,
    required this.onSelect,
  });

  final List<HistoryLine> lines;
  final List<Color> colors;
  final List<DateTime> times;
  final double maxY;
  final RrdTimeframe timeframe;
  final String Function(double) formatY;
  final int? selected;
  final ValueChanged<int?> onSelect;

  static const _height = 200.0;

  String _timeLabel(BuildContext context, DateTime t) {
    final f = context.fmt;
    return switch (timeframe) {
      RrdTimeframe.hour || RrdTimeframe.day => f.time(t),
      RrdTimeframe.week => '${f.shortDate(t)} ${f.time(t)}',
      RrdTimeframe.month || RrdTimeframe.year => f.date(t),
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = context.text.bodySmall?.copyWith(color: c.textMuted, fontSize: 11);
    return Semantics(
      label: '${formatY(0)} – ${formatY(maxY)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              void pick(double dx) {
                if (times.length < 2) return;
                final x = (dx / constraints.maxWidth).clamp(0.0, 1.0);
                onSelect((x * (times.length - 1)).round());
              }

              return GestureDetector(
                key: const ValueKey('history-chart'),
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => pick(d.localPosition.dx),
                onHorizontalDragStart: (d) => pick(d.localPosition.dx),
                onHorizontalDragUpdate: (d) => pick(d.localPosition.dx),
                onLongPress: () => onSelect(null),
                child: CustomPaint(
                  size: Size(constraints.maxWidth, _height),
                  painter: _ChartPainter(
                    lines: lines,
                    colors: colors,
                    maxY: maxY,
                    grid: c.cardBorder,
                    selected: selected,
                    labelStyle: style,
                    labels: [formatY(maxY), formatY(maxY / 2)],
                    textScaler: MediaQuery.textScalerOf(context),
                  ),
                ),
              );
            },
          ),
          if (times.length >= 2)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Expanded(child: Text(_timeLabel(context, times.first), style: style)),
                  Text(_timeLabel(context, times.last), style: style, textAlign: TextAlign.end),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.lines,
    required this.colors,
    required this.maxY,
    required this.grid,
    required this.selected,
    required this.labelStyle,
    required this.labels,
    required this.textScaler,
  });

  final List<HistoryLine> lines;
  final List<Color> colors;
  final double maxY;
  final Color grid;
  final int? selected;
  final TextStyle? labelStyle;
  final List<String> labels;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    // Grid at 100 %, 50 % and 0 % of the axis, labels above the lines.
    for (var i = 0; i < 3; i++) {
      final y = size.height * i / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      if (i < labels.length) {
        final painter = TextPainter(
          text: TextSpan(text: labels[i], style: labelStyle),
          textDirection: TextDirection.ltr,
          textScaler: textScaler,
        )..layout();
        painter.paint(canvas, Offset(2, y + 2));
        painter.dispose();
      }
    }
    final count = lines.isEmpty ? 0 : lines.first.values.length;
    if (count < 2) return;
    double dx(int i) => size.width * i / (count - 1);
    double dy(double v) => size.height - (v / maxY).clamp(0.0, 1.0) * size.height;

    for (var n = 0; n < lines.length; n++) {
      final values = lines[n].values;
      final paint = Paint()
        ..color = colors[n % colors.length]
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round;
      final path = Path();
      var open = false;
      for (var i = 0; i < count; i++) {
        final v = values[i];
        if (v == null) {
          open = false; // gap: no data from Proxmox
          continue;
        }
        if (open) {
          path.lineTo(dx(i), dy(v));
        } else {
          path.moveTo(dx(i), dy(v));
          // A lone sample between gaps still shows as a dot.
          final next = i + 1 < count ? values[i + 1] : null;
          if (next == null) canvas.drawCircle(Offset(dx(i), dy(v)), 2, paint..style = PaintingStyle.fill);
          paint.style = PaintingStyle.stroke;
          open = true;
        }
      }
      canvas.drawPath(path, paint);
    }

    final s = selected;
    if (s != null && s < count) {
      final x = dx(s);
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        Paint()
          ..color = grid.withValues(alpha: 1)
          ..strokeWidth = 1.5,
      );
      for (var n = 0; n < lines.length; n++) {
        final v = lines[n].values[s];
        if (v != null) canvas.drawCircle(Offset(x, dy(v)), 4, Paint()..color = colors[n % colors.length]);
      }
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.lines != lines || old.selected != selected || old.maxY != maxY || old.colors != colors || old.grid != grid;
}
