import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dartssh2/dartssh2.dart';

import '../repository.dart';
import '../terminal_output.dart';
import 'ssh_host.dart';

/// What the connection needs from the user. Implemented by the terminal UI.
abstract interface class SshPrompter {
  /// Asked once per new host; the key is pinned only if this returns true.
  Future<bool> confirmHostKey(SshHost host, SshHostKey key);

  /// Asked when no password is stored. `null` cancels.
  Future<String?> askPassword(SshHost host);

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
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final SSHSocket socket;
    try {
      socket = await SSHSocket.connect(host.host, host.port, timeout: timeout);
    } on SocketException catch (e) {
      throw SshException(SshFailure.connection, e.osError?.message ?? e.message);
    } on TimeoutException {
      throw const SshException(SshFailure.timeout);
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
      username: host.username,
      identities: identities,
      onPasswordRequest: host.auth == SshAuthMethod.password ? () => credentials.password : null,
      // Servers that only offer keyboard-interactive get the password for a
      // single hidden prompt; anything else is declined.
      onUserInfoRequest: host.auth == SshAuthMethod.password
          ? (request) =>
                request.prompts.length == 1 && !request.prompts.first.echo ? [credentials.password ?? ''] : null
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
      final session = await client.shell(
        pty: SSHPtyConfig(type: 'xterm-256color', width: cols, height: rows),
      );
      return SshTerminalSession._(client, session);
    } on Object catch (e) {
      unawaited(client.close());
      if (mismatch != null) throw SshException(SshFailure.hostKeyMismatch, null, mismatch);
      if (rejected) throw const SshException(SshFailure.hostKeyRejected);
      if (e is SSHAuthError || e is SSHAuthFailError || e is SSHAuthAbortError) {
        throw const SshException(SshFailure.authFailed);
      }
      if (e is TimeoutException) throw const SshException(SshFailure.timeout);
      if (e is SocketException) throw SshException(SshFailure.connection, e.message);
      throw SshException(SshFailure.connection, e.runtimeType.toString());
    }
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
