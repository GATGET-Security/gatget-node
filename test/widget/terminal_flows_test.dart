import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/app/ui_state.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/features/terminal/terminal_sessions.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';
import 'management_flows_test.dart' show settle;

String screenText(TerminalTab tab) => tab.terminal.buffer.getText();

void main() {
  testWidgets('demo SSH asks for the host key once and pins it', (tester) async {
    final container = await pumpApp(tester, prefs: {});
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    await tester.tap(find.text('Terminal').last);
    await settle(tester);

    await tester.scrollUntilVisible(find.text('Demo SSH'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Demo SSH'));
    await settle(tester, steps: 4);

    // Unknown key: the user sees type and fingerprint before anything else.
    expect(find.text('Unknown host key'), findsOneWidget);
    expect(find.text(SshConnector.demoHostKey.fingerprint), findsOneWidget);
    await tester.tap(find.text('Trust and connect'));
    await settle(tester);

    final tab = container.read(terminalSessionsProvider).active!;
    expect(tab.session, isNotNull);
    expect(container.read(sshHostsProvider).first.hostKeyFingerprint, SshConnector.demoHostKey.fingerprint);

    // The second session to the same host does not ask again.
    await container.read(terminalSessionsProvider.notifier).duplicate(tab.key);
    await settle(tester);
    expect(find.text('Unknown host key'), findsNothing);
    expect(container.read(terminalSessionsProvider).tabs, hasLength(2));
    await unmountApp(tester);
  });

  testWidgets('a changed host key blocks the connection without asking', (tester) async {
    final container = await pumpApp(tester, prefs: {});
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    await container
        .read(sshHostsProvider.notifier)
        .pin('demo', const SshHostKey(type: 'ssh-ed25519', fingerprint: 'SHA256:previous-key'));
    await tester.tap(find.text('Terminal').last);
    await settle(tester);

    await tester.scrollUntilVisible(find.text('Demo SSH'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Demo SSH'));
    await settle(tester);

    expect(find.text('Unknown host key'), findsNothing);
    expect(find.text('Host key has changed'), findsOneWidget);
    expect(container.read(terminalSessionsProvider).active!.session, isNull);
    // The old pin stays until the user explicitly forgets it.
    expect(container.read(sshHostsProvider).first.hostKeyFingerprint, 'SHA256:previous-key');
    await unmountApp(tester);
  });

  testWidgets('saved commands are typed in but not run; full screen hides the app bar', (tester) async {
    final container = await pumpApp(tester, prefs: {});
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    await tester.tap(find.text('Terminal').last);
    await settle(tester);
    await tester.tap(find.text('Shell on pve'));
    await settle(tester);

    final tab = container.read(terminalSessionsProvider).active!;
    await tester.tap(find.byTooltip('Saved commands'));
    await settle(tester, steps: 4);
    expect(find.text('df -h'), findsOneWidget);
    await tester.tap(find.text('df -h'));
    await settle(tester, steps: 4);

    final text = screenText(tab);
    expect(text, contains('df -h'));
    // `df` output would start with this header; it must not have run.
    expect(text, isNot(contains('Filesystem')));

    await tester.tap(find.byTooltip('Full screen'));
    await settle(tester, steps: 4);
    expect(container.read(terminalFullscreenProvider), isTrue);
    expect(find.byType(AppBar), findsNothing);
    // Back leaves full screen first and keeps the terminal open.
    await systemBack(tester);
    await settle(tester, steps: 4);
    expect(container.read(terminalFullscreenProvider), isFalse);
    expect(find.text('Terminal'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('font size is stored in the settings', (tester) async {
    final container = await pumpApp(tester, prefs: {});
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    await tester.tap(find.text('Terminal').last);
    await settle(tester);
    await tester.tap(find.text('Shell on pve'));
    await settle(tester);

    await tester.tap(find.byTooltip('More'));
    await settle(tester, steps: 4);
    await tester.tap(find.text('Font size'));
    await settle(tester, steps: 4);
    final before = container.read(settingsProvider).terminalFontSize;
    await tester.tap(find.byTooltip('Larger text'));
    await settle(tester, steps: 2);
    expect(container.read(settingsProvider).terminalFontSize, before + 1);
    await unmountApp(tester);
  });

  testWidgets('adding an SSH host keeps the password out of the preferences', (tester) async {
    final container = await pumpApp(tester, prefs: {});
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    await tester.tap(find.text('Terminal').last);
    await settle(tester);

    await tester.scrollUntilVisible(find.text('Add SSH host'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Add SSH host'));
    await settle(tester, steps: 4);

    await tester.enterText(find.widgetWithText(TextFormField, 'Host name or IP address'), 'backup.example.invalid');
    await tester.tap(find.text('Remember password'));
    await settle(tester, steps: 2);
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'not-a-real-password');
    await tester.scrollUntilVisible(find.text('Save'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Save'));
    await settle(tester, steps: 4);

    final host = container.read(sshHostsProvider).singleWhere((h) => !h.demo);
    expect(host.address, 'root@backup.example.invalid');
    expect(host.hostKeyFingerprint, isNull);
    final prefs = container.read(keyValueStoreProvider).getString('ssh.hosts')!;
    expect(prefs, contains('backup.example.invalid'));
    expect(prefs, isNot(contains('not-a-real-password')));
    expect(await container.read(secretStoreProvider).read(host.secretKey('password')), 'not-a-real-password');

    // Deleting the host removes its secrets as well.
    await container.read(sshHostsProvider.notifier).remove(host.id);
    expect(await container.read(secretStoreProvider).read(host.secretKey('password')), isNull);
    await unmountApp(tester);
  });
}
