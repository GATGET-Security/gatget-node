import 'dart:convert';

import '../../core/vpn/vpn.dart';
import '../servers/server_profile.dart';
import '../storage/stores.dart';

/// A VPN to one home network, and the servers it leads to. Contains **no
/// keys**: they live in the [SecretStore] under [secretKey].
final class VpnProfile {
  const VpnProfile({
    required this.id,
    required this.name,
    required this.config,
    this.serverIds = const {},
    this.auto = true,
    this.paused = false,
  });

  final String id;
  final String name;
  final WgConfig config;

  /// Servers behind this VPN. A server belongs to one profile at most.
  final Set<String> serverIds;

  /// Connect on its own when the server cannot be reached directly.
  final bool auto;

  /// The user disconnected by hand; nothing connects until they do again.
  final bool paused;

  String get secretKey => 'vpn.$id.keys';

  /// Whether the tunnel may start without being asked for.
  bool get automatic => auto && !paused;

  VpnProfile copyWith({String? name, WgConfig? config, Set<String>? serverIds, bool? auto, bool? paused}) => VpnProfile(
    id: id,
    name: name ?? this.name,
    config: config ?? this.config,
    serverIds: serverIds ?? this.serverIds,
    auto: auto ?? this.auto,
    paused: paused ?? this.paused,
  );

  static String newId() => ServerProfile.newId();

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'config': config.toJson(),
    'servers': serverIds.toList(),
    'auto': auto,
    if (paused) 'paused': true,
  };

  static VpnProfile? tryParse(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    try {
      return VpnProfile(
        id: raw['id'] as String,
        name: raw['name'] as String? ?? '',
        config: WgConfig.fromJson(raw['config'] as Map<String, dynamic>),
        serverIds: (raw['servers'] as List<dynamic>? ?? const []).cast<String>().toSet(),
        auto: raw['auto'] as bool? ?? true,
        paused: raw['paused'] as bool? ?? false,
      );
    } on TypeError {
      return null;
    }
  }
}

/// Keeps the profiles in the settings and their keys in the secure store.
final class VpnProfileStore {
  const VpnProfileStore(this._kv, this._secrets);

  final KeyValueStore _kv;
  final SecretStore _secrets;

  static const _listKey = 'vpn.profiles';

  List<VpnProfile> load() {
    try {
      final raw = jsonDecode(_kv.getString(_listKey) ?? '[]');
      return raw is List ? [for (final e in raw) ?VpnProfile.tryParse(e)] : const [];
    } on FormatException {
      return const [];
    }
  }

  Future<void> save(List<VpnProfile> profiles) =>
      _kv.setString(_listKey, jsonEncode([for (final p in profiles) p.toJson()]));

  Future<void> writeKeys(VpnProfile profile, WgSecrets keys) =>
      _secrets.write(profile.secretKey, jsonEncode({'private': keys.privateKey, 'preshared': keys.preshared}));

  Future<void> deleteKeys(VpnProfile profile) => _secrets.delete(profile.secretKey);

  /// The keys, or `null` if there are none any more, for example because
  /// Android reset its key store.
  Future<WgSecrets?> readKeys(VpnProfile profile) async {
    final raw = await _secrets.read(profile.secretKey);
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return WgSecrets(
        privateKey: j['private'] as String,
        preshared: (j['preshared'] as Map<String, dynamic>? ?? const {}).cast<String, String>(),
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
