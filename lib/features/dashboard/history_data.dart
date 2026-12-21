import '../../core/proxmox/proxmox.dart';

/// What the history view shows.
enum HistoryMetric { cpu, memory, network }

/// Latest, average and peak of the real samples of one series.
final class SeriesStats {
  const SeriesStats({required this.latest, required this.average, required this.peak});

  final double latest;
  final double average;
  final double peak;

  /// `null` when the series has no sample at all.
  static SeriesStats? of(Iterable<double?> values) {
    double? latest;
    var sum = 0.0;
    var count = 0;
    var peak = double.negativeInfinity;
    for (final v in values) {
      if (v == null || v.isNaN) continue;
      latest = v;
      sum += v;
      count++;
      if (v > peak) peak = v;
    }
    if (latest == null) return null;
    return SeriesStats(latest: latest, average: sum / count, peak: peak);
  }
}

/// One line of the chart; `null` entries are gaps (no data from Proxmox).
final class HistoryLine {
  const HistoryLine(this.values);
  final List<double?> values;

  bool get hasData => values.any((v) => v != null);
}

/// Extracts the lines of [metric] from [points]. CPU and memory are
/// fractions (0–1), network lines are bytes per second (in, out).
List<HistoryLine> historyLines(List<RrdPoint> points, HistoryMetric metric) => switch (metric) {
  HistoryMetric.cpu => [
    HistoryLine([for (final p in points) p.cpu?.clamp(0, 1).toDouble()]),
  ],
  HistoryMetric.memory => [
    HistoryLine([for (final p in points) p.memFraction]),
  ],
  HistoryMetric.network => [
    HistoryLine([for (final p in points) p.netIn]),
    HistoryLine([for (final p in points) p.netOut]),
  ],
};

/// The typical spacing of the samples (median), which is the averaging
/// period of the Proxmox RRD archive for that timeframe. `null` with fewer
/// than two samples.
Duration? sampleStep(List<RrdPoint> points) {
  if (points.length < 2) return null;
  final gaps = [for (var i = 1; i < points.length; i++) points[i].time.difference(points[i - 1].time)]
    ..removeWhere((d) => d <= Duration.zero);
  if (gaps.isEmpty) return null;
  gaps.sort();
  return gaps[gaps.length ~/ 2];
}

/// Rounds [value] up to a "nice" axis maximum (1, 2, 2.5, 5 × 10ⁿ).
double niceCeiling(double value) {
  if (value <= 0 || value.isNaN || value.isInfinite) return 1;
  var magnitude = 1.0;
  while (magnitude * 10 <= value) {
    magnitude *= 10;
  }
  while (magnitude > value) {
    magnitude /= 10;
  }
  for (final f in const [1.0, 2.0, 2.5, 5.0, 10.0]) {
    if (f * magnitude >= value) return f * magnitude;
  }
  return 10 * magnitude;
}
