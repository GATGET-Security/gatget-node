import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

Future<void> frames(WidgetTester tester, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('app starts locked when the lock is enabled and unlocks', (tester) async {
    final auth = FakeAuthenticator(succeed: false);
    await pumpApp(tester, prefs: {'settings': '{"appLock":true,"refresh":0}'}, authenticator: auth);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('GATGET Node is locked'), findsOneWidget);
    expect(find.text('Not unlocked. Please try again.'), findsOneWidget);

    auth.succeed = true;
    await tester.tap(find.text('Unlock'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('GATGET Node is locked'), findsNothing);
    expect(find.text('Welcome to GATGET Node'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('enabling the lock requires a successful check', (tester) async {
    final auth = FakeAuthenticator(supported: false);
    final container = await pumpApp(tester, prefs: {'settings': '{"refresh":0}'}, authenticator: auth);
    await container.read(serversProvider.notifier).addDemo();
    await frames(tester);
    await tester.tap(find.byTooltip('Settings').first);
    await frames(tester);

    await tester.scrollUntilVisible(find.text('App lock'), 200);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -100));
    await frames(tester);
    // The lock switch sits in the same row as its title.
    final lockSwitch = find.descendant(
      of: find.ancestor(of: find.text('App lock'), matching: find.byType(InkWell)).first,
      matching: find.byType(Switch),
    );
    await tester.tap(lockSwitch);
    await tester.pump(const Duration(milliseconds: 100));
    expect(container.read(settingsProvider).appLock, isFalse);
    expect(find.text('No screen lock is set up on this device.'), findsOneWidget);

    auth.supported = true;
    await tester.tap(lockSwitch);
    await tester.pump(const Duration(milliseconds: 100));
    expect(container.read(settingsProvider).appLock, isTrue);
    await unmountApp(tester);
  });
}
