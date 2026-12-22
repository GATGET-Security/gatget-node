import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/features/terminal/paste.dart';
import 'package:gatget_node/features/terminal/terminal_sessions.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';
import '../widget/management_flows_test.dart' show settle;

void main() {
  test('a single line is not run by its own line break', () {
    expect(PastedText('reboot\n').keys, 'reboot');
    expect(PastedText('\r\nreboot\r\n\r\n').keys, 'reboot');
    expect(PastedText('reboot\n').needsConfirmation, isFalse);
    expect(PastedText('\n\n').isEmpty, isTrue);
  });

  test('several lines need a look, and Return is sent for each break', () {
    final t = PastedText('a\r\nb\nc\r');
    expect(t.needsConfirmation, isTrue);
    expect(t.lines, ['a', 'b', 'c']);
    expect(t.keys, 'a\rb\rc\r');
    expect(PastedText('a\n\tb').keys, 'a\r\tb');
  });

  test('nothing invisible gets through', () {
    // Ends the bracketed paste, runs the line (Ctrl+O), hides text.
    expect(PastedText('ls\x1b[201~\x0f\x03').keys, 'ls');
    expect(PastedText('echo \u202eevil\u200b').keys, 'echo evil');
    expect(PastedText('a\x9b201~').keys, 'a201~');
    expect(PastedText('grüße 你好 🙂').keys, 'grüße 你好 🙂');
  });

  testWidgets('Ctrl+V and the clipboard of the keyboard ask like the button does', (tester) async {
    var clipboard = 'rm -rf a\nrm -rf b\n';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData' ? {'text': clipboard} : null,
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final app = await pumpApp(tester, prefs: {'settings': '{"lang":"en","refresh":0}'});
    await app.read(serversProvider.notifier).addDemo();
    await settle(tester);
    await tester.tap(find.text('Terminal').last);
    await settle(tester);
    await tester.tap(find.text('Shell on pve'));
    await settle(tester);
    final tab = app.read(terminalSessionsProvider).active!;
    String screen() => tab.terminal.buffer.getText();

    Future<void> ctrlV() async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await settle(tester, steps: 4);
    }

    await ctrlV();
    expect(find.text('Paste 2 lines?'), findsOneWidget);
    expect(find.text('rm -rf b'), findsOneWidget);
    expect(screen(), isNot(contains('rm -rf')));
    await tester.tap(find.text('Cancel'));
    await settle(tester, steps: 4);
    expect(screen(), isNot(contains('rm -rf')));

    // As the input method of the phone delivers it.
    tab.terminal.textInput('rm -rf a\nrm -rf b\n');
    await settle(tester, steps: 4);
    expect(find.text('Paste 2 lines?'), findsOneWidget);
    expect(screen(), isNot(contains('rm -rf')));
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await settle(tester, steps: 4);

    clipboard = 'uptime\n';
    await ctrlV();
    expect(find.byType(AlertDialog), findsNothing);
    expect(screen().trimRight(), endsWith('uptime'), reason: 'typed, not run');

    // All lines can be read, however many there are.
    clipboard = [for (var i = 1; i <= 300; i++) 'line $i'].join('\n');
    await ctrlV();
    expect(find.text('Paste 300 lines?'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('line 300'),
      400,
      scrollable: find.descendant(of: find.byType(AlertDialog), matching: find.byType(Scrollable)),
    );
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
  });
}
