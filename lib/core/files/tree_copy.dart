import 'dart:async';
import 'dart:math';

import 'file_operations.dart';
import 'new_tree.dart';
import 'remote_file.dart';
import 'remote_fs.dart';
import 'remote_path.dart';

/// Copies a file or a directory, within one system or from one to another.
/// The content streams through this device and is never stored on it.
///
/// It can be continued: after [FileFailure.lost] call [run] again with new
/// sessions, and it goes on where it was. The rules are those of
/// [FileOperations]; between two systems also these:
///
/// * owners are not carried over, as the same number is somebody else there,
///   and neither are special permissions;
/// * links that lead out of what is copied are left out: on the other system
///   they would lead to something else.
///
/// The original is only read.
final class TreeCopy {
  TreeCopy(
    this.scan,
    this.to, {
    this.overwrite = false,
    this.keepAccess = false,
    this.verify = false,
    this.betweenSystems = false,
  }) : root = scan.roots.single;

  final TreeScan scan;
  final RemoteFile root;

  /// The new path. An existing file is only replaced with [overwrite], a
  /// directory never.
  final String to;
  final bool overwrite;
  final bool keepAccess;

  /// The other side sends everything back before it counts as copied.
  final bool verify;
  final bool betweenSystems;

  /// Special files (sockets, devices) that were left out.
  int skipped = 0;

  /// Links that were left out.
  int linksOut = 0;

  /// Files that changed while they were read.
  int changed = 0;

  HiddenFiles? _hidden;
  HiddenFiles? get hidden => _tree?.hidden ?? _hidden;
  RemoteFile? _written;

  /// The server was asked to copy it.
  bool _asked = false;
  NewTree? _tree;
  int _next = 0;
  int _before = 0;
  final _done = <String>{};

  /// Files an earlier attempt may have begun.
  final _begun = <String>{};

  /// So many small files are on their way at once: each takes several
  /// answers of both servers.
  static const _together = 6;
  static const _small = 256 * 1024;

  /// Continues until everything is there. [onProgress] counts the bytes that
  /// arrived, [onVerify] those that were compared.
  Future<void> run(
    RemoteFs source,
    FileOperations target, {
    CancelToken? cancel,
    void Function(HiddenFiles hidden)? onStarted,
    void Function(int bytes)? onProgress,
    void Function(int bytes)? onVerify,
  }) async {
    if (!betweenSystems && root.type == RemoteFileType.directory) {
      final parent = await target.fs.resolve(RemotePath.parent(to));
      if (RemotePath.isWithin(RemotePath.join(parent, RemotePath.name(to)), await source.resolve(root.path))) {
        throw RemoteFsException(FileFailure.intoItself, root.path);
      }
    }
    if (_next == 0 && _hidden == null) await _checkRoom(target);
    switch (root.type) {
      case RemoteFileType.file:
        await _file(source, target, cancel, onStarted, onProgress, onVerify);
      case RemoteFileType.directory:
        await _directory(source, target, cancel, onStarted, onProgress, onVerify);
      case RemoteFileType.link:
        if (betweenSystems) throw RemoteFsException(FileFailure.unsupported, root.path);
        await target.fs.makeLink(to, await source.readLink(root.path));
      case RemoteFileType.special:
        skipped++;
    }
  }

  Future<void> _checkRoom(FileOperations target) async {
    final room = await target.fs.fileSystem(RemotePath.parent(to));
    if (room != null && room.total > 0 && room.free < scan.bytes) throw RemoteFsException(FileFailure.noSpace, to);
  }

  /// Gives up an attempt that ended, as far as there is a connection.
  Future<void> discard(FileOperations target) async {
    await _tree?.discard(target);
    // A single file cleans up after itself.
  }

  /// [f] as an example for the copy.
  RemoteFile _like(RemoteFile f) => !betweenSystems
      ? f
      : RemoteFile(
          path: f.path,
          type: f.type,
          size: f.size,
          mode: f.mode == null ? null : f.mode! & 0x1ff,
          modified: f.modified,
        );

  Future<void> _file(
    RemoteFs source,
    FileOperations target,
    CancelToken? cancel,
    void Function(HiddenFiles hidden)? onStarted,
    void Function(int bytes)? onProgress,
    void Function(int bytes)? onVerify,
  ) async {
    if (_hidden case final left? when await target.isGone(left)) {
      // Did it take its place, and just the answer was lost?
      final now = await target.look(to), written = _written;
      if (now != null && written != null && FileOperations.isSame(now, written)) return await target.discard(left);
      throw RemoteFsException(FileFailure.changed, to);
    }
    final f = root;
    if (_onServer(target)) {
      // The server does it alone, in one step.
      if (!await _isUnchanged(source, f)) throw RemoteFsException(FileFailure.changed, f.path);
      final again = _asked;
      _asked = true;
      try {
        await (target.fs as WholeFileFs).copyFile(f.path, to);
      } on RemoteFsException catch (e) {
        // Only the answer to the first request was lost.
        if (!again || e.kind != FileFailure.exists) rethrow;
      }
      if ((await target.fs.stat(to, followLinks: false)).size != f.size) {
        throw RemoteFsException(FileFailure.incomplete, to);
      }
      onProgress?.call(f.size);
      if (verify) onVerify?.call(f.size);
      return;
    }
    await target.writeFile(
      target: to,
      open: (offset) async* {
        // The rest of another version would make a mixture of both.
        if (offset > 0 && !await _isUnchanged(source, f)) throw RemoteFsException(FileFailure.changed, f.path);
        yield* source.read(f.path, offset: offset, length: f.size - offset, expect: f);
      },
      size: f.size,
      overwrite: overwrite,
      like: _like(f),
      keepAccess: keepAccess,
      resume: _hidden,
      onStarted: (h) {
        _hidden = h;
        onStarted?.call(h);
      },
      onFinishing: (w) => _written = w,
      verify: verify,
      onProgress: onProgress,
      onVerify: onVerify,
      cancel: cancel,
    );
    await _checkSource(source, f);
  }

  bool _onServer(FileOperations target) => !betweenSystems && !overwrite && target.fs is WholeFileFs;

  /// That a file changed is no reason to give up the copy, as with logs; the
  /// user should know.
  Future<void> _checkSource(RemoteFs source, RemoteFile f) async {
    try {
      if (!await _isUnchanged(source, f)) changed++;
    } on RemoteFsException {
      // The copy is complete.
      changed++;
    }
  }

  Future<bool> _isUnchanged(RemoteFs source, RemoteFile f) async {
    final now = await source.stat(f.path, followLinks: false);
    return now.size == f.size && now.modified == f.modified;
  }

  Future<void> _directory(
    RemoteFs source,
    FileOperations target,
    CancelToken? cancel,
    void Function(HiddenFiles hidden)? onStarted,
    void Function(int bytes)? onProgress,
    void Function(int bytes)? onVerify,
  ) async {
    if (overwrite) throw RemoteFsException(FileFailure.exists, to);
    final tree = _tree ??= NewTree(to);
    await tree.begin(target, like: _like(root), onStarted: onStarted);
    final entries = scan.entries;
    final running = <String, int>{};
    void progress() => onProgress?.call(_before + running.values.fold(0, (a, b) => a + b));

    Future<void> add(RemoteFile f) async {
      final inside = _inside(f);
      if (!_done.contains(inside)) {
        // A file that changed since is sent anew, not continued.
        final resumable = _begun.add(inside) || await _isUnchanged(source, f);
        await tree.file(
          target,
          inside,
          open: (offset) => source.read(f.path, offset: offset, length: f.size - offset, expect: f),
          size: f.size,
          like: _like(f),
          keepAccess: keepAccess,
          resumable: resumable,
          verify: verify,
          onProgress: (n) {
            running[inside] = n;
            progress();
          },
          onVerify: f.size > _small ? (n) => onVerify?.call(_before + n) : null,
          cancel: cancel,
        );
        await _checkSource(source, f);
        _done.add(inside);
      }
      running[inside] = f.size;
    }

    while (_next < entries.length) {
      cancel?.check();
      final f = entries[_next];
      if (f.path == root.path) {
        _next++;
        continue;
      }
      switch (f.type) {
        case RemoteFileType.directory:
          await tree.directory(target, _inside(f), like: _like(f));
          _next++;
        case RemoteFileType.link:
          final leads = await source.readLink(f.path);
          if (!betweenSystems || staysInside(_inside(f), leads)) {
            await tree.link(target, _inside(f), leads);
          } else {
            linksOut++;
          }
          _next++;
        case RemoteFileType.special:
          skipped++;
          _next++;
        case RemoteFileType.file:
          var end = _next + 1;
          if (f.size <= _small) {
            bool follows(RemoteFile g) => g.type == RemoteFileType.file && g.size <= _small;
            while (end < min(entries.length, _next + _together) && follows(entries[end])) {
              end++;
            }
          }
          // All of them end before the next step, also after an error.
          Object? error;
          await Future.wait([
            for (final g in entries.getRange(_next, end))
              add(g).catchError((Object e) {
                if (error == null || e is RemoteFsException && e.kind == FileFailure.lost) error = e;
              }),
          ]);
          if (error case final e?) throw e;
          for (final g in entries.getRange(_next, end)) {
            _before += g.size;
          }
          _next = end;
          _done.clear();
          _begun.clear();
          running.clear();
          progress();
          if (verify) onVerify?.call(_before);
      }
    }
    // Everything is there, but not as it was asked for.
    if (!await tree.finish(target, keepAccess: keepAccess, cancel: cancel) && keepAccess) {
      throw RemoteFsException(FileFailure.attributes, to, 'copied');
    }
  }

  String _inside(RemoteFile f) => f.path.substring(root.path == RemotePath.root ? 1 : root.path.length + 1);

  /// Whether a link at [inside] surely leads to something in the same tree:
  /// first up, then only down. What lies on the way down may be another link,
  /// but that stays inside as well.
  static bool staysInside(String inside, String leads) {
    if (leads.isEmpty || leads.startsWith('/') || leads.contains('\u0000')) return false;
    var depth = '/'.allMatches(inside).length;
    var down = false;
    for (final part in leads.split('/')) {
      if (part.isEmpty || part == '.') continue;
      if (part == '..') {
        if (down || --depth < 0) return false;
      } else {
        down = true;
      }
    }
    return true;
  }
}
