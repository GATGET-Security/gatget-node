import 'dart:convert';
import 'dart:math';

import '../../core/proxmox/proxmox.dart';
import '../storage/bound_secrets.dart';

enum AuthMethod { apiToken, password }

/// A saved connection. Contains **no secrets** – token secrets and passwords
/// live in the [SecretStore] under [secretKey].
final class ServerProfile {
  const ServerProfile({
    required this.id,
    required this.name,
    required this.host,
    this.port = ProxmoxEndpoint.defaultPort,
    this.authMethod = AuthMethod.apiToken,
    this.tokenId,
    this.username,
    this.realm = 'pam',
    this.savePassword = false,
    this.pinnedFingerprint,
    this.isDemo = false,
  });

  /// The built-in simulated homelab.
  static const demo = ServerProfile(id: 'demo', name: 'Homeserver', host: 'demo.gatget.local', isDemo: true);

  factory ServerProfile.fromJson(Map<String, dynamic> j) => ServerProfile(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    host: j['host'] as String? ?? '',
    port: j['port'] as int? ?? ProxmoxEndpoint.defaultPort,
    authMethod: AuthMethod.values.asNameMap()[j['auth']] ?? AuthMethod.apiToken,
    tokenId: j['tokenId'] as String?,
    username: j['username'] as String?,
    realm: j['realm'] as String? ?? 'pam',
    savePassword: j['savePassword'] as bool? ?? false,
    pinnedFingerprint: j['pin'] as String?,
    isDemo: j['demo'] as bool? ?? false,
  );

  final String id;
  final String name;
  final String host;
  final int port;
  final AuthMethod authMethod;

  /// `user@realm!tokenname` for [AuthMethod.apiToken].
  final String? tokenId;

  /// For [AuthMethod.password].
  final String? username;
  final String realm;
  final bool savePassword;

  /// SHA-256 fingerprint of a self-signed certificate the user trusted.
  final String? pinnedFingerprint;
  final bool isDemo;

  ProxmoxEndpoint get endpoint => ProxmoxEndpoint(host: host, port: port);
  String get secretKey => 'server.$id.secret';

  /// Identity the saved secret is bound to: a token or password is only
  /// ever sent to the address, port, user and sign-in method it was entered
  /// for (see [BoundSecrets]).
  String get credentialBinding => BoundSecrets.binding([
    'pve',
    host.toLowerCase(),
    port,
    authMethod.name,
    if (authMethod == AuthMethod.apiToken) tokenId ?? '' else PasswordCredentials.joinUserId(username ?? '', realm),
  ]);

  /// Whether [other] reaches the same target with the same sign-in.
  bool sameIdentity(ServerProfile other) => credentialBinding == other.credentialBinding;

  String get userLabel => switch (authMethod) {
    AuthMethod.apiToken => tokenId ?? '',
    AuthMethod.password => PasswordCredentials.joinUserId(username ?? '', realm),
  };

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'host': host,
    'port': port,
    'auth': authMethod.name,
    if (tokenId != null) 'tokenId': tokenId,
    if (username != null) 'username': username,
    'realm': realm,
    'savePassword': savePassword,
    if (pinnedFingerprint != null) 'pin': pinnedFingerprint,
    if (isDemo) 'demo': true,
  };

  ServerProfile copyWith({
    String? name,
    String? host,
    int? port,
    AuthMethod? authMethod,
    String? tokenId,
    String? username,
    String? realm,
    bool? savePassword,
    String? pinnedFingerprint,
    bool clearPin = false,
  }) => ServerProfile(
    id: id,
    name: name ?? this.name,
    host: host ?? this.host,
    port: port ?? this.port,
    authMethod: authMethod ?? this.authMethod,
    tokenId: tokenId ?? this.tokenId,
    username: username ?? this.username,
    realm: realm ?? this.realm,
    savePassword: savePassword ?? this.savePassword,
    pinnedFingerprint: clearPin ? null : (pinnedFingerprint ?? this.pinnedFingerprint),
    isDemo: isDemo,
  );

  static String newId() {
    final r = Random.secure();
    return List.generate(12, (_) => r.nextInt(36).toRadixString(36)).join();
  }

  static String encodeList(List<ServerProfile> list) => jsonEncode([for (final p in list) p.toJson()]);

  static List<ServerProfile> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        for (final e in list)
          if (e is Map<String, dynamic>) ServerProfile.fromJson(e),
      ];
    } on FormatException {
      return const [];
    } on TypeError {
      return const [];
    }
  }
}
