import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:gatget_node/data/storage/stores.dart';
import 'package:gatget_node/features/terminal/terminal_sessions.dart';
import 'package:xterm/xterm.dart';

/// Session whose end and connection loss the test controls.
final class FakeSession implements TerminalSession {
  final _out = StreamController<String>.broadcast();
  final _done = Completer<void>();
  final written = StringBuffer();
  bool lost = false;
  int probes = 0;

  @override
  bool confirmed = true;

  void emit(String data) => _out.add(data);

  void end({required bool lost}) {
    this.lost = lost;
    _done.complete();
    unawaited(_out.close());
  }

  @override
  Stream<String> get output => _out.stream;

  @override
  Future<void> get done => _done.future;

  @override
  bool get lostConnection => lost;

  @override
  void checkAlive() => probes++;

  @override
  void write(String data) => written.write(data);

  @override
  void resize(int cols, int rows) {}

  bool closedByApp = false;

  @override
  Future<void> close() async {
    closedByApp = true;
    if (!_done.isCompleted) _done.complete();
    await _out.close();
  }
}

/// Only [openTerminal] is used by the controller.
final class FakeRepo implements ProxmoxRepository {
  final sessions = <FakeSession>[];

  /// Errors thrown by the next [openTerminal] calls, in order.
  final failures = <Object>[];

  /// When set, [openTerminal] waits for it (a slow connection).
  Completer<void>? gate;

  @override
  Future<TerminalSession> openTerminal(TerminalTarget target) async {
    await gate?.future;
    if (failures.isNotEmpty) throw failures.removeAt(0);
    final s = FakeSession();
    sessions.add(s);
    return s;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

String screen(TerminalTab tab) => tab.terminal.buffer.getText();

void main() {
  late FakeRepo repo;
  late ProviderContainer container;
  late TerminalSessionsController ctrl;

  setUp(() {
    repo = FakeRepo();
    container = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        repositoryProvider.overrideWithValue(repo),
      ],
    );
    container.listen(terminalSessionsProvider, (_, _) {});
    ctrl = container.read(terminalSessionsProvider.notifier)
      ..reconnectNotice = ((n) => 'RECONNECT $n')
      ..newSessionNotice = 'NEW SESSION';
  });

  // Disposed inside each test, before flutter_test checks for pending timers
  // (closing the sessions cancels their quiet and retry timers).
  void term(String description, Future<void> Function(WidgetTester tester) body) => testWidgets(description, (t) async {
    addTearDown(container.dispose);
    await body(t);
  });

  TerminalTab active() => container.read(terminalSessionsProvider).active!;

  term('a lost connection reconnects with a new session and says so', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    expect(repo.sessions, hasLength(1));
    expect(active().connecting, isFalse);

    repo.sessions.first.end(lost: true);
    await tester.pump();
    expect(active().interrupted, isTrue);
    expect(screen(active()), contains('RECONNECT 1'));

    await tester.pump(reconnectBackoff.first);
    await tester.pump();
    expect(repo.sessions, hasLength(2));
    expect(active().interrupted, isFalse);
    expect(active().session, same(repo.sessions.last));
    expect(screen(active()), contains('NEW SESSION'));
  });

  term('a reconnect never repeats earlier input', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    final first = repo.sessions.first;
    active().terminal.textInput('rm -rf /tmp/x');
    active().terminal.keyInput(TerminalKey.enter);
    expect(first.written.toString(), contains('rm -rf /tmp/x'));

    first.end(lost: true);
    await tester.pump();
    // Typed while disconnected: goes nowhere, is not queued.
    active().terminal.textInput('reboot');
    await tester.pump(const Duration(seconds: 2));
    expect(repo.sessions, hasLength(2));
    expect(repo.sessions.last.written.toString(), isEmpty);
    expect(screen(active()), contains('NEW SESSION'));
    container.read(terminalSessionsProvider.notifier).close(active().key);
  });

  term('a console that ends before confirming the login shows an error', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    repo.sessions.first
      ..confirmed = false
      ..end(lost: false);
    await tester.pump(const Duration(seconds: 5));
    expect(repo.sessions, hasLength(1), reason: 'never retried automatically');
    expect(active().error, isA<ProxmoxAuthException>());
    expect(active().closed, isFalse);
  });

  term('a shell that exits normally is not reopened', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    repo.sessions.first.end(lost: false);
    await tester.pump(const Duration(minutes: 5));
    expect(active().closed, isTrue);
    expect(active().interrupted, isFalse);
    expect(repo.sessions, hasLength(1));
  });

  term('transient failures back off; network return retries at once', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    repo.failures.addAll([const ProxmoxConnectionException('down'), const ProxmoxConnectionException('down')]);
    repo.sessions.first.end(lost: true);
    await tester.pump();
    await tester.pump(reconnectBackoff[0]);
    await tester.pump();
    // First retry failed: still waiting, second notice written.
    expect(active().interrupted, isTrue);
    expect(screen(active()), contains('RECONNECT 2'));

    // The network comes back before the 3 s back-off ends.
    ctrl.onNetworkChanged(online: true);
    await tester.pump();
    expect(active().interrupted, isTrue, reason: 'second queued failure');
    ctrl.onNetworkChanged(online: true);
    await tester.pump();
    expect(active().interrupted, isFalse);
    expect(repo.sessions, hasLength(2));
    await tester.pump(const Duration(minutes: 2));
    expect(repo.sessions, hasLength(2), reason: 'no extra timer left running');
  });

  term('permanent errors stop retrying and show the error', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    repo.failures.add(const ProxmoxAuthException('expired'));
    repo.sessions.first.end(lost: true);
    await tester.pump();
    await tester.pump(reconnectBackoff[0]);
    await tester.pump();
    expect(active().error, isA<ProxmoxAuthException>());
    expect(active().interrupted, isFalse);
  });

  term('network changes probe live sessions', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    ctrl.onNetworkChanged(online: true);
    expect(repo.sessions.single.probes, 1);
  });

  term('inserted commands are never sent with Enter', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    ctrl.insert(active(), 'apt update\n');
    final sent = repo.sessions.single.written.toString();
    expect(sent, 'apt update ');
    expect(sent, isNot(contains('\r')));
    expect(sent, isNot(contains('\n')));
  });

  term('several sessions to the same target', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    final first = active().key;
    // Opening the same target again switches to it…
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    expect(container.read(terminalSessionsProvider).tabs, hasLength(1));
    // …while "duplicate" opens an independent second one.
    await ctrl.duplicate(first);
    final tabs = container.read(terminalSessionsProvider).tabs;
    expect(tabs, hasLength(2));
    expect(tabs.last.title, 'pve (2)');
    expect(tabs.map((t) => t.key).toSet(), hasLength(2));
    ctrl.close(tabs.last.key);
    expect(container.read(terminalSessionsProvider).active!.key, first);
  });

  term('after the automatic reconnects run out, the network coming back tries again', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    repo.failures.addAll(List.filled(reconnectBackoff.length, const ProxmoxConnectionException('down')));
    repo.sessions.first.end(lost: true);
    await tester.pump();
    for (final delay in reconnectBackoff) {
      await tester.pump(delay);
      await tester.pump();
    }
    expect(active().gaveUp, isTrue);
    expect(active().closed, isTrue);
    expect(active().interrupted, isFalse);
    expect(repo.sessions, hasLength(1));
    await tester.pump(const Duration(minutes: 10));
    expect(repo.sessions, hasLength(1), reason: 'nothing runs in the background after giving up');

    // Network back (or app resumed): one fresh attempt.
    ctrl.onNetworkChanged(online: true);
    await tester.pump();
    expect(repo.sessions, hasLength(2));
    expect(active().gaveUp, isFalse);
    expect(active().closed, isFalse);
    expect(active().session, same(repo.sessions.last));
  });

  term('a slow, older connect attempt never replaces a newer session', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    repo.gate = Completer<void>();
    repo.sessions.first.end(lost: true);
    await tester.pump();
    await tester.pump(reconnectBackoff.first); // automatic retry, now hanging
    expect(active().connecting, isTrue);
    unawaited(ctrl.reconnect(active().key)); // user taps reconnect meanwhile
    await tester.pump();
    repo.gate!.complete();
    await tester.pump();
    await tester.pump();
    expect(repo.sessions, hasLength(3));
    // The first session ended on its own; of the two late ones only one lives.
    final live = repo.sessions.skip(1).where((s) => !s.closedByApp).toList();
    expect(live, hasLength(1), reason: 'the stale session is closed, not leaked');
    expect(active().session, same(live.single));
    expect(active().connecting, isFalse);
  });

  term('a regular exit is not revived by a network change', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    repo.sessions.first.end(lost: false);
    await tester.pump();
    ctrl.onNetworkChanged(online: true);
    await tester.pump();
    expect(repo.sessions, hasLength(1));
    expect(active().closed, isTrue);
  });

  group('silent console', () {
    term('a confirmed session without output gets a hint, not an error', (tester) async {
      await ctrl.open(const NodeShellTarget('pve'), 'pve');
      // Only cursor/mode escape sequences and a line break: nothing visible.
      repo.sessions.single.emit('\x1b[?1h\x1b=\r\n');
      await tester.pump(quietConsoleDelay - const Duration(milliseconds: 100));
      expect(active().quiet, isFalse);
      await tester.pump(const Duration(milliseconds: 200));
      expect(active().quiet, isTrue);
      expect(active().error, isNull);
      expect(active().closed, isFalse);
      expect(active().interrupted, isFalse);

      // Enter only on request; the hint goes away.
      ctrl.sendEnter(active());
      expect(repo.sessions.single.written.toString(), '\r');
      expect(active().quiet, isFalse);
    });

    term('visible output clears the hint and stops the timer', (tester) async {
      await ctrl.open(const NodeShellTarget('pve'), 'pve');
      await tester.pump(quietConsoleDelay);
      expect(active().quiet, isTrue);
      repo.sessions.single.emit('fileserver login: ');
      await tester.pump();
      expect(active().quiet, isFalse);
      expect(repo.sessions.single.written.toString(), isEmpty, reason: 'nothing sent automatically');
    });

    term('no hint when the console talks right away', (tester) async {
      await ctrl.open(const NodeShellTarget('pve'), 'pve');
      repo.sessions.single.emit('root@pve:~# ');
      await tester.pump(quietConsoleDelay * 2);
      expect(active().quiet, isFalse);
    });

    term('a reconnect starts the quiet timer again; close cancels it', (tester) async {
      await ctrl.open(const NodeShellTarget('pve'), 'pve');
      await tester.pump(quietConsoleDelay);
      expect(active().quiet, isTrue);
      await ctrl.reconnect(active().key);
      expect(active().quiet, isFalse);
      await tester.pump(quietConsoleDelay);
      expect(active().quiet, isTrue);
      ctrl.close(active().key);
      await tester.pump(quietConsoleDelay);
      expect(container.read(terminalSessionsProvider).tabs, isEmpty);
    });
  });
}
