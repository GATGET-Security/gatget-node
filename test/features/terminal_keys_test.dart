import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:gatget_node/features/terminal/extra_keys.dart';
import 'package:gatget_node/features/terminal/terminal_sessions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xterm/xterm.dart' show TerminalView;

import '../helpers/fonts.dart';
import '../helpers/test_app.dart';
import '../widget/management_flows_test.dart' show settle;

/// Notes what would go to the shell.
class _Recorder implements TerminalSession {
  _Recorder(this.inner);
  final TerminalSession inner;
  final sent = <String>[];

  @override
  Stream<String> get output => inner.output;
  @override
  Future<void> get done => inner.done;
  @override
  void write(String data) => sent.add(data);
  @override
  bool get confirmed => inner.confirmed;
  @override
  bool get lostConnection => inner.lostConnection;
  @override
  void checkAlive() {}
  @override
  void resize(int cols, int rows) {}
  @override
  Future<void> close() => inner.close();
}

void main() {
  setUpAll(() async {
    final fonts = '${flutterRoot()}/bin/cache/artifacts/material_fonts';
    await loadFont('Roboto', [
      for (final w in ['Regular', 'Medium', 'Bold']) '$fonts/Roboto-$w.ttf',
    ]);
  });

  testWidgets('Ctrl, Shift and Alt go together; Ctrl+Shift+A, C and V stay in the app', (tester) async {
    var clipboard = 'uptime';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') return {'text': clipboard};
      if (call.method == 'Clipboard.setData') clipboard = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final app = await pumpApp(tester, prefs: {'settings': '{"lang":"en","refresh":0}'}, size: const Size(393, 851));
    await app.read(serversProvider.notifier).addDemo();
    await settle(tester);
    await tester.tap(find.text('Terminal').last);
    await settle(tester);
    await tester.tap(find.text('Shell on pve'));
    await settle(tester);
    final tab = app.read(terminalSessionsProvider).active!;
    final shell = tab.session = _Recorder(tab.session!);

    Finder key(String label) => find.widgetWithText(KeyButton, label);
    bool active(String label) => tester.widget<KeyButton>(key(label)).selected;
    Future<void> press(List<String> labels) async {
      for (final l in labels) {
        await tester.tap(key(l));
        await tester.pump();
      }
    }

    // Shift is in view where Alt was, Alt one swipe away, the rest in place.
    final edge = tester.getRect(find.byTooltip('Saved commands')).left;
    expect(tester.getRect(key('Shift')).left, tester.getRect(key('Ctrl')).right);
    expect(tester.getRect(key('Shift')).right, lessThanOrEqualTo(edge));
    expect(tester.getRect(key('Alt')).left, tester.getRect(key('Shift')).right);

    expect(tester.getRect(find.byTooltip('Paste')).right, lessThanOrEqualTo(393));

    double shown(String side) => tester
        .widget<AnimatedOpacity>(
          find.ancestor(of: find.byKey(Key('keys-more-$side')), matching: find.byType(AnimatedOpacity)),
        )
        .opacity;
    await tester.pump(const Duration(milliseconds: 200));
    expect((shown('left'), shown('right')), (0, 1));

    // One key each, then the modifier is gone.
    await press(['Shift']);
    expect(active('Shift'), isTrue);
    tab.terminal.textInput('b');
    await tester.pump();
    expect(active('Shift'), isFalse);
    tab.terminal.textInput('b');
    await press(['Shift', 'Tab']);
    await press(['Shift', 'Esc']);
    await press(['Ctrl']);
    tab.terminal.textInput('c');
    await press(['Ctrl', 'Shift']);
    expect((active('Ctrl'), active('Shift')), (true, true));
    tab.terminal.textInput('d');
    await tester.pump();
    expect((active('Ctrl'), active('Shift')), (false, false));
    expect(shell.sent, ['B', 'b', '\x1b[Z', '\x1b', '\x03', '\x04']);
    shell.sent.clear();

    await tester.drag(key('Ctrl'), const Offset(-150, 0));
    await tester.pump(const Duration(seconds: 1));
    expect((shown('left'), shown('right')), (1, 1));
    await press(['Alt', 'Shift']);
    expect((active('Alt'), active('Shift')), (true, true));
    tab.terminal.textInput('f');
    await tester.drag(key('Alt'), const Offset(-2000, 0));
    await tester.pump(const Duration(seconds: 1));
    expect((shown('left'), shown('right')), (1, 0));
    // Shift has no form of its own here: the key still works.
    await tester.drag(key('PgUp'), const Offset(2000, 0));
    await tester.pump(const Duration(seconds: 1));
    expect((shown('left'), shown('right')), (0, 1));
    expect(shell.sent, ['\x1bF']);
    shell.sent.clear();

    // Handled here: nothing of it reaches the shell.
    await press(['Ctrl', 'Shift']);
    tab.terminal.textInput('c');
    await tester.pump();
    expect(clipboard, 'uptime', reason: 'nothing was selected');
    await press(['Ctrl', 'Shift']);
    tab.terminal.textInput('a');
    await tester.pump();
    expect(tab.selection.selection!.begin.y, 0);
    expect(find.byTooltip('Copy'), findsOneWidget);
    await press(['Ctrl', 'Shift']);
    tab.terminal.textInput('C');
    await tester.pump();
    expect(clipboard, contains('root@pve'));
    expect(tab.selection.selection, isNull);
    expect(shell.sent, isEmpty);
    clipboard = 'uptime';
    await press(['Ctrl', 'Shift']);
    tab.terminal.textInput('v');
    await settle(tester, steps: 4);
    expect(shell.sent.join(), contains('uptime'));
    shell.sent.clear();

    // The same from a keyboard that is plugged in.
    Future<void> chord(LogicalKeyboardKey k) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(k);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await settle(tester, steps: 4);
    }

    await chord(LogicalKeyboardKey.keyA);
    expect(tab.selection.selection!.begin.y, 0);
    await chord(LogicalKeyboardKey.keyC);
    expect(clipboard, contains('root@pve'));
    expect(shell.sent, isEmpty);
    clipboard = 'uptime';
    await chord(LogicalKeyboardKey.keyV);
    expect(shell.sent.join(), contains('uptime'));
    await tester.pump(const Duration(seconds: 5));
    await unmountApp(tester);
  });

  testWidgets('full screen has all keys in two rows and keeps session, output and place', (tester) async {
    final app = await pumpApp(tester, prefs: {'settings': '{"lang":"en","refresh":0}'}, size: const Size(393, 851));
    await app.read(serversProvider.notifier).addDemo();
    await settle(tester);
    await tester.tap(find.text('Terminal').last);
    await settle(tester);
    await tester.tap(find.text('Shell on pve'));
    await settle(tester);
    final tab = app.read(terminalSessionsProvider).active!;
    // Long lines wrap differently in the two widths.
    for (var i = 0; i < 200; i++) {
      tab.terminal.write('\r\nline $i ${'x' * 60}');
    }
    await settle(tester, steps: 4);
    final session = tab.session;

    ScrollPosition position() => tester.widget<TerminalView>(find.byType(TerminalView)).scrollController!.position;
    String topLine() {
      final b = tab.terminal.buffer;
      final height = position().maxScrollExtent / (b.height - tab.terminal.viewHeight);
      return b.lines[(position().pixels / height).round()].getText().trim();
    }

    position().jumpTo((position().maxScrollExtent / 2).roundToDouble());
    await tester.pump();
    // Exactly at the start of a line of the output.
    while (!topLine().startsWith('line')) {
      position().jumpTo(position().pixels + 5);
      await tester.pump();
    }
    final before = topLine().split(' ').take(2).join(' ');
    final columns = tab.terminal.viewWidth;

    Future<void> wait() async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tester.tap(find.byTooltip('Full screen'));
    await wait();
    expect(tab.terminal.viewWidth, isNot(columns));
    expect(topLine(), startsWith(before));

    // Everything asked for, and the most used in view without scrolling.
    for (final k in ['Esc', 'Tab', 'Ctrl', 'Shift', 'Alt', 'Home', 'End', 'PgUp', 'PgDn']) {
      final r = tester.getRect(find.text(k));
      expect(r.left, greaterThanOrEqualTo(0), reason: k);
      expect(r.right, lessThanOrEqualTo(393), reason: k);
      expect(find.text(k).hitTestable(), findsOneWidget, reason: k);
    }
    const byTooltip = [
      'Show or hide keyboard', 'Arrow left', 'Arrow up', 'Arrow down', 'Arrow right', //
      'Saved commands', 'Copy', 'Paste', 'Exit full screen',
    ];
    for (final t in byTooltip) {
      expect(find.byTooltip(t).hitTestable(), findsOneWidget, reason: t);
      final size = tester.getSize(find.byTooltip(t));
      expect(size.width >= 38 && size.height >= 40, isTrue, reason: '$t $size');
    }
    expect(tester.getSize(find.byType(ExtraKeys)).height, lessThanOrEqualTo(84));

    await tester.tap(find.text('Ctrl'));
    await tester.tap(find.text('Shift'));
    await tester.pump();
    expect((tab.ctrl, tab.shift, tab.alt), (true, true, false));
    tab.terminal.textInput('a');
    await tester.pump();
    expect(tab.selection.selection, isNotNull);
    expect(tab.ctrl || tab.shift, isFalse);
    tab.selection.clearSelection();

    await tester.tap(find.byTooltip('Exit full screen'));
    await wait();
    expect(topLine(), startsWith(before));
    expect(tab.terminal.viewWidth, columns);
    expect(tab.session, same(session));

    // At the end of the output it stays there.
    position().jumpTo(position().maxScrollExtent);
    await tester.pump();
    await tester.tap(find.byTooltip('Full screen'));
    await wait();
    expect(position().pixels, position().maxScrollExtent);
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
  });
}
