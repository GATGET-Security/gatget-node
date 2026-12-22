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
    for (final prompt in [
      'pve login: ',
      'Password: ',
      'Enter passphrase for /root/.ssh/id_ed25519: ',
      '\x1b[1mEnter passphrase for key:\x1b[0m ',
      'Verification code: ',
      'Start the menu? [Y/n] ',
      'Really? ',
      'Press Enter to continue',
      '--More--',
    ]) {
      final t = FakeTerminal(greeting: prompt);
      await expectLater(ConsoleExec.open(t, probeInterval: quick), ssh(ConsoleExec.noShell));
      expect(t.typed, isEmpty, reason: prompt);
    }
  });

  test('prompts of common shells are no questions', () async {
    for (final prompt in ['root@pve:~# ', '[root@pve ~]# ', '\x1b[32m➜\x1b[0m  ~ ', '# ', 'pve% ']) {
      final t = FakeTerminal(greeting: prompt, onRequest: (t, _, _) => t.answer('ok'));
      final exec = await ConsoleExec.open(t, probeInterval: quick);
      expect((await exec.run('a', input: '')).stdout, 'ok', reason: prompt);
      await exec.close();
    }
  });

  test('a missing line is an error, an unfinished foreign line is not', () async {
    final text = 'line of a long answer\n' * 60;
    final whole = FakeTerminal(onRequest: (t, _, _) => t.answerLines(text).forEach((l) => t.send('backup: 3 %$l')));
    final exec = await ConsoleExec.open(whole, probeInterval: quick);
    expect((await exec.run('a', input: '')).stdout, text);
    await exec.close();

    final count = whole.answerLines(text).length;
    for (var missing = 0; missing < count - 1; missing++) {
      final t = FakeTerminal(onRequest: (t, _, _) => (t.answerLines(text)..removeAt(missing)).forEach(t.send));
      final exec = await ConsoleExec.open(t, probeInterval: quick);
      await expectLater(
        exec.run('a', input: '', timeout: quick),
        ssh(),
        reason: 'line $missing of $count',
      );
    }
  });

  test('a command that was never sent is told apart from one without an answer', () async {
    final sent = <String>[];
    final t = FakeTerminal(onRequest: (t, command, _) => sent.add(command));
    final exec = await ConsoleExec.open(t, probeInterval: quick);
    final hanging = exec.run('hangs', input: '', timeout: quick);
    final waiting = exec.run('waits', input: '');
    await Future.wait([
      expectLater(hanging, throwsA(isNot(isA<SshNotSentException>()))),
      expectLater(waiting, throwsA(isA<SshNotSentException>())),
    ]);
    expect(sent, ['hangs']);
  });

  test('a lost connection, a damaged answer or a timeout end the session', () async {
    final faults = <void Function(FakeTerminal)>[
      (t) => t.drop(),
      (t) => t.send('${t.word} o a b c\n${t.word} z\n'),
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
