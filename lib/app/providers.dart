import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/proxmox/proxmox.dart';
import '../data/connection/server_connector.dart';
import '../data/repository.dart';
import '../data/servers/server_profile.dart';
import '../data/settings/app_settings.dart';
import '../data/storage/bound_secrets.dart';
import '../data/storage/stores.dart';
import 'container_files.dart';
import 'file_home.dart' show SystemInventory;
import 'maintenance_providers.dart' show deleteMaintenanceRecords;
import 'remote_access.dart';
import 'vpn_profiles.dart';

// -----------------------------------------------------------------------------
// Infrastructure (overridden in main() and in tests)
// -----------------------------------------------------------------------------

final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => throw UnimplementedError('keyValueStoreProvider must be overridden'),
);

final secretStoreProvider = Provider<SecretStore>((ref) => const SecureSecretStore());

/// Secrets bound to the server or SSH identity they were entered for.
final boundSecretsProvider = Provider<BoundSecrets>((ref) => BoundSecrets(ref.watch(secretStoreProvider)));

final serverConnectorProvider = Provider<ServerConnector>((ref) => const LiveServerConnector());

// -----------------------------------------------------------------------------
// Settings
// -----------------------------------------------------------------------------

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

class SettingsController extends Notifier<AppSettings> {
  static const _key = 'settings';

  @override
  AppSettings build() => AppSettings.decode(ref.read(keyValueStoreProvider).getString(_key));

  Future<void> update(AppSettings Function(AppSettings) change) async {
    state = change(state);
    await ref.read(keyValueStoreProvider).setString(_key, state.encode());
  }
}

// -----------------------------------------------------------------------------
// Servers
// -----------------------------------------------------------------------------

final class ServersState {
  const ServersState({this.profiles = const [], this.activeId});

  final List<ServerProfile> profiles;
  final String? activeId;

  ServerProfile? get active {
    for (final p in profiles) {
      if (p.id == activeId) return p;
    }
    return profiles.isEmpty ? null : profiles.first;
  }

  bool get hasDemo => profiles.any((p) => p.isDemo);
}

final serversProvider = NotifierProvider<ServersController, ServersState>(ServersController.new);

class ServersController extends Notifier<ServersState> {
  static const _listKey = 'servers';
  static const _activeKey = 'servers.active';

  KeyValueStore get _kv => ref.read(keyValueStoreProvider);
  BoundSecrets get _secrets => ref.read(boundSecretsProvider);

  @override
  ServersState build() =>
      ServersState(profiles: ServerProfile.decodeList(_kv.getString(_listKey)), activeId: _kv.getString(_activeKey));

  Future<void> _persist(ServersState next) async {
    state = next;
    await _kv.setString(_listKey, ServerProfile.encodeList(next.profiles));
    if (next.activeId == null) {
      await _kv.remove(_activeKey);
    } else {
      await _kv.setString(_activeKey, next.activeId!);
    }
  }

  /// Adds or replaces [profile]. A non-null [secret] is stored in the secure
  /// store, bound to the profile's identity; pass an empty string to delete
  /// a saved secret. When the identity (address, port, user, sign-in
  /// method) changes without a new secret, the old one is deleted: it was
  /// entered for another target.
  Future<void> save(ServerProfile profile, {String? secret, bool activate = true}) async {
    final previous = state.profiles.where((p) => p.id == profile.id).firstOrNull;
    if (secret != null && secret.isNotEmpty) {
      await _secrets.write(profile.secretKey, profile.credentialBinding, secret);
    } else if (secret != null ||
        (previous != null && !previous.sameIdentity(profile)) ||
        (profile.authMethod == AuthMethod.password && !profile.savePassword)) {
      await _secrets.delete(profile.secretKey);
    }
    final list = [...state.profiles];
    final i = list.indexWhere((p) => p.id == profile.id);
    if (i >= 0) {
      list[i] = profile;
    } else {
      list.add(profile);
    }
    await _persist(ServersState(profiles: list, activeId: activate ? profile.id : state.activeId));
  }

  Future<void> remove(String id) async {
    final profile = state.profiles.where((p) => p.id == id).firstOrNull;
    if (profile != null) await _secrets.delete(profile.secretKey);
    await _kv.remove('favorites.$id');
    await _kv.remove(SystemInventory.keyOf(id));
    await ref.read(containerFilesProvider(id).notifier).forget();
    await deleteMaintenanceRecords(ref, id);
    await ref.read(vpnProfilesProvider.notifier).forgetServer(id);
    final list = state.profiles.where((p) => p.id != id).toList();
    final active = state.activeId == id ? list.firstOrNull?.id : state.activeId;
    await _persist(ServersState(profiles: list, activeId: active));
  }

  Future<void> setActive(String id) => _persist(ServersState(profiles: state.profiles, activeId: id));

  Future<void> addDemo() async {
    if (!state.hasDemo) {
      await save(ServerProfile.demo);
    } else {
      await setActive(ServerProfile.demo.id);
    }
  }
}

final activeServerProvider = Provider<ServerProfile?>((ref) => ref.watch(serversProvider.select((s) => s.active)));

/// Whether the app is used without Proxmox VE right now: SSH hosts, shares
/// and folders only. What does not need a server works all the same.
final noServerProvider = Provider<bool>((ref) => ref.watch(activeServerProvider) == null);

// -----------------------------------------------------------------------------
// Session (connection state machine for the active server)
// -----------------------------------------------------------------------------

sealed class SessionState {
  const SessionState();
  ServerProfile? get profile => null;
}

final class SessionIdle extends SessionState {
  const SessionIdle();
}

final class SessionConnecting extends SessionState {
  const SessionConnecting(this.profile);
  @override
  final ServerProfile profile;
}

final class SessionConnected extends SessionState {
  const SessionConnected(this.profile, this.repository);
  @override
  final ServerProfile profile;
  final ProxmoxRepository repository;
}

/// Password login without saved password, or the saved one was rejected.
final class SessionNeedsPassword extends SessionState {
  const SessionNeedsPassword(this.profile, {this.error});
  @override
  final ServerProfile profile;
  final Object? error;
}

final class SessionNeedsTfa extends SessionState {
  const SessionNeedsTfa(this.profile, this.challenge, {this.error});
  @override
  final ServerProfile profile;
  final TfaChallenge challenge;
  final Object? error;
}

final class SessionFailed extends SessionState {
  const SessionFailed(this.profile, this.error);
  @override
  final ServerProfile profile;
  final Object error;
}

/// Raised when a token profile has no secret in the secure store (e.g. after
/// restoring the app on a new device).
final class MissingSecretException implements Exception {
  const MissingSecretException();
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(SessionController.new);

class SessionController extends Notifier<SessionState> {
  int _generation = 0;
  ProxmoxClient? _pendingClient;
  ProxmoxRepository? _repository;
  (String, ProxmoxClient)? _adoption;

  ServerConnector get _connector => ref.read(serverConnectorProvider);
  BoundSecrets get _secrets => ref.read(boundSecretsProvider);

  @override
  SessionState build() {
    final profile = ref.watch(activeServerProvider);
    final gen = ++_generation;
    ref.onDispose(_release);
    if (profile == null) return const SessionIdle();
    if (profile.isDemo) {
      final repo = _connector.createRepository(profile, null);
      _repository = repo;
      return SessionConnected(profile, repo);
    }
    final adoption = _adoption;
    _adoption = null;
    if (adoption != null && adoption.$1 == profile.id) {
      final repo = _connector.createRepository(profile, adoption.$2);
      _repository = repo;
      return SessionConnected(profile, repo);
    }
    scheduleMicrotask(() => _connect(gen, profile));
    return SessionConnecting(profile);
  }

  void _release() {
    _repository?.dispose();
    _repository = null;
    _pendingClient = null;
  }

  bool _isCurrent(int gen) => ref.mounted && gen == _generation;

  Future<void> _connect(int gen, ServerProfile profile, {String? password}) async {
    if (!_isCurrent(gen)) return;
    state = SessionConnecting(profile);
    try {
      final ProxmoxCredentials credentials;
      switch (profile.authMethod) {
        case AuthMethod.apiToken:
          final secret = await _secrets.read(profile.secretKey, profile.credentialBinding, purgeStale: true);
          if (secret == null || secret.isEmpty) {
            if (_isCurrent(gen)) state = SessionFailed(profile, const MissingSecretException());
            return;
          }
          credentials = ApiTokenCredentials(tokenId: profile.tokenId ?? '', secret: secret);
        case AuthMethod.password:
          final pw =
              password ??
              (profile.savePassword
                  ? await _secrets.read(profile.secretKey, profile.credentialBinding, purgeStale: true)
                  : null);
          if (pw == null || pw.isEmpty) {
            if (_isCurrent(gen)) state = SessionNeedsPassword(profile);
            return;
          }
          credentials = PasswordCredentials(username: profile.username ?? '', realm: profile.realm, password: pw);
      }
      // The way there comes first: at home, through the VPN, or not at all.
      await ref.read(remoteAccessProvider.notifier).prepare(profile);
      if (!_isCurrent(gen)) return;
      final client = _connector.createClient(profile);
      final outcome = await client.login(credentials);
      if (!_isCurrent(gen)) return;
      switch (outcome) {
        case LoginNeedsTfa(:final challenge):
          _pendingClient = client;
          state = SessionNeedsTfa(profile, challenge);
        case LoginSucceeded():
          _attach(profile, client);
      }
    } on ProxmoxAuthException catch (e) {
      if (!_isCurrent(gen)) return;
      state = profile.authMethod == AuthMethod.password
          ? SessionNeedsPassword(profile, error: e)
          : SessionFailed(profile, e);
    } on ProxmoxException catch (e) {
      if (_isCurrent(gen)) state = SessionFailed(profile, e);
    } on ServerPathException catch (e) {
      if (_isCurrent(gen)) state = SessionFailed(profile, e);
    }
  }

  void _attach(ServerProfile profile, ProxmoxClient client) {
    _repository?.dispose();
    final repo = _connector.createRepository(profile, client);
    _repository = repo;
    _pendingClient = null;
    state = SessionConnected(profile, repo);
  }

  /// Hands over a client that is already logged in (from the add-server
  /// flow), so the session does not log in – and ask for TFA – twice.
  /// Call right before saving/activating the profile with [profileId].
  void adopt(String profileId, ProxmoxClient client) => _adoption = (profileId, client);

  /// Reconnects the active server (after errors or an expired session).
  Future<void> reconnect() async {
    final profile = state.profile;
    if (profile == null) return;
    if (profile.isDemo) {
      ref.invalidateSelf();
      return;
    }
    _repository?.dispose();
    _repository = null;
    await _connect(++_generation, profile);
  }

  Future<void> submitPassword(String password, {bool remember = false}) async {
    final profile = state.profile;
    if (profile == null) return;
    if (remember) {
      final gen = _generation;
      await _secrets.write(profile.secretKey, profile.credentialBinding, password);
      // The user may have switched servers while the key store was busy.
      if (!_isCurrent(gen)) return;
      if (!profile.savePassword) {
        // Updating the profile restarts the session via activeServerProvider.
        await ref.read(serversProvider.notifier).save(profile.copyWith(savePassword: true));
        return;
      }
    }
    await _connect(++_generation, profile, password: password);
  }

  Future<void> submitTfa(String code, {TfaMethod method = TfaMethod.totp}) async {
    final s = state;
    final client = _pendingClient;
    if (s is! SessionNeedsTfa || client == null) return;
    final gen = _generation;
    try {
      await client.completeTfa(s.challenge, code, method: method);
      if (_isCurrent(gen)) _attach(s.profile, client);
    } on ProxmoxAuthException catch (e) {
      if (_isCurrent(gen)) state = SessionNeedsTfa(s.profile, s.challenge, error: e);
    } on ProxmoxException catch (e) {
      if (_isCurrent(gen)) state = SessionFailed(s.profile, e);
    }
  }
}

/// Thrown by [repositoryProvider] when no server is connected. Screens are
/// wrapped in a session gate, so this only surfaces in programming errors.
final class NotConnectedException implements Exception {
  const NotConnectedException();
}

final sessionConnectedProvider = Provider<bool>((ref) => ref.watch(sessionProvider) is SessionConnected);

final repositoryProvider = Provider<ProxmoxRepository>(
  (ref) => ref.watch(connectedRepositoryProvider) ?? (throw const NotConnectedException()),
);

/// For widgets, which can still be on screen when the connection ends.
final connectedRepositoryProvider = Provider<ProxmoxRepository?>(
  (ref) => switch (ref.watch(sessionProvider)) {
    SessionConnected(:final repository) => repository,
    _ => null,
  },
);

// -----------------------------------------------------------------------------
// Refresh helpers
// -----------------------------------------------------------------------------

/// A value plus the time it was fetched (for "updated 8 s ago").
final class Timestamped<T> {
  const Timestamped(this.value, this.at);
  final T value;
  final DateTime at;
}

/// Whether the app is in the foreground. [NetworkWatcher] keeps it current;
/// read, never watched, so leaving the app triggers no reload.
final appForegroundProvider = Provider<ValueNotifier<bool>>((ref) {
  final notifier = ValueNotifier(true);
  ref.onDispose(notifier.dispose);
  return notifier;
});

/// Re-runs the calling provider after the user's refresh interval. Riverpod
/// pauses providers that are not visible, so background tabs do not poll.
/// While the app is in the background a due refresh waits for its return,
/// so nothing polls the server from the pocket.
void autoRefresh(Ref ref, {double factor = 1}) {
  final interval = ref.watch(settingsProvider.select((s) => s.refreshInterval));
  if (interval == null) return;
  final foreground = ref.read(appForegroundProvider);
  VoidCallback? waiting;
  void stopWaiting() {
    final w = waiting;
    if (w != null) foreground.removeListener(w);
    waiting = null;
  }

  final timer = Timer(interval * factor, () {
    if (foreground.value) return ref.invalidateSelf();
    waiting = () {
      if (!foreground.value) return;
      stopWaiting();
      ref.invalidateSelf();
    };
    foreground.addListener(waiting!);
  });
  ref.onDispose(() {
    timer.cancel();
    stopWaiting();
  });
}
