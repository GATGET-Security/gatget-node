import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../core/proxmox/proxmox.dart';
import '../repository.dart';
import '../terminal_output.dart';

/// Connects to an opened console, with the verified certificate of [httpClient].
Future<WebSocket> openConsoleSocket(
  ProxmoxClient client,
  HttpClient httpClient,
  String node,
  TermProxyTicket ticket, {
  GuestRef? guest,
}) async {
  final uri = client.termProxySocketUri(node, ticket, guest: guest);
  final connecting = WebSocket.connect(
    uri.toString(),
    protocols: const ['binary'],
    headers: client.authHeaders(),
    customClient: httpClient,
    // Proxmox does not compress, and sends pieces of far less than this.
    compression: CompressionOptions.compressionOff,
    maxPayloadLength: 16 * 1024 * 1024,
  );
  try {
    return await connecting.timeout(const Duration(seconds: 15));
  } on TimeoutException {
    // One that still comes about is not wanted any more.
    unawaited(connecting.then((s) => s.close()).then<void>((_) {}, onError: (_) {}));
    throw const ProxmoxConnectionException('Console connection timed out', isTimeout: true);
  } on TlsException catch (e) {
    throw isCertificateFailure(e) ? ProxmoxCertificateException(e.toString()) : ProxmoxConnectionException(e.message);
  } on SocketException catch (e) {
    throw ProxmoxConnectionException(e.message);
  } on IOException {
    // `WebSocketException`, and `HttpException` when the connection ends
    // early. Their text contains the address with the ticket.
    throw const ProxmoxConnectionException('Console connection refused');
  }
}

/// [TerminalSession] over Proxmox `termproxy` + `vncwebsocket`.
final class TermProxySession implements TerminalSession {
  /// Wraps a console WebSocket that is already connected and logged in.
  /// Reading starts at once; output is kept until [output] is listened to.
  TermProxySession.attach(WebSocket socket) : this._(socket);

  TermProxySession._(this._socket) {
    _decoder = const Utf8Decoder(allowMalformed: true).startChunkedConversion(_StringSink(_output.add));
    _subscription = _socket.listen(
      _onData,
      // No close frame (null) or an abnormal close (1006) means the
      // connection broke; a regular close comes with a status code. Only a
      // console that confirmed the login can be "lost": one that ends
      // before that was refused and must not be retried automatically.
      onDone: () => _finish(lost: _accepted && !_closing && (_socket.closeCode == null || _socket.closeCode == 1006)),
      onError: (Object e) => _finish(lost: _accepted && !_closing),
      cancelOnError: true,
    );
    _keepAlive = Timer.periodic(TermProxyProtocol.keepAliveInterval, (_) => _send(TermProxyProtocol.keepAlive));
  }

  final WebSocket _socket;
  final _output = TerminalOutput();
  final _done = Completer<void>();
  late final ByteConversionSink _decoder;
  late final StreamSubscription<dynamic> _subscription;
  late final Timer _keepAlive;
  bool _accepted = false;
  bool _unconfirmedOutput = false;
  bool _closing = false;
  bool _lost = false;

  static Future<TermProxySession> connect({
    required ProxmoxClient client,
    required HttpClient httpClient,
    required String node,
    GuestRef? guest,
    bool upgrade = false,
  }) async {
    final ticket = await client.termProxy(node, guest: guest, upgrade: upgrade);
    // Ownership moves to the session, which closes it in close().
    // ignore: close_sinks
    final socket = await openConsoleSocket(client, httpClient, node, ticket, guest: guest);
    socket.add(TermProxyProtocol.login(ticket.user, ticket.ticket));
    return TermProxySession._(socket);
  }

  void _onData(dynamic data) {
    List<int> bytes = switch (data) {
      final String s => utf8.encode(s),
      final List<int> b => b,
      _ => const <int>[],
    };
    if (!_accepted && !_unconfirmedOutput) {
      // termproxy answers the login with "OK" once the ticket was accepted;
      // only that confirms the session. Anything else is passed through as
      // output but leaves the session unconfirmed.
      if (bytes.length >= 2 && bytes[0] == 0x4F && bytes[1] == 0x4B) {
        bytes = bytes.sublist(2);
        _accepted = true;
      } else {
        _unconfirmedOutput = true;
      }
    }
    if (bytes.isNotEmpty) _decoder.add(bytes);
  }

  void _send(Object frame) {
    if (_socket.readyState != WebSocket.open) return;
    try {
      _socket.add(frame);
    } on Object {
      _finish(lost: !_closing);
    }
  }

  void _finish({bool lost = false}) {
    if (!_done.isCompleted) _lost = lost;
    _keepAlive.cancel();
    if (!_done.isCompleted) _done.complete();
    if (!_output.isClosed) {
      _decoder.close();
      _output.close();
    }
  }

  @override
  Stream<String> get output => _output.stream;

  @override
  Future<void> get done => _done.future;

  @override
  bool get confirmed => _accepted;

  @override
  bool get lostConnection => _lost;

  @override
  void checkAlive() => _send(TermProxyProtocol.keepAlive);

  @override
  void write(String data) {
    if (data.isEmpty) return;
    _send(TermProxyProtocol.input(data));
  }

  @override
  void resize(int cols, int rows) {
    if (cols <= 0 || rows <= 0) return;
    _send(TermProxyProtocol.resize(cols, rows));
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _subscription.cancel();
    await _socket.close();
    _finish();
  }
}

final class _StringSink implements Sink<String> {
  _StringSink(this._onData);
  final void Function(String) _onData;

  @override
  void add(String data) {
    if (data.isNotEmpty) _onData(data);
  }

  @override
  void close() {}
}
