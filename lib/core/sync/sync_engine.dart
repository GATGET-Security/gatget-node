import 'dart:async';
import 'dart:typed_data';

import '../files/content_hash.dart';
import '../files/file_operations.dart';
import '../files/remote_file.dart';
import '../files/remote_fs.dart';
import '../files/remote_path.dart';
import '../files/text_file.dart';
import 'sync_plan.dart';
import 'sync_rules.dart';
import 'sync_scan.dart';
import 'sync_state.dart';

/// What the user decided about a conflict.
enum SyncChoice { left, right, both, later }

/// How far it is.
final class SyncProgress {
  const SyncProgress({this.path, this.done = 0, this.total = 0, this.bytes = 0, this.totalBytes = 0});
  final String? path;
  final int done;
  final int total;
  final int bytes;
  final int totalBytes;
}

/// What came of it.
final class SyncReport {
  SyncReport();
  factory SyncReport.fromJson(Map<String, Object?> j) {
    int n(String key) => j[key] as int? ?? 0;
    return SyncReport()
      ..toRight = n('toRight')
      ..toLeft = n('toLeft')
      ..deleted = n('deleted')
      ..bytes = n('bytes')
      ..open = n('open')
      ..more = n('more')
      ..stopped = FileFailure.values.asNameMap()[j['stopped']]
      ..trouble.addAll([
        for (final t in j['trouble'] as List? ?? const [])
          if (t case [final String path, final String what])
            (path: path, what: SyncTrouble.values.asNameMap()[what] ?? SyncTrouble.failed),
      ]);
  }

  /// Files that arrived, new or changed.
  int toRight = 0;
  int toLeft = 0;
  int deleted = 0;
  int bytes = 0;

  /// Conflicts that nobody has decided yet.
  int open = 0;
  final trouble = <({String path, SyncTrouble what})>[];

  /// More of [trouble] than is written down.
  int more = 0;

  /// Why it ended before everything was done.
  FileFailure? stopped;

  static const maxTrouble = 200;

  bool get didNothing => toRight + toLeft + deleted == 0;
  bool get isComplete => stopped == null && open == 0 && !trouble.any((t) => t.what != SyncTrouble.link);

  void note(String path, SyncTrouble what) =>
      trouble.length < maxTrouble ? trouble.add((path: path, what: what)) : more++;

  Map<String, Object?> toJson() => {
    'toRight': toRight,
    'toLeft': toLeft,
    'deleted': deleted,
    'bytes': bytes,
    if (open > 0) 'open': open,
    if (more > 0) 'more': more,
    'stopped': ?stopped?.name,
    if (trouble.isNotEmpty)
      'trouble': [
        for (final t in trouble) [t.path, t.what.name],
      ],
  };
}

/// Carries out a [SyncPlan] by the rules of [FileOperations] (ADR 0042):
///
/// * before each change both files are looked at again; if one is not what
///   the plan saw, it is left for the next time;
/// * a file only gets its name when it is complete and, unless switched off,
///   was read back; what loses in a conflict goes to [SyncTree.removed];
/// * what is remembered about a file changes only after the file did. If the
///   app or the connection ends in between, the next run sees two files that
///   are the same, never a deletion.
final class SyncEngine {
  SyncEngine({
    required RemoteFs left,
    required RemoteFs right,
    required this.state,
    required this.save,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    FileOperations on(RemoteFs fs, Set<HiddenFiles> known) => FileOperations(
      fs,
      clock: clock,
      onHidden: (hidden, {required exists}) {
        known.removeWhere((h) => h.path == hidden.path);
        if (exists) known.add(hidden);
      },
      remember: (_) => save(),
    );
    this.left = on(left, state.hiddenLeft);
    this.right = on(right, state.hiddenRight);
  }

  late final FileOperations left;
  late final FileOperations right;
  final SyncState state;

  /// Writes [state] down, before the next step.
  final Future<void> Function() save;
  final DateTime Function() _clock;

  /// Files this small are copied several at once, as each takes some answers.
  static const _small = 256 * 1024;
  static const _together = 4;

  /// From here on a broken copy goes on where it stopped.
  static const _large = 4 * 1024 * 1024;

  bool _isLost(RemoteFsException e) => e.kind == FileFailure.lost || left.fs.isClosed || right.fs.isClosed;

  FileOperations _side(bool right) => right ? this.right : left;

  /// Finishes what the last run could not, then compares both sides.
  Future<SyncPlan> prepare(
    String leftRoot,
    String rightRoot,
    SyncRules rules, {
    CancelToken? cancel,
    void Function(int left, int right)? onProgress,
  }) async {
    final broken = await _tidy();
    await _finishSwap();
    final fold = !left.fs.traits.caseSensitive || !right.fs.traits.caseSensitive;
    var l = 0, r = 0;
    final trees = await [
      SyncTree.read(
        left.fs,
        leftRoot,
        filter: rules.filter,
        fold: fold,
        cancel: cancel,
        onProgress: (n) => onProgress?.call(l = n, r),
      ),
      SyncTree.read(
        right.fs,
        rightRoot,
        filter: rules.filter,
        fold: fold,
        cancel: cancel,
        onProgress: (n) => onProgress?.call(l, r = n),
      ),
    ].wait.onError<ParallelWaitError<Object?, List<AsyncError?>>>((e, _) => throw e.errors.nonNulls.first.error);
    return SyncPlan.of(
      trees[0],
      trees[1],
      state,
      rules,
      fold: fold,
      broken: [for (final (:right, :path) in broken) ?_below(trees[right ? 1 : 0].root, path)],
    );
  }

  static String? _below(String root, String path) {
    final top = root == '/' ? root : '$root/';
    return path.startsWith(top) ? path.substring(top.length) : null;
  }

  late SyncPlan _plan;
  late SyncReport _report;
  CancelToken? _cancel;
  void Function(SyncProgress progress)? _onProgress;
  int _done = 0;
  int _bytes = 0;
  final _moving = <String, int>{};
  String? _path;
  DateTime _saved = DateTime(0);

  void _tell() => _onProgress?.call(
    SyncProgress(
      path: _path,
      done: _done,
      total: _plan.items.length,
      bytes: _bytes + _moving.values.fold(0, (a, b) => a + b),
      totalBytes: _plan.bytes,
    ),
  );

  /// Does what [plan] says. Conflicts without a choice stay open.
  Future<SyncReport> run(
    SyncPlan plan, {
    Map<String, SyncChoice> choices = const {},
    CancelToken? cancel,
    void Function(SyncProgress progress)? onProgress,
  }) async {
    _plan = plan;
    final report = _report = SyncReport();
    _cancel = cancel;
    _onProgress = onProgress;
    _done = _bytes = 0;
    for (final t in plan.trouble) {
      report.note(t.path, t.what);
    }
    state.entries.addAll(plan.agreed);
    plan.forgotten.forEach(state.entries.remove);
    state.differ.removeWhere((key, _) => !plan.left.files.containsKey(key) || !plan.right.files.containsKey(key));
    try {
      await save();
      final small = <SyncItem>[];
      Future<void> flush() async {
        final batch = small.toList();
        small.clear();
        final results = await Future.wait([
          for (final i in batch) _one(i).then<Object?>((_) => null, onError: (Object e) => e),
        ]);
        if (results.nonNulls.firstOrNull case final e?) throw e;
        await _savedNow(5);
      }

      for (final item in plan.items) {
        cancel?.check();
        final i = _decided(item, choices[item.key]);
        if (i == null) {
          _done++;
          continue;
        }
        if (i.act == SyncAct.create && i.size <= _small) {
          small.add(i);
          if (small.length == _together) await flush();
          continue;
        }
        await flush();
        await _one(i);
        await _savedNow(5);
      }
      await flush();
      await _dropPending();
    } on RemoteFsException catch (e) {
      report.stopped = e.kind;
    } finally {
      await save();
    }
    return report;
  }

  Future<void> _savedNow(int seconds) async {
    final now = _clock();
    if (now.difference(_saved).abs() < Duration(seconds: seconds)) return;
    _saved = now;
    await save();
  }

  /// `null` if there is nothing to do (yet).
  SyncItem? _decided(SyncItem i, SyncChoice? choice) {
    if (i.act != SyncAct.conflict) return i;
    final direction = _plan.rules.direction;
    switch (choice) {
      case null || SyncChoice.later:
        _report.open++;
        return null;
      case SyncChoice.both:
        return i.as(SyncAct.keepBoth, toRight: direction.right);
      case SyncChoice.left || SyncChoice.right:
        final toRight = choice == SyncChoice.left;
        if (toRight ? direction.right : direction.left) return i.as(SyncAct.replace, toRight: toRight);
        // Nothing is written against the direction: they may differ.
        state.entries[i.key] = SyncEntry.apart(SyncMark.of(i.left!), SyncMark.of(i.right!), keptRight: !toRight);
        return null;
    }
  }

  /// One step. What only concerns this file is noted, all else ends the run.
  Future<void> _one(SyncItem i) async {
    _path = i.path;
    _tell();
    try {
      await _do(i);
    } on RemoteFsException catch (e) {
      if (_isLost(e)) throw RemoteFsException(FileFailure.lost, e.path);
      final what = switch (e.kind) {
        FileFailure.permission || FileFailure.readOnly || FileFailure.protected => SyncTrouble.permission,
        FileFailure.changed || FileFailure.exists || FileFailure.notFound => SyncTrouble.changed,
        FileFailure.incomplete => SyncTrouble.damaged,
        FileFailure.unsafe => SyncTrouble.large,
        FileFailure.failed ||
        FileFailure.unsupported ||
        FileFailure.attributes ||
        FileFailure.crossDevice ||
        FileFailure.device ||
        FileFailure.mountPoint => SyncTrouble.failed,
        _ => null,
      };
      if (what == null) rethrow;
      _report.note(i.path, what);
    } finally {
      _moving.remove(i.key);
    }
    _done++;
    if (i.act.index <= SyncAct.keepBoth.index) _bytes += i.size;
    _tell();
  }

  Future<void> _do(SyncItem i) async {
    final to = _side(i.toRight);
    switch (i.act) {
      case SyncAct.makeDirectory:
        final path = _plan.targetOf(i);
        await _parent(i.toRight, path);
        await to.fs.makeDirectory(path);
        state.entries[i.key] = const SyncEntry.directory();
      case SyncAct.create:
        final path = _plan.targetOf(i);
        if (await to.look(path) != null) throw RemoteFsException(FileFailure.changed, path);
        await _create(i, path);
        await _agree(i, path);
        _count(i);
      case SyncAct.update || SyncAct.replace:
        await _exchange(i);
        await _agree(i, i.target!.path);
        _count(i);
      case SyncAct.keepBoth:
        await _keepBoth(i);
      case SyncAct.compare:
        await _compare(i);
      case SyncAct.delete:
        final f = i.target!;
        await _same(to, f);
        await to.checkRemovable(f.path);
        await _parent(i.toRight, f.path);
        if (_plan.rules.deletion == SyncDeletion.forever && !_isUnread(i)) {
          await to.fs.removeFile(f.path);
        } else {
          await to.fs.rename(f.path, await _removedPath(i.toRight, i.path));
        }
        state.entries.remove(i.key);
        _report.deleted++;
      case SyncAct.removeDirectory:
        final f = i.target!;
        await to.checkRemovable(f.path);
        await _parent(i.toRight, f.path);
        try {
          await to.fs.removeDirectory(f.path);
          state.entries.remove(i.key);
        } on RemoteFsException catch (e) {
          // Something came into it: it stays.
          if (e.kind != FileFailure.failed && e.kind != FileFailure.exists) rethrow;
        }
      case SyncAct.conflict:
        break;
    }
  }

  bool _isUnread(SyncItem i) => state.entries[i.key]?.unread ?? false;

  void _count(SyncItem i) {
    i.toRight ? _report.toRight++ : _report.toLeft++;
    _report.bytes += i.size;
  }

  /// [f] is still what the plan saw.
  Future<void> _same(FileOperations ops, RemoteFile f) async {
    final now = await ops.look(f.path);
    if (now == null || now.type != f.type || !SyncMark.of(f).matches(now)) {
      throw RemoteFsException(FileFailure.changed, f.path);
    }
  }

  /// The folder of [path] is where it was, and no link that leads elsewhere.
  Future<void> _parent(bool right, String path) async {
    final fs = _side(right).fs;
    if (!fs.traits.links) return;
    final parent = RemotePath.parent(path);
    if (await fs.resolve(parent) != parent) throw RemoteFsException(FileFailure.changed, parent);
  }

  /// After both files were seen again to be the same.
  Future<void> _agree(SyncItem i, String path) async {
    final to = _side(i.toRight), from = _side(!i.toRight);
    final written = await to.look(path), source = await from.look(i.source!.path);
    if (written == null || written.size != i.size) throw RemoteFsException(FileFailure.changed, path);
    final mark = SyncMark.of(i.source!), other = SyncMark.of(written);
    state.entries[i.key] = i.toRight ? SyncEntry.file(mark, other) : SyncEntry.file(other, mark);
    state.differ.remove(i.key);
    // It is copied again the next time.
    if (source == null || !mark.matches(source)) _report.note(i.path, SyncTrouble.changed);
  }

  /// Copies the source of [i] to [path], where nothing is.
  Future<void> _create(SyncItem i, String path, {String? as, RemoteFile? like}) async {
    final from = _side(!i.toRight), to = _side(i.toRight), source = i.source!;
    final rules = _plan.rules;
    final rights = from.fs.traits.rights && to.fs.traits.rights;
    HiddenFiles? resume;
    if (state.pending case final p? when i.size >= _large) {
      if (p.path == i.key && p.toRight == i.toRight && p.source.matches(source)) {
        final left = HiddenFiles.fromJson(p.hidden['at']! as String, p.hidden);
        // An exchange has a new name for each attempt; this one goes on.
        if (as == null ? left.target == path : RemotePath.parent(left.target) == RemotePath.parent(path)) {
          resume = left;
          if (as != null) as = left.target;
        }
      }
    }
    if (resume != null && as != null && await to.isGone(resume)) {
      // It got its name, and only the answer was lost. Its content proves it.
      final there = await to.look(as);
      if (there?.type == RemoteFileType.file && there!.size == source.size) {
        final sums = await Future.wait([_sum(from.fs, source), _sum(to.fs, there)]);
        if (sameBytes(sums[0], sums[1])) {
          _fresh = as;
          return;
        }
      }
      resume = null;
    }
    if (resume == null && i.size >= _large) await _dropPending();
    final target = as ?? path;
    final room = i.size >= _small ? await to.fs.fileSystem(RemotePath.parent(target)) : null;
    if (room != null && room.total > 0 && resume == null && room.free < i.size + _large) {
      throw RemoteFsException(FileFailure.noSpace, target);
    }
    HiddenFiles? started = resume;
    SyncPending pending(HiddenFiles hidden) => SyncPending(
      path: i.key,
      toRight: i.toRight,
      source: SyncMark.of(source),
      hidden: {...hidden.toJson(), 'at': hidden.path},
    );
    try {
      await to.writeFile(
        target: target,
        open: (offset) => from.fs.read(source.path, offset: offset, expect: source),
        size: source.size,
        resume: resume,
        like:
            like ??
            (rights
                ? RemoteFile(
                    path: source.path,
                    type: source.type,
                    size: source.size,
                    mode: source.mode == null ? null : source.mode! & 0x1ff,
                    modified: source.modified,
                  )
                : null),
        modified: source.modified,
        keepAccess: like != null || rules.access,
        verify: rules.verify,
        cancel: _cancel,
        // At the start, and once more before the file gets its name.
        stay: () async {
          await _parent(i.toRight, target);
          await _same(from, source);
        },
        onStarted: (hidden) {
          started = hidden;
          if (i.size < _large) return;
          // Also if the app ends without another word.
          state.pending = pending(hidden);
          unawaited(save());
        },
        onProgress: (n) {
          _moving[i.key] = n;
          _tell();
        },
      );
      if (as != null) {
        // Until the exchange it is still on its way.
        _fresh = as;
      } else if (i.size >= _large) {
        state.pending = null;
      }
    } on RemoteFsException catch (e) {
      if (i.size >= _large) {
        state.pending = _isLost(e) && started != null ? pending(started!) : null;
      }
      rethrow;
    }
  }

  String _fresh = '';

  Future<void> _dropPending() async {
    final p = state.pending;
    if (p == null) return;
    final ops = _side(p.toRight), hidden = HiddenFiles.fromJson(p.hidden['at']! as String, p.hidden);
    try {
      await ops.discard(hidden);
      final fresh = hidden.target;
      if (fresh.endsWith('.new.gatget.tmp') && await ops.look(fresh) != null) await ops.fs.removeFile(fresh);
    } on RemoteFsException catch (e) {
      if (_isLost(e)) rethrow;
    }
    state.pending = null;
  }

  /// New content for a file that is there.
  Future<void> _exchange(SyncItem i) async {
    final from = _side(!i.toRight), to = _side(i.toRight);
    final source = i.source!, target = i.target!;
    final fs = to.fs;
    await _same(to, target);
    await _parent(i.toRight, target.path);
    final keeps = _isUnread(i) || i.act == SyncAct.replace && _plan.rules.deletion != SyncDeletion.forever;
    final fits = source.size <= FileOperations.maxOverwrite && target.size <= FileOperations.maxOverwrite;
    if (fs is WholeFileFs || fits) {
      if (keeps) {
        // The file stays, with all that belongs to it; its content is kept.
        final aside = await _removedPath(i.toRight, i.path);
        if (fs is WholeFileFs) {
          await fs.copyFile(target.path, aside);
        } else {
          await to.writeFile(
            target: aside,
            open: (offset) => fs.read(target.path, offset: offset, expect: target),
            size: target.size,
            like: target,
            cancel: _cancel,
            stay: () => _same(to, target),
          );
        }
      }
      await to.writeFile(
        target: target.path,
        open: (offset) => from.fs.read(source.path, offset: offset, expect: source),
        size: source.size,
        overwrite: true,
        verify: _plan.rules.verify,
        cancel: _cancel,
        stay: () async {
          await _parent(i.toRight, target.path);
          await _same(from, source);
          await _same(to, target);
        },
        onProgress: (n) {
          _moving[i.key] = n;
          _tell();
        },
      );
      if (source.modified case final at? when fs.traits.setsModified && fs is! WholeFileFs) {
        await to.tolerate(() => fs.setModified(target.path, at));
      }
      return;
    }
    if (fs.traits.rights && !_plan.rules.exchange) throw RemoteFsException(FileFailure.unsafe, target.path);
    // Complete next to the old one first, then both change their names.
    final id = to.hiddenFor(target.path).path;
    final stem = id.substring(0, id.length - '.gatget.tmp'.length);
    await _create(
      i,
      target.path,
      as: '$stem.new.gatget.tmp',
      like: fs.traits.rights
          ? RemoteFile(
              path: target.path,
              type: target.type,
              size: source.size,
              mode: target.mode,
              uid: target.uid,
              gid: target.gid,
              modified: source.modified,
            )
          : null,
    );
    final old = keeps ? await _removedPath(i.toRight, i.path) : '$stem.old.gatget.tmp';
    await _same(to, target);
    state.pending = null;
    state.swap = SyncSwap(right: i.toRight, target: target.path, fresh: _fresh, old: old);
    await save();
    await fs.rename(target.path, old);
    await fs.rename(_fresh, target.path);
    if (!keeps) await fs.removeFile(old);
    state.swap = null;
    await save();
  }

  /// Removes what a broken run left, except what can still be used. Returns
  /// the files that it overwrote only in part and that still are not whole.
  Future<List<({bool right, String path})>> _tidy() async {
    final broken = <({bool right, String path})>[];
    for (final (ops, known) in [(left, state.hiddenLeft), (right, state.hiddenRight)]) {
      for (final hidden in known.toList()) {
        if (hidden.path == state.pending?.hidden['at']) continue;
        await ops.discard(hidden);
        if (ops.fs.isClosed) throw RemoteFsException(FileFailure.lost, hidden.path);
        if (hidden.hasBegun && known.any((h) => h.path == hidden.path)) {
          broken.add((right: ops == right, path: hidden.target));
        }
      }
    }
    return broken;
  }

  /// An exchange that broke off between two names. In every state there is a
  /// complete file, and only what surely is of no use any more is removed.
  Future<void> _finishSwap() async {
    final s = state.swap;
    if (s == null) return;
    final ops = _side(s.right), fs = ops.fs;
    final kept = !s.old.endsWith('.gatget.tmp');
    final target = await ops.look(s.target), fresh = await ops.look(s.fresh), old = await ops.look(s.old);
    if (target == null && fresh != null) {
      await fs.rename(s.fresh, s.target);
      if (old != null && !kept) await fs.removeFile(s.old);
    } else if (target == null && old != null) {
      await fs.rename(s.old, s.target);
    } else if (target != null && fresh != null && old == null) {
      await fs.removeFile(s.fresh);
    } else if (target != null && fresh == null && old != null && !kept) {
      await fs.removeFile(s.old);
    }
    // All three: somebody made a new file of that name in between. The two
    // hidden ones stay, as nobody knows which one is still wanted.
    state.swap = null;
    await save();
  }

  Future<void> _keepBoth(SyncItem i) async {
    final to = _side(i.toRight), from = _side(!i.toRight);
    final target = i.target!;
    await _same(to, target);
    await _same(from, i.source!);
    await _parent(i.toRight, target.path);
    final day = _clock().toIso8601String().substring(0, 10);
    final name = target.name, dot = name.lastIndexOf('.');
    final marked = dot <= 0
        ? '$name (conflict $day)'
        : '${name.substring(0, dot)} (conflict $day)${name.substring(dot)}';
    final folder = RemotePath.parent(target.path), otherFolder = RemotePath.parent(i.source!.path);
    String free = marked;
    for (var n = 2; ; n++) {
      final taken =
          await to.look(RemotePath.join(folder, free)) != null ||
          await from.look(RemotePath.join(otherFolder, free)) != null;
      if (!taken) break;
      if (n > 50) throw RemoteFsException(FileFailure.exists, target.path);
      free = RemotePath.numbered(marked, n);
    }
    if (!RemotePath.isValidName(free)) throw RemoteFsException(FileFailure.failed, target.path);
    final aside = RemotePath.join(folder, free);
    await to.fs.rename(target.path, aside);
    state.entries.remove(i.key);
    await _create(i, target.path);
    await _agree(i, target.path);
    _count(i);
    if (_plan.rules.direction != SyncDirection.both) return;
    // The other one comes over, too.
    final moved = await to.fs.stat(aside, followLinks: false);
    final parent = RemotePath.parent('/${i.path}');
    final below = RemotePath.join(parent, free).substring(1);
    final back = SyncItem(
      SyncAct.create,
      SyncTree.keyOf(below, fold: _plan.fold),
      below,
      toRight: !i.toRight,
      left: i.toRight ? null : moved,
      right: i.toRight ? moved : null,
      size: moved.size,
    );
    final path = RemotePath.join(otherFolder, free);
    await _create(back, path);
    await _agree(back, path);
    _count(back);
  }

  Future<void> _compare(SyncItem i) async {
    final l = i.left!, r = i.right!;
    final sums = await Future.wait([_sum(left.fs, l), _sum(right.fs, r)]);
    if (sameBytes(sums[0], sums[1])) {
      await _same(left, l);
      await _same(right, r);
      state.entries[i.key] = SyncEntry.file(SyncMark.of(l), SyncMark.of(r));
      return;
    }
    final next = _plan.decide(i.as(SyncAct.conflict));
    if (next.act == SyncAct.conflict) {
      state.differ[i.key] = SyncEntry.file(SyncMark.of(l), SyncMark.of(r));
      _report.open++;
    } else {
      await _do(next);
    }
  }

  Future<Uint8List> _sum(RemoteFs fs, RemoteFile f) async {
    final hash = ContentHash();
    await for (final chunk in fs.read(f.path, expect: f)) {
      _cancel?.check();
      hash.add(chunk);
    }
    return hash.sum;
  }

  /// A new name below [SyncTree.removed], with its folders.
  Future<String> _removedPath(bool right, String below) async {
    final ops = _side(right), fs = ops.fs;
    final root = (right ? _plan.right : _plan.left).root;
    final day = _clock().toIso8601String().substring(0, 10);
    var folder = root;
    for (final part in [SyncTree.removed, day, ...below.split('/')..removeLast()]) {
      folder = RemotePath.join(folder, part);
      final there = await ops.look(folder);
      if (there == null) {
        try {
          await fs.makeDirectory(folder, mode: fs.traits.rights ? FileOperations.onlyOwner : null);
        } on RemoteFsException catch (e) {
          if (e.kind != FileFailure.exists) rethrow;
        }
      } else if (there.type != RemoteFileType.directory) {
        throw RemoteFsException(FileFailure.failed, folder);
      }
    }
    final name = RemotePath.name('/$below');
    for (var n = 1; n < 1000; n++) {
      final path = RemotePath.join(folder, n == 1 ? name : RemotePath.numbered(name, n));
      if (await ops.look(path) == null) return path;
    }
    throw RemoteFsException(FileFailure.exists, folder);
  }
}
