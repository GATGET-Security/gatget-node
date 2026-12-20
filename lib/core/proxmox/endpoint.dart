/// A Proxmox VE API endpoint (host + port). Always HTTPS.
final class ProxmoxEndpoint {
  const ProxmoxEndpoint({required this.host, this.port = defaultPort});

  static const defaultPort = 8006;

  final String host;
  final int port;

  /// Parses what users typically type: `192.168.1.10`, `pve.local:8006`,
  /// `https://pve.example.org/`, `[fd00::10]:8006`, or a full URL copied from
  /// the browser (path and query are ignored).
  ///
  /// Throws [EndpointFormatException] for empty input, plain `http://` URLs
  /// (Proxmox VE only serves its API over TLS) or invalid hosts/ports.
  factory ProxmoxEndpoint.parse(String input) {
    var raw = input.trim();
    if (raw.isEmpty) throw const EndpointFormatException.empty();
    final lower = raw.toLowerCase();
    if (lower.startsWith('http://')) {
      throw const EndpointFormatException.insecureScheme();
    }
    if (!lower.startsWith('https://')) {
      if (raw.contains('://')) {
        throw const EndpointFormatException.invalid();
      }
      raw = 'https://$raw';
    }
    final Uri uri;
    try {
      uri = Uri.parse(raw);
    } on FormatException {
      throw const EndpointFormatException.invalid();
    }
    final host = uri.host;
    if (host.isEmpty || host.contains(' ') || uri.userInfo.isNotEmpty) {
      throw const EndpointFormatException.invalid();
    }
    final port = uri.hasPort ? uri.port : defaultPort;
    if (port <= 0 || port > 65535) {
      throw const EndpointFormatException.invalid();
    }
    return ProxmoxEndpoint(host: host, port: port);
  }

  static ProxmoxEndpoint? tryParse(String input) {
    try {
      return ProxmoxEndpoint.parse(input);
    } on EndpointFormatException {
      return null;
    }
  }

  bool get _isIPv6 => host.contains(':');

  /// Root of the web UI, e.g. `https://pve.local:8006/`.
  Uri get webUri => Uri(scheme: 'https', host: host, port: port, path: '/');

  /// Builds an API URL: `api('/nodes')` → `https://host:8006/api2/json/nodes`.
  Uri api(String path, [Map<String, String>? query]) {
    final p = path.startsWith('/') ? path : '/$path';
    return Uri(
      scheme: 'https',
      host: host,
      port: port,
      path: '/api2/json$p',
      queryParameters: (query == null || query.isEmpty) ? null : query,
    );
  }

  /// WebSocket URL for console endpoints (`vncwebsocket`).
  Uri websocket(String path, Map<String, String> query) {
    final p = path.startsWith('/') ? path : '/$path';
    return Uri(scheme: 'wss', host: host, port: port, path: '/api2/json$p', queryParameters: query);
  }

  /// Short form for display: port is hidden when it is the default 8006.
  String get display {
    final h = _isIPv6 ? '[$host]' : host;
    return port == defaultPort ? h : '$h:$port';
  }

  @override
  String toString() => display;

  @override
  bool operator ==(Object other) =>
      other is ProxmoxEndpoint && other.host.toLowerCase() == host.toLowerCase() && other.port == port;

  @override
  int get hashCode => Object.hash(host.toLowerCase(), port);
}

enum EndpointFormatError { empty, insecureScheme, invalid }

final class EndpointFormatException implements Exception {
  const EndpointFormatException.empty() : error = EndpointFormatError.empty;
  const EndpointFormatException.insecureScheme() : error = EndpointFormatError.insecureScheme;
  const EndpointFormatException.invalid() : error = EndpointFormatError.invalid;

  final EndpointFormatError error;

  @override
  String toString() => 'EndpointFormatException(${error.name})';
}
