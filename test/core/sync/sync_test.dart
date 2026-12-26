import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/core/sync/sync.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/files/file_host.dart';

/// Loses the answer to one change that did take effect, which is the worst
/// moment for a connection to break.
class _LossyFs implements RemoteFs {
  _LossyFs(this._fs, this._side);
  final RemoteFs _fs;
  final _Side _side;

  Future<void> _change(Future<void> Function() change) async {
    await change();
    if (_side.losesAfter case final n?) {
      _side.losesAfter = n - 1;
      if (n > 0) return;
      _side
        ..losesAfter = null
        ..demo.breaksAfter = 0;
      throw const RemoteFsException(FileFailure.lost);
    }
  }

  @override
  Future<void> rename(String from, String to) => _change(() => _fs.rename(from, to));
  @override
  Future<void> removeFile(String path) => _change(() => _fs.removeFile(path));
  @override
  Future<void> removeDirectory(String path) => _change(() => _fs.removeDirectory(path));
  @override
  Future<void> makeDirectory(String path, {int? mode}) => _change(() => _fs.makeDirectory(path, mode: mode));

  @override
  FileTraits get traits => _fs.traits;
  @override
  Future<String> home() => _fs.home();
  @override
  Future<String> resolve(String path) => _fs.resolve(path);
  @override
  Future<List<RemoteFile>> list(String path) => _fs.list(path);
  @override
  Stream<List<RemoteFile>> entries(String path) => _fs.entries(path);
  @override
  Future<RemoteFile> stat(String path, {bool followLinks = true}) => _fs.stat(path, followLinks: followLinks);
  @override
  Future<String> readLink(String path) => _fs.readLink(path);
  @override
  Future<FileSystemInfo?> fileSystem(String path) => _fs.fileSystem(path);
  @override
  Future<void> makeLink(String path, String target) => _fs.makeLink(path, target);
  @override
  Future<void> setMode(String path, int mode) => _fs.setMode(path, mode);
  @override
  Future<void> setOwner(String path, int uid, int gid) => _fs.setOwner(path, uid, gid);
  @override
  Future<void> setModified(String path, DateTime modified) => _fs.setModified(path, modified);
  @override
  Stream<Uint8List> read(String path, {int offset = 0, int? length, RemoteFile? expect}) =>
      _fs.read(path, offset: offset, length: length, expect: expect);
  @override
  Future<RemoteWriter> openForAttributes(String path) => _fs.openForAttributes(path);
  @override
  Future<RemoteWriter> create(String path, {bool private = false, int? size}) =>
      _fs.create(path, private: private, size: size);
  @override
  Future<RemoteWriter> openForWriting(String path, {int offset = 0, bool readable = false}) async {
    if (_side.inUse.contains(path)) throw RemoteFsException(FileFailure.failed, path, 'in use');
    return _fs.openForWriting(path, offset: offset, readable: readable);
  }

  @override
  bool get isClosed => _fs.isClosed;
  @override
  Future<void> close() => _fs.close();
}

class _Side {
  _Side(this.kind, this.root)
    : demo = kind == null
          ? DemoFiles(latency: Duration.zero, bytesPerSecond: 0)
          : DemoFiles.share(kind, latency: Duration.zero, bytesPerSecond: 0);
  final FileHostKind? kind;
  final String root;
  final DemoFiles demo;
  int? losesAfter;

  /// Somebody else holds these open: they can be read, but not written.
  final inUse = <String>{};
  late RemoteFs fs;

  Future<RemoteFs> open() async {
    if (demo.isClosed) demo.repair();
    fs = await demo.open();
    return fs is WholeFileFs ? fs : _LossyFs(fs, this);
  }

  String at(String path) => '$root/$path';
  static Uint8List bytes(String s) => Uint8List.fromList(utf8.encode(s));

  Future<void> put(String path, String content, {DateTime? modified, int? mode}) async {
    final ops = FileOperations(fs);
    for (final up in SyncTree.above(path)) {
      if (await ops.look(at(up)) == null) await fs.makeDirectory(at(up));
    }
    if (await ops.look(at(path)) != null) await fs.removeFile(at(path));
    await ops.writeFile(target: at(path), open: (o) => Stream.value(bytes(content)), size: utf8.encode(content).length);
    if (modified != null && fs.traits.setsModified) await fs.setModified(at(path), modified);
    if (mode != null) await fs.setMode(at(path), mode);
  }

  Future<void> delete(String path) => fs.removeFile(at(path));

  /// Contents by path, with what the app put there itself if [all].
  Future<Map<String, String>> files({bool all = false}) async {
    final out = <String, String>{};
    final waiting = [root];
    while (waiting.isNotEmpty) {
      for (final f in await fs.list(waiting.removeLast())) {
        final below = f.path.substring(root.length + 1);
        if (!all && (below == SyncTree.removed || f.name.endsWith('.gatget.bak'))) continue;
        if (f.type == RemoteFileType.directory) {
          waiting.add(f.path);
        } else if (f.type == RemoteFileType.file) {
          out[below] = utf8.decode([await for (final c in fs.read(f.path)) ...c]);
        }
      }
    }
    return out;
  }
}

class _Pair {
  _Pair(this.left, this.right);
  final _Side left;
  final _Side right;
  SyncState state = SyncState();
  SyncRules rules = const SyncRules(
    direction: SyncDirection.both,
    deletion: SyncDeletion.keep,
    conflict: SyncConflict.keepBoth,
  );
  late SyncEngine engine;

  static Future<_Pair> of([FileHostKind? l, FileHostKind? r = FileHostKind.smb]) async {
    final pair = _Pair(_Side(l, '/srv/sync'), _Side(r, '/Documents/sync'));
    await pair.left.open();
    await pair.right.open();
    if (await FileOperations(pair.left.fs).look('/srv') == null) await pair.left.fs.makeDirectory('/srv');
    if (await FileOperations(pair.right.fs).look('/Documents') == null) await pair.right.fs.makeDirectory('/Documents');
    await pair.left.fs.makeDirectory(pair.left.root);
    await pair.right.fs.makeDirectory(pair.right.root);
    return pair;
  }

  Future<SyncPlan> plan() async {
    var saved = jsonEncode(state.toJson());
    // As after a new start of the app: only what was written down counts.
    engine = SyncEngine(
      left: await left.open(),
      right: await right.open(),
      state: state = SyncState.fromJson((jsonDecode(saved) as Map).cast()),
      save: () async => saved = jsonEncode(engine.state.toJson()),
    );
    _saved = () => saved;
    return engine.prepare(left.root, right.root, rules);
  }

  late String Function() _saved;

  Future<SyncReport> sync({Map<String, SyncChoice> choices = const {}}) async {
    final p = await plan();
    final report = await engine.run(p, choices: choices);
    state = SyncState.fromJson((jsonDecode(_saved()) as Map).cast());
    return report;
  }

  Future<void> expectSame() async {
    left.demo.repair();
    right.demo.repair();
    expect(await left.files(), await right.files());
  }
}

void main() {
  test('filters', () {
    final test = const SyncFilter(exclude: ['*.tmp', 'cache/', 'photos/raw/*', '/top.txt', 'Thumbs.db']).compile();
    bool out(String path, {bool directory = false}) => test(path, directory: directory, size: 1);
    expect(out('a/b/x.TMP'), isTrue);
    expect(out('a/cache', directory: true), isTrue);
    expect(out('a/cache'), isFalse);
    expect(out('photos/raw/a.cr2'), isTrue);
    expect(out('other/photos/raw/a.cr2'), isFalse);
    expect(out('a/thumbs.db'), isTrue);
    expect(out('a/notes.txt'), isFalse);
    expect(const SyncFilter(exclude: ['*a*a*a*a*a*a*a*a*b']).compile()('a' * 250, directory: false, size: 1), isFalse);
    expect(const SyncFilter(maxBytes: 10).compile()('a', directory: false, size: 11), isTrue);
    final rules = SyncRules.fromJson(
      (jsonDecode(
        jsonEncode(
          const SyncRules(
            direction: SyncDirection.both,
            deletion: SyncDeletion.keep,
            filter: SyncFilter(exclude: ['x'], maxBytes: 3, hidden: true),
            verify: false,
          ).toJson(),
        ),
      ) as Map).cast(),
    );
    expect((rules.deletion, rules.filter.maxBytes, rules.verify), (SyncDeletion.keep, 3, false));
    expect(SyncRules.fromJson(const {'deletion': 'everything'}).deletion, SyncDeletion.never);
  });

  for (final (l, r) in [
    (null, FileHostKind.smb),
    (FileHostKind.device, FileHostKind.webdav),
    (FileHostKind.webdav, null),
  ]) {
    final name = '${l?.name ?? 'sftp'} and ${r?.name ?? 'sftp'}';
    group(name, () {
      late _Pair p;
      setUp(() async => p = await _Pair.of(l, r));

      test('both get what the other one has, changes and deletions', () async {
        await p.left.put('a.txt', 'from the left');
        await p.left.put('deep/er/b.txt', 'b');
        await p.right.put('c.txt', 'from the right');
        await p.right.put('same.txt', 'same');
        await p.left.put('same.txt', 'same');
        var report = await p.sync();
        expect((report.toRight, report.toLeft, report.isComplete), (2, 1, true));
        await p.expectSame();
        report = await p.sync();
        expect((report.didNothing, report.isComplete), (true, true));

        await p.left.put('c.txt', 'changed on the left');
        await p.right.put('a.txt', 'changed on the right!');
        await p.right.delete('deep/er/b.txt');
        report = await p.sync();
        expect((report.toRight, report.toLeft, report.deleted), (1, 1, 1));
        await p.expectSame();
        expect((await p.left.files()).keys, isNot(contains('deep/er/b.txt')));
        // What was deleted is still there, apart.
        final kept = (await p.left.files(all: true)).entries.where((e) => e.key.startsWith(SyncTree.removed));
        expect(kept.single.value, 'b');
        expect((await p.sync()).didNothing, isTrue);
      });

      test('a conflict waits for the user and is settled as they say', () async {
        p.rules = p.rules.copyWith(conflict: SyncConflict.ask);
        for (final n in ['l', 'r', 'b', 'w']) {
          await p.left.put('$n.txt', 'first');
        }
        await p.sync();
        for (final n in ['l', 'r', 'b', 'w']) {
          await p.left.put('$n.txt', 'on the left');
          await p.right.put('$n.txt', 'over on the right');
        }
        var report = await p.sync();
        expect((report.open, report.didNothing, report.isComplete), (4, true, false));
        report = await p.sync(choices: {'l.txt': SyncChoice.left, 'r.txt': SyncChoice.right, 'b.txt': SyncChoice.both});
        expect(report.open, 1);
        final left = await p.left.files(), right = await p.right.files();
        expect((left['l.txt'], right['l.txt']), ('on the left', 'on the left'));
        expect((left['r.txt'], right['r.txt']), ('over on the right', 'over on the right'));
        expect((left['w.txt'], right['w.txt']), ('on the left', 'over on the right'));
        final both = left.keys.where((k) => k.startsWith('b')).toList();
        expect(both, hasLength(2));
        expect({for (final k in both) left[k]}, {'on the left', 'over on the right'});
        expect({for (final k in both) right[k]}, {'on the left', 'over on the right'});
        // Neither of the losers is gone.
        final all = {...(await p.left.files(all: true)).values, ...(await p.right.files(all: true)).values};
        expect(all, containsAll(['on the left', 'over on the right']));
        expect(
          (await p.right.files(all: true)).entries.where((e) => e.key.startsWith('.gatget')).single.value,
          'over on the right',
        );
      });

      test('same size: only the content tells', () async {
        p.rules = p.rules.copyWith(conflict: SyncConflict.ask);
        final day = DateTime.utc(2026, 3);
        await p.left.put('a.txt', 'aaaa', modified: day);
        await p.right.put('a.txt', 'aaaa', modified: day.add(const Duration(days: 1)));
        await p.left.put('b.txt', 'bbbb');
        await p.right.put('b.txt', 'BBBB', modified: day);
        final report = await p.sync();
        expect((report.open, report.didNothing), (1, true));
        expect(p.state.entries.keys, ['a.txt']);
        // Now it is known, and the user can decide.
        expect((await p.plan()).conflicts.single.path, 'b.txt');
        await p.sync(choices: {'b.txt': SyncChoice.left});
        expect((await p.right.files())['b.txt'], 'bbbb');
        expect((await p.plan()).isEmpty, isTrue);
      });
    });
  }

  group('one way', () {
    late _Pair p;
    setUp(() async {
      p = await _Pair.of();
      p.rules = const SyncRules();
      await p.left.put('a.txt', 'one');
      await p.left.put('b.txt', 'two');
      await p.right.put('extra.txt', 'only here');
      await p.sync();
    });

    test('the source is never written to, and extra files stay', () async {
      expect((await p.left.files()).keys.toSet(), {'a.txt', 'b.txt'});
      expect((await p.right.files()).keys.toSet(), {'a.txt', 'b.txt', 'extra.txt'});
      await p.right.delete('a.txt');
      await p.sync();
      expect((await p.right.files())['a.txt'], 'one');
    });

    test('nothing is deleted unless that was asked for', () async {
      await p.left.delete('a.txt');
      expect((await p.sync()).didNothing, isTrue);
      expect(await p.right.files(), contains('a.txt'));
      // Also not later, when the rule changes.
      p.rules = p.rules.copyWith(deletion: SyncDeletion.forever);
      expect((await p.sync()).deleted, 0);
      expect(await p.right.files(), contains('a.txt'));
      await p.left.delete('b.txt');
      expect((await p.sync()).deleted, 1);
      expect(await p.right.files(), isNot(contains('b.txt')));
      expect(await p.right.files(), contains('extra.txt'));
    });

    test('what was changed at the destination is not overwritten silently', () async {
      await p.right.put('a.txt', 'changed at the destination');
      var report = await p.sync();
      expect((report.open, report.didNothing), (1, true));
      // The destination may differ, if the user says so.
      report = await p.sync(choices: {'a.txt': SyncChoice.right});
      expect(report.open, 0);
      expect((await p.left.files())['a.txt'], 'one');
      expect((await p.sync()).open, 0);

      // That was no agreement: a new version of the source is a new question.
      await p.left.put('a.txt', 'one, once more');
      report = await p.sync();
      expect((report.open, report.didNothing), (1, true));
      expect((await p.right.files())['a.txt'], 'changed at the destination');
      report = await p.sync(choices: {'a.txt': SyncChoice.right});
      // Nor does it follow that it may go, whatever happens to the source.
      p.rules = p.rules.copyWith(deletion: SyncDeletion.forever);
      await p.left.delete('a.txt');
      expect((await p.sync()).didNothing, isTrue);
      expect((await p.right.files())['a.txt'], 'changed at the destination');

      // As soon as the rules allow to carry the choice out, it is asked again.
      await p.left.put('a.txt', 'here again');
      await p.sync(choices: {'a.txt': SyncChoice.right});
      p.rules = p.rules.copyWith(direction: SyncDirection.both, conflict: SyncConflict.ask);
      expect((await p.plan()).conflicts.map((c) => c.key), contains('a.txt'));
    });
  });

  test('a disk that is not there deletes nothing without being seen', () async {
    final p = await _Pair.of();
    for (var i = 0; i < 30; i++) {
      await p.left.put('d/$i.txt', 'number $i');
    }
    await p.sync();
    for (var i = 0; i < 30; i++) {
      await p.right.delete('d/$i.txt');
    }
    final plan = await p.plan();
    expect(plan.alarms, {SyncAlarm.rightEmpty, SyncAlarm.manyDeletions});
    // A folder that is gone altogether is an error, not an empty one.
    await p.right.fs.removeDirectory(p.right.at('d'));
    await p.right.fs.removeDirectory(p.right.root);
    await expectLater(p.plan(), throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', FileFailure.notFound)));
  });

  test('links, names and kinds that do not fit are left alone and named', () async {
    final p = await _Pair.of(null, FileHostKind.smb);
    await p.left.put('ok.txt', 'ok');
    await p.left.put('what?.txt', 'not on Windows');
    await p.left.put('Case.txt', 'upper');
    await p.left.put('case.txt', 'lower!');
    await p.left.put('kind', 'a file');
    await p.right.put('kind/inside.txt', 'in a folder');
    await p.left.fs.makeLink(p.left.at('away'), '/etc');
    final report = await p.sync();
    expect(
      {for (final t in report.trouble) t.path.toLowerCase(): t.what},
      {
        'what?.txt': SyncTrouble.name,
        'case.txt': SyncTrouble.sameName,
        'kind': SyncTrouble.kind,
        'away': SyncTrouble.link,
      },
    );
    expect(await p.right.files(), {'ok.txt': 'ok', 'kind/inside.txt': 'in a folder'});
    expect((await p.left.files())['kind'], 'a file');
  });

  test('a file that is only half overwritten is nobody\'s newer version', () async {
    final p = await _Pair.of();
    p.rules = p.rules.copyWith(conflict: SyncConflict.newer, deletion: SyncDeletion.forever);
    final past = DateTime.utc(2025);
    const size = 3 * 1024 * 1024;
    final fresh = 'N' * size;
    await p.left.put('a.doc', 'o' * size, modified: past);
    await p.left.put('b.txt', 'b');
    await p.sync();
    await p.left.put('a.doc', fresh, modified: past.add(const Duration(days: 1)));
    Future<bool> isTorn() async {
      p.right.demo.repair();
      final now = (await p.right.files())['a.doc']!;
      return now.contains('o') && now.contains('N');
    }

    for (var after = 5; after < 400; after++) {
      p.right.demo.breaksAfter = after;
      await p.sync();
      if (await isTorn()) break;
    }
    expect(await isTorn(), isTrue);
    p.right.inUse.add(p.right.at('a.doc'));
    await p.left.put('c.txt', 'c');
    final report = await p.sync();
    expect(report.trouble, [(path: 'a.doc', what: SyncTrouble.broken)]);
    expect((report.isComplete, report.toLeft, report.toRight), (false, 0, 1));
    expect((await p.left.files())['a.doc'], fresh);

    p.right.inUse.clear();
    expect((await p.sync()).isComplete, isTrue);
    await p.expectSame();
    expect((await p.left.files())['a.doc'], fresh);
    expect((await p.right.files(all: true)).keys, isNot(contains(endsWith('.tmp'))));
  });

  test('what was taken for the same unread is kept once it is replaced or deleted', () async {
    final p = await _Pair.of(null, null);
    p.rules = p.rules.copyWith(deletion: SyncDeletion.forever);
    const size = 1024 * 1024 + 1;
    final at = DateTime.utc(2025);
    for (final name in ['a.bin', 'b.bin']) {
      await p.left.put(name, 'l' * size, modified: at);
      await p.right.put(name, 'r' * size, modified: at);
    }
    expect((await p.sync()).didNothing, isTrue);
    await p.left.put('a.bin', 'new');
    await p.left.delete('b.bin');
    final report = await p.sync();
    expect((report.toRight, report.deleted, report.isComplete), (1, 1, true));
    await p.expectSame();
    final kept = await p.right.files(all: true)
      ..removeWhere((path, _) => !path.startsWith(SyncTree.removed));
    expect(kept.values, everyElement('r' * size));
    expect(kept, hasLength(2));
    // From now on both were seen to be the same.
    await p.left.put('a.bin', 'newer');
    await p.sync();
    expect((await p.right.files(all: true)).keys.where((k) => k.startsWith(SyncTree.removed)), hasLength(2));
  });

  test('when so many deletions are strange', () {
    expect(
      [
        for (final n in [1, 4, 5, 9]) SyncRules.isMany(n, 10),
      ],
      [false, false, true, true],
    );
    expect([SyncRules.isMany(4, 4), SyncRules.isMany(20, 41), SyncRules.isMany(20, 40)], [false, false, true]);
    expect([SyncRules.isMany(250, 1000), SyncRules.isMany(251, 1000)], [false, true]);
  });

  test('hidden files of the app are never copied, whatever they are called', () async {
    final p = await _Pair.of();
    for (final end in ['tmp', 'former.tmp', 'ready.tmp', 'bak']) {
      await p.left.put('.a.txt.x1.gatget.$end', 'half');
    }
    expect((await p.plan()).items, isEmpty);
  });

  test('of a folder that is another one now, only the other side is tidied up', () {
    final hidden = HiddenFiles(path: '/l/.a.gatget.tmp', target: '/l/a', key: 'k');
    final before = SyncState(of: ('l', 'r'), entries: {'a': const SyncEntry.directory()})
      ..hiddenLeft.add(hidden)
      ..swap = const SyncSwap(right: true, target: '/r/b', fresh: '/r/.b.new.gatget.tmp', old: '/r/.b.old.gatget.tmp');
    expect(before.forFolders(('l', 'r')), same(before));
    final right = before.forFolders(('l', 'other'));
    expect((right.entries.isEmpty, right.hiddenLeft.single.path, right.swap), (true, hidden.path, null));
    final left = SyncState.fromJson(before.forFolders(('other', 'r')).toJson());
    expect(
      (left.entries.isEmpty, left.hiddenLeft.isEmpty, left.swap?.target, left.of),
      (true, true, '/r/b', ('other', 'r')),
    );
  });

  test('a file that changes on its way does not count as copied', () async {
    final p = await _Pair.of();
    await p.left.put('a.txt', 'before');
    final plan = await p.plan();
    await p.left.put('a.txt', 'after that');
    final report = await p.engine.run(plan);
    expect(report.trouble.single.what, SyncTrouble.changed);
    expect(await p.right.files(), isEmpty);
    await p.right.put('b.txt', 'x');
    final next = await p.plan();
    await p.left.put('b.txt', 'somebody was faster');
    await p.engine.run(next);
    expect((await p.left.files())['b.txt'], 'somebody was faster');
  });

  test('a large file goes on where it stopped, also as a new version', () async {
    final p = await _Pair.of();
    p.rules = p.rules.copyWith(exchange: true);
    String large(String c) => c * (9 * 1024 * 1024);
    await p.left.put('big.bin', large('a'));
    p.left.demo.breaksAfter = 10;
    var report = await p.sync();
    expect(report.stopped, FileFailure.lost);
    expect(p.state.pending, isNotNull);
    expect(await p.sync().then((r) => (r.stopped, r.toRight)), (null, 1));
    expect(p.state.pending, isNull);
    await p.expectSame();

    await p.right.put('big.bin', '${large('b')}!');
    for (var n = 3; n < 400; n += 40) {
      p.left.losesAfter = n ~/ 40;
      p.left.demo.breaksAfter = n;
      report = await p.sync();
      final now = (await (p.left..demo.repair()).files())['big.bin'];
      expect(now, anyOf(isNull, large('a'), '${large('b')}!'));
      if (report.stopped == null) break;
    }
    p.left
      ..losesAfter = null
      ..demo.repair();
    await p.sync();
    await p.expectSame();
    expect((await p.left.files(all: true)).keys, ['big.bin']);
  });

  test('without the rule for it, a large file with rights is not exchanged', () async {
    final p = await _Pair.of();
    await p.left.put('big.bin', 'a' * (9 * 1024 * 1024));
    await p.sync();
    await p.right.put('big.bin', 'b' * (9 * 1024 * 1024 + 1));
    final report = await p.sync();
    expect(report.trouble.single.what, SyncTrouble.large);
    expect((await p.left.files())['big.bin'], startsWith('aaa'));
  });

  test('rights: private unless asked for', () async {
    final p = await _Pair.of(null, null);
    await p.left.put('a.txt', 'a', mode: 0x1a4);
    await p.sync();
    expect((await p.right.fs.stat(p.right.at('a.txt'))).mode, 0x180);
    p.rules = p.rules.copyWith(access: true);
    await p.left.put('b.txt', 'b', mode: 0x1a4);
    await p.sync();
    expect((await p.right.fs.stat(p.right.at('b.txt'))).mode, 0x1a4);
  });

  // Users do what they like on both sides, and connections break at any
  // moment, also after a change took effect. What is only on one side must
  // never be lost, and in the end both are the same.
  for (final (l, r) in [
    (null, FileHostKind.smb),
    (FileHostKind.device, null),
    (FileHostKind.webdav, FileHostKind.device),
  ]) {
    test('chance: ${l?.name ?? 'sftp'} and ${r?.name ?? 'sftp'}', () async {
      for (var seed = 0; seed < 25; seed++) {
        final random = Random(seed);
        final p = await _Pair.of(l, r);
        const paths = ['a.txt', 'b.txt', 'd/a.txt', 'd/b.txt', 'd/e/c.txt', 'f/x.txt', 'g.bin'];
        var written = 0;
        // Of a length of its own, as dates here are all of the same second.
        String fresh() => '${++written}:'.padRight(10 + written * 3, '$seed ');
        for (var round = 0; round < 8; round++) {
          for (final side in [p.left, p.right]) {
            final there = await side.files();
            for (var n = random.nextInt(4); n > 0; n--) {
              final path = paths[random.nextInt(paths.length)];
              if (there.containsKey(path) && random.nextInt(3) == 0) {
                await side.delete(path);
                there.remove(path);
              } else {
                await side.put(path, there[path] = fresh());
              }
            }
          }
          final before = [await p.left.files(), await p.right.files()];
          final common = before[0].values.toSet().intersection(before[1].values.toSet());
          for (var attempt = 0; ; attempt++) {
            if (attempt < 3 && random.nextInt(3) > 0) {
              final side = random.nextBool() ? p.left : p.right;
              random.nextBool() ? side.demo.breaksAfter = 5 + random.nextInt(250) : side.losesAfter = random.nextInt(8);
            }
            SyncReport? report;
            try {
              report = await p.sync();
            } on RemoteFsException catch (e) {
              expect(e.kind, FileFailure.lost);
            }
            for (final s in [p.left, p.right]) {
              s
                ..losesAfter = null
                ..demo.repair();
            }
            if (report != null && report.stopped == null) {
              expect(report.trouble, isEmpty, reason: 'seed $seed, round $round');
              if (attempt > 0 || report.isComplete) break;
            }
          }
          await p.expectSame();
          expect([...p.state.hiddenLeft, ...p.state.hiddenRight], isEmpty);
          final after = {...(await p.left.files(all: true)).values, ...(await p.right.files(all: true)).values};
          final only = {...before[0].values, ...before[1].values}.difference(common);
          // One side may still have had the version both agreed on before.
          final missing = only.difference(after).where((c) => !_agreed.contains(c));
          expect(missing, isEmpty, reason: 'seed $seed, round $round');
          _agreed.addAll((await p.left.files()).values);
        }
      }
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}

final _agreed = <String>{};
