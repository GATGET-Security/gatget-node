import 'dart:convert';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/vpn/vpn.dart';
import '../data/servers/server_profile.dart';
import '../data/vpn/vpn_platform.dart';
import '../data/vpn/vpn_profile.dart';
import 'providers.dart';

final vpnPlatformProvider = Provider<VpnPlatform>((_) => createVpnPlatform());

final vpnProfileStoreProvider = Provider<VpnProfileStore>(
  (ref) => VpnProfileStore(ref.watch(keyValueStoreProvider), ref.watch(secretStoreProvider)),
);

/// The VPN profiles. Servers that no longer exist fall out of them.
final vpnProfilesProvider = NotifierProvider<VpnProfilesController, List<VpnProfile>>(VpnProfilesController.new);

class VpnProfilesController extends Notifier<List<VpnProfile>> {
  VpnProfileStore get _store => ref.read(vpnProfileStoreProvider);

  @override
  List<VpnProfile> build() => _store.load();

  /// Changes when what the tunnel is made of changes: a running one is
  /// then out of date.
  int revision(String id) => _revisions[id] ?? 0;
  final _revisions = <String, int>{};

  Future<bool> _altersTunnel(VpnProfile profile, WgSecrets? keys) async {
    final old = byId(profile.id);
    if (old == null) return false;
    if (jsonEncode(old.config.toJson()) != jsonEncode(profile.config.toJson())) return true;
    if (keys == null) return false;
    final stored = await _store.readKeys(old);
    return stored?.privateKey != keys.privateKey || !mapEquals(stored?.preshared, keys.preshared);
  }

  Future<void> _set(List<VpnProfile> next) async {
    state = next;
    await _store.save(next);
  }

  VpnProfile? byId(String id) => state.where((p) => p.id == id).firstOrNull;

  /// Adds or replaces [profile]; without [keys] the stored ones stay. Its
  /// servers leave the profile they belonged to before.
  Future<void> save(VpnProfile profile, {WgSecrets? keys}) async {
    if (await _altersTunnel(profile, keys)) _revisions[profile.id] = revision(profile.id) + 1;
    // First the keys: a profile without them would be of no use.
    if (keys != null) await _store.writeKeys(profile, keys);
    final others = [
      for (final p in state)
        if (p.id == profile.id)
          profile
        else if (p.serverIds.any(profile.serverIds.contains))
          p.copyWith(serverIds: p.serverIds.difference(profile.serverIds))
        else
          p,
    ];
    await _set([...others, if (!state.any((p) => p.id == profile.id)) profile]);
  }

  Future<void> change(String id, VpnProfile Function(VpnProfile) f) async {
    final profile = byId(id);
    if (profile != null) await save(f(profile));
  }

  Future<void> remove(String id) async {
    final profile = byId(id);
    if (profile == null) return;
    await _set(state.where((p) => p.id != id).toList());
    await _store.deleteKeys(profile);
  }

  Future<void> forgetServer(String serverId) async {
    if (!state.any((p) => p.serverIds.contains(serverId))) return;
    await _set([
      for (final p in state) p.copyWith(serverIds: p.serverIds.difference({serverId})),
    ]);
  }
}

/// The VPN profile that leads to a server.
VpnProfile? vpnProfileFor(List<VpnProfile> profiles, ServerProfile? server) =>
    server == null ? null : profiles.where((p) => p.serverIds.contains(server.id)).firstOrNull;
