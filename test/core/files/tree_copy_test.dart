import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/data/demo/demo_files.dart';

Matcher _fails(FileFailure kind) => throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', kind));

DemoFiles _host({bool guest = false}) => guest
    ? DemoFiles.guest(latency: Duration.zero, bytesPerSecond: 0)
    : DemoFiles(latency: Duration.zero, bytesPerSecond: 0);

/// Everything below [path]: kind, permissions, content or target.
Future<Map<String, String>> _tree(RemoteFs fs, String path) async {
  final out = <String, String>{};
  Future<void> look(String at) async {
    for (final f in await fs.list(at)) {
      final inside = f.path.substring(path.length);
      switch (f.type) {
        case RemoteFileType.directory:
          out[inside] = 'dir ${f.octal}';
          await look(f.path);
        case RemoteFileType.link:
          out[inside] = '-> ${f.target}';
        default:
          final content = [await for (final c in fs.read(f.path)) ...c];
          out[inside] = '${f.octal} ${utf8.decode(content)}';
      }
    }
  }

  await look(path);
  return out;
}

void main() {
  late RemoteFs from, to;
  late FileOperations ops;
  setUp(() async {
    from = await _host().open();
    to = await _host(guest: true).open();
    ops = FileOperations(to);
  });

  Future<TreeScan> scan(String path) async => FileOperations(from).scan([await from.stat(path, followLinks: false)]);

  group('from one system to another', () {
    test('a directory arrives whole, private, and belongs to nobody foreign', () async {
      final copy = TreeCopy(await scan('/opt/homepage'), '/srv/homepage', betweenSystems: true, verify: true);
      await copy.run(from, ops);
      final there = await _tree(to, '/srv/homepage');
      expect(there.keys, (await _tree(from, '/opt/homepage')).keys);
      expect(there['/config'], 'dir 0700');
      expect(there['/config/settings.yaml'], '0600 title: Homelab\ntheme: dark\n');
      final top = await to.stat('/srv/homepage');
      expect((top.uid, top.octal), (0, '0700'), reason: 'the number of the owner is somebody else there');
      expect((await to.list('/srv')).map((f) => f.name), isNot(contains(endsWith('.tmp'))));
      expect((copy.skipped, copy.linksOut, copy.changed), (0, 0, 0));
    });

    test('with the permissions, but never with special ones', () async {
      await from.setMode('/opt/homepage/compose.yaml', 0x9ed); // 4755
      await TreeCopy(
        await scan('/opt/homepage'),
        '/srv/homepage',
        betweenSystems: true,
        keepAccess: true,
      ).run(from, ops);
      expect((await to.stat('/srv/homepage/compose.yaml')).octal, '0755');
      expect((await to.stat('/srv/homepage/.env')).octal, '0600');
      expect((await to.stat('/srv/homepage/compose.yaml')).uid, 0);
      await TreeCopy(await scan('/opt/homepage/compose.yaml'), '/srv/one.yaml', betweenSystems: true).run(from, ops);
      expect((await to.stat('/srv/one.yaml')).octal, '0700');
    });

    test('links that lead out are left out and counted', () async {
      await from.makeLink('/opt/homepage/inside', 'config/settings.yaml');
      await from.makeLink('/opt/homepage/config/up', '../compose.yaml');
      await from.makeLink('/opt/homepage/secret', '/etc/shadow');
      await from.makeLink('/opt/homepage/config/out', '../../../etc/hosts');
      final copy = TreeCopy(await scan('/opt/homepage'), '/srv/h', betweenSystems: true);
      await copy.run(from, ops);
      final there = await _tree(to, '/srv/h');
      expect(there['/inside'], '-> config/settings.yaml');
      expect(there['/config/up'], '-> ../compose.yaml');
      expect(there.keys, isNot(anyOf(contains('/secret'), contains('/config/out'))));
      expect(copy.linksOut, 2);
    });

    test('nothing that is there is replaced or mixed with', () async {
      await expectLater(
        TreeCopy(await scan('/opt/homepage'), '/srv/media', betweenSystems: true).run(from, ops),
        _fails(FileFailure.exists),
      );
      await expectLater(
        TreeCopy(await scan('/etc/hosts'), '/etc/hosts', betweenSystems: true).run(from, ops),
        _fails(FileFailure.exists),
      );
      expect((await to.list('/srv')).map((f) => f.name), ['media']);
    });

    test('wherever either connection breaks, it goes on and nothing is half', () async {
      final original = await _tree(from, '/opt/homepage');
      final wanted = {
        for (final MapEntry(:key, :value) in original.entries)
          key: value.replaceFirst('0755', '0700').replaceFirst('0644', '0600'),
      };
      for (final breakSource in [true, false]) {
        var completed = false;
        for (var n = 0; n < 400 && !completed; n++) {
          final x = _host(), y = _host(guest: true);
          var source = await x.open(), target = await y.open();
          final left = <HiddenFiles>{};
          FileOperations on(RemoteFs fs) =>
              FileOperations(fs, onHidden: (h, {required exists}) => exists ? left.add(h) : left.remove(h));
          final found = await FileOperations(source).scan([await source.stat('/opt/homepage')]);
          final copy = TreeCopy(found, '/srv/homepage', betweenSystems: true, verify: true);
          (breakSource ? x : y).breaksAfter = n;
          try {
            await copy.run(source, on(target));
            completed = true;
          } on RemoteFsException catch (e) {
            expect(e.kind, FileFailure.lost);
          }
          x.repair();
          y.repair();
          source = await x.open();
          target = await y.open();
          if (!completed) {
            final names = (await target.list('/srv')).map((f) => f.name);
            // Its name says that it is complete.
            if (names.contains('homepage')) {
              expect((await _tree(target, '/srv/homepage')).keys, original.keys, reason: 'step $n');
            }
            await copy.run(source, on(target));
          }
          expect(await _tree(target, '/srv/homepage'), wanted, reason: 'step $n');
          expect((await target.list('/srv')).map((f) => f.name).toSet(), {'media', 'homepage'}, reason: 'step $n');
          expect(left, isEmpty, reason: 'step $n');
        }
        expect(completed, isTrue);
      }
    });

    test('one file, broken anywhere', () async {
      var completed = false;
      for (var n = 0; n < 200 && !completed; n++) {
        final x = _host(), y = _host(guest: true);
        final source = await x.open();
        var target = await y.open();
        final found = await FileOperations(source).scan([await source.stat('/etc/hosts')]);
        final copy = TreeCopy(found, '/srv/hosts', betweenSystems: true, verify: true);
        final left = <HiddenFiles>{};
        FileOperations on(RemoteFs fs) =>
            FileOperations(fs, onHidden: (h, {required exists}) => exists ? left.add(h) : left.remove(h));
        y.breaksAfter = n;
        try {
          await copy.run(source, on(target));
          completed = true;
        } on RemoteFsException catch (e) {
          expect(e.kind, FileFailure.lost);
        }
        y.repair();
        target = await y.open();
        if (!completed) await copy.run(source, on(target));
        // What the app does with the next connection.
        for (final h in left.toList()) {
          await on(target).discard(h);
        }
        final there = utf8.decode((await FileOperations(target).openText('/srv/hosts')).bytes);
        expect(there, contains('pve.example'), reason: 'step $n');
        expect((await target.list('/srv')).where((f) => f.name.endsWith('.tmp')), isEmpty, reason: 'step $n');
      }
      expect(completed, isTrue);
    });

    test('cancelled, nothing is left', () async {
      final cancel = CancelToken();
      final copy = TreeCopy(await scan('/opt/homepage'), '/srv/h', betweenSystems: true);
      await expectLater(
        copy.run(from, ops, cancel: cancel, onProgress: (n) => n > 0 ? cancel.cancel() : null),
        _fails(FileFailure.cancelled),
      );
      await copy.discard(ops);
      expect((await to.list('/srv')).map((f) => f.name), ['media']);
    });

    test('what arrives differently does not count', () async {
      final copy = TreeCopy(await scan('/etc/hosts'), '/srv/hosts', betweenSystems: true, verify: true);
      final bad = _Changing(to);
      await expectLater(copy.run(from, FileOperations(bad)), _fails(FileFailure.incomplete));
      expect((await to.list('/srv')).map((f) => f.name), ['media']);
    });

    test('a source that lies about names cannot reach out of the copy', () async {
      for (final name in ['../../etc/cron.d/x', '..', 'a/../../b']) {
        final root = await from.stat('/opt/homepage');
        final lie = TreeScan([root])
          ..add(root)
          ..add(RemoteFile(path: '/opt/homepage/$name', type: RemoteFileType.directory));
        await expectLater(
          TreeCopy(lie, '/srv/h', betweenSystems: true).run(from, ops),
          throwsA(isA<RemoteFsException>()),
          reason: name,
        );
      }
      expect((await to.list('/etc')).map((f) => f.name), isNot(contains('cron.d')));
    });

    test('names the other system does not allow are left out and counted', () async {
      final nas = await DemoFiles.share(FileHostKind.smb, latency: Duration.zero, bytesPerSecond: 0).open();
      final own = FileOperations(from);
      await from.makeDirectory('/srv/odd');
      await from.makeDirectory('/srv/odd/a:b');
      for (final n in ['fine', 'what?', 'Same', 'same', 'a:b/below']) {
        await own.createText('/srv/odd/$n', utf8.encode(n));
      }
      final scan = await own.scan([await from.stat('/srv/odd')]);
      final copy = TreeCopy(scan, '/Documents/odd', betweenSystems: true);
      final done = <int>[];
      await copy.run(from, FileOperations(nas), onProgress: done.add);
      expect(copy.unfit, 4);
      expect((await nas.list('/Documents/odd')).map((f) => f.name.toLowerCase()), unorderedEquals(['fine', 'same']));
      expect(done.last, scan.bytes);
    });

    test('too little room is known before anything is written', () async {
      final f = await from.stat('/opt/homepage/compose.yaml');
      final big = TreeScan([f])..add(f.copyWith(size: 1 << 45));
      await expectLater(TreeCopy(big, '/srv/x', betweenSystems: true).run(from, ops), _fails(FileFailure.noSpace));
    });
  });

  test('which links stay inside', () {
    for (final (at, leads) in [('a', 'b'), ('x/a', '../b'), ('x/y/a', '../../b/c'), ('a', './b')]) {
      expect(TreeCopy.staysInside(at, leads), isTrue, reason: '$at -> $leads');
    }
    for (final (at, leads) in [
      ('a', '/b'),
      ('a', '../b'),
      ('x/a', '../../b'),
      // Another link on the way could make this lead out.
      ('x/a', 's/s/../..'),
      ('a', ''),
    ]) {
      expect(TreeCopy.staysInside(at, leads), isFalse, reason: '$at -> $leads');
    }
  });

  test('on the same system: not into itself, over other disks too', () async {
    final here = FileOperations(from);
    await expectLater(here.copy(await scan('/opt/homepage'), '/opt/homepage/x'), _fails(FileFailure.intoItself));
    await here.copy(await scan('/opt/homepage'), '/mnt/pve/nas/h', keepAccess: true);
    expect((await from.stat('/mnt/pve/nas/h')).uid, 1000);
    expect(await _tree(from, '/mnt/pve/nas/h'), await _tree(from, '/opt/homepage'));
  });
}

/// A server that stores something else than it was sent.
final class _Changing implements RemoteFs {
  _Changing(this._fs);
  final RemoteFs _fs;

  @override
  Stream<Uint8List> read(String path, {int offset = 0, int? length, RemoteFile? expect}) => _fs
      .read(path, offset: offset, length: length, expect: expect)
      .map((c) => Uint8List.fromList(c)..[c.length ~/ 2] ^= 1);

  @override
  Stream<List<RemoteFile>> entries(String path) => _fs.entries(path);
  @override
  Future<void> close() => _fs.close();
  @override
  Future<RemoteWriter> create(String path, {bool private = false, int? size}) =>
      _fs.create(path, private: private, size: size);
  @override
  Future<FileSystemInfo?> fileSystem(String path) => _fs.fileSystem(path);
  @override
  Future<String> home() => _fs.home();
  @override
  FileTraits get traits => _fs.traits;
  @override
  bool get isClosed => _fs.isClosed;
  @override
  Future<List<RemoteFile>> list(String path) => _fs.list(path);
  @override
  Future<void> makeDirectory(String path, {int? mode}) => _fs.makeDirectory(path, mode: mode);
  @override
  Future<void> makeLink(String path, String target) => _fs.makeLink(path, target);
  @override
  Future<RemoteWriter> openForAttributes(String path) => _fs.openForAttributes(path);
  @override
  Future<RemoteWriter> openForWriting(String path, {int offset = 0, bool readable = false}) =>
      _fs.openForWriting(path, offset: offset, readable: readable);
  @override
  Future<String> readLink(String path) => _fs.readLink(path);
  @override
  Future<void> removeDirectory(String path) => _fs.removeDirectory(path);
  @override
  Future<void> removeFile(String path) => _fs.removeFile(path);
  @override
  Future<void> rename(String from, String to) => _fs.rename(from, to);
  @override
  Future<String> resolve(String path) => _fs.resolve(path);
  @override
  Future<void> setMode(String path, int mode) => _fs.setMode(path, mode);
  @override
  Future<void> setModified(String path, DateTime modified) => _fs.setModified(path, modified);
  @override
  Future<void> setOwner(String path, int uid, int gid) => _fs.setOwner(path, uid, gid);
  @override
  Future<RemoteFile> stat(String path, {bool followLinks = true}) => _fs.stat(path, followLinks: followLinks);
}
