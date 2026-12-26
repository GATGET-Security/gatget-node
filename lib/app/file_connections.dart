import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/files/files.dart';
import '../data/files/file_connection.dart';
import '../data/files/file_host.dart';
import '../data/ssh/ssh_host.dart';
import '../data/ssh/ssh_session.dart';
import '../data/storage/stores.dart';
import 'container_files.dart';
import 'providers.dart';
import 'share_providers.dart';
import 'ssh_providers.dart';

/// Where hidden files of broken connections are remembered. A run in the
/// background has none: only the open app knows which ones it still needs.
final leftoversStoreProvider = Provider<KeyValueStore?>((ref) => ref.watch(keyValueStoreProvider));

/// Open connections of the file manager. Switching the server ends all of
/// them, like the terminal sessions.
final fileConnectionsProvider = Provider<FileConnections>((ref) {
  ref.watch(activeServerProvider.select((s) => s?.id));
  final connections = FileConnections(
    (host, prompter) => switch (host) {
      SshHost() => ref.read(sshConnectorProvider).openFiles(host, prompter: prompter),
      ShareHost() => ref.read(shareConnectorProvider).open(host, prompter: prompter),
      _ => throw StateError('unknown host'),
    },
    (id) => ref.read(fileHostsProvider).byId(id),
    store: ref.read(leftoversStoreProvider),
  );
  // An edited or deleted host never keeps its old connection.
  ref
    ..listen(fileHostsProvider, (_, _) => connections.recheck())
    ..onDispose(connections.dispose);
  return connections;
});

/// One connection per host, shared by the list, the editor and the
/// transfers, closed when none of them needs it any more.
final class FileConnections {
  FileConnections(this._connect, this._host, {this.store, this.idle = const Duration(seconds: 45)});

  final Future<FileConnection> Function(FileHost host, SshPrompter? prompter) _connect;
  final FileHost? Function(String id) _host;
  final Duration idle;

  /// Remembers [_leftovers] when the app ends.
  final KeyValueStore? store;
  static String leftoversKey(String hostId) => 'files.leftovers.$hostId';

  /// Told when a connection opened or ended.
  void Function()? onChanged;

  /// Hosts with a connection right now.
  Set<String> get connected => {
    for (final MapEntry(:key, :value) in _open.entries)
      if (!value.connection.isClosed) key,
  };

  final _open = <String, ({String identity, FileConnection connection})>{};
  final _opening = <String, Future<FileConnection>>{};
  final _users = <String, int>{};
  final _timers = <String, Timer>{};

  /// Hidden files of this app on each host that a broken connection left,
  /// by their path.
  final _leftovers = <String, Map<String, HiddenFiles>>{};

  /// Of those, the ones an interrupted upload still needs.
  final _needed = <String>{};
  bool _disposed = false;

  static String _identity(FileHost h) =>
      '${h.credentialBinding}|${h.hostKeyFingerprint}|${h is ShareHost && h.encrypted}';

  /// Whether a connection made for [then] still is one the user wants [now].
  /// A host key that was confirmed for the first time is no change.
  static bool _fits(FileHost then, FileHost now) =>
      _identity(then) == _identity(now) ||
      then.hostKeyFingerprint == null && now is! ShareHost && then.credentialBinding == now.credentialBinding;

  /// Keeps the connection to [hostId] until [release].
  void hold(String hostId) {
    _users.update(hostId, (n) => n + 1, ifAbsent: () => 1);
    _timers.remove(hostId)?.cancel();
  }

  void release(String hostId) {
    final left = (_users[hostId] ?? 1) - 1;
    _users[hostId] = left;
    if (left > 0 || _disposed) return;
    _timers[hostId]?.cancel();
    _timers[hostId] = Timer(idle, () => _drop(hostId));
  }

  /// A new session on [hostId]. Without [prompter] it fails where the user
  /// would have to be asked. With [binding], only if the host is still that
  /// one: what was confirmed for one system never happens on another.
  Future<RemoteFs> open(String hostId, {required SshPrompter? prompter, String? binding}) async {
    void check() {
      final host = _host(hostId);
      if (binding != null && host != null && host.credentialBinding != binding) {
        throw RemoteFsException(FileFailure.changed, host.displayName);
      }
    }

    check();
    final connection = await _connection(hostId, prompter);
    check();
    final fs = await connection.open();
    if (_disposed) {
      unawaited(fs.close());
      throw const RemoteFsException(FileFailure.lost);
    }
    return fs;
  }

  Future<FileConnection> _connection(String hostId, SshPrompter? prompter) async {
    final current = _open[hostId];
    if (current != null && !current.connection.isClosed) return current.connection;
    final running = _opening[hostId];
    if (running != null) return running;
    final opening = () async {
      final host = _host(hostId);
      if (host == null || _disposed) throw const RemoteFsException(FileFailure.lost);
      final connection = await _connect(host, prompter);
      // Accepting a new host key changes the host while connecting.
      final now = _host(hostId);
      if (_disposed || now == null || !_fits(host, now)) {
        unawaited(connection.close());
        throw const RemoteFsException(FileFailure.lost);
      }
      _recall(now);
      _open[hostId] = (identity: _identity(now), connection: connection);
      onChanged?.call();
      await _tidy(hostId, connection);
      return connection;
    }();
    _opening[hostId] = opening;
    try {
      return await opening;
    } finally {
      _opening.remove(hostId)?.ignore();
    }
  }

  /// The rules of the file manager for a session on [hostId].
  FileOperations operations(String hostId, RemoteFs fs) => FileOperations(
    fs,
    onHidden: (hidden, {required exists}) {
      final all = _leftovers.putIfAbsent(hostId, () => {});
      exists ? all[hidden.path] = hidden : all.remove(hidden.path);
      if (!exists && _written.contains(hidden.path)) unawaited(_remember(hostId));
    },
    remember: (_) => _remember(hostId),
  );

  /// An upload depends on [temporary]: nothing tidies it away.
  void need(String hostId, String temporary) {
    if (_needed.add(temporary)) unawaited(_remember(hostId));
  }

  void forget(String temporary) => _needed.remove(temporary);

  /// The user gave up what [hidden] was for: whoever tidies it away takes a
  /// broken overwriting back. Returns whether anything is left of it.
  bool giveUp(String hostId, HiddenFiles hidden) {
    hidden.undo = true;
    forget(hidden.path);
    if (_leftovers[hostId]?.containsKey(hidden.path) != true) return false;
    unawaited(_remember(hostId));
    return true;
  }

  /// Paths of [_leftovers] that are in the [store].
  final _written = <String>{};

  Future<void> _remember(String hostId) async {
    final host = _known[hostId];
    if (host == null || host.demo) return;
    final paths = _leftovers[hostId] ?? const <String, HiddenFiles>{};
    _written.addAll(paths.keys);
    if (paths.isEmpty) return await store?.remove(leftoversKey(hostId));
    await store?.setString(leftoversKey(hostId), jsonEncode({'host': host.credentialBinding, 'hidden': paths}));
  }

  /// What an earlier run of the app left on [host], if it is still that one.
  void _recall(FileHost host) {
    if (_known.containsKey(host.id)) return;
    _known[host.id] = host;
    try {
      final raw = store?.getString(leftoversKey(host.id));
      if (raw == null || host.demo) return;
      final saved = jsonDecode(raw) as Map<String, Object?>;
      if (saved['host'] != host.credentialBinding) return;
      final paths = saved['hidden']! as Map<String, Object?>;
      final known = _leftovers.putIfAbsent(host.id, () => {});
      for (final MapEntry(:key, :value) in paths.entries) {
        if (value is Map<String, Object?> && key.endsWith('.gatget.tmp')) {
          known.putIfAbsent(key, () => HiddenFiles.fromJson(key, value));
        }
      }
      _written.addAll(paths.keys);
    } on Object {
      // Nothing that could be used.
    }
  }

  /// Hosts there was a connection to, as they were then.
  final _known = <String, FileHost>{};

  /// Removes what a broken connection left. Only paths this app created,
  /// with random names.
  Future<void> _tidy(String hostId, FileConnection connection) async {
    final left = [
      for (final h in _leftovers[hostId]?.values ?? const <HiddenFiles>[])
        if (!_needed.contains(h.path)) h,
    ];
    if (left.isEmpty) return;
    try {
      final fs = await connection.open();
      final ops = operations(hostId, fs);
      for (final hidden in left) {
        await ops.discard(hidden);
        if (fs.isClosed) return;
      }
      await fs.close();
    } on RemoteFsException {
      // Next time.
    }
  }

  void recheck() {
    for (final MapEntry(:key, :value) in _open.entries.toList()) {
      final host = _host(key);
      if (host == null || _identity(host) != value.identity) {
        _drop(key);
        _leftovers.remove(key);
        _known.remove(key);
      }
    }
  }

  void _drop(String hostId) {
    _timers.remove(hostId)?.cancel();
    final c = _open.remove(hostId);
    if (c == null) return;
    unawaited(c.connection.close());
    if (!_disposed) onChanged?.call();
  }

  void dispose() {
    _disposed = true;
    for (final MapEntry(:key, :value) in _leftovers.entries) {
      if (value.isNotEmpty) unawaited(_remember(key));
    }
    for (final id in _open.keys.toList()) {
      _drop(id);
    }
    for (final t in _timers.values) {
      t.cancel();
    }
  }
}
