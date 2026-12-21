import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/updates.dart';
import 'package:gatget_node/data/platform/platform_bridge.dart';
import 'package:gatget_node/features/lock/app_lock.dart';

import '../helpers/test_app.dart';
import '../widget/management_flows_test.dart' show settle;

final class _RecordingBridge extends PlatformBridge {
  final privacy = <bool>[];

  @override
  Future<void> setPrivacyScreen({required bool enabled}) async => privacy.add(enabled);
}

void main() {
  testWidgets('the app lock hides the content from the app switcher', (tester) async {
    final bridge = _RecordingBridge();
    final auth = FakeAuthenticator();
    final container = await pumpApp(
      tester,
      prefs: {'settings': '{"appLock":true,"lockAfter":60}'},
      authenticator: auth,
      overrides: [platformBridgeProvider.overrideWithValue(bridge)],
    );
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    expect(bridge.privacy, [true]);
    // Cold start: locked until unlocked.
    expect(auth.prompts, greaterThanOrEqualTo(1));
    expect(container.read(appLockProvider), isFalse, reason: 'the fake authenticator succeeds');

    // Leaving the app covers the content at once, before the grace period
    // ends and before the system takes its snapshot.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('Homeserver').hitTestable(), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    // Back within the grace period: no lock, content visible again.
    expect(container.read(appLockProvider), isFalse);
    expect(find.text('Homeserver').hitTestable(), findsWidgets);

    await container.read(settingsProvider.notifier).update((s) => s.copyWith(appLock: false));
    await tester.pump();
    expect(bridge.privacy, [true, false]);
    await unmountApp(tester);
  });
}
