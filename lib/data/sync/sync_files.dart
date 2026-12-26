import 'dart:convert';
import 'dart:io';

import '../../core/sync/sync.dart';
import 'sync_pair.dart';

/// What the app remembers about each pair: names, sizes and dates of files,
/// never their content. In the private directory of the app, which neither
/// other apps nor backups see.
abstract interface class SyncFiles {
  Future<SyncState> state(String id);
  Future<void> writeState(String id, SyncState state);

  /// The latest first.
  Future<List<SyncRun>> runs(String id);
  Future<void> addRun(String id, SyncRun run);

  /// Forgets what both sides agreed on, with [history] also that.
  Future<void> forget(String id, {bool history = true});
}

/// Keeps the history short: the same nothing again and again is one line.
List<SyncRun> withRun(List<SyncRun> runs, SyncRun run) =>
    [run, ...runs.skip(runs.isNotEmpty && runs.first.isLike(run) ? 1 : 0)].take(40).toList();

final class DiskSyncFiles implements SyncFiles {
  DiskSyncFiles(this._directory);
  final Future<String> Function() _directory;
  late final Future<Directory> _root = () async {
    return Directory(await _directory()).create(recursive: true);
  }();

  Future<File> _file(String id, String kind) async => File('${(await _root).path}/$id.$kind.json');

  Future<Object?> _read(String id, String kind) async {
    try {
      return jsonDecode(await (await _file(id, kind)).readAsString());
    } on Object {
      // Not there, or not readable: as if for the first time.
      return null;
    }
  }

  /// One after the other, and never half: the new file takes the place of
  /// the old one when it is complete.
  Future<void> _write(String id, String kind, Object? json) {
    final before = _writing;
    return _writing = () async {
      await before.catchError((Object _) {});
      final file = await _file(id, kind);
      final fresh = File('${file.path}.new');
      await fresh.writeAsString(jsonEncode(json), flush: true);
      await fresh.rename(file.path);
    }();
  }

  Future<void> _writing = Future.value();

  @override
  Future<SyncState> state(String id) async {
    try {
      return SyncState.fromJson(((await _read(id, 'state') ?? const <String, Object?>{}) as Map).cast());
    } on Object {
      return SyncState();
    }
  }

  @override
  Future<void> writeState(String id, SyncState state) => _write(id, 'state', state.toJson());

  @override
  Future<List<SyncRun>> runs(String id) async {
    final raw = await _read(id, 'runs');
    return [
      if (raw is List)
        for (final j in raw) ?SyncRun.tryParse(j),
    ];
  }

  @override
  Future<void> addRun(String id, SyncRun run) async =>
      _write(id, 'runs', [for (final r in withRun(await runs(id), run)) r.toJson()]);

  @override
  Future<void> forget(String id, {bool history = true}) async {
    await _writing.catchError((Object _) {});
    for (final kind in ['state', if (history) 'runs']) {
      final file = await _file(id, kind);
      if (file.existsSync()) await file.delete();
    }
  }
}

/// For the demo and tests.
final class MemorySyncFiles implements SyncFiles {
  final _states = <String, String>{};
  final _runs = <String, List<SyncRun>>{};

  @override
  Future<SyncState> state(String id) async => SyncState.fromJson((jsonDecode(_states[id] ?? '{}') as Map).cast());
  @override
  Future<void> writeState(String id, SyncState state) async => _states[id] = jsonEncode(state.toJson());
  @override
  Future<List<SyncRun>> runs(String id) async => _runs[id] ?? const [];
  @override
  Future<void> addRun(String id, SyncRun run) async => _runs[id] = withRun(await runs(id), run);
  @override
  Future<void> forget(String id, {bool history = true}) async {
    _states.remove(id);
    if (history) _runs.remove(id);
  }
}
