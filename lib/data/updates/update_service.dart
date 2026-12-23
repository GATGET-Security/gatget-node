import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'release.dart';

/// Talks to GitHub for the optional update check.
///
/// - Anonymous requests only: no token, no cookie, no account.
/// - HTTPS with the system's certificate checks; every request and every
///   redirect must stay on [allowedUpdateHosts].
/// - Downloads are size-limited and hashed while they stream to disk.
class UpdateService {
  UpdateService({HttpClient Function()? httpClient, this.userAgent = 'GATGET-Node'})
    : _newClient = httpClient ?? HttpClient.new;

  final HttpClient Function() _newClient;
  final String userAgent;

  static const _timeout = Duration(seconds: 20);
  static const _maxRedirects = 5;

  Future<UpdateCheck> check(SemVer installed) async {
    final client = _newClient()..connectionTimeout = _timeout;
    try {
      // Not `releases/latest`: that leaves out pre-releases, and with them
      // every beta.
      final uri = Uri.https('api.github.com', '/repos/$releaseRepository/releases', {'per_page': '30'});
      final response = await _get(client, uri, accept: 'application/vnd.github+json');
      final body = await utf8.decodeStream(response).timeout(_timeout);
      switch (response.statusCode) {
        case 200:
          return evaluateRelease(newestFor(installed, jsonDecode(body) as List<dynamic>), installed);
        case 404:
          return const NoPublicRelease();
        case 403 || 429:
          return const UpdateRateLimited();
        default:
          return UpdateCheckFailed(HttpException('HTTP ${response.statusCode}'));
      }
    } on Object catch (e) {
      return UpdateCheckFailed(e);
    } finally {
      client.close(force: true);
    }
  }

  /// Reads a small text asset (the `.sha256` file).
  Future<String> fetchText(ReleaseAsset asset) async {
    if (asset.size > 4096) throw const FormatException('Checksum file too large');
    final client = _newClient()..connectionTimeout = _timeout;
    try {
      final response = await _get(client, asset.url);
      if (response.statusCode != 200) throw HttpException('HTTP ${response.statusCode}');
      return await utf8.decodeStream(response.take(8192)).timeout(_timeout);
    } finally {
      client.close(force: true);
    }
  }

  /// Streams [asset] into [target] and returns its SHA-256 (hex). Fails when
  /// the size differs from the release metadata or exceeds [maxUpdateBytes].
  Future<String> download(ReleaseAsset asset, File target, {void Function(int received, int total)? onProgress}) async {
    if (asset.size <= 0 || asset.size > maxUpdateBytes) throw const FormatException('Unexpected APK size');
    final client = _newClient()..connectionTimeout = _timeout;
    final sink = target.openWrite();
    final digest = _DigestSink();
    final hasher = sha256.startChunkedConversion(digest);
    var received = 0;
    try {
      final response = await _get(client, asset.url, accept: 'application/octet-stream');
      if (response.statusCode != 200) throw HttpException('HTTP ${response.statusCode}');
      await for (final chunk in response.timeout(_timeout)) {
        received += chunk.length;
        if (received > asset.size) throw const FormatException('APK larger than announced');
        hasher.add(chunk);
        sink.add(chunk);
        onProgress?.call(received, asset.size);
      }
      if (received != asset.size) throw const FormatException('Incomplete download');
      hasher.close();
      await sink.flush();
      return digest.value.toString();
    } on Object {
      await sink.close();
      if (target.existsSync()) target.deleteSync();
      rethrow;
    } finally {
      await sink.close();
      client.close(force: true);
    }
  }

  /// GET with manual redirects, so every hop is checked against the
  /// allow-list (no credentials are ever attached).
  Future<HttpClientResponse> _get(HttpClient client, Uri uri, {String? accept}) async {
    var current = uri;
    for (var hop = 0; hop <= _maxRedirects; hop++) {
      if (!isAllowedUpdateUri(current)) throw HttpException('Host not allowed for updates', uri: current);
      final request = await client.getUrl(current).timeout(_timeout);
      request
        ..followRedirects = false
        ..headers.set(HttpHeaders.userAgentHeader, userAgent);
      if (accept != null) request.headers.set(HttpHeaders.acceptHeader, accept);
      final response = await request.close().timeout(_timeout);
      if (!response.isRedirect) return response;
      final location = response.headers.value(HttpHeaders.locationHeader);
      await response.drain<void>();
      if (location == null) throw const HttpException('Redirect without location');
      current = current.resolve(location);
    }
    throw const HttpException('Too many redirects');
  }
}

final class _DigestSink implements Sink<Digest> {
  late Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
