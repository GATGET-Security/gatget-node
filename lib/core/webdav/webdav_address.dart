import 'dart:convert';

import 'webdav_exception.dart';

/// Where the files begin on a server. Always HTTPS.
final class WebDavAddress {
  const WebDavAddress({required this.host, this.port = 443, this.path = '', this.username});

  final String host;
  final int port;

  /// Percent-encoded like in an address, without a slash at the end; empty
  /// for the top.
  final String path;

  /// From `https://alice@cloud.example`. A password there is thrown away.
  final String? username;

  /// Reads what a person types or copies: with or without `https://`, the
  /// page of a browser, the address Nextcloud shows for WebDAV.
  factory WebDavAddress.parse(String typed) {
    const bad = WebDavException(WebDavFailure.address);
    var text = typed.trim();
    if (text.startsWith('<') && text.endsWith('>')) text = text.substring(1, text.length - 1).trim();
    final scheme = RegExp(r'^([a-zA-Z][a-zA-Z0-9+.-]*)://').firstMatch(text);
    switch (scheme?[1]!.toLowerCase()) {
      case null || 'https' || 'davs' || 'webdavs':
        text = text.substring(scheme?.end ?? 0);
      case 'http' || 'dav' || 'webdav':
        throw const WebDavException(WebDavFailure.notHttps);
      default:
        throw bad;
    }
    if (text.isEmpty || text.runes.any((r) => r < 0x20 || r == 0x7f)) throw bad;
    final end = text.indexOf(RegExp(r'[/?#\\]'));
    final authority = end < 0 ? text : text.substring(0, end);
    final Uri uri;
    try {
      uri = Uri.parse('https://$authority');
    } on FormatException {
      throw bad;
    }
    final host = uri.host;
    if (host.isEmpty || uri.port == 0 || !_isHost(host)) throw bad;
    final user = uri.userInfo.split(':').first;
    var path = end < 0 ? '' : text.substring(end);
    // Pages of a browser: `…/index.php/apps/files/?dir=/`.
    final query = path.indexOf(RegExp('[?#]'));
    if (query >= 0) path = path.substring(0, query);
    String? name;
    try {
      name = user.isEmpty ? null : Uri.decodeComponent(user);
    } on ArgumentError {
      throw bad;
    }
    return WebDavAddress(host: host, port: uri.port, path: encodePath(decodePath(path)), username: name);
  }

  static bool _isHost(String host) => host.contains(':') || RegExp(r'^[^\s%/\\@\[\]]+$').hasMatch(host);

  Uri get origin => Uri(scheme: 'https', host: host, port: port);

  /// The address of [encodedPath] on this server, exactly as it is given.
  Uri at(String encodedPath) => Uri.parse('${origin.toString()}$encodedPath');

  WebDavAddress withPath(String path) => WebDavAddress(host: host, port: port, path: path, username: username);

  /// The names in an address. What cannot be decoded stays as it is: a server
  /// may send `100%`. `.` and `..` lead nowhere here.
  static List<String> decodePath(String path) => [
    for (final part in path.split('/'))
      if (part.isNotEmpty && part != '.' && part != '..') decodeSegment(part),
  ];

  static String encodePath(Iterable<String> names) => names.map((n) => '/${encodeSegment(n)}').join();

  /// Everything but the characters RFC 3986 calls unreserved is encoded:
  /// servers differ in what they take for granted.
  static String encodeSegment(String name) {
    final out = StringBuffer();
    for (final b in utf8.encode(name)) {
      final plain =
          b >= 0x30 && b <= 0x39 ||
          b >= 0x41 && b <= 0x5a ||
          b >= 0x61 && b <= 0x7a ||
          const [0x2d, 0x2e, 0x5f, 0x7e].contains(b);
      out.write(plain ? String.fromCharCode(b) : '%${b.toRadixString(16).toUpperCase().padLeft(2, '0')}');
    }
    return out.toString();
  }

  /// Bytes that are no UTF-8 become U+FFFD, the sign of an unreadable name.
  static String decodeSegment(String part) {
    if (!part.contains('%')) return part;
    final bytes = <int>[];
    final raw = utf8.encode(part);
    for (var i = 0; i < raw.length; i++) {
      final hex = raw[i] == 0x25 && i + 2 < raw.length ? _hex(raw[i + 1], raw[i + 2]) : null;
      bytes.add(hex ?? raw[i]);
      if (hex != null) i += 2;
    }
    return utf8.decode(bytes, allowMalformed: true);
  }

  static int? _hex(int a, int b) {
    final x = _digit(a), y = _digit(b);
    return x == null || y == null ? null : x * 16 + y;
  }

  static int? _digit(int c) => switch (c) {
    >= 0x30 && <= 0x39 => c - 0x30,
    >= 0x41 && <= 0x46 => c - 0x37,
    >= 0x61 && <= 0x66 => c - 0x57,
    _ => null,
  };

  @override
  String toString() => '${origin.toString()}$path';
}
