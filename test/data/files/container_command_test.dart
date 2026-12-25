import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/data/files/container_command.dart';

String build({
  String node = 'pve',
  int vmid = 105,
  Set<String> marks = const {'bc:24:11:00:00:01', 'rootfs=thin:vm-105-disk-0'},
  bool sudo = false,
}) => ContainerCommand.build(node: node, vmid: vmid, marks: marks, sudo: sudo);

void main() {
  test('only checked names, numbers and marks get into the command', () {
    for (final node in ['', '-e', 'a b', r'a$(id)', "a'b", 'a;b', 'a/b', '../x', 'a\nb', 'a' * 65]) {
      expect(() => build(node: node), throwsArgumentError, reason: node);
    }
    for (final id in [-1, 0, 99, 1000000000]) {
      expect(() => build(vmid: id), throwsArgumentError, reason: '$id');
    }
    for (final mark in ['', "a'", 'a b', r'$x', '`id`', 'a;b', 'a\nb', 'a|b', '*', 'a\\', 'a"', 'ä']) {
      expect(() => build(marks: {mark}), throwsArgumentError, reason: mark);
      expect(() => build(marks: {'bc:24:11:00:00:01', mark}), throwsArgumentError, reason: mark);
    }
    expect(() => build(marks: {}), throwsArgumentError);
  });

  test('one line, one quoted program, nothing a shell could read differently', () {
    final c = build(sudo: true);
    expect(c, startsWith('/usr/bin/sudo -n /usr/bin/env -i PATH='));
    expect(build(), startsWith('/usr/bin/env -i PATH='));
    expect(c, isNot(contains('\n')));
    expect(c, isNot(contains(r'\')));
    // Anything else would be the history for a C shell, also in quotes.
    expect(RegExp('![^ =]').hasMatch(c), isFalse);
    expect("'".allMatches(c), hasLength(2));
    expect(c, endsWith("' -- pve 105 120 bc:24:11:00:00:01 rootfs=thin:vm-105-disk-0"));
  });

  test('the program is Perl, and refuses before it does anything where there is no such node', () async {
    if (!File('/usr/bin/perl').existsSync() || Directory('/etc/pve').existsSync()) return;
    final r = await Process.run('/bin/sh', ['-c', build()]);
    expect((r.exitCode, r.stdout, r.stderr), (81, '', ''));
    expect(ContainerCommand.problemOf(r.exitCode), ContainerProblem.notHere);
  });

  test('exit codes of others mean nothing', () {
    for (final code in [null, 0, 1, 2, 126, 127, 255]) {
      expect(ContainerCommand.problemOf(code), isNull);
    }
  });
}
