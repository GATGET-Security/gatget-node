import 'dart:async';

import '../../core/maintenance/maintenance.dart';
import '../repository.dart';
import '../ssh/ssh_host.dart';
import '../ssh/ssh_session.dart';

/// Runs commands over the root shell of a Proxmox console. See
/// [ConsoleProtocol] for how it makes sure that a shell is listening before
/// it sends anything that matters.
///
/// Commands run one after another. When the connection breaks or anything
/// unexpected arrives, the session is closed and the outcome of the current
/// command is unknown – the same contract as an SSH connection.
final class ConsoleExec implements SshExec {
  ConsoleExec._(this._session, this._protocol);

  final TerminalSession _session;
  final ConsoleProtocol _protocol;
  late final StreamSubscription<String> _subscription;
  void Function(String line)? _onLine;
  void Function()? _onEnd;
  var _pending = '';
  bool _closed = false;

  /// Our program answered; before that only the probe and it are ever typed.
  bool _ready = false;
  Future<void> _queue = Future.value();

  static const maxOutput = 12 * 1024 * 1024;
  static const _chunk = 4096;

  /// Takes over [session], which it closes on failure.
  static Future<ConsoleExec> open(
    TerminalSession session, {
    int probes = 4,
    Duration probeInterval = const Duration(milliseconds: 2500),
  }) async {
    final exec = ConsoleExec._(session, ConsoleProtocol(newJobId()));
    exec._subscription = session.output.listen(
      exec._receive,
      onDone: exec._ended,
      onError: (Object _) => exec._ended(),
    );
    unawaited(session.done.then((_) => exec._ended()));
    try {
      // Wide enough that no shell wraps the two typed lines.
      session.resize(4000, 50);
      await exec._handshake(probes, probeInterval);
      return exec;
    } on Object {
      await exec.close();
      rethrow;
    }
  }

  Future<void> _handshake(int probes, Duration interval) async {
    var answered = false;
    for (var i = 0; i < probes && !answered; i++) {
      answered = await _await(
        _protocol.answersProbe,
        timeout: interval,
        send: () => _session.write(_protocol.probe),
        settle: i == 0,
      );
    }
    if (!answered) throw const SshException(SshFailure.connection, noShell);
    final ready = await _await(
      _protocol.isReady,
      timeout: const Duration(seconds: 8),
      send: () => _session.write(_protocol.loader),
    );
    if (!ready) throw const SshException(SshFailure.connection, noShell);
    _ready = true;
  }

  /// Detail of the exception when no usable shell answered.
  static const noShell = 'no shell in the console';

  /// The unfinished line looks like a question: a sign-in, the passphrase of
  /// a key that root's profile loads, "Continue? [y/n]".
  static final _question = RegExp(
    r'[:?]\s*$|passphrase|passcode|passwor[dt]|\bpin\b|[\[(]\s*(y|yes)\s*/\s*(n|no)\s*[\])]|press\s|--more--',
    caseSensitive: false,
  );

  /// Sends and waits for a line that [matches]. With [settle] it first lets
  /// the greeting pass, so nothing is typed before the shell reads.
  Future<bool> _await(
    bool Function(String line) matches, {
    required Duration timeout,
    required void Function() send,
    bool settle = false,
  }) async {
    if (settle) {
      final deadline = DateTime.now().add(timeout);
      var seen = -1;
      while (!_closed && DateTime.now().isBefore(deadline) && (seen != _received || _received == 0)) {
        seen = _received;
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    }
    // Never answer a question nobody asked us.
    if (_question.hasMatch(ConsoleProtocol.plain(_pending))) throw const SshException(SshFailure.connection, noShell);
    final done = Completer<bool>();
    _onLine = (line) {
      if (!done.isCompleted && matches(line)) done.complete(true);
    };
    _onEnd = () {
      if (!done.isCompleted) done.completeError(const SshException(SshFailure.connection, 'connection lost'));
    };
    if (_closed) throw const SshException(SshFailure.connection, 'connection lost');
    send();
    try {
      return await done.future.timeout(timeout, onTimeout: () => false);
    } finally {
      _onLine = null;
      _onEnd = null;
    }
  }

  var _received = 0;

  void _receive(String data) {
    _received += data.length;
    final parts = (_pending + data).split('\n');
    _pending = parts.removeLast();
    for (final line in parts) {
      _onLine?.call(line);
    }
    // A line this long is nothing the program sends.
    if (_pending.length > 64 * 1024) unawaited(close());
  }

  void _ended() {
    _closed = true;
    _onEnd?.call();
  }

  @override
  bool get isClosed => _closed;

  @override
  Future<SshExecResult> run(String command, {required String input, Duration timeout = const Duration(minutes: 2)}) {
    final result = _queue.then((_) => _run(command, input, timeout));
    _queue = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  Future<SshExecResult> _run(String command, String input, Duration timeout) async {
    if (_closed) throw const SshNotSentException();
    final request = _protocol.request(command, input);
    final answer = ConsoleAnswer(_protocol);
    final done = Completer<void>();
    void fail(Object e) {
      if (!done.isCompleted) done.completeError(e);
    }

    _onLine = (line) {
      if (done.isCompleted) return;
      try {
        answer.add(line);
      } on FormatException catch (e) {
        return fail(SshException(SshFailure.connection, e.message));
      }
      if (answer.length > maxOutput) return fail(const SshException(SshFailure.connection, 'too much output'));
      if (answer.isComplete) done.complete();
    };
    _onEnd = () => fail(const SshException(SshFailure.connection, 'connection lost'));
    try {
      for (var i = 0; i < request.length; i += _chunk) {
        _session.write(request.substring(i, i + _chunk < request.length ? i + _chunk : request.length));
      }
      await done.future.timeout(timeout);
      final r = answer.result;
      return SshExecResult(stdout: r.stdout, stderr: r.stderr, exitCode: r.exitCode);
    } on TimeoutException {
      await close();
      throw const SshException(SshFailure.timeout);
    } on FormatException catch (e) {
      await close();
      throw SshException(SshFailure.connection, e.message);
    } on SshException {
      // The stream can no longer be trusted to be in step.
      await close();
      rethrow;
    } finally {
      _onLine = null;
      _onEnd = null;
    }
  }

  @override
  Future<void> close() async {
    if (!_closed && _ready) _session.write(ConsoleProtocol.end);
    _closed = true;
    _onEnd?.call();
    await _subscription.cancel();
    await _session.close();
  }
}
