import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// HTTP transport whose connection pool can be dropped.
///
/// After a network change (Wi-Fi to mobile data, VPN up or down) pooled
/// keep-alive sockets still point at the old route and hang until a
/// timeout. [reset] closes the idle ones at once; the next request opens a
/// fresh connection with the same TLS rules, because [create] builds every
/// client (with its certificate pinning) the same way.
final class ResettableHttpClient extends http.BaseClient {
  ResettableHttpClient(this._create);

  final HttpClient Function() _create;
  HttpClient? _inner;
  IOClient? _io;

  IOClient get _client => _io ??= IOClient(_inner = _create());

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) => _client.send(request);

  /// Drops pooled connections. Requests in flight finish (or time out) on
  /// the old client; new ones use a new client.
  void reset() {
    final old = _inner;
    _inner = null;
    _io = null;
    old?.close();
  }

  @override
  void close() {
    _inner?.close(force: true);
    _inner = null;
    _io = null;
  }
}
