import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dartssh2/dartssh2.dart';

import '../files/file_host.dart';
import '../repository.dart';
import '../terminal_output.dart';
import 'ssh_host.dart';

/// What the connection needs from the user. Implemented by the terminal UI.
abstract interface class SshPrompter {
  /// Asked once per new host; the key is pinned only if this returns true.
  Future<bool> confirmHostKey(SshHost host, SshHostKey key);

  /// Asked when no password is stored. `null` cancels.
  Future<String?> askPassword(FileHost host);

  /// Asked for an encrypted private key without stored passphrase.
  Future<String?> askPassphrase(SshHost host);
}

/// Credentials resolved for one connection attempt; never persisted here.
final class SshCredentials {
  const SshCredentials({this.password, this.privateKey, this.passphrase});
  final String? password;
  final String? privateKey;
  final String? passphrase;
}

/// OpenSSH-style fingerprint of a host key blob.
String sshFingerprint(List<int> keyBlob) =>
    'SHA256:${base64.encode(sha256.convert(keyBlob).bytes).replaceAll('=', '')}';

/// Decides whether a presented host key may be used.
///
/// * pinned and equal → accept;
/// * pinned and different → reject, never ask (possible attack);
/// * not pinned → ask the user; accepted keys are pinned by the caller.
enum HostKeyDecision { accept, mismatch, askUser }

HostKeyDecision decideHostKey(SshHost host, SshHostKey presented) {
  final pinned = host.hostKeyFingerprint;
  if (pinned == null) return HostKeyDecision.askUser;
  return pinned == presented.fingerprint && (host.hostKeyType == null || host.hostKeyType == presented.type)
      ? HostKeyDecision.accept
      : HostKeyDecision.mismatch;
}

/// Parses [pem] like a connection would; `null` when the key is usable.
SshFailure? checkPrivateKey(String pem, String? passphrase) {
  try {
    if (SSHKeyPair.fromPem(pem, passphrase).isEmpty) return SshFailure.keyInvalid;
    return null;
  } on Object {
    return _isEncrypted(pem) && (passphrase ?? '').isEmpty ? SshFailure.passphraseRequired : SshFailure.keyInvalid;
  }
}

/// [SSHKeyPair.isEncryptedPem] throws on malformed input.
bool _isEncrypted(String pem) {
  try {
    return SSHKeyPair.isEncryptedPem(pem);
  } on Object {
    return false;
  }
}

/// What a failed connection means, by the numbers of Linux, Apple and Windows.
SshObstacle? obstacleOf(SocketException e) => switch (e.osError?.errorCode) {
  _ when e.message.startsWith('Failed host lookup') => SshObstacle.unknownName,
  111 || 61 || 10061 => SshObstacle.refused,
  101 || 113 || 51 || 65 || 10051 || 10065 => SshObstacle.noRoute,
  110 || 60 || 10060 => SshObstacle.silent,
  _ => null,
};

/// What an SSH server says it takes when it refuses a way to sign in. Read
/// from the log of the library, which has no other way to tell.
final class SshRefusals {
  static final _line = RegExp(
    r'^<- [^ ]*: SSH_Message_Userauth_Failure\(methodsLeft: \[([a-z0-9@., -]*)\], partialSuccess: (true|false)\)',
  );

  bool _partly = false;

  /// `null` if the server did not say it, or if one of several steps was
  /// right: what is left then is no list of what it takes.
  Set<String>? methods;

  /// Whether [line] was a refusal. Everything else is not looked at.
  bool read(String? line) {
    final refusal = _line.firstMatch(line ?? '');
    if (refusal == null) return false;
    if (refusal[2] == 'true') _partly = true;
    methods = _partly
        ? null
        : {
            for (final m in refusal[1]!.split(','))
              if (m.trim() case final name when name.isNotEmpty) name,
          };
    return true;
  }
}

/// Connects, verifies the host key, signs in and hands the client to [use].
/// The client is closed again when anything of that fails.
Future<T> withSshClient<T>({
  required SshHost host,
  required SshCredentials credentials,
  required SshPrompter prompter,
  required Future<void> Function(SshHostKey key) onPin,
  required Duration timeout,
  required Future<T> Function(SSHClient client) use,
  void Function(Set<String>? methods)? onMethods,
}) async {
  final refusals = SshRefusals();
  final SSHSocket socket;
  try {
    socket = await SSHSocket.connect(host.host, host.port, timeout: timeout);
  } on SocketException catch (e) {
    final detail = e.osError?.message ?? e.message;
    throw switch (obstacleOf(e)) {
      final o? => SshUnreachableException(SshFailure.connection, o, '${host.host}:${host.port}', detail),
      null => SshException(SshFailure.connection, detail),
    };
  } on TimeoutException {
    throw SshUnreachableException(SshFailure.timeout, SshObstacle.silent, '${host.host}:${host.port}');
  }

  SshHostKey? mismatch;
  var rejected = false;
  List<SSHKeyPair>? identities;
  if (host.auth == SshAuthMethod.key) {
    final pem = credentials.privateKey ?? '';
    try {
      identities = SSHKeyPair.fromPem(pem, credentials.passphrase);
    } on Object {
      socket.destroy();
      throw SshException(checkPrivateKey(pem, credentials.passphrase) ?? SshFailure.keyInvalid);
    }
  }

  final client = SSHClient(
    socket,
    // The library tells only here which ways to sign in the server offers.
    // Other messages hold secrets: nothing but this one is looked at, and
    // nothing is kept or written down.
    printTrace: onMethods == null
        ? null
        : (message) {
            if (refusals.read(message)) onMethods(refusals.methods);
          },
    username: host.username,
    identities: identities,
    onPasswordRequest: host.auth == SshAuthMethod.password ? () => credentials.password : null,
    // Servers that only offer keyboard-interactive get the password for a
    // single hidden prompt; anything else is declined.
    onUserInfoRequest: host.auth == SshAuthMethod.password
        ? (request) => request.prompts.length == 1 && !request.prompts.first.echo ? [credentials.password ?? ''] : null
        : null,
    onVerifyHostKeyBlob: (type, _, blob) async {
      final key = SshHostKey(type: type, fingerprint: sshFingerprint(blob));
      switch (decideHostKey(host, key)) {
        case HostKeyDecision.accept:
          return true;
        case HostKeyDecision.mismatch:
          mismatch = key;
          return false;
        case HostKeyDecision.askUser:
          final ok = await prompter.confirmHostKey(host, key);
          if (!ok) {
            rejected = true;
            return false;
          }
          await onPin(key);
          return true;
      }
    },
  );
  try {
    await client.authenticated.timeout(timeout * 4);
    return await use(client);
  } on Object catch (e) {
    unawaited(client.close());
    if (mismatch != null) throw SshException(SshFailure.hostKeyMismatch, null, mismatch);
    if (rejected) throw const SshException(SshFailure.hostKeyRejected);
    // Whatever failed: without a greeting nobody asked for credentials yet.
    if (client.remoteVersion == null) {
      final (kind, obstacle) = e is TimeoutException
          ? (SshFailure.timeout, SshObstacle.silent)
          : (SshFailure.connection, SshObstacle.notSsh);
      throw SshUnreachableException(kind, obstacle, '${host.host}:${host.port}');
    }
    if (e is SSHAuthError || e is SSHAuthFailError || e is SSHAuthAbortError) {
      throw const SshException(SshFailure.authFailed);
    }
    if (e is TimeoutException) throw const SshException(SshFailure.timeout);
    if (e is SocketException) throw SshException(SshFailure.connection, e.message);
    throw SshException(SshFailure.connection, e.runtimeType.toString());
  }
}

/// Result of one remote command.
final class SshExecResult {
  const SshExecResult({required this.stdout, this.stderr = '', this.exitCode});
  final String stdout;
  final String stderr;
  final int? exitCode;
}

/// Runs commands without a terminal over one authenticated connection.
abstract interface class SshExec {
  /// Runs [command] with [input] on its standard input. Throws an
  /// [SshException] when the connection broke before the command ended –
  /// whether the command took effect is then unknown.
  Future<SshExecResult> run(String command, {required String input, Duration timeout});

  bool get isClosed;
  Future<void> close();
}

final class SshExecConnection implements SshExec {
  SshExecConnection._(this._client);

  /// On a connection that was opened for something else.
  SshExecConnection.on(this._client);
  final SSHClient _client;

  /// More output than any maintenance script produces.
  static const maxOutput = 8 * 1024 * 1024;

  static Future<SshExecConnection> connect({
    required SshHost host,
    required SshCredentials credentials,
    required SshPrompter prompter,
    required Future<void> Function(SshHostKey key) onPin,
    Duration timeout = const Duration(seconds: 15),
  }) => withSshClient(
    host: host,
    credentials: credentials,
    prompter: prompter,
    onPin: onPin,
    timeout: timeout,
    use: (client) async => SshExecConnection._(client),
  );

  @override
  bool get isClosed => _client.isClosed;

  @override
  Future<SshExecResult> run(
    String command, {
    required String input,
    Duration timeout = const Duration(minutes: 2),
  }) async {
    final SSHSession session;
    try {
      session = await _client.execute(command).timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const SshException(SshFailure.timeout);
    } on Object catch (e) {
      throw SshException(SshFailure.connection, e.runtimeType.toString());
    }
    try {
      final out = BytesBuilder(copy: false);
      final err = BytesBuilder(copy: false);
      Future<void> collect(Stream<Uint8List> stream, BytesBuilder into, int limit) async {
        await for (final chunk in stream) {
          if (into.length + chunk.length > limit) {
            throw const SshException(SshFailure.connection, 'too much output');
          }
          into.add(chunk);
        }
      }

      final collected = Future.wait([
        collect(session.stdout, out, maxOutput),
        collect(session.stderr, err, 256 * 1024),
      ]);
      session.stdin.add(utf8.encode(input));
      unawaited(session.stdin.close());
      await collected.timeout(timeout);
      await session.done.timeout(const Duration(seconds: 10));
      if (session.exitCode == null && session.exitSignal == null && _client.isClosed) {
        throw const SshException(SshFailure.connection, 'connection lost');
      }
      return SshExecResult(
        stdout: utf8.decode(out.takeBytes(), allowMalformed: true),
        stderr: utf8.decode(err.takeBytes(), allowMalformed: true),
        exitCode: session.exitCode,
      );
    } on SshException {
      rethrow;
    } on TimeoutException {
      throw const SshException(SshFailure.timeout);
    } on Object catch (e) {
      throw SshException(SshFailure.connection, e.runtimeType.toString());
    } finally {
      session.close();
    }
  }

  @override
  Future<void> close() async {
    unawaited(_client.disconnect());
  }
}

/// [TerminalSession] over SSH (dartssh2, pure Dart).
final class SshTerminalSession implements TerminalSession {
  SshTerminalSession._(this._client, this._session) {
    _decoder = const Utf8Decoder(allowMalformed: true).startChunkedConversion(_Sink(_output.add));
    _subs = [
      _session.stdout.listen(_decoder.add, onError: (Object _) => _finish(lost: true)),
      _session.stderr.listen(_decoder.add, onError: (Object _) => _finish(lost: true)),
    ];
    // A shell that exited reports an exit status; a channel that ends
    // because the transport died does not.
    unawaited(_session.done.then((_) => _finish(lost: _endedByTransport), onError: (Object _) => _finish(lost: true)));
    unawaited(_client.done.then((_) => _finish(lost: true), onError: (Object _) => _finish(lost: true)));
  }

  final SSHClient _client;
  final SSHSession _session;
  final _output = TerminalOutput();
  final _done = Completer<void>();
  late final ByteConversionSink _decoder;
  late final List<StreamSubscription<Uint8List>> _subs;
  bool _closing = false;
  bool _lost = false;

  /// Connects, verifies the host key and opens an interactive shell.
  ///
  /// [onPin] is called with a key the user accepted, before the connection
  /// continues, so the caller can store it.
  static Future<SshTerminalSession> connect({
    required SshHost host,
    required SshCredentials credentials,
    required SshPrompter prompter,
    required Future<void> Function(SshHostKey key) onPin,
    int cols = 80,
    int rows = 24,
    String? directory,
    Duration timeout = const Duration(seconds: 15),
  }) => withSshClient(
    host: host,
    credentials: credentials,
    prompter: prompter,
    onPin: onPin,
    timeout: timeout,
    use: (client) async {
      final pty = SSHPtyConfig(type: 'xterm-256color', width: cols, height: rows);
      return SshTerminalSession._(
        client,
        directory == null ? await client.shell(pty: pty) : await client.execute(shellIn(directory), pty: pty),
      );
    },
  );

  /// Starts the login shell of the user in [directory]. The only text from
  /// outside is the path. In single quotes nothing in it has a meaning; what
  /// some shell reads differently even there, [SshTarget.canStartIn] refuses.
  static String shellIn(String directory) {
    if (!SshTarget.canStartIn(directory)) throw const SshException(SshFailure.connection, 'unsafe directory');
    return "cd '${directory.replaceAll("'", r"'\''")}'; exec \"\$SHELL\" -l";
  }

  bool get _endedByTransport => _session.exitCode == null && _session.exitSignal == null && _client.isClosed;

  void _finish({required bool lost}) {
    if (_done.isCompleted) return;
    _lost = lost && !_closing;
    _done.complete();
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    if (!_output.isClosed) {
      _decoder.close();
      _output.close();
    }
  }

  @override
  Stream<String> get output => _output.stream;

  @override
  Future<void> get done => _done.future;

  /// The shell channel is open once the session exists.
  @override
  bool get confirmed => true;

  @override
  bool get lostConnection => _lost;

  @override
  void write(String data) {
    if (data.isEmpty || _done.isCompleted) return;
    _session.write(utf8.encode(data));
  }

  @override
  void resize(int cols, int rows) {
    if (cols <= 0 || rows <= 0 || _done.isCompleted) return;
    _session.resizeTerminal(cols, rows);
  }

  @override
  void checkAlive() {
    // dartssh2 sends keep-alives every 10 s and closes dead connections.
  }

  @override
  Future<void> close() async {
    _closing = true;
    _session.close();
    unawaited(_client.disconnect());
    _finish(lost: false);
  }
}

final class _Sink implements Sink<String> {
  _Sink(this._onData);
  final void Function(String) _onData;

  @override
  void add(String data) {
    if (data.isNotEmpty) _onData(data);
  }

  @override
  void close() {}
}
