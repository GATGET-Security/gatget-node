import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';

import 'fixtures.dart';

final job = '0123456789abcdef';

String start({String? jobId, String? ident, String? plan, UpdateMode mode = UpdateMode.regular}) =>
    buildStartScript(jobId: jobId ?? job, ident: ident ?? digestA, planDigest: plan ?? digestB, mode: mode);

final scripts = <String, String>{
  'check': buildCheckScript(refresh: false),
  'check-refresh': buildCheckScript(refresh: true, mode: UpdateMode.system),
  'start': start(),
  'status': buildStatusScript(job),
  'changelog': buildChangelogScript('libssl3'),
  'identity': buildIdentityScript(),
  'readiness': buildReadinessScript(),
  'checklist': buildProxmoxChecklistScript(),
  'boot': buildBootScript(),
};

void main() {
  test('parameters are validated, nothing free-form enters a script', () {
    for (final bad in ['', "a'b", r'$(id)', '../../etc', '0123456789ABCDEF', '0123456789abcdef0', 'x; reboot']) {
      expect(() => start(jobId: bad), throwsArgumentError, reason: bad);
      expect(() => buildStatusScript(bad), throwsArgumentError, reason: bad);
      expect(() => start(ident: bad), throwsArgumentError, reason: bad);
      expect(() => start(plan: bad), throwsArgumentError, reason: bad);
    }
    for (final bad in ['', '-y', r'a$(id)', 'a b', "a'", 'a;b', 'a/b', 'a\nb']) {
      expect(() => buildChangelogScript(bad), throwsArgumentError, reason: bad);
    }
    expect(isPackageName('libstdc++6'), isTrue);
    expect(isPackageName('python3.11-minimal'), isTrue);
  });

  test('job ids are random and well-formed', () {
    final ids = {for (var i = 0; i < 50; i++) newJobId()};
    expect(ids, hasLength(50));
    expect(ids.every(isJobId), isTrue);
    expect(isJobId(newJobId(Random(1))), isTrue);
  });

  test('only the restart script restarts, orderly and after its checks', () {
    const boot = '2b29d4ab-9b54-4df6-9087-b0d96b9a6a86-49288';
    for (final bad in ['', 'x; reboot', "1-2'", '1-2\n']) {
      expect(
        () => buildRestartScript(ident: digestA, boot: bad),
        throwsArgumentError,
        reason: bad,
      );
      expect(
        () => buildRestartScript(ident: bad, boot: boot),
        throwsArgumentError,
        reason: bad,
      );
    }
    final s = buildRestartScript(ident: digestA, boot: boot);
    final act = s.indexOf('systemctl reboot');
    for (final check in ['not-root', 'wrong-system', 'other-boot', 'busy']) {
      expect(s.indexOf('kv restart $check'), inExclusiveRange(0, act), reason: check);
    }
    expect(s, isNot(matches(RegExp(r'reboot +-|--force|sysrq|kill -9'))));
  });

  test('no other script reboots, removes locks, forces or edits package sources', () {
    for (final MapEntry(key: name, value: s) in scripts.entries) {
      final code = s.split('\n').where((l) => !l.trimLeft().startsWith('#')).join('\n');
      for (final forbidden in [
        RegExp(r'(^|[;&|]\s*)\s*(reboot|shutdown|poweroff|halt|init 6)\b', multiLine: true),
        RegExp('systemctl +(reboot|restart|stop)'),
        RegExp('--allow-(unauthenticated|downgrades|remove-essential|change-held)'),
        RegExp('--force-yes|--nogpgcheck|--allow-untrusted|trusted=yes'),
        RegExp(r'rm\s+-\w*r'),
        RegExp(r'rm\b.*lock'),
        RegExp(r'(>|sed -i|tee).*/etc/apt'),
        RegExp(r'\beval\b'),
        RegExp('do-release-upgrade( |\$)(?!>)', multiLine: true),
      ]) {
        final hit = forbidden.firstMatch(code)?.group(0);
        // The readiness script only asks whether the upgrader exists.
        if (hit != null && code.contains('if has do-release-upgrade; then') && hit.startsWith('do-release')) continue;
        expect(hit, isNull, reason: '$name: $forbidden');
      }
    }
  });

  test('reading scripts never install', () {
    for (final name in ['check', 'status', 'identity', 'readiness', 'checklist', 'changelog', 'boot']) {
      final code = scripts[name]!;
      expect(code, isNot(contains('apt-get -y')), reason: name);
      expect(code, isNot(contains('dnf -y')), reason: name);
      // With `APT::Get::Assume-Yes` set on the system, even `--assume-no`
      // installs. So apt-get may only simulate, refresh or query.
      for (final line in code.split('\n').where((l) => !l.trimLeft().startsWith('#') && l.contains('apt-get '))) {
        for (final call in RegExp(r'(?<!has )apt-get (.*)').allMatches(line)) {
          expect(
            call[1],
            matches(RegExp(r'^(-s |indextargets |changelog |-q -o \S+ -o \S+ update )')),
            reason: '$name: $line',
          );
        }
      }
    }
    expect(buildCheckScript(refresh: false), contains('REFRESH=0'));
  });

  test('the job works on its own copy of the package lists, taken after waiting for the lock', () {
    final worker = start();
    final wait = worker.indexOf(r'while h=$(lock_holder)');
    final copy = worker.indexOf('cp -al /var/lib/apt/lists/.');
    final compare = worker.indexOf(r'= "$PLAN" ] || fin plan-changed');
    final install = worker.indexOf('apt-get -y -q');
    expect([wait, copy, compare, install], everyElement(isNonNegative));
    expect(wait < copy && copy < compare && compare < install, isTrue);
    // Waiting for the lock here would let others change things in between.
    expect(worker, contains('DPkg::Lock::Timeout=0'));
    expect(worker.substring(install, worker.indexOf('rc=\$?', install)), contains(r'$LISTS $(apt_mode)'));
    expect(worker.substring(worker.indexOf('GN_WORKER_EOF')), contains(r'apt-get -s -q $LISTS '));
  });

  test('the state directory is not writable for log services and is checked', () {
    expect(jobDirectory, '/var/lib/gatget-node');
    for (final MapEntry(key: name, value: s) in scripts.entries) {
      expect(s, isNot(contains('/var/log/')), reason: name);
    }
    expect(start(), contains(r'[ ! -L "$D" ] && [ "$(stat -c %u "$D")" = 0 ]'));
  });

  test('markers start on their own line, even after output that was cut off', () async {
    // The helpers of a script, with a body of our own.
    final helpers = buildStatusScript(job);
    final common = helpers.substring(helpers.indexOf('PATH='), helpers.indexOf('kv proto 1'));
    Future<String> sh(String body) async => (await Process.run('/bin/sh', ['-c', '$common\n$body'])).stdout as String;
    final o = ScriptOutput.parse(await sh(r'kv proto 1; sec log; printf "one\ntwo" | out; kv sim 0; sec end'));
    expect(o.complete, isTrue);
    expect(o['sim'], '0');
    expect(o.section('log'), ['one', 'two']);

    // dnf breaks long lines and lists replaced packages separately.
    final list = await sh(r'''printf '%s\n' '' 'short.noarch 1-1 updates' 'a-very-long-package-name.x86_64' \
      '                       2:3.4-5.el9   baseos' 'long.x86_64   1.2.3-very-long' '     appstream' 'Obsoleting Packages' \
      'new.x86_64 1-1 updates' '    old.x86_64 0-1 @updates' | dnf_list''');
    expect(list.trim().split('\n'), [
      'short.noarch 1-1 updates',
      'a-very-long-package-name.x86_64 2:3.4-5.el9 baseos',
      'long.x86_64 1.2.3-very-long appstream',
    ]);
  }, skip: !File('/bin/sh').existsSync());

  test('containers on a system do not count as the system', () async {
    // Needs root and namespaces; a second process space plays the container.
    if (Process.runSync('unshare', ['-pf', '--mount-proc', 'true']).exitCode != 0) return markTestSkipped('no unshare');
    final dir = Directory.systemTemp.createTempSync('foreign');
    addTearDown(() => dir.deleteSync(recursive: true));
    final sleep = File('${dir.path}/dpkg')..writeAsBytesSync(File('/bin/sleep').readAsBytesSync());
    Process.runSync('chmod', ['755', sleep.path]);
    final restart = buildRestartScript(ident: 'a' * 64, boot: '2b29d4ab-9b54-4df6-9087-b0d96b9a6a86-49288');
    final script =
        '${restart.substring(restart.indexOf('PATH='), restart.indexOf(r'if [ "$(id -u)" != 0 ]'))}\nsec end';
    Future<BootState> state() async =>
        BootState.fromOutput(ScriptOutput.parse((await Process.run('/bin/sh', ['-c', script])).stdout as String));

    final before = await state();
    expect(before.guestsBusy, isFalse);
    final inside = await Process.start('unshare', ['-pf', '--kill-child', sleep.path, '30']);
    addTearDown(inside.kill);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final foreign = await state();
    expect(foreign.busyWith, before.busyWith);
    expect(foreign.guestsBusy, isTrue);

    final own = await Process.start(sleep.path, ['30']);
    addTearDown(own.kill);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect((await state()).busyWith, 'dpkg');
  });

  test('regular updates never remove packages, nodes use dist-upgrade', () {
    expect(start(), contains("MODE='regular'"));
    expect(start(mode: UpdateMode.system), contains("MODE='system'"));
    expect(start(), contains("then echo dist-upgrade; else echo 'upgrade --with-new-pkgs'"));
  });

  test('the shell accepts every script and rejects a truncated one', () async {
    Future<int> syntax(String script) async {
      final p = await Process.start('/bin/sh', ['-n']);
      p.stdin.add(utf8.encode(script));
      await p.stdin.close();
      await p.stderr.drain<void>();
      return p.exitCode;
    }

    for (final MapEntry(key: name, value: s) in scripts.entries) {
      expect(await syntax(s), 0, reason: name);
      // Everything is one function: whatever part arrives, nothing runs.
      expect(s.startsWith('gn_main() {\n'), isTrue);
      expect(s.endsWith('\n}\ngn_main </dev/null\n'), isTrue);
      expect(await syntax(s.substring(0, s.length ~/ 2)), isNot(0), reason: '$name truncated');
    }
  }, skip: !File('/bin/sh').existsSync());
}
