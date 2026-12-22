import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/data/live/console_exec.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';

import '../../helpers/fake_terminal.dart';

const quick = Duration(milliseconds: 300);
Matcher ssh([String? detail]) => throwsA(isA<SshException>().having((e) => e.detail, 'detail', detail ?? anything));

void main() {
  test('runs commands one after another', () async {
    final t = FakeTerminal(onRequest: (t, command, input) => t.answer('$command|$input'));
    final exec = await ConsoleExec.open(t, probeInterval: quick);
    final both = await Future.wait([exec.run('a', input: '1' * 9000), exec.run('b', input: '2')]);
    expect(both[0].stdout, 'a|${'1' * 9000}');
    expect(both[1].stdout, 'b|2');
    expect(both[1].exitCode, 0);
    await exec.close();
    expect(t.closed, isTrue);
  });

  test('without an answering shell only the harmless probe was typed', () async {
    final t = FakeTerminal(shell: false);
    await expectLater(ConsoleExec.open(t, probes: 2, probeInterval: quick), ssh(ConsoleExec.noShell));
    expect(t.typed.where((s) => s.contains('exec')), isEmpty);
    expect(t.closed, isTrue);
  });

  test('nothing is typed into a login or password prompt', () async {
    for (final prompt in ['pve login: ', 'Password: ']) {
      final t = FakeTerminal(greeting: prompt);
      await expectLater(ConsoleExec.open(t, probeInterval: quick), ssh(ConsoleExec.noShell));
      expect(t.typed, isEmpty, reason: prompt);
    }
  });

  test('a lost connection, a damaged answer or a timeout end the session', () async {
    final faults = <void Function(FakeTerminal)>[
      (t) => t.drop(),
      (t) => t.send('${t.word} o a b c\n'),
      (t) => t.send('${t.word} x\n'),
      (_) {},
    ];
    for (final fault in faults) {
      final t = FakeTerminal(onRequest: (t, _, _) => fault(t));
      final exec = await ConsoleExec.open(t, probeInterval: quick);
      await expectLater(exec.run('a', input: '', timeout: quick), ssh());
      expect(exec.isClosed, isTrue);
      await expectLater(exec.run('a', input: ''), ssh('connection lost'));
    }
  });
}
