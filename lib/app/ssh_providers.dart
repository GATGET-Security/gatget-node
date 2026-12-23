import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/demo/demo_files.dart';
import '../data/demo/demo_shell.dart';
import '../data/files/file_connection.dart';
import '../data/files/sftp_fs.dart';
import '../data/maintenance/records.dart' show MaintenanceStore;
import '../data/repository.dart';
import '../data/ssh/ssh_host.dart';
import '../data/ssh/ssh_session.dart';
import '../data/storage/stores.dart';
import 'file_browser.dart' show FileFavorites;
import 'file_connections.dart' show FileConnections;
import 'maintenance_providers.dart' show maintenanceRecordsProvider;
import 'providers.dart';

const _hostsKey = 'ssh.hosts';

/// SSH hosts usable right now (without secrets).
///
/// The demo mode is isolated from real machines: while the demo server is
/// active, only the simulated demo host is listed and real hosts can be
/// neither opened nor added; with a real server, the demo host is gone.
final sshHostsProvider = NotifierProvider<SshHostsController, List<SshHost>>(SshHostsController.new);

/// Whether the demo server is active (and real SSH hosts are off limits).
final demoModeProvider = Provider<bool>((ref) => ref.watch(activeServerProvider)?.isDemo ?? false);

/// Every saved SSH host regardless of the mode, e.g. so diagnostics can
/// mask their names. Not for connecting.
List<SshHost> savedSshHosts(KeyValueStore kv) => SshHost.decodeList(kv.getString(_hostsKey));

class SshHostsController extends Notifier<List<SshHost>> {
  SshHost _demo = SshHost.demoHost;

  bool get _demoMode => ref.read(demoModeProvider);

  @override
  List<SshHost> build() {
    final demo = ref.watch(demoModeProvider);
    return demo ? [_demo] : _saved;
  }

  SshHost? byId(String id) => state.where((h) => h.id == id).firstOrNull;

  /// The persisted list (never contains the demo host).
  List<SshHost> get _saved => [...savedSshHosts(ref.read(keyValueStoreProvider))];

  Future<void> _persist(List<SshHost> saved) async {
    await ref.read(keyValueStoreProvider).setString(_hostsKey, SshHost.encodeList(saved));
    state = _demoMode ? [_demo] : saved;
  }

  /// Adds or updates [host]. Secrets passed as `null` stay unchanged; an
  /// empty string deletes the stored value.
  ///
  /// Secrets are bound to the host's identity (address, port, user,
  /// method). If that identity changes, secrets that are not passed again
  /// are deleted: they were entered for another target.
  Future<void> save(SshHost host, {String? password, String? privateKey, String? passphrase}) async {
    if (host.demo || _demoMode) throw StateError('real SSH hosts cannot be changed in demo mode');
    final secrets = ref.read(boundSecretsProvider);
    final previous = _saved.where((h) => h.id == host.id).firstOrNull;
    final moved = previous != null && !previous.sameIdentity(host);
    Future<void> put(String kind, String? value) async {
      if (value == null) {
        if (moved) await secrets.delete(host.secretKey(kind));
        return;
      }
      if (value.isEmpty) {
        await secrets.delete(host.secretKey(kind));
      } else {
        await secrets.write(host.secretKey(kind), host.credentialBinding, value);
      }
    }

    await put('password', host.auth == SshAuthMethod.password && host.rememberPassword ? password : '');
    if (host.auth == SshAuthMethod.key) {
      await put('key', privateKey);
      await put('passphrase', passphrase);
    } else {
      await put('key', '');
      await put('passphrase', '');
    }
    final saved = _saved;
    final i = saved.indexWhere((h) => h.id == host.id);
    if (i >= 0) {
      saved[i] = host;
    } else {
      saved.add(host);
    }
    await _persist(saved);
  }

  Future<void> remove(String id) async {
    final host = _saved.where((h) => h.id == id).firstOrNull;
    if (host == null || _demoMode) return;
    final secrets = ref.read(boundSecretsProvider);
    for (final kind in ['password', 'key', 'passphrase']) {
      await secrets.delete(host.secretKey(kind));
    }
    await _persist(_saved..removeWhere((h) => h.id == id));
    await ref.read(keyValueStoreProvider).remove(FileFavorites.keyOf(id));
    await ref.read(keyValueStoreProvider).remove(FileConnections.leftoversKey(id));
    await ref.read(maintenanceRecordsProvider(MaintenanceStore.sshScope).notifier).forget('ssh/$id');
  }

  Future<void> pin(String id, SshHostKey key) async {
    final host = byId(id);
    if (host == null) return;
    final pinned = host.copyWith(hostKeyType: key.type, hostKeyFingerprint: key.fingerprint);
    if (host.demo) {
      _demo = pinned;
      state = [for (final h in state) h.demo ? pinned : h];
      return;
    }
    await _persist([for (final h in _saved) h.id == id ? pinned : h]);
  }

  /// Removes the pinned key, so the next connection asks again. Only done
  /// on explicit user request (e.g. after reinstalling the server).
  Future<void> forgetHostKey(String id) async {
    final host = byId(id);
    if (host == null) return;
    final cleared = host.copyWith(clearHostKey: true);
    if (host.demo) {
      _demo = cleared;
      state = [for (final h in state) h.demo ? cleared : h];
      return;
    }
    await _persist([for (final h in _saved) h.id == id ? cleared : h]);
  }
}

/// The files of the demo host. They keep changes until the server is switched.
final demoFilesProvider = Provider<DemoFiles>((ref) {
  ref.watch(activeServerProvider.select((s) => s?.id));
  return DemoFiles();
});

/// Opens SSH sessions: resolves secrets, asks the user where needed and
/// pins accepted host keys.
final sshConnectorProvider = Provider<SshConnector>(SshConnector.new);

final class SshConnector {
  SshConnector(this._ref);
  final Ref _ref;

  /// Fixed key of the simulated demo server.
  static final demoHostKey = SshHostKey(
    type: 'ssh-ed25519',
    fingerprint: sshFingerprint(utf8.encode('gatget-node-demo-host-key')),
  );

  Future<TerminalSession> open(SshHost stale, {required SshPrompter? prompter, int cols = 80, int rows = 24}) async {
    final host = _current(stale);
    if (host.demo) return _openDemo(host, prompter);
    return _withCredentials(
      host,
      prompter,
      (credentials, prompter, onPin) => SshTerminalSession.connect(
        host: host,
        credentials: credentials,
        prompter: prompter,
        onPin: onPin,
        cols: cols,
        rows: rows,
      ),
    );
  }

  /// Connects for commands without a terminal (maintenance). Never
  /// available for the demo host.
  Future<SshExec> openExec(SshHost stale, {required SshPrompter? prompter}) {
    final host = _current(stale);
    if (host.demo) throw const SshException(SshFailure.connection, 'demo host');
    return _withCredentials(
      host,
      prompter,
      (credentials, prompter, onPin) =>
          SshExecConnection.connect(host: host, credentials: credentials, prompter: prompter, onPin: onPin),
    );
  }

  /// Connects for files. The demo host has files of its own.
  Future<FileConnection> openFiles(SshHost stale, {required SshPrompter? prompter}) async {
    final host = _current(stale);
    if (host.demo) {
      await _verifyDemo(host, prompter);
      return _ref.read(demoFilesProvider);
    }
    return _withCredentials(
      host,
      prompter,
      (credentials, prompter, onPin) =>
          SftpConnection.connect(host: host, credentials: credentials, prompter: prompter, onPin: onPin),
    );
  }

  /// Only hosts of the current mode, with their latest pin state: the demo
  /// mode never reaches a real machine, and a real server never the demo.
  SshHost _current(SshHost stale) {
    final host = _ref.read(sshHostsProvider.notifier).byId(stale.id);
    if (host == null || host.demo != stale.demo) throw const SshException(SshFailure.connection, 'host not available');
    return host;
  }

  Future<T> _withCredentials<T>(
    SshHost host,
    SshPrompter? prompter,
    Future<T> Function(SshCredentials, SshPrompter, Future<void> Function(SshHostKey) onPin) connect,
  ) async {
    final hosts = _ref.read(sshHostsProvider.notifier);
    final secrets = _ref.read(boundSecretsProvider);
    final binding = host.credentialBinding;
    String? password;
    String? privateKey;
    String? passphrase;
    if (host.auth == SshAuthMethod.password) {
      password = host.rememberPassword
          ? await secrets.read(host.secretKey('password'), binding, purgeStale: true)
          : null;
      password ??= await prompter?.askPassword(host);
      if (password == null) throw const SshException(SshFailure.authFailed, passwordRequired);
    } else {
      privateKey = await secrets.read(host.secretKey('key'), binding, purgeStale: true);
      if (privateKey == null || privateKey.isEmpty) throw const SshException(SshFailure.keyInvalid);
      passphrase = await secrets.read(host.secretKey('passphrase'), binding, purgeStale: true);
    }

    Future<T> attempt() => connect(
      SshCredentials(password: password, privateKey: privateKey, passphrase: passphrase),
      prompter ?? const _NoPrompter(),
      (key) => hosts.pin(host.id, key),
    );

    try {
      return await attempt();
    } on SshException catch (e) {
      if (e.kind != SshFailure.passphraseRequired || prompter == null) rethrow;
      passphrase = await prompter.askPassphrase(host);
      if (passphrase == null) rethrow;
      return attempt();
    }
  }

  /// Detail of an [SshFailure.authFailed] that only means "not stored".
  static const passwordRequired = 'password required';

  Future<void> _verifyDemo(SshHost host, SshPrompter? prompter) async {
    switch (decideHostKey(host, demoHostKey)) {
      case HostKeyDecision.accept:
        break;
      case HostKeyDecision.mismatch:
        throw SshException(SshFailure.hostKeyMismatch, null, demoHostKey);
      case HostKeyDecision.askUser:
        final ok = await (prompter ?? const _NoPrompter()).confirmHostKey(host, demoHostKey);
        if (!ok) throw const SshException(SshFailure.hostKeyRejected);
        await _ref.read(sshHostsProvider.notifier).pin(host.id, demoHostKey);
    }
  }

  Future<TerminalSession> _openDemo(SshHost host, SshPrompter? prompter) async {
    await _verifyDemo(host, prompter);
    final repo = _ref.read(repositoryProvider);
    final overview = await repo.overview();
    return DemoShellSession(hostname: 'pve', isNode: true, guests: () => overview.guests);
  }
}

/// Used for automatic reconnects: never accepts unknown keys, never asks.
final class _NoPrompter implements SshPrompter {
  const _NoPrompter();

  @override
  Future<bool> confirmHostKey(SshHost host, SshHostKey key) async => false;

  @override
  Future<String?> askPassword(SshHost host) async => null;

  @override
  Future<String?> askPassphrase(SshHost host) async => null;
}
