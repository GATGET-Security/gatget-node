import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../core/proxmox/proxmox.dart';
import '../repository.dart';

/// [TerminalSession] over Proxmox `termproxy` + `vncwebsocket`.
final class TermProxySession implements TerminalSession {
  TermProxySession._(this._socket) {
    _decoder = const Utf8Decoder(allowMalformed: true).startChunkedConversion(_StringSink(_output.add));
    _subscription = _socket.listen(_onData, onDone: _finish, onError: (Object e) => _finish(), cancelOnError: true);
    _keepAlive = Timer.periodic(TermProxyProtocol.keepAliveInterval, (_) => _send(TermProxyProtocol.keepAlive));
  }

  final WebSocket _socket;
  final _output = StreamController<String>.broadcast();
  final _done = Completer<void>();
  late final ByteConversionSink _decoder;
  late final StreamSubscription<dynamic> _subscription;
  late final Timer _keepAlive;
  bool _accepted = false;

  static Future<TermProxySession> connect({
    required ProxmoxClient client,
    required HttpClient httpClient,
    required String node,
    GuestRef? guest,
  }) async {
    final ticket = await client.termProxy(node, guest: guest);
    final uri = client.termProxySocketUri(node, ticket, guest: guest);
    // Ownership moves to the session, which closes it in close().
    // ignore: close_sinks
    final WebSocket socket;
    try {
      socket = await WebSocket.connect(
        uri.toString(),
        protocols: const ['binary'],
        headers: client.authHeaders(),
        customClient: httpClient,
      ).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ProxmoxConnectionException('Console connection timed out', isTimeout: true);
    } on HandshakeException catch (e) {
      throw ProxmoxCertificateException(e.toString());
    } on SocketException catch (e) {
      throw ProxmoxConnectionException(e.message);
    } on WebSocketException catch (e) {
      throw ProxmoxConnectionException(e.message);
    }
    socket.add(TermProxyProtocol.login(ticket.user, ticket.ticket));
    return TermProxySession._(socket);
  }

  void _onData(dynamic data) {
    List<int> bytes = switch (data) {
      final String s => utf8.encode(s),
      final List<int> b => b,
      _ => const <int>[],
    };
    if (!_accepted) {
      // The first frame starts with "OK" once the ticket was accepted.
      if (bytes.length >= 2 && bytes[0] == 0x4F && bytes[1] == 0x4B) {
        bytes = bytes.sublist(2);
      }
      _accepted = true;
    }
    if (bytes.isNotEmpty) _decoder.add(bytes);
  }

  void _send(Object frame) {
    if (_socket.readyState == WebSocket.open) _socket.add(frame);
  }

  void _finish() {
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
