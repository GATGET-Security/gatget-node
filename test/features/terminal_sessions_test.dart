import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:gatget_node/data/storage/stores.dart';
import 'package:gatget_node/features/terminal/terminal_sessions.dart';

/// Session whose end and connection loss the test controls.
final class FakeSession implements TerminalSession {
  final _out = StreamController<String>.broadcast();
  final _done = Completer<void>();
  final written = StringBuffer();
  bool lost = false;
  int probes = 0;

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

  @override
  Future<void> close() async {
    if (!_done.isCompleted) _done.complete();
    await _out.close();
  }
}

/// Only [openTerminal] is used by the controller.
final class FakeRepo implements ProxmoxRepository {
  final sessions = <FakeSession>[];

  /// Errors thrown by the next [openTerminal] calls, in order.
  final failures = <Object>[];

  @override
  Future<TerminalSession> openTerminal(TerminalTarget target) async {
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

  tearDown(() => container.dispose());

  TerminalTab active() => container.read(terminalSessionsProvider).active!;

  testWidgets('a lost connection reconnects with a new session and says so', (tester) async {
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

  testWidgets('a shell that exits normally is not reopened', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    repo.sessions.first.end(lost: false);
    await tester.pump(const Duration(minutes: 5));
    expect(active().closed, isTrue);
    expect(active().interrupted, isFalse);
    expect(repo.sessions, hasLength(1));
  });

  testWidgets('transient failures back off; network return retries at once', (tester) async {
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

  testWidgets('permanent errors stop retrying and show the error', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    repo.failures.add(const ProxmoxAuthException('expired'));
    repo.sessions.first.end(lost: true);
    await tester.pump();
    await tester.pump(reconnectBackoff[0]);
    await tester.pump();
    expect(active().error, isA<ProxmoxAuthException>());
    expect(active().interrupted, isFalse);
  });

  testWidgets('network changes probe live sessions', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    ctrl.onNetworkChanged(online: true);
    expect(repo.sessions.single.probes, 1);
  });

  testWidgets('inserted commands are never sent with Enter', (tester) async {
    await ctrl.open(const NodeShellTarget('pve'), 'pve');
    ctrl.insert(active(), 'apt update\n');
    final sent = repo.sessions.single.written.toString();
    expect(sent, 'apt update ');
    expect(sent, isNot(contains('\r')));
    expect(sent, isNot(contains('\n')));
  });

  testWidgets('several sessions to the same target', (tester) async {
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
}
