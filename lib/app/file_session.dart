import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/files/files.dart';
import '../data/ssh/ssh_host.dart';
import '../data/ssh/ssh_session.dart';
import 'file_connections.dart';
import 'ssh_providers.dart';

/// Files of a host for a page that does not show a directory: the storage
/// analysis, the trash, a picture. Ends with the page.
final fileSessionProvider = Provider.autoDispose.family<FileSession, String>((ref, hostId) {
  final connections = ref.watch(fileConnectionsProvider)..hold(hostId);
  final session = FileSession._(connections, ref.read(sshHostsProvider.notifier).byId(hostId), hostId);
  ref.onDispose(() {
    unawaited(session._fs?.close());
    connections.release(hostId);
  });
  return session;
});

final class FileSession {
  FileSession._(this._connections, this._host, this.hostId);
  final FileConnections _connections;
  final SshHost? _host;
  final String hostId;
  RemoteFs? _fs;

  /// As in the file browser: a broken connection is opened again for the next
  /// action, never for one that began.
  Future<T> run<T>(Future<T> Function(FileOperations ops) action, {SshPrompter? prompter}) async {
    var fs = _fs;
    if (fs == null || fs.isClosed) {
      fs = _fs = await _connections.open(hostId, prompter: prompter, binding: _host?.credentialBinding);
    }
    return action(_connections.operations(hostId, fs));
  }
}
