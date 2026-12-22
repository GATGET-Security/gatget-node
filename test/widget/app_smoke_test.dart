import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gatget_node/app/providers.dart';

import '../helpers/test_app.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('first start shows welcome, demo opens dashboard', (tester) async {
    await pumpApp(tester);
    await settle(tester);
    expect(find.text('Welcome to GATGET Node'), findsOneWidget);

    await tester.tap(find.text('Try the demo'));
    await settle(tester);

    expect(find.text('GATGET Node'), findsWidgets);
    expect(find.text('Homeserver'), findsOneWidget);
    expect(find.text('Load'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Favorites'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('Fileserver'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('tabs render with demo data', (tester) async {
    final container = await pumpApp(tester, prefs: {});
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);

    await tester.tap(find.text('Instances').last);
    await settle(tester);
    expect(find.text('Home Assistant'), findsOneWidget);
    expect(find.text('debian-13-cloud'), findsOneWidget);

    await tester.tap(find.text('Fileserver'));
    await settle(tester);
    expect(find.text('Console'), findsOneWidget);
    expect(find.text('Resources'), findsOneWidget);

    await tester.tap(find.text('Hardware'));
    await settle(tester);
    expect(find.text('General'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);

    await tester.tap(find.text('Storage').last);
    await settle(tester);
    expect(find.textContaining('rpool'), findsOneWidget);

    await tester.tap(find.text('Terminal').last);
    await settle(tester);
    expect(find.text('Shell on pve'), findsOneWidget);
    await tester.tap(find.text('Shell on pve'));
    await settle(tester);
    expect(find.text('Esc'), findsOneWidget);

    await tester.tap(find.text('Overview').last);
    await settle(tester);
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    expect(find.text('Manage servers'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Privacy'), 200);
    expect(find.text('Privacy'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('dashboard renders in German and dark mode', (tester) async {
    final container = await pumpApp(tester, prefs: {'settings': '{"theme":"dark","lang":"de","refresh":10}'});
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    expect(find.text('Auslastung'), findsOneWidget);
    expect(find.text('Übersicht'), findsOneWidget);
    await unmountApp(tester);
  });
}
