import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/alerts.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/features/dashboard/history_page.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';
import 'management_flows_test.dart' show settle;

void main() {
  testWidgets('alerts fold into a summary that keeps count and urgency; the choice is kept', (tester) async {
    final container = await pumpApp(tester, prefs: {}, size: const Size(360, 800));
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);

    final alerts = container.read(alertsProvider);
    expect(alerts, isNotEmpty, reason: 'the demo homelab has a few problems');
    final sorted = [...alerts]..sort(compareAlerts);
    expect(alerts.map((a) => a.id), sorted.map((a) => a.id), reason: 'most urgent first');

    final summary = find.bySemanticsLabel(RegExp('alert|notice|warning|critical', caseSensitive: false));
    expect(summary, findsWidgets);
    final firstAlertCount = find.byType(ListTile).evaluate().length;
    expect(firstAlertCount, greaterThanOrEqualTo(alerts.length));

    // Fold: the rows go, the summary with count and severity stays.
    await tester.tap(find.byIcon(Icons.expand_more_rounded));
    await settle(tester, steps: 4);
    expect(container.read(settingsProvider).alertsCollapsed, isTrue);
    expect(find.byType(ListTile).evaluate().length, firstAlertCount - alerts.length);
    final worst = highestSeverity(alerts)!;
    final severityText = switch (worst) {
      AlertSeverity.critical => RegExp(r'\d+ critical'),
      AlertSeverity.warning => RegExp(r'\d+ warnings?'),
      AlertSeverity.info => RegExp(r'\d+ notices?'),
    };
    expect(find.textContaining(severityText, findRichText: true), findsOneWidget);
    expect(find.textContaining('${alerts.length}'), findsWidgets);

    // Unfold again.
    await tester.tap(find.byIcon(Icons.expand_more_rounded));
    await settle(tester, steps: 4);
    expect(container.read(settingsProvider).alertsCollapsed, isFalse);
    await unmountApp(tester);
  });

  testWidgets('CPU, RAM and network open a larger history with Proxmox timeframes', (tester) async {
    final container = await pumpApp(tester, prefs: {}, size: const Size(393, 852));
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);

    await tester.scrollUntilVisible(find.text('CPU').first, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('CPU').first);
    await settle(tester);
    expect(find.byType(HistoryPage), findsOneWidget);
    expect(find.text('CPU usage'), findsOneWidget);
    expect(find.text('Average'), findsOneWidget);
    expect(find.text('Peak'), findsOneWidget);
    expect(find.textContaining('Proxmox RRD data'), findsOneWidget);

    // Other timeframe and metric.
    await tester.tap(find.text('Week'));
    await settle(tester);
    expect(find.textContaining('averaged per'), findsOneWidget);
    await tester.tap(find.text('Network'));
    await settle(tester);
    expect(find.text('Network traffic'), findsOneWidget);
    expect(find.text('In'), findsOneWidget);
    expect(find.text('Out'), findsOneWidget);

    // Touching the chart shows the values of that sample.
    await tester.tap(find.byKey(const ValueKey('history-chart')));
    await settle(tester, steps: 2);
    expect(find.textContaining('Latest ·'), findsNothing);

    await tester.pageBack();
    await settle(tester);
    expect(find.byType(HistoryPage), findsNothing);
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
  });
}
