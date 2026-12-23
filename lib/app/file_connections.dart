import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/files/files.dart';
import '../data/files/file_connection.dart';
import '../data/ssh/ssh_host.dart';
import '../data/ssh/ssh_session.dart';
import 'providers.dart';
import 'ssh_providers.dart';

/// Open connections of the file manager. Switching the server ends all of
/// them, like the terminal sessions.
final fileConnectionsProvider = Provider<FileConnections>((ref) {
  ref.watch(activeServerProvider.select((s) => s?.id));
  final connections = FileConnections(
    (host, prompter) => ref.read(sshConnectorProvider).openFiles(host, prompter: prompter),
    (id) => ref.read(sshHostsProvider.notifier).byId(id),
  );
  // An edited or deleted host never keeps its old connection.
  ref
    ..listen(sshHostsProvider, (_, _) => connections.recheck())
    ..onDispose(connections.dispose);
  return connections;
});

/// One connection per host, shared by the list, the editor and the
/// transfers, closed when none of them needs it any more.
final class FileConnections {
  FileConnections(this._connect, this._host, {this.idle = const Duration(seconds: 45)});

  final Future<FileConnection> Function(SshHost host, SshPrompter? prompter) _connect;
  final SshHost? Function(String id) _host;
  final Duration idle;

  final _open = <String, ({String identity, FileConnection connection})>{};
  final _opening = <String, Future<FileConnection>>{};
  final _users = <String, int>{};
  final _timers = <String, Timer>{};

  /// Hidden files of this app on each host that a broken connection left,
  /// and what they were to become.
  final _leftovers = <String, Map<String, String>>{};

  /// Of those, the ones an interrupted upload still needs.
  final _needed = <String>{};
  bool _disposed = false;

  static String _identity(SshHost h) => '${h.credentialBinding}|${h.hostKeyFingerprint}';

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
      if (_disposed || now == null || now.credentialBinding != host.credentialBinding) {
        unawaited(connection.close());
        throw const RemoteFsException(FileFailure.lost);
      }
      _open[hostId] = (identity: _identity(now), connection: connection);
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
    onTemporary: (path, target, {required exists}) {
      final paths = _leftovers.putIfAbsent(hostId, () => {});
      exists ? paths[path] = target : paths.remove(path);
    },
  );

  void need(String temporary) => _needed.add(temporary);
  void forget(String temporary) => _needed.remove(temporary);

  /// Removes what a broken connection left. Only paths this app created in
  /// this session, with random names.
  Future<void> _tidy(String hostId, FileConnection connection) async {
    final paths = [
      for (final e in _leftovers[hostId]?.entries ?? const <MapEntry<String, String>>[])
        if (!_needed.contains(e.key)) e,
    ];
    if (paths.isEmpty) return;
    try {
      final fs = await connection.open();
      final ops = operations(hostId, fs);
      for (final MapEntry(:key, :value) in paths) {
        await ops.discard(key, value);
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
      }
    }
  }

  void _drop(String hostId) {
    _timers.remove(hostId)?.cancel();
    final c = _open.remove(hostId);
    if (c != null) unawaited(c.connection.close());
  }

  void dispose() {
    _disposed = true;
    for (final id in _open.keys.toList()) {
      _drop(id);
    }
    for (final t in _timers.values) {
      t.cancel();
    }
  }
}
