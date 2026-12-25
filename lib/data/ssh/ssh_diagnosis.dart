import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'ssh_host.dart';
import 'ssh_session.dart';

/// The way to an SSH host, one step after the other.
enum DiagnosisStep { name, port, greeting, signIn, files }

/// What was found out about the way to a host. Steps that are not in [done]
/// and not [failed] were not tried.
final class SshDiagnosis {
  const SshDiagnosis({this.done = const {}, this.failed, this.error, this.program, this.methods});

  final Set<DiagnosisStep> done;
  final DiagnosisStep? failed;

  /// Why [failed] did not work.
  final Object? error;

  /// How the server introduces itself. Its own words.
  final String? program;

  /// Ways to sign in the server offers, as it says when it refuses one.
  final Set<String>? methods;

  bool get isOver => failed != null || done.length == DiagnosisStep.values.length;

  /// The server takes no passwords at all, whatever is typed.
  bool get noPasswords => methods != null && methods!.intersection(const {'password', 'keyboard-interactive'}).isEmpty;

  /// The server takes no keys.
  bool get noKeys => methods != null && !methods!.contains('publickey');

  SshDiagnosis passed(DiagnosisStep step, {String? program}) =>
      SshDiagnosis(done: {...done, step}, program: program ?? this.program, methods: methods);

  SshDiagnosis stoppedAt(DiagnosisStep step, Object error, {Set<String>? methods}) =>
      SshDiagnosis(done: done, failed: step, error: error, program: program, methods: methods ?? this.methods);
}

/// Goes the way to [host] and tells after each step how far it got. Without
/// signing in up to the greeting; [signIn] does the rest like any connection,
/// with the same check of the host key.
Stream<SshDiagnosis> diagnoseSsh(
  SshHost host, {
  required Future<void> Function(void Function(Set<String>?) onMethods) signIn,
  required Future<void> Function() files,
  Duration timeout = const Duration(seconds: 10),
}) async* {
  var d = const SshDiagnosis();
  final place = '${host.host}:${host.port}';

  if (InternetAddress.tryParse(host.host) == null) {
    try {
      await InternetAddress.lookup(host.host).timeout(timeout);
    } on SocketException {
      yield d.stoppedAt(
        DiagnosisStep.name,
        SshUnreachableException(SshFailure.connection, SshObstacle.unknownName, place),
      );
      return;
    } on TimeoutException {
      yield d.stoppedAt(DiagnosisStep.name, const SshException(SshFailure.timeout));
      return;
    }
  }
  yield d = d.passed(DiagnosisStep.name);

  final Socket socket;
  try {
    socket = await Socket.connect(host.host, host.port, timeout: timeout);
  } on SocketException catch (e) {
    final silent = e.message.contains('timed out');
    final obstacle = obstacleOf(e) ?? (silent ? SshObstacle.silent : null);
    yield d.stoppedAt(
      DiagnosisStep.port,
      obstacle == null
          ? SshException(SshFailure.connection, e.osError?.message)
          : SshUnreachableException(
              obstacle == SshObstacle.silent ? SshFailure.timeout : SshFailure.connection,
              obstacle,
              place,
            ),
    );
    return;
  }
  yield d = d.passed(DiagnosisStep.port);

  final greeting = await _greeting(socket, timeout);
  if (greeting == null) {
    yield d.stoppedAt(
      DiagnosisStep.greeting,
      SshUnreachableException(SshFailure.connection, SshObstacle.notSsh, place),
    );
    return;
  }
  yield d = d.passed(DiagnosisStep.greeting, program: greeting);

  Set<String>? methods;
  try {
    await signIn((m) => methods = m);
  } on Object catch (e) {
    yield d.stoppedAt(DiagnosisStep.signIn, e, methods: methods);
    return;
  }
  yield d = d.passed(DiagnosisStep.signIn);

  try {
    await files();
  } on Object catch (e) {
    yield d.stoppedAt(DiagnosisStep.files, e);
    return;
  }
  yield d.passed(DiagnosisStep.files);
}

/// The line an SSH server says first, `null` if there is none.
Future<String?> _greeting(Socket socket, Duration timeout) async {
  final got = <int>[];
  try {
    await for (final chunk in socket.timeout(timeout)) {
      got.addAll(chunk);
      final lines = latin1.decode(got).split('\n');
      // Other lines may come before it.
      for (final line in lines.take(lines.length - 1)) {
        if (line.startsWith('SSH-')) {
          final text = line.trim();
          return text.length > 80 ? text.substring(0, 80) : text;
        }
      }
      if (got.length > 8192) return null;
    }
    return null;
  } on Object {
    return null;
  } finally {
    socket.destroy();
  }
}
