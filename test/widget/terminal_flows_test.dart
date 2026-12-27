import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/app/ui_state.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/features/terminal/terminal_sessions.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xterm/xterm.dart';

import '../helpers/test_app.dart';
import 'management_flows_test.dart' show settle;

String screenText(TerminalTab tab) => tab.terminal.buffer.getText();

const _lab = ServerProfile(id: 'lab', name: 'Lab', host: 'pve.example.invalid', tokenId: 'root@pam!gatget');

/// Mocked HTTP only: the token sign-in succeeds without any network.
ProxmoxClient _mockClient() => ProxmoxClient(
  endpoint: _lab.endpoint,
  httpClient: MockClient((_) async => http.Response('{"data":{"version":"8.4.1","release":"8.4"}}', 200)),
);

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

  testWidgets('what the terminal opens is explained behind the question mark', (tester) async {
    final app = await pumpApp(tester, prefs: {'settings': '{"lang":"en","refresh":0}'});
    await app.read(serversProvider.notifier).addDemo();
    app.read(routerProvider).go(Routes.terminal);
    await settle(tester);
    final text = find.textContaining('Open a shell on a node');
    expect(text, findsNothing);
    final help = find.byTooltip('About the terminal');
    final button = find.ancestor(of: help, matching: find.byType(IconButton));
    expect(tester.getSize(button).shortestSide, greaterThanOrEqualTo(48));
    await tester.tap(help);
    await settle(tester);
    expect(text, findsOneWidget);
    await systemBack(tester);
    await settle(tester);
    // An open session needs the room for its own actions.
    await tester.tap(find.text('Shell on pve'));
    await settle(tester);
    expect(help, findsNothing);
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

  testWidgets('the demo mode lists only the simulated SSH host', (tester) async {
    const real = SshHost(id: 'r1', name: 'Real box', host: 'box.example.invalid', username: 'root');
    final container = await pumpApp(
      tester,
      prefs: {
        'ssh.hosts': SshHost.encodeList([real]),
      },
    );
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    await tester.tap(find.text('Terminal').last);
    await settle(tester);

    expect(container.read(sshHostsProvider).map((h) => h.id), SshHost.demoHosts.map((h) => h.id));
    await tester.scrollUntilVisible(
      find.text('Demo mode: simulated host only'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Real box'), findsNothing);
    expect(find.text('Add SSH host'), findsNothing);
    await expectLater(container.read(sshConnectorProvider).open(real, prompter: null), throwsA(isA<SshException>()));
    await unmountApp(tester);
  });

  testWidgets('adding an SSH host keeps the password out of the preferences', (tester) async {
    final container = await pumpApp(
      tester,
      prefs: {
        'servers': ServerProfile.encodeList([_lab]),
        'servers.active': _lab.id,
      },
      connector: FakeConnector(client: _mockClient()),
    );
    await container.read(boundSecretsProvider).write(_lab.secretKey, _lab.credentialBinding, 'not-a-real-token');
    await container.read(sessionProvider.notifier).reconnect();
    await settle(tester);
    expect(container.read(sessionProvider), isA<SessionConnected>());
    await tester.tap(find.text('Terminal').last);
    await settle(tester);

    await tester.scrollUntilVisible(find.text('Add SSH host'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Add SSH host'));
    await settle(tester, steps: 4);
    await tester.tap(find.text('SSH server (manual)'));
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
    expect(
      await container.read(boundSecretsProvider).read(host.secretKey('password'), host.credentialBinding),
      'not-a-real-password',
    );

    // Deleting the host removes its secrets as well.
    await container.read(sshHostsProvider.notifier).remove(host.id);
    expect(await container.read(secretStoreProvider).read(host.secretKey('password')), isNull);
    // The attempt to connect to it ends.
    await tester.pump(const Duration(seconds: 30));
    await unmountApp(tester);
  });

  testWidgets('a silent container console gets an explanation instead of an error', (tester) async {
    final container = await pumpApp(tester, prefs: {}, size: const Size(360, 640));
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    container.read(routerProvider).go('${Routes.terminal}?target=guest:100');
    await settle(tester);
    final tab = container.read(terminalSessionsProvider).active!;
    expect(tab.session, isNotNull);
    expect(screenText(tab).trim(), isEmpty, reason: 'only a cursor, like the real file server');

    await tester.pump(quietConsoleDelay);
    await settle(tester, steps: 4);
    expect(find.text('Connected – no output yet'), findsOneWidget);
    expect(find.textContaining('Press Enter to display it'), findsOneWidget);
    // Read from the container configuration (Proxmox defaults in the demo).
    expect(find.text('Console mode: tty · tty: 2 · console: 1'), findsOneWidget);
    expect(find.textContaining('Something went wrong'), findsNothing);

    // The action stays on screen even on a small phone.
    final view = tester.getRect(find.byType(TerminalView));
    expect(view.contains(tester.getCenter(find.text('Send Enter'))), isTrue);
    await tester.tap(find.text('Send Enter'));
    await settle(tester, steps: 4);
    expect(find.text('Connected – no output yet'), findsNothing);
    expect(screenText(tab), contains('fileserver login:'));
    expect(tab.quiet, isFalse);
    await unmountApp(tester);
  });

  testWidgets('many sessions with long names: the active one stays visible, the bar belongs to the sessions', (
    tester,
  ) async {
    final container = await pumpApp(tester, prefs: {}, size: const Size(320, 568));
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    container.read(routerProvider).go(Routes.terminal);
    await settle(tester);
    final ctrl = container.read(terminalSessionsProvider.notifier);
    for (var i = 0; i < 8; i++) {
      await ctrl.open(const NodeShellTarget('pve'), 'pve-node-with-a-really-long-name-$i', newSession: true);
      await settle(tester, steps: 2);
    }
    await settle(tester, steps: 4);
    final tabs = container.read(terminalSessionsProvider).tabs;
    expect(tabs, hasLength(8));
    final screen = tester.getRect(find.byType(Scaffold).first);

    Rect chipOf(TerminalTab t) => tester.getRect(find.widgetWithText(InputChip, t.title));
    // The newest session is active and scrolled into view.
    expect(screen.contains(chipOf(tabs.last).center), isTrue);
    // Long names are shortened, so a chip never takes the whole width.
    expect(chipOf(tabs.last).width, lessThan(260));
    // No "New" chip in the bar: the + in the app bar opens sessions, and the
    // scrolling session row spans the full width.
    expect(find.widgetWithText(ActionChip, 'New'), findsNothing);
    expect(find.descendant(of: find.byType(AppBar), matching: find.byTooltip('New session')), findsOneWidget);
    final bar = tester.getRect(
      find.ancestor(of: find.widgetWithText(InputChip, tabs.last.title), matching: find.byType(SingleChildScrollView)),
    );
    expect(bar.left, screen.left);
    expect(bar.right, screen.right);
    // Closing a single session still works from its chip.
    await tester.tap(
      find.descendant(of: find.widgetWithText(InputChip, tabs.last.title), matching: find.byTooltip('Close session')),
    );
    await settle(tester, steps: 4);
    expect(container.read(terminalSessionsProvider).tabs, hasLength(7));
    final remaining = container.read(terminalSessionsProvider).tabs;

    // Switching to the first session with one tap scrolls back to it.
    ctrl.activate(remaining.first.key);
    await settle(tester, steps: 4);
    expect(screen.contains(chipOf(remaining.first).center), isTrue);
    await tester.tap(find.widgetWithText(InputChip, remaining.first.title));
    await settle(tester, steps: 2);
    expect(container.read(terminalSessionsProvider).active?.key, remaining.first.key);
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
  });
}
