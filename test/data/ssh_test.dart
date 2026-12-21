import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';
import 'package:gatget_node/features/terminal/commands.dart';

void main() {
  const host = SshHost(id: 'h1', name: '', host: 'pve.example.invalid', username: 'root');
  const key = SshHostKey(type: 'ssh-ed25519', fingerprint: 'SHA256:abc');

  test('fingerprint matches the OpenSSH format', () {
    // SHA-256 of an empty blob, as `ssh-keygen -l` would print it.
    expect(sshFingerprint([]), 'SHA256:47DEQpj8HBSa+/TImW+5JCeuQeRkm5NMpJWZG3hSuFU');
    expect(sshFingerprint(utf8.encode('x')), isNot(contains('=')));
  });

  test('host key decision: ask, accept, block on change', () {
    expect(decideHostKey(host, key), HostKeyDecision.askUser);
    final pinned = host.copyWith(hostKeyType: key.type, hostKeyFingerprint: key.fingerprint);
    expect(decideHostKey(pinned, key), HostKeyDecision.accept);
    expect(
      decideHostKey(pinned, const SshHostKey(type: 'ssh-ed25519', fingerprint: 'SHA256:other')),
      HostKeyDecision.mismatch,
    );
    // Same fingerprint string under another key type is not the same key.
    expect(
      decideHostKey(pinned, const SshHostKey(type: 'ssh-rsa', fingerprint: 'SHA256:abc')),
      HostKeyDecision.mismatch,
    );
    expect(decideHostKey(pinned.copyWith(clearHostKey: true), key), HostKeyDecision.askUser);
  });

  test('saved hosts keep the pin but never secrets', () {
    final h = host.copyWith(
      name: 'Backup box',
      port: 2222,
      auth: SshAuthMethod.key,
      hostKeyType: key.type,
      hostKeyFingerprint: key.fingerprint,
    );
    final raw = SshHost.encodeList([h]);
    expect(raw, isNot(contains('password')));
    final back = SshHost.decodeList(raw).single;
    expect(back.id, 'h1');
    expect(back.port, 2222);
    expect(back.auth, SshAuthMethod.key);
    expect(back.hostKeyFingerprint, 'SHA256:abc');
    expect(back.address, 'root@pve.example.invalid:2222');
    expect(back.secretKey('key'), 'ssh.h1.key');
    expect(SshHost.decodeList('not json'), isEmpty);
  });

  test('address and user validation', () {
    expect(validateSshAddress('pve.example.invalid'), isNull);
    expect(validateSshAddress('192.0.2.10'), isNull);
    expect(validateSshAddress('2001:db8::1'), isNull);
    expect(validateSshAddress(''), InputProblem.required);
    expect(validateSshAddress('bad host'), InputProblem.invalidHostname);
    expect(validateSshUser('root'), isNull);
    expect(validateSshUser('root@pam'), InputProblem.invalidUserName);
    expect(validateSshUser('a b'), InputProblem.invalidUserName);
    expect(validateSshUser(''), InputProblem.required);
  });

  test('private keys are checked before saving', () {
    expect(looksLikePrivateKey('-----BEGIN OPENSSH PRIVATE KEY-----\nabc'), isTrue);
    expect(looksLikePrivateKey('ssh-ed25519 AAAA… public'), isFalse);
    expect(
      checkPrivateKey('-----BEGIN OPENSSH PRIVATE KEY-----\nnot a key\n-----END OPENSSH PRIVATE KEY-----', null),
      SshFailure.keyInvalid,
    );
  });

  test('saved commands can never contain Enter or control keys', () {
    expect(validateSavedCommand('df -h'), isNull);
    expect(validateSavedCommand('echo "a\tb"'), isNull);
    expect(validateSavedCommand(''), InputProblem.required);
    expect(validateSavedCommand('rm -rf /tmp/x\n'), InputProblem.newlineNotAllowed);
    expect(validateSavedCommand('ls\rreboot'), InputProblem.newlineNotAllowed);
    expect(validateSavedCommand('ls\x1b[A'), InputProblem.newlineNotAllowed);
    expect(validateSavedCommand('x' * 2001), InputProblem.tooLong);
  });
}
