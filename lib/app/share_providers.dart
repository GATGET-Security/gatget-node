import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/demo/demo_files.dart';
import '../data/files/device_fs.dart';
import '../data/files/file_connection.dart';
import '../data/files/file_host.dart';
import '../data/files/live_share_setup.dart';
import '../data/files/share_exception.dart';
import '../data/files/share_setup.dart';
import '../data/files/smb_fs.dart';
import '../data/files/webdav_fs.dart';
import '../data/ssh/ssh_session.dart';
import '../data/storage/stores.dart';
import 'file_browser.dart' show FileFavorites;
import 'file_connections.dart' show FileConnections;
import 'file_home.dart' show fileHomeProvider;
import 'file_places.dart';
import 'providers.dart';
import 'recent_files.dart';
import 'ssh_providers.dart' show demoModeProvider;

const _sharesKey = 'files.shares';

/// Every saved share regardless of the mode. Not for connecting.
List<ShareHost> savedShares(KeyValueStore kv) => ShareHost.decodeList(kv.getString(_sharesKey));

/// Shares usable right now, without secrets: SMB, WebDAV and folders of this
/// phone. As with SSH, the demo mode knows only its own.
final shareHostsProvider = NotifierProvider<ShareHosts, List<ShareHost>>(ShareHosts.new);

class ShareHosts extends Notifier<List<ShareHost>> {
  bool get _demoMode => ref.read(demoModeProvider);

  @override
  List<ShareHost> build() => ref.watch(demoModeProvider) ? DemoShares.hosts : _saved;

  List<ShareHost> get _saved => [...savedShares(ref.read(keyValueStoreProvider))];

  ShareHost? byId(String id) => state.where((h) => h.id == id).firstOrNull;

  static String newId() {
    final r = Random.secure();
    return List.generate(12, (_) => r.nextInt(36).toRadixString(36)).join();
  }

  Future<void> _persist(List<ShareHost> saved) async {
    await ref.read(keyValueStoreProvider).setString(_sharesKey, ShareHost.encodeList(saved));
    state = saved;
  }

  /// Adds or updates [host]. A [password] of `null` stays as it is, an empty
  /// one is deleted. If the share leads somewhere else now, the old one goes:
  /// it was entered for another place.
  Future<void> save(ShareHost host, {String? password}) async {
    if (host.demo || _demoMode) throw StateError('real shares cannot be changed in demo mode');
    final secrets = ref.read(boundSecretsProvider);
    final saved = _saved;
    final i = saved.indexWhere((h) => h.id == host.id);
    final old = i < 0 ? null : saved[i];
    final moved = old != null && !old.sameIdentity(host);
    if (old != null && old.issued && (password != null || moved)) await _revoke(old, unless: password);
    if (moved) await _forgetFiles(host.id);
    final keep = host.rememberPassword && !host.guest && host.kind != FileHostKind.device;
    if (!keep || password != null && password.isEmpty || password == null && moved) {
      await secrets.delete(host.secretKey);
    } else if (password != null) {
      await secrets.write(host.secretKey, host.credentialBinding, password);
    }
    // Without the password the server made, the next one is the user's own.
    final now = moved && password == null ? host.copyWith(issued: false) : host;
    i >= 0 ? saved[i] = now : saved.add(now);
    await _persist(saved);
  }

  Future<void> remove(String id) async {
    final host = _saved.where((h) => h.id == id).firstOrNull;
    if (host == null || _demoMode) return;
    final secrets = ref.read(boundSecretsProvider);
    if (host.issued) await _revoke(host);
    await secrets.delete(host.secretKey);
    await _persist(_saved..removeWhere((h) => h.id == id));
    if (host.kind == FileHostKind.device) await ref.read(deviceFoldersProvider).release(host.path);
    await _forgetFiles(id);
    final kv = ref.read(keyValueStoreProvider);
    await kv.remove(FileFavorites.keyOf(id));
    await kv.remove(FileConnections.leftoversKey(id));
  }

  /// Ends the password the server of [host] made for this app, if it is not
  /// the one that stays. Out of reach, it remains in the list of devices on
  /// the server, where the user can end it as well.
  Future<void> _revoke(ShareHost host, {String? unless}) async {
    final password = await ref.read(boundSecretsProvider).read(host.secretKey, host.credentialBinding);
    if (password == null || password == unless) return;
    unawaited(ref.read(shareSetupProvider).revoke(host, password).catchError((Object _) {}));
  }

  Future<void> _forgetFiles(String id) async {
    await ref.read(recentFilesProvider.notifier).forgetHost(id);
    await ref.read(filePlacesProvider(id).notifier).forget();
    ref.read(fileHomeProvider.notifier).forgetHost(id);
  }
}

/// The simulated shares. They keep changes until the server is switched.
final demoShareFilesProvider = Provider.family<DemoFiles, String>((ref, id) {
  ref.watch(activeServerProvider.select((s) => s?.id));
  return DemoFiles.share(DemoShares.hosts.firstWhere((h) => h.id == id).kind);
});

/// Signs in to one kind of share. Throws only [ShareException].
typedef ShareOpener = Future<FileConnection> Function(ShareHost host, String password);

final shareOpenersProvider = Provider<Map<FileHostKind, ShareOpener>>(
  (ref) => {
    FileHostKind.device: (host, _) => ref.read(deviceFoldersProvider).open(host.path),
    FileHostKind.smb: SmbConnection.connect,
    FileHostKind.webdav: WebDavConnection.connect,
  },
);

/// Finds out what is needed to set up a share. Replaced in tests.
final shareSetupProvider = Provider<ShareSetup>((ref) => const LiveShareSetup());

final browserProvider = Provider<Future<bool> Function(Uri page)>(
  (ref) =>
      (page) => launchUrl(page, mode: LaunchMode.externalApplication),
);

final deviceFoldersProvider = Provider<DeviceFolders>((ref) => const PlatformDeviceFolders());

/// Opens shares: finds the password, or asks for it.
final shareConnectorProvider = Provider<ShareConnector>(ShareConnector.new);

final class ShareConnector {
  ShareConnector(this._ref);
  final Ref _ref;

  Future<FileConnection> open(ShareHost stale, {required SshPrompter? prompter}) async {
    final host = _ref.read(shareHostsProvider.notifier).byId(stale.id);
    if (host == null || host.demo != stale.demo) throw const ShareException(ShareFailure.lost);
    if (host.demo) return _ref.read(demoShareFilesProvider(host.id));
    return connect(host, await _password(host, prompter));
  }

  /// With a host that need not be saved yet, for trying it out.
  Future<FileConnection> connect(ShareHost host, String password) =>
      (_ref.read(shareOpenersProvider)[host.kind] ?? (throw const ShareException(ShareFailure.other)))(host, password);

  /// `null` if there is none, or if nobody answers.
  Future<String?> passwordOf(ShareHost host, {SshPrompter? prompter}) async {
    try {
      return await _password(host, prompter);
    } on ShareException {
      return null;
    }
  }

  Future<String> _password(ShareHost host, SshPrompter? prompter) async {
    if (host.kind == FileHostKind.device || host.guest) return '';
    final saved = host.rememberPassword
        ? await _ref.read(boundSecretsProvider).read(host.secretKey, host.credentialBinding, purgeStale: true)
        : null;
    return saved ?? await prompter?.askPassword(host) ?? (throw const ShareException(ShareFailure.passwordRequired));
  }
}
