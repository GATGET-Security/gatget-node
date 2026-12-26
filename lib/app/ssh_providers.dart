import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/files/file_host.dart';
import '../data/demo/demo_files.dart';
import '../data/demo/demo_shell.dart';
import '../data/files/container_command.dart';
import '../data/files/file_connection.dart';
import '../data/files/sftp_fs.dart';
import '../data/maintenance/records.dart' show MaintenanceStore;
import '../data/repository.dart';
import '../data/ssh/ssh_diagnosis.dart';
import '../data/ssh/ssh_host.dart';
import '../data/ssh/ssh_session.dart';
import '../data/storage/stores.dart';
import 'container_files.dart';
import 'file_browser.dart' show FileFavorites;
import 'file_connections.dart' show FileConnections;
import 'file_home.dart' show fileHomeProvider;
import 'file_places.dart';
import 'maintenance_providers.dart' show maintenanceBackendProvider, maintenanceRecordsProvider;
import 'providers.dart';
import 'recent_files.dart';

const _hostsKey = 'ssh.hosts';

/// SSH hosts usable right now (without secrets).
///
/// The demo mode is isolated from real machines: while the demo server is
/// active, only the simulated demo hosts are listed and real hosts can be
/// neither opened nor added; with a real server, the demo hosts are gone.
final sshHostsProvider = NotifierProvider<SshHostsController, List<SshHost>>(SshHostsController.new);

/// Whether the demo server is active (and real SSH hosts are off limits).
final demoModeProvider = Provider<bool>((ref) => ref.watch(activeServerProvider)?.isDemo ?? false);

/// Every saved SSH host regardless of the mode, e.g. so diagnostics can
/// mask their names. Not for connecting.
List<SshHost> savedSshHosts(KeyValueStore kv) => SshHost.decodeList(kv.getString(_hostsKey));

class SshHostsController extends Notifier<List<SshHost>> {
  List<SshHost> _demo = SshHost.demoHosts;

  bool get _demoMode => ref.read(demoModeProvider);

  @override
  List<SshHost> build() {
    final demo = ref.watch(demoModeProvider);
    return demo ? _demo : _saved;
  }

  SshHost? byId(String id) => state.where((h) => h.id == id).firstOrNull;

  /// The persisted list (never contains a demo host).
  List<SshHost> get _saved => [...savedSshHosts(ref.read(keyValueStoreProvider))];

  Future<void> _persist(List<SshHost> saved) async {
    await ref.read(keyValueStoreProvider).setString(_hostsKey, SshHost.encodeList(saved));
    state = _demoMode ? _demo : saved;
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

    if (moved) await _forgetFiles(host.id);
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

  /// Calls a host without a name after the [system] it was found to be. A
  /// name the user gave stays.
  Future<void> nameAfter(String id, String system) async {
    final host = byId(id);
    if (host == null || host.demo || _demoMode || host.hasName || system.isEmpty) return;
    await _persist([for (final h in _saved) h.id == id ? h.copyWith(name: system) : h]);
  }

  Future<void> remove(String id) async {
    final host = _saved.where((h) => h.id == id).firstOrNull;
    if (host == null || _demoMode) return;
    final secrets = ref.read(boundSecretsProvider);
    for (final kind in ['password', 'key', 'passphrase']) {
      await secrets.delete(host.secretKey(kind));
    }
    await _persist(_saved..removeWhere((h) => h.id == id));
    await _forgetFiles(id);
    await ref.read(keyValueStoreProvider).remove(FileFavorites.keyOf(id));
    await ref.read(keyValueStoreProvider).remove(FileConnections.leftoversKey(id));
    await ref.read(maintenanceRecordsProvider(MaintenanceStore.sshScope).notifier).forget('ssh/$id');
  }

  /// What was seen on the host so far says nothing about another one.
  Future<void> _forgetFiles(String id) async {
    await ref.read(recentFilesProvider.notifier).forgetHost(id);
    await ref.read(filePlacesProvider(id).notifier).forget();
    ref.read(fileHomeProvider.notifier).forgetHost(id);
  }

  void _changeDemo(SshHost host) => state = _demo = [for (final h in _demo) h.id == host.id ? host : h];

  Future<void> pin(String id, SshHostKey key) async {
    final host = byId(id);
    if (host == null) return;
    final pinned = host.copyWith(hostKeyType: key.type, hostKeyFingerprint: key.fingerprint);
    if (host.demo) {
      return _changeDemo(pinned);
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
      return _changeDemo(cleared);
    }
    await _persist([for (final h in _saved) h.id == id ? cleared : h]);
  }
}

/// The files of the demo hosts. They keep changes until the server is
/// switched.
final demoFilesProvider = Provider<DemoFiles>((ref) {
  ref.watch(activeServerProvider.select((s) => s?.id));
  return DemoFiles();
});
final demoGuestFilesProvider = Provider<DemoFiles>((ref) {
  ref.watch(activeServerProvider.select((s) => s?.id));
  return DemoFiles.guest();
});

/// Files of the demo containers that have no SSH host of their own.
final demoContainerFilesProvider = Provider.family<DemoFiles, int>((ref, vmid) {
  ref.watch(activeServerProvider.select((s) => s?.id));
  return DemoFiles.container('ct$vmid');
});

/// Opens SSH sessions: resolves secrets, asks the user where needed and
/// pins accepted host keys.
final sshConnectorProvider = Provider<SshConnector>(SshConnector.new);

final class SshConnector {
  SshConnector(this._ref);
  final Ref _ref;

  /// Fixed keys of the simulated demo servers.
  static final demoHostKey = demoKeyOf(SshHost.demoHost);
  static SshHostKey demoKeyOf(SshHost host) =>
      SshHostKey(type: 'ssh-ed25519', fingerprint: sshFingerprint(utf8.encode('gatget-node-${host.id}-host-key')));

  Future<TerminalSession> open(
    SshHost stale, {
    required SshPrompter? prompter,
    int cols = 80,
    int rows = 24,
    String? directory,
  }) async {
    final host = _current(stale);
    if (host.demo) return _openDemo(host, prompter, directory);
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
        directory: directory,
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

  /// Connects for files. The demo hosts have files of their own.
  Future<FileConnection> openFiles(SshHost stale, {required SshPrompter? prompter}) async {
    if (stale.container != null) return _openContainer(stale, prompter);
    final host = _current(stale);
    if (host.demo) {
      await _verifyDemo(host, prompter);
      return _ref.read(host.id == SshHost.demoHost.id ? demoFilesProvider : demoGuestFilesProvider);
    }
    return _withCredentials(
      host,
      prompter,
      (credentials, prompter, onPin) =>
          SftpConnection.connect(host: host, credentials: credentials, prompter: prompter, onPin: onPin),
    );
  }

  /// The files of a container, from its node (ADR 0036). One sign-in: on the
  /// connection that will be used, the machine first proves to be the node.
  Future<FileConnection> _openContainer(SshHost stale, SshPrompter? prompter) async {
    SshHost current() {
      final now = _ref.read(containerHostsProvider).byId(stale.id);
      if (now == null || now.credentialBinding != stale.credentialBinding) {
        throw const SshException(SshFailure.connection, 'host not available');
      }
      return now;
    }

    final place = current().container!;
    final node = _current(place.nodeHost);
    if (node.demo) {
      await _verifyDemo(node, prompter);
      return _ref.read(demoContainerFilesProvider(place.vmid));
    }
    final connection = await _withCredentials(
      node,
      prompter,
      (credentials, prompter, onPin) =>
          SftpConnection.connect(host: node, credentials: credentials, prompter: prompter, onPin: onPin),
    );
    return connection.inside((exec) async {
      final sudo = await _ref.read(maintenanceBackendProvider).nodeNeedsSudo(place.node, exec);
      return ContainerCommand.build(node: place.node, vmid: place.vmid, marks: current().container!.marks, sudo: sudo);
    });
  }

  /// Looks how far the way to [stale] goes. Only when the user asks for it.
  Stream<SshDiagnosis> diagnose(SshHost stale, {required SshPrompter prompter}) async* {
    final host = _current(stale);
    if (host.demo) {
      await _verifyDemo(host, prompter);
      var d = const SshDiagnosis(program: 'SSH-2.0-OpenSSH_10.0p2 Debian-7');
      for (final step in DiagnosisStep.values) {
        await Future<void>.delayed(const Duration(milliseconds: 120));
        yield d = d.passed(step);
      }
      return;
    }
    SftpConnection? connection;
    try {
      yield* diagnoseSsh(
        host,
        signIn: (onMethods) async => connection = await _withCredentials(
          host,
          prompter,
          (credentials, prompter, onPin) => SftpConnection.connect(
            host: host,
            credentials: credentials,
            prompter: prompter,
            onPin: onPin,
            onMethods: onMethods,
          ),
        ),
        files: () async => (await connection!.open()).close(),
      );
    } finally {
      await connection?.close();
    }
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
    final presented = demoKeyOf(host);
    switch (decideHostKey(host, presented)) {
      case HostKeyDecision.accept:
        break;
      case HostKeyDecision.mismatch:
        throw SshException(SshFailure.hostKeyMismatch, null, presented);
      case HostKeyDecision.askUser:
        final ok = await (prompter ?? const _NoPrompter()).confirmHostKey(host, presented);
        if (!ok) throw const SshException(SshFailure.hostKeyRejected);
        await _ref.read(sshHostsProvider.notifier).pin(host.id, presented);
    }
  }

  Future<TerminalSession> _openDemo(SshHost host, SshPrompter? prompter, String? directory) async {
    await _verifyDemo(host, prompter);
    final repo = _ref.read(repositoryProvider);
    final overview = await repo.overview();
    final node = host.id == SshHost.demoHost.id;
    final files = _ref.read(node ? demoFilesProvider : demoGuestFilesProvider);
    return DemoShellSession(
      hostname: node ? 'pve' : 'fileserver',
      isNode: node,
      guests: () => overview.guests,
      directory: directory,
      entries: directory == null
          ? null
          : [
              for (final f in await (await files.open()).list(directory))
                if (!f.name.startsWith('.')) f.name,
            ],
    );
  }
}

/// Used for automatic reconnects: never accepts unknown keys, never asks.
final class _NoPrompter implements SshPrompter {
  const _NoPrompter();

  @override
  Future<bool> confirmHostKey(SshHost host, SshHostKey key) async => false;

  @override
  Future<String?> askPassword(FileHost host) async => null;

  @override
  Future<String?> askPassphrase(SshHost host) async => null;
}
