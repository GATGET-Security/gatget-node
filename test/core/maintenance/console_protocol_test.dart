import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';

void main() {
  const word = '0123456789abcdef';
  final p = ConsoleProtocol(word);

  test('the echo of the typed line is not an answer', () {
    final echo = p.probe.replaceAll('\r', '');
    expect(p.answersProbe(echo), isFalse);
    expect(p.answersProbe('root@pve:~# $echo'), isFalse);
    expect(p.answersProbe('\x1b[?2004l\r$word\r'), isTrue);
    expect(p.answersProbe('x $word'), isFalse);
    expect(p.isReady(p.loader), isFalse);
    expect(p.isReady('$word r'), isTrue);
  });

  test('typed lines fit a plain terminal line and every login shell', () {
    for (final line in [p.probe, p.loader]) {
      expect(line.length, lessThan(4000));
      expect(line, isNot(contains('!')));
      expect(line, isNot(contains(r"\'")));
      expect(line.indexOf('\r'), line.length - 1);
      expect(line, startsWith(' '), reason: 'kept out of the shell history where configured');
    }
    expect("'".allMatches(p.loader).length, 2);
  });

  test('a request carries only plain characters whatever the input is', () {
    final r = p.request('/bin/sh -s', "echo 'ü' \x03\x04 \$(reboot)\n");
    expect(r, matches(RegExp(r'^\d+ [0-9a-f]{64}\n[A-Za-z0-9+/=]+$')));
    expect(() => p.request('a\nb', ''), throwsArgumentError);
    expect(() => ConsoleProtocol('x; reboot'), throwsArgumentError);
  });

  String b64(String s) => base64.encode(utf8.encode(s));

  test('answers are read back and foreign lines ignored', () {
    final a = ConsoleAnswer(p);
    final out = b64('hello\nworld\n0');
    for (final line in [
      'Broadcast message from root@pve',
      '$word o      1\t$out',
      '',
      '$word o      2\t.',
      '$word e ${b64('warn')}',
    ]) {
      a.add(line);
    }
    expect(a.isComplete, isFalse);
    a.add('$word z');
    expect(a.isComplete, isTrue);
    expect(a.result, (stdout: 'hello\nworld', stderr: 'warn', exitCode: 0));
  });

  test('damaged answers are errors, never results', () {
    expect(() => ConsoleAnswer(p).add('$word x'), throwsA(isA<ConsoleRequestDamaged>()));
    expect(() => ConsoleAnswer(p).add('$word o      1\tabcd The system will reboot'), throwsFormatException);
    expect(() => ConsoleAnswer(p).add('$word q abcd'), throwsFormatException);
    expect(() => ConsoleAnswer(p).add('$word o      2\tabcd'), throwsFormatException, reason: 'the first is missing');
    expect(() => ConsoleAnswer(p).add('$word z'), throwsFormatException, reason: 'no end of the output');
    // Something in the middle of a line.
    expect(
      () => ConsoleAnswer(p)
        ..add('$word o      1\t${'a' * 72}')
        ..add('$word o      2\tabcd'),
      throwsFormatException,
    );
    final cut = ConsoleAnswer(p)
      ..add('$word o      1\t${b64('no exit code')}')
      ..add('$word o      2\t.')
      ..add('$word e ')
      ..add('$word z');
    expect(() => cut.result, throwsFormatException);
  });
}
