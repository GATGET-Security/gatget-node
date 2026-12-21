import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/features/dashboard/history_data.dart';

void main() {
  final t0 = DateTime(2026, 12, 21, 12);
  RrdPoint at(int minutes, {double? cpu, double? used, double? netIn, double? netOut}) => RrdPoint(
    time: t0.add(Duration(minutes: minutes)),
    cpu: cpu,
    memUsed: used,
    memTotal: used == null ? null : 8,
    netIn: netIn,
    netOut: netOut,
  );

  test('stats use only real samples', () {
    final stats = SeriesStats.of([0.2, null, 0.6, 0.4, null])!;
    expect(stats.latest, 0.4);
    expect(stats.average, closeTo(0.4, 1e-9));
    expect(stats.peak, 0.6);
    expect(SeriesStats.of([null, null]), isNull);
  });

  test('lines keep gaps where Proxmox has no sample', () {
    final points = [at(0, cpu: 0.1, used: 2), at(30), at(60, cpu: 1.4, used: 4, netIn: 10, netOut: 5)];
    final cpu = historyLines(points, HistoryMetric.cpu).single.values;
    expect(cpu, [0.1, null, 1.0], reason: 'clamped to 100 %, gap kept');
    expect(historyLines(points, HistoryMetric.memory).single.values, [0.25, null, 0.5]);
    final net = historyLines(points, HistoryMetric.network);
    expect(net, hasLength(2));
    expect(net.first.values, [null, null, 10]);
    expect(net.last.values, [null, null, 5]);
    expect(historyLines([at(0)], HistoryMetric.cpu).single.hasData, isFalse);
  });

  test('sample step is the median spacing', () {
    expect(sampleStep([at(0)]), isNull);
    expect(sampleStep([at(0), at(30), at(60), at(90), at(300)]), const Duration(minutes: 30));
  });

  test('nice axis maximum', () {
    expect(niceCeiling(0), 1);
    expect(niceCeiling(0.7), 1);
    expect(niceCeiling(1.3), 2);
    expect(niceCeiling(2.2), 2.5);
    expect(niceCeiling(3100), 5000);
    expect(niceCeiling(180000), 200000);
    expect(niceCeiling(1000), 1000);
  });
}
