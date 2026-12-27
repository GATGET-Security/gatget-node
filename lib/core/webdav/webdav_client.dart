import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../proxmox/tls.dart';
import 'multistatus.dart';
import 'webdav_address.dart';
import 'webdav_exception.dart';

/// How long to wait for what.
final class WebDavPatience {
  const WebDavPatience({
    this.connect = const Duration(seconds: 15),
    this.silence = const Duration(seconds: 30),
    this.finish = const Duration(minutes: 5),
  });

  /// Until a connection with TLS stands.
  final Duration connect;

  /// Until something is answered, or the next part arrives or leaves.
  /// Nextcloud holds back answers for up to 25 seconds after wrong passwords.
  final Duration silence;

  /// Until a change is answered: the server may have to write, check for
  /// viruses or copy a large file before it says so.
  final Duration finish;
}

/// An answer whose body was read or thrown away.
final class DavAnswer {
  const DavAnswer(this.status, this.headers, this.body, this.certificate);
  final int status;
  final HttpHeaders headers;
  final Uint8List body;

  /// Not known if the server closed the connection at once.
  final X509Certificate? certificate;

  String? get etag => plainEtag(headers.value('etag') ?? headers.value('oc-etag'));
}

/// Speaks WebDAV with one server. Throws only [WebDavException].
///
/// * HTTPS only, with the certificate rules of [PinnedHttpClientFactory].
/// * The password goes to this server and nowhere else: redirects are not
///   followed. The one exception is the slash a directory lacks, and then the
///   next request goes to the same server whatever it answered.
/// * Signs in with Basic, from the first request on. Digest is left out: it
///   protects a password without TLS, which there never is here, and wants
///   MD5 of nearly every server that has it.
/// * After a refused password nothing is sent any more.
/// * A request that only reads is asked once more if the connection was just
///   being closed. One that changes something never is.
final class WebDavClient {
  WebDavClient({
    required this.address,
    String? username,
    String? password,
    String? pinnedFingerprint,
    SecurityContext? trustedContext,
    this.patience = const WebDavPatience(),
    String userAgent = 'GATGET-Node',
    String? via,
    this._answered = false,
  }) : _credentials = username == null || password == null
           ? null
           : 'Basic ${base64.encode(utf8.encode('$username:$password'))}',
       _tls = PinnedHttpClientFactory(
         host: address.host,
         pinnedFingerprint: pinnedFingerprint,
         connectionTimeout: patience.connect,
         userAgent: userAgent,
         trustedContext: trustedContext,
       ) {
    // A part of a file has to be that part, and not of something packed.
    _http = _tls.create()..autoUncompress = false;
    if (via != null) {
      // To this address instead of the one the name leads to. The certificate
      // still has to be for the name.
      _http.findProxy = (_) => 'DIRECT';
      _http.connectionFactory = (uri, _, _) async {
        final task = await Socket.startConnect(via, uri.port);
        final secure = task.socket.then(
          (raw) => SecureSocket.secure(
            raw,
            host: uri.host,
            context: _tls.securityContext,
            onBadCertificate: (c) => _tls.acceptCertificate(c, uri.host),
          ),
        );
        return ConnectionTask.fromSocket(secure, task.cancel);
      };
    }
  }

  final WebDavAddress address;
  final WebDavPatience patience;
  final String? _credentials;
  final PinnedHttpClientFactory _tls;
  late final HttpClient _http;
  bool _closed = false;

  /// Whether the server has answered before, so that it speaks TLS.
  bool _answered;
  bool _refused = false;

  /// Whether the server has refused the password.
  bool get isRefused => _refused;

  /// Whether the phone decides which certificates are good, and not a pin.
  bool get trustsSystem => _tls.usesTrustStore;

  /// Largest list that is read: about 40,000 entries of Nextcloud.
  static const maxListing = 32 * 1024 * 1024;
  static const _maxAnswer = 256 * 1024;

  /// Ends all requests that still run.
  void close() {
    _closed = true;
    _http.close(force: true);
  }

  // --- Requests ---------------------------------------------------------------

  /// Sends a request with a small [body] and reads the answer, whatever its
  /// status is.
  Future<DavAnswer> ask(
    String method,
    String path, {
    Map<String, String> headers = const {},
    String? body,
    bool changes = false,
    bool signIn = true,
    int limit = _maxAnswer,
    Duration? answerWithin,
  }) async {
    final bytes = body == null ? null : utf8.encode(body);
    Future<DavAnswer> once() async {
      final request = await _open(method, path, headers, signIn: signIn);
      if (bytes != null && !headers.containsKey('content-type')) {
        request.headers.set('content-type', 'application/xml; charset=utf-8');
      }
      request.contentLength = bytes?.length ?? 0;
      if (bytes != null) request.add(bytes);
      return _finish(request, limit, answerWithin ?? (changes ? patience.finish : patience.silence));
    }

    try {
      return await once();
    } on WebDavException catch (e) {
      if (changes || _closed || e.kind != WebDavFailure.lost) rethrow;
      return once();
    }
  }

  Future<HttpClientRequest> _open(String method, String path, Map<String, String> headers, {bool signIn = true}) async {
    if (_closed) throw const WebDavException(WebDavFailure.lost);
    if (_refused && signIn) throw const WebDavException(WebDavFailure.authFailed, status: 401);
    final HttpClientRequest request;
    try {
      request = await _http.openUrl(method, address.at(path));
    } on Object catch (e) {
      throw _translate(e, connecting: true);
    }
    request.followRedirects = false;
    request.headers.set('accept-encoding', 'identity');
    if (signIn && _credentials != null) request.headers.set('authorization', _credentials);
    headers.forEach(request.headers.set);
    return request;
  }

  Future<DavAnswer> _finish(HttpClientRequest request, int limit, Duration wait) async {
    final response = await _answer(request, wait);
    X509Certificate? certificate;
    try {
      certificate = response.certificate;
    } on StateError {
      // The server has closed the connection already.
    }
    final body = await _read(response, limit);
    final answer = DavAnswer(response.statusCode, response.headers, body, certificate);
    if (answer.status == 401 && request.headers.value('authorization') != null) _refused = true;
    return answer;
  }

  Future<HttpClientResponse> _answer(HttpClientRequest request, Duration wait) async {
    try {
      final response = await request.close().timeout(wait);
      _answered = true;
      return response;
    } on Object catch (e) {
      request.abort();
      throw _translate(e);
    }
  }

  Future<Uint8List> _read(HttpClientResponse response, int limit) async {
    final out = BytesBuilder(copy: false);
    await for (final part in parts(response)) {
      if (out.length + part.length > limit) {
        throw const WebDavException(WebDavFailure.protocol, detail: 'answer too large');
      }
      out.add(part);
    }
    return out.takeBytes();
  }

  /// The body as it arrives. Whoever stops listening ends the connection.
  Stream<Uint8List> parts(HttpClientResponse response) async* {
    final packed = response.headers.value('content-encoding');
    if (packed != null && packed.toLowerCase() != 'identity') {
      unawaited(response.detachSocket().then((s) => s.destroy(), onError: (_) {}));
      throw const WebDavException(WebDavFailure.protocol, detail: 'content encoding');
    }
    final chunks = StreamIterator(response);
    try {
      while (true) {
        try {
          if (!await chunks.moveNext().timeout(patience.silence)) return;
        } on Object catch (e) {
          throw _translate(e);
        }
        final c = chunks.current;
        yield c is Uint8List ? c : Uint8List.fromList(c);
      }
    } finally {
      unawaited(Future.sync(chunks.cancel).then((_) {}, onError: (Object _) {}));
    }
  }

  WebDavException _translate(Object e, {bool connecting = false}) {
    if (e is WebDavException) return e;
    if (_closed) return const WebDavException(WebDavFailure.lost);
    if (e is TimeoutException) return const WebDavException(WebDavFailure.timeout);
    if (e is TlsException) {
      if (isCertificateFailure(e)) {
        return WebDavException(WebDavFailure.certificate, certificate: _tls.observer.lastRejected);
      }
      // Cut while it was made again. Whether a change was made is unknown.
      if (_answered) return const WebDavException(WebDavFailure.lost);
      // Plain HTTP on that port, or no common version of TLS.
      return const WebDavException(WebDavFailure.notWebDav, detail: 'tls');
    }
    if (connecting && e is SocketException) {
      final late = e.message.contains('timed out');
      return WebDavException(late ? WebDavFailure.timeout : WebDavFailure.notReachable);
    }
    if (e is SocketException || e is HttpException) return const WebDavException(WebDavFailure.lost);
    return WebDavException(WebDavFailure.protocol, detail: e.runtimeType.toString());
  }

  // --- What an answer means -----------------------------------------------------

  /// The failure behind the status of [answer].
  static WebDavException failure(DavAnswer answer) {
    // The pages of Nextcloud have a header for it, its WebDAV only this.
    if (answer.status == 503 && latin1.decode(answer.body).contains('ServerMaintenanceMode')) {
      return const WebDavException(WebDavFailure.maintenance, status: 503);
    }
    return failureOf(answer.status, answer.headers);
  }

  static WebDavException failureOf(int status, HttpHeaders headers) {
    final kind = switch (status) {
      >= 300 && < 400 && != 304 => WebDavFailure.redirected,
      401 => _knowsBasic(headers) ? WebDavFailure.authFailed : WebDavFailure.authUnsupported,
      403 => WebDavFailure.forbidden,
      404 || 410 => WebDavFailure.notFound,
      405 || 409 => WebDavFailure.conflict,
      412 => WebDavFailure.precondition,
      413 || 507 => WebDavFailure.quota,
      423 => WebDavFailure.locked,
      429 => WebDavFailure.tooManyRequests,
      503 when headers.value('x-nextcloud-maintenance-mode') == '1' => WebDavFailure.maintenance,
      _ => WebDavFailure.server,
    };
    return WebDavException(
      kind,
      status: status,
      location: kind == WebDavFailure.redirected ? _place(headers.value('location')) : null,
    );
  }

  /// Without a hint the server did not say how to sign in: then the password
  /// was wrong for all we know.
  static bool _knowsBasic(HttpHeaders headers) {
    final ways = headers['www-authenticate'];
    return ways == null || ways.any((w) => RegExp(r'(^|,\s*)basic\b', caseSensitive: false).hasMatch(w));
  }

  /// A target without what may be secret in it.
  static String? _place(String? location) {
    final uri = location == null ? null : Uri.tryParse(location);
    if (uri == null) return null;
    final port = uri.hasPort ? ':${uri.port}' : '';
    return uri.hasAuthority ? '${uri.scheme}://${uri.host}$port${uri.path}' : uri.path;
  }

  /// Whether the server only wants the slash at the end of a directory. Its
  /// own idea of host and port does not matter, the next request goes to
  /// [address] in any case.
  static bool wantsSlash(int status, HttpHeaders headers, String path) {
    if (!const {301, 302, 307, 308}.contains(status) || path.endsWith('/')) return false;
    final to = DavListing.namesOf(_place(headers.value('location')) ?? '');
    final asked = DavListing.namesOf(path);
    return to != null &&
        asked != null &&
        to.length == asked.length &&
        List.generate(to.length, (i) => to[i] == asked[i]).every((same) => same) &&
        (_place(headers.value('location'))?.endsWith('/') ?? false);
  }

  // --- WebDAV -------------------------------------------------------------------

  static const listed = ['resourcetype', 'getcontentlength', 'getlastmodified', 'getetag'];
  static const quota = ['resourcetype', 'quota-available-bytes', 'quota-used-bytes'];

  static String _question(List<String> properties, {bool permissions = false}) =>
      '<?xml version="1.0" encoding="utf-8"?>'
      '<d:propfind xmlns:d="DAV:" xmlns:oc="http://owncloud.org/ns"><d:prop>'
      '${properties.map((p) => '<d:$p/>').join()}${permissions ? '<oc:permissions/>' : ''}'
      '</d:prop></d:propfind>';

  /// Asks for the [properties] of [path], with [children] also for what lies
  /// directly in it. Parsing is done in steps, so that a long list does not
  /// stop the screen.
  Future<DavListing> find(
    String path, {
    bool children = false,
    List<String> properties = listed,
    bool permissions = false,
    bool signIn = true,
  }) async {
    Future<DavAnswer> ask(String path) => this.ask(
      'PROPFIND',
      path,
      headers: {'depth': children ? '1' : '0'},
      body: _question(properties, permissions: permissions),
      limit: children ? maxListing : _maxAnswer,
      signIn: signIn,
    );
    var answer = await ask(path);
    if (wantsSlash(answer.status, answer.headers, path)) answer = await ask('$path/');
    if (answer.status != 207) {
      final web = answer.status ~/ 100 == 2 || answer.status == 405 || answer.status == 501;
      if (web) throw WebDavException(WebDavFailure.notWebDav, status: answer.status);
      throw failure(answer);
    }
    final found = <(List<String>, DavEntry)>[];
    var odd = 0;
    var n = 0;
    for (final entry in parseMultistatus(answer.body)) {
      final names = DavListing.namesOf(entry.href);
      names == null ? odd++ : found.add((names, entry));
      if (++n % 500 == 0) await Future<void>.delayed(Duration.zero);
    }
    final listing = DavListing.sort(DavListing.namesOf(path) ?? const [], found);
    if (listing.self.status ~/ 100 != 2) {
      throw WebDavException(
        listing.self.status == 404 ? WebDavFailure.notFound : WebDavFailure.server,
        status: listing.self.status,
      );
    }
    return odd == 0 ? listing : DavListing(listing.self, listing.children, listing.odd + odd);
  }

  /// A change without content: MKCOL, MOVE, COPY, DELETE. Throws unless it
  /// was done.
  Future<DavAnswer> change(
    String method,
    String path, {
    Map<String, String> headers = const {},
    String? body,
    Duration? answerWithin,
  }) async {
    final answer = await ask(
      method,
      path,
      headers: headers,
      body: body,
      changes: true,
      limit: _maxAnswer,
      answerWithin: answerWithin,
    );
    if (answer.status == 207 && method != 'PROPPATCH') {
      // Done in part: the first thing that stopped it says why.
      final stopped = parseMultistatus(answer.body).map((e) => e.status).where((s) => s ~/ 100 != 2).firstOrNull;
      throw failureOf(stopped ?? 500, answer.headers);
    }
    if (answer.status ~/ 100 != 2) throw failure(answer);
    return answer;
  }

  /// The address of [path] for the `Destination` and `If` of a request.
  String destination(String path) => address.at(path).toString();

  /// Reads a file from [offset] on. The caller has to look at the status, as
  /// a server may ignore the range, and at [HttpClientResponse.headers].
  Future<HttpClientResponse> get(String path, {int offset = 0, int? length}) async {
    final range = offset > 0 || length != null;
    Future<HttpClientResponse> once() async {
      final request = await _open('GET', path, {
        if (range) 'range': 'bytes=$offset-${length == null ? '' : offset + length - 1}',
      });
      return _answer(request, patience.silence);
    }

    HttpClientResponse response;
    try {
      response = await once();
    } on WebDavException catch (e) {
      if (_closed || e.kind != WebDavFailure.lost) rethrow;
      response = await once();
    }
    if (response.statusCode == 200 || response.statusCode == 206) return response;
    if (response.statusCode == 401) _refused = true;
    throw failure(DavAnswer(response.statusCode, response.headers, await _read(response, _maxAnswer), null));
  }

  /// Begins to send a file. Without [length] it goes in pieces of unknown
  /// number (`Transfer-Encoding: chunked`): never to Nextcloud, which takes
  /// what arrived before a broken connection for all of it.
  Future<DavUpload> put(String path, {int? length, Map<String, String> headers = const {}}) async {
    // Closed by [DavUpload].
    // ignore: close_sinks
    final request = await _open('PUT', path, {'content-type': 'application/octet-stream', ...headers});
    request
      ..contentLength = length ?? -1
      ..bufferOutput = false;
    return DavUpload._(this, request, length);
  }
}

/// A file on its way to the server.
final class DavUpload {
  DavUpload._(this._client, this._request, this.length) {
    // Heard by whoever waits for the answer; until then nobody does.
    unawaited(_request.done.then((_) {}, onError: (Object _) {}));
  }

  final WebDavClient _client;
  // Closed when the answer is waited for, or given up.
  // ignore: close_sinks
  final HttpClientRequest _request;
  final int? length;
  int _sent = 0;
  int get sent => _sent;
  bool _over = false;

  /// Sends [chunk] and waits until the network took it, so that never more
  /// than that is in memory.
  Future<void> add(Uint8List chunk) async {
    if (_over) throw const WebDavException(WebDavFailure.lost);
    if (length != null && _sent + chunk.length > length!) {
      abort();
      throw const WebDavException(WebDavFailure.protocol, detail: 'too much');
    }
    try {
      for (var i = 0; i < chunk.length; i += _piece) {
        final part = Uint8List.sublistView(chunk, i, min(i + _piece, chunk.length));
        _request.add(part);
        await _request.flush().timeout(_client.patience.silence);
        _sent += part.length;
      }
    } on Object catch (e) {
      final early = await _early();
      abort();
      throw early ?? _client._translate(e);
    }
  }

  static const _piece = 256 * 1024;

  /// A server that has said no may close the connection before everything was
  /// sent. Its reason is worth more than the broken connection.
  Future<WebDavException?> _early() async {
    try {
      final r = await _request.done.timeout(const Duration(seconds: 2));
      return r.statusCode >= 400 ? WebDavClient.failureOf(r.statusCode, r.headers) : null;
    } on Object {
      return null;
    }
  }

  /// Ends the file and waits for the answer. Throws unless it was taken.
  Future<DavAnswer> finish() async {
    if (_over) throw const WebDavException(WebDavFailure.lost);
    if (length != null && _sent != length) {
      abort();
      throw const WebDavException(WebDavFailure.protocol, detail: 'too little');
    }
    _over = true;
    final answer = await _client._finish(_request, WebDavClient._maxAnswer, _client.patience.finish);
    if (answer.status ~/ 100 != 2) throw WebDavClient.failure(answer);
    return answer;
  }

  /// Breaks the connection, so that the server knows it is not complete.
  void abort() {
    if (_over) return;
    _over = true;
    _request.abort();
  }
}
