import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';

SshServerFacts facts(String lines) => SshServerFacts.fromOutput(ScriptOutput.parse('@proto=1\n$lines\n@@end\n'));

void main() {
  test('runs with any shell here and says how it is, without changing anything', () async {
    final p = await Process.start('/bin/sh', ['-s']);
    p.stdin.write(buildSshServerScript());
    await p.stdin.close();
    final out = await p.stdout.transform(const SystemEncoding().decoder).join();
    final o = ScriptOutput.parse(out);
    expect(o.complete, isTrue, reason: out);
    expect(SshServerFacts.fromOutput(o).running, isNotNull);
    for (final word in [' start', ' enable ', ' restart', '>/etc', 'rm ', 'mv ']) {
      expect(buildSshServerScript().split('kv proto 1').last, isNot(contains(word)));
    }
  });

  test('Debian after installation', () {
    final f = facts('''
@program=openssh
@running=1
@@units
|ssh.service enabled active
@@config
|port 22
|port 2222
|passwordauthentication no
|kbdinteractiveauthentication no
|pubkeyauthentication yes
|permitrootlogin without-password
|subsystem sftp /usr/lib/openssh/sftp-server''');
    expect(
      (f.program, f.running, f.enabled, f.password, f.keys, f.root, f.sftp),
      (SshProgram.openssh, true, true, false, true, RootLogin.keysOnly, true),
    );
    expect(f.ports, {22, 2222});
  });

  test('switched off, waiting for a visitor, not there, unknown', () {
    final off = facts(
      '@program=openssh\n@running=0\n@@units\n|ssh.service disabled inactive\n|ssh.socket disabled inactive',
    );
    expect((off.running, off.enabled, off.password, off.root, off.sftp), (false, false, null, null, null));
    final waits = facts(
      '@program=openssh\n@running=0\n@@units\n|ssh.service disabled inactive\n|ssh.socket enabled active',
    );
    expect((waits.running, waits.enabled), (true, true));
    expect(facts('@program=none\n@running=0').program, SshProgram.none);
    final odd = facts('@program=\$(reboot)\n@@config\n|port 99x\n|permitrootlogin maybe\n|passwordauthentication');
    expect(
      (odd.program, odd.running, odd.enabled, odd.root, odd.password),
      (SshProgram.unknown, null, null, null, null),
    );
    expect(odd.ports, isEmpty);
    expect(() => SshServerFacts.fromOutput(ScriptOutput.parse('@proto=1\n@program=none')), throwsFormatException);
  });
}
