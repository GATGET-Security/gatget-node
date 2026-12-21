import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/ui_state.dart';

import '../helpers/test_app.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('back pops the tab stack, then returns to the overview, then asks before exiting', (tester) async {
    var exits = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') exits++;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    final container = await pumpApp(tester, prefs: {});
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);

    await tester.tap(find.text('Instances').last);
    await settle(tester);
    await tester.tap(find.text('Fileserver'));
    await settle(tester);
    expect(find.text('Resources'), findsOneWidget);

    // 1. Detail → instance list
    await systemBack(tester);
    await settle(tester);
    expect(find.text('Resources'), findsNothing);
    expect(find.text('Home Assistant'), findsOneWidget);

    // 2. Instance list → overview
    await systemBack(tester);
    await settle(tester);
    expect(find.text('Load'), findsOneWidget);
    expect(exits, 0);

    // 3. First back on the overview only warns, the second one exits.
    await systemBack(tester);
    await settle(tester);
    expect(find.text('Press back again to exit'), findsOneWidget);
    expect(exits, 0);
    await systemBack(tester);
    await settle(tester);
    expect(exits, 1);
    await unmountApp(tester);
  });

  testWidgets('filters survive tab switches and dashboard counters set them', (tester) async {
    final container = await pumpApp(tester, prefs: {});
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);

    // Alerts come first on the dashboard; scroll the counters into view.
    for (var i = 0; i < 10 && find.textContaining('stopped').hitTestable().evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
      await tester.pump();
    }
    await tester.tap(find.textContaining('stopped').first);
    await settle(tester);
    expect(container.read(instanceListProvider).state, StateFilter.stopped);
    expect(find.text('Windows 11'), findsOneWidget);
    expect(find.text('Fileserver'), findsNothing);

    await tester.tap(find.text('Storage').last);
    await settle(tester);
    await tester.tap(find.text('Instances').last);
    await settle(tester);
    expect(find.text('Fileserver'), findsNothing);
    expect(find.text('Windows 11'), findsOneWidget);
    await unmountApp(tester);
  });
}
