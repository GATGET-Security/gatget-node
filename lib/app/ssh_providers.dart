import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/demo/demo_shell.dart';
import '../data/repository.dart';
import '../data/ssh/ssh_host.dart';
import '../data/ssh/ssh_session.dart';
import 'providers.dart';

const _hostsKey = 'ssh.hosts';

/// Saved SSH hosts (without secrets). The demo host is added while the demo
/// server is active and never persisted.
final sshHostsProvider = NotifierProvider<SshHostsController, List<SshHost>>(SshHostsController.new);

class SshHostsController extends Notifier<List<SshHost>> {
  SshHost _demo = SshHost.demoHost;

  @override
  List<SshHost> build() {
    final demo = ref.watch(activeServerProvider)?.isDemo ?? false;
    final saved = SshHost.decodeList(ref.read(keyValueStoreProvider).getString(_hostsKey));
    return [if (demo) _demo, ...saved];
  }

  SshHost? byId(String id) => state.where((h) => h.id == id).firstOrNull;

  List<SshHost> get _saved => state.where((h) => !h.demo).toList();

  Future<void> _persist(List<SshHost> saved) async {
    await ref.read(keyValueStoreProvider).setString(_hostsKey, SshHost.encodeList(saved));
    state = [...state.where((h) => h.demo), ...saved];
  }

  /// Adds or updates [host]. Secrets passed as `null` stay unchanged; an
  /// empty string deletes the stored value.
  Future<void> save(SshHost host, {String? password, String? privateKey, String? passphrase}) async {
    final secrets = ref.read(secretStoreProvider);
    Future<void> put(String kind, String? value) async {
      if (value == null) return;
      if (value.isEmpty) {
        await secrets.delete(host.secretKey(kind));
      } else {
        await secrets.write(host.secretKey(kind), value);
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
    final host = byId(id);
    if (host == null || host.demo) return;
    final secrets = ref.read(secretStoreProvider);
    for (final kind in ['password', 'key', 'passphrase']) {
      await secrets.delete(host.secretKey(kind));
    }
    await _persist(_saved..removeWhere((h) => h.id == id));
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
    final hosts = _ref.read(sshHostsProvider.notifier);
    // Always use the latest pin state.
    final host = hosts.byId(stale.id) ?? stale;
    if (host.demo) return _openDemo(host, prompter);

    final secrets = _ref.read(secretStoreProvider);
    String? password;
    String? privateKey;
    String? passphrase;
    if (host.auth == SshAuthMethod.password) {
      password = host.rememberPassword ? await secrets.read(host.secretKey('password')) : null;
      password ??= await prompter?.askPassword(host);
      if (password == null) throw const SshException(SshFailure.authFailed, 'password required');
    } else {
      privateKey = await secrets.read(host.secretKey('key'));
      if (privateKey == null || privateKey.isEmpty) throw const SshException(SshFailure.keyInvalid);
      passphrase = await secrets.read(host.secretKey('passphrase'));
    }

    Future<SshTerminalSession> attempt() => SshTerminalSession.connect(
      host: host,
      credentials: SshCredentials(password: password, privateKey: privateKey, passphrase: passphrase),
      prompter: prompter ?? const _NoPrompter(),
      onPin: (key) => hosts.pin(host.id, key),
      cols: cols,
      rows: rows,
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

  Future<TerminalSession> _openDemo(SshHost host, SshPrompter? prompter) async {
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
