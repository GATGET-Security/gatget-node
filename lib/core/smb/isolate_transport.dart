import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'smb_exception.dart';
import 'socket_transport.dart';
import 'transport.dart';

/// The same as [SocketTransport], in an isolate of its own: encrypting and
/// checking a megabyte takes several milliseconds, in which no frame could be
/// drawn. The keys of the session never leave that isolate.
final class IsolateTransport implements SmbTransport {
  IsolateTransport._(this._from);

  final RawReceivePort _from;
  late final SendPort _to;
  final _waiting = <int, Completer<SmbReply>>{};
  int _next = 0;

  @override
  late final SmbSession session;

  @override
  SmbException? problem;

  @override
  bool get isClosed => _closed;
  bool _closed = false;
  final _over = Completer<void>();

  static Future<IsolateTransport> connect(SmbLogin login, {SmbProgress? onStep}) async {
    final from = RawReceivePort(null, 'smb');
    final t = IsolateTransport._(from);
    final ready = Completer<void>();
    from.handler = (Object? message) {
      switch (message) {
        case (final SmbStep step, final String fact):
          onStep?.call(step, fact);
        case (final SendPort to, final SmbSession session):
          t
            .._to = to
            ..session = session;
          ready.complete();
        case SmbException():
          if (!ready.isCompleted) ready.completeError(message);
          t._end(message);
        case (final int id, final int status, final int credits, final TransferableTypedData data):
          t._waiting.remove(id)?.complete(SmbReply(status, data.materialize().asUint8List(), credits));
        case (final int id, final SmbException e):
          t._waiting.remove(id)?.completeError(e);
        default:
          // It ended, as planned or by a fault of ours.
          if (!ready.isCompleted) ready.completeError(const SmbException.protocol('isolate'));
          t._end(message is List ? const SmbException.protocol('isolate') : null);
      }
    };
    try {
      await Isolate.spawn(
        _work,
        (from.sendPort, login),
        onExit: from.sendPort,
        onError: from.sendPort,
        debugName: 'smb',
      );
    } on Object {
      from.close();
      throw const SmbException(SmbFailure.lost, detail: 'isolate');
    }
    await ready.future;
    return t;
  }

  static Future<void> _work((SendPort, SmbLogin) start) async {
    final (to, login) = start;
    final from = ReceivePort();
    final SocketTransport socket;
    try {
      socket = await SocketTransport.connect(
        login,
        onStep: (step, fact) => to.send((step, fact)),
        onEnd: (problem) {
          if (problem != null) to.send(problem);
          from.close();
        },
      );
    } on SmbException catch (e) {
      from.close();
      return to.send(e);
    }
    to.send((from.sendPort, socket.session));
    await for (final message in from) {
      if (message case (
        final int id,
        final int command,
        final int tree,
        final int answer,
        final Uint8List body,
        final TransferableTypedData? data,
      )) {
        unawaited(
          socket
              .send(command, body, tree: tree, data: data?.materialize().asUint8List(), answer: answer)
              .then(
                (r) => to.send((id, r.status, r.credits, TransferableTypedData.fromList([r.message]))),
                onError: (Object e) => to.send((id, e is SmbException ? e : const SmbException.protocol('isolate'))),
              ),
        );
      } else {
        await socket.close();
      }
    }
  }

  @override
  Future<SmbReply> send(int command, Uint8List body, {int tree = 0, Uint8List? data, int answer = 0}) {
    if (_closed) return Future.error(problem ?? const SmbException(SmbFailure.lost));
    final done = Completer<SmbReply>();
    final id = _next++;
    _waiting[id] = done;
    _to.send((id, command, tree, answer, body, data == null ? null : TransferableTypedData.fromList([data])));
    return done.future;
  }

  void _end(SmbException? e) {
    if (_closed) return;
    _closed = true;
    problem = e;
    _from.close();
    final all = _waiting.values.toList();
    _waiting.clear();
    for (final c in all) {
      c.completeError(e ?? const SmbException(SmbFailure.lost));
    }
    _over.complete();
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _to.send(null);
    await _over.future.timeout(const Duration(seconds: 4), onTimeout: () => _end(null));
  }
}
