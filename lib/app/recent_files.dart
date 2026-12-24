import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/ssh/ssh_host.dart';
import 'providers.dart';
import 'ssh_providers.dart';

/// A file the user opened. Only where it is and when: never its content.
final class RecentFile {
  const RecentFile({required this.hostId, required this.path, required this.openedAt});

  static RecentFile? tryParse(Object? raw) => switch (raw) {
    {'host': final String host, 'path': final String path, 'at': final int at} when path.startsWith('/') => RecentFile(
      hostId: host,
      path: path,
      openedAt: DateTime.fromMillisecondsSinceEpoch(at),
    ),
    _ => null,
  };

  final String hostId;
  final String path;
  final DateTime openedAt;

  bool isAt(String hostId, String path) => this.hostId == hostId && this.path == path;

  Map<String, Object> toJson() => {'host': hostId, 'path': path, 'at': openedAt.millisecondsSinceEpoch};
}

final class RecentFilesState {
  const RecentFilesState({this.enabled = true, this.files = const []});

  /// Whether the user wants files to be remembered.
  final bool enabled;

  /// Newest first.
  final List<RecentFile> files;
}

/// The files opened last, on this phone only. The user can clear the list
/// or switch it off, which clears it as well.
final recentFilesProvider = NotifierProvider<RecentFiles, RecentFilesState>(RecentFiles.new);

class RecentFiles extends Notifier<RecentFilesState> {
  static const storageKey = 'files.recent';
  static const limit = 30;

  /// The demo starts fresh with every app start and leaves nothing behind.
  bool get _demo => ref.read(demoModeProvider);

  @override
  RecentFilesState build() {
    if (ref.watch(demoModeProvider)) return RecentFilesState(files: _demoFiles());
    return _load();
  }

  RecentFilesState _load() {
    try {
      final saved = jsonDecode(ref.read(keyValueStoreProvider).getString(storageKey) ?? '{}') as Map<String, dynamic>;
      return RecentFilesState(
        enabled: saved['on'] != false,
        files: [for (final f in saved['files'] as List? ?? const []) ?RecentFile.tryParse(f)],
      );
    } on Object {
      return const RecentFilesState();
    }
  }

  Future<void> _save(RecentFilesState next) async {
    state = next;
    if (_demo) return;
    await _write(next);
  }

  Future<void> _write(RecentFilesState s) async {
    final store = ref.read(keyValueStoreProvider);
    if (s.enabled && s.files.isEmpty) return store.remove(storageKey);
    await store.setString(storageKey, jsonEncode({'on': s.enabled, 'files': s.files}));
  }

  Future<void> opened(String hostId, String path) async {
    if (!state.enabled) return;
    final rest = state.files.where((f) => !f.isAt(hostId, path));
    await _save(
      RecentFilesState(
        files: [RecentFile(hostId: hostId, path: path, openedAt: DateTime.now()), ...rest].take(limit).toList(),
      ),
    );
  }

  Future<void> remove(RecentFile file) => _keep((f) => !f.isAt(file.hostId, file.path));

  Future<void> clear() => _keep((_) => false);

  Future<void> _keep(bool Function(RecentFile) test) =>
      _save(RecentFilesState(enabled: state.enabled, files: state.files.where(test).toList()));

  Future<void> setEnabled({required bool enabled}) => _save(RecentFilesState(enabled: enabled));

  /// The host is gone, or is another system from now on.
  Future<void> forgetHost(String hostId) => _keep((f) => f.hostId != hostId);

  static List<RecentFile> _demoFiles() {
    final now = DateTime.now();
    RecentFile file(SshHost host, String path, Duration ago) =>
        RecentFile(hostId: host.id, path: path, openedAt: now.subtract(ago));
    return [
      file(SshHost.demoHost, '/opt/homepage/compose.yaml', const Duration(minutes: 40)),
      file(SshHost.demoGuestHost, '/etc/samba/smb.conf', const Duration(hours: 20)),
      file(SshHost.demoHost, '/etc/network/interfaces', const Duration(days: 3)),
    ];
  }
}
