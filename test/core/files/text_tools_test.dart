import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/files/files.dart';

void main() {
  group('comparing', () {
    test('finds the shortest way, whatever the texts', () {
      final random = Random(7);
      String some() => [for (var i = random.nextInt(14); i >= 0; i--) 'abc'[random.nextInt(3)]].join('\n');
      for (var i = 0; i < 400; i++) {
        final a = some(), b = some();
        final d = TextDiff.of(a, b);
        expect(d.exact, isTrue);
        String side(DiffKind not) => d.lines.where((l) => l.kind != not).map((l) => l.text).join('\n');
        expect((side(DiffKind.added), side(DiffKind.removed)), (a, b));
        var before = 0, after = 0;
        for (final l in d.lines) {
          if (l.before != null) expect(l.before, ++before);
          if (l.after != null) expect(l.after, ++after);
        }
        expect(d.isEmpty, a == b);
      }
    });

    test('one line of many, and nothing in common', () {
      final a = [for (var i = 0; i < 5000; i++) 'line $i'];
      final d = TextDiff.of(a.join('\n'), ([...a]..[2500] = 'new').join('\n'));
      expect((d.added, d.removed), (1, 1));
      expect(d.brief().length, 3 + 2 + 3 + 2);
      final other = TextDiff.of(a.join('\n'), a.map((l) => 'x$l').join('\n'));
      expect((other.exact, other.added, other.removed), (false, 5000, 5000));
    });
  });

  group('colors', () {
    List<(String, SyntaxKind)> of(Syntax s, String text) {
      final spans = s.spans(text);
      var at = 0;
      for (final p in spans) {
        expect(p.start, greaterThanOrEqualTo(at));
        at = p.end;
      }
      return [for (final p in spans) (text.substring(p.start, p.end), p.kind)];
    }

    test('of the usual files', () {
      expect(of(Syntax.yaml, 'a: "x" # c\n- b: 12\n  on: true'), [
        ('a', SyntaxKind.key),
        ('"x"', SyntaxKind.string),
        (' # c', SyntaxKind.comment),
        ('b', SyntaxKind.key),
        ('12', SyntaxKind.number),
        ('on', SyntaxKind.key),
        ('true', SyntaxKind.keyword),
      ]);
      expect(of(Syntax.ini, '[Unit]\n; c\nAfter=x.target\nN = 3'), [
        ('[Unit]', SyntaxKind.section),
        ('; c', SyntaxKind.comment),
        ('After', SyntaxKind.key),
        ('N', SyntaxKind.key),
        ('3', SyntaxKind.number),
      ]);
      expect(of(Syntax.json, '{"a": ["b", 1.5, null]}'), [
        ('"a"', SyntaxKind.key),
        ('"b"', SyntaxKind.string),
        ('1.5', SyntaxKind.number),
        ('null', SyntaxKind.keyword),
      ]);
      expect(of(Syntax.shell, '#!/bin/sh\nA=1\nif [ "\$A" ]; then echo \$B; fi').map((e) => e.$1), [
        '#!/bin/sh',
        'A',
        '1',
        'if',
        '"\$A"',
        'then',
        '\$B',
        'fi',
      ]);
      expect(of(Syntax.xml, '<a b="c"><!-- d --></a>').map((e) => e.$1), [
        '<a',
        ' b',
        '"c"',
        '>',
        '<!-- d -->',
        '</a',
        '>',
      ]);
    });

    test('by name', () {
      expect(Syntax.of('compose.YAML'), Syntax.yaml);
      expect(Syntax.of('Dockerfile'), Syntax.shell);
      expect(Syntax.of('fstab'), Syntax.ini);
      expect(Syntax.of('run', '#!/bin/bash'), Syntax.shell);
      expect(Syntax.of('notes.txt'), isNull);
    });

    test('a long file does not take long', () {
      final watch = Stopwatch()..start();
      for (final s in Syntax.values) {
        s.spans('key: "value" # x <a b="c"> \$x\n' * 3000);
        s.spans('"' * 20000);
      }
      expect(watch.elapsed, lessThan(const Duration(seconds: 10)));
    });
  });
}
