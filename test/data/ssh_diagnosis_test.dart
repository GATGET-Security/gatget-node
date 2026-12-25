import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/data/ssh/ssh_diagnosis.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';

void main() {
  Future<SshDiagnosis> run(
    int port, {
    String host = '127.0.0.1',
    Future<void> Function(void Function(Set<String>?))? signIn,
    Future<void> Function()? files,
  }) => diagnoseSsh(
    SshHost(id: 'x', name: 'x', host: host, port: port, username: 'root'),
    signIn: signIn ?? (_) async {},
    files: files ?? () async {},
    timeout: const Duration(seconds: 1),
  ).last;

  Future<int> server(void Function(Socket) greet) async {
    final s = await ServerSocket.bind('127.0.0.1', 0);
    addTearDown(s.close);
    s.listen((c) {
      greet(c);
      unawaited(c.done.catchError((Object _) {}));
    });
    return s.port;
  }

  test('says at which step it ends, and nobody signs in before the greeting', () async {
    var tried = 0;
    Future<void> signIn(void Function(Set<String>?) _) async => tried++;

    final free = await ServerSocket.bind('127.0.0.1', 0);
    final port = free.port;
    await free.close();
    final closed = await run(port, signIn: signIn);
    expect(closed.failed, DiagnosisStep.port);
    expect(closed.done, {DiagnosisStep.name});
    expect((closed.error! as SshUnreachableException).obstacle, SshObstacle.refused);

    final web = await run(await server((c) => c.write('HTTP/1.1 400 Bad Request\r\n\r\n')), signIn: signIn);
    expect(web.failed, DiagnosisStep.greeting);
    expect((web.error! as SshUnreachableException).obstacle, SshObstacle.notSsh);
    final mute = await run(await server((_) {}), signIn: signIn);
    expect(mute.failed, DiagnosisStep.greeting);
    final endless = await run(await server((c) => c.write('x' * 20000)), signIn: signIn);
    expect(endless.failed, DiagnosisStep.greeting);
    expect(tried, 0);
  });

  test('what the server offers comes with the refusal; the rest is no cause', () async {
    final port = await server((c) => c.write('hello\r\nSSH-2.0-Test ${'y' * 200}\r\n'));
    final refused = await run(
      port,
      signIn: (methods) async {
        methods({'publickey'});
        throw const SshException(SshFailure.authFailed);
      },
    );
    expect((refused.failed, refused.noPasswords, refused.noKeys), (DiagnosisStep.signIn, true, false));
    expect(refused.program, hasLength(80));

    final unknown = await run(port, signIn: (_) async => throw const SshException(SshFailure.authFailed));
    expect((unknown.noPasswords, unknown.noKeys, unknown.isOver), (false, false, true));

    final files = await run(port, files: () async => throw StateError('no sftp'));
    expect((files.failed, files.done.length), (DiagnosisStep.files, 4));
    final good = await run(port);
    expect((good.failed, good.isOver), (null, true));
  });

  test('reads what the server takes, and nothing else', () {
    String line(String methods, {bool partly = false}) =>
        '<- _SSHNativeSocket(192.0.2.1:22): SSH_Message_Userauth_Failure(methodsLeft: [$methods], partialSuccess: $partly)';
    final r = SshRefusals();
    expect(r.read('-> _SSHNativeSocket(192.0.2.1:22): SSH_Message_Userauth_Request(user: root, password: x)'), isFalse);
    expect(r.read(null), isFalse);
    expect(r.methods, isNull);
    expect(r.read(line('publickey, password')), isTrue);
    expect(r.methods, {'publickey', 'password'});
    // The right password, but the server wants a key as well.
    expect(r.read(line('publickey', partly: true)), isTrue);
    expect(r.methods, isNull);
    r.read(line('publickey'));
    expect(r.methods, isNull);
  });
}
