import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/data/demo/demo_files.dart';

Uint8List _bytes(String s) => Uint8List.fromList(utf8.encode(s));

Matcher _fails(FileFailure kind) => throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', kind));

RemoteFile _file(String name, {int size = 0, DateTime? modified, RemoteFileType type = RemoteFileType.file}) =>
    RemoteFile(path: '/x/$name', type: type, size: size, modified: modified);

void main() {
  group('paths', () {
    test('are normalised and never leave the root', () {
      expect(RemotePath.normalize('/a/./b//../c/'), '/a/c');
      expect(RemotePath.normalize('/../../etc'), '/etc');
      expect(RemotePath.normalize('/'), '/');
      expect((RemotePath.parent('/a/b'), RemotePath.parent('/a'), RemotePath.parent('/')), ('/a', '/', '/'));
      expect(RemotePath.ancestors('/a/b'), ['/', '/a', '/a/b']);
    });

    test('a name is one name', () {
      for (final bad in ['', '.', '..', 'a/b', 'a\u0000b', 'x' * 300]) {
        expect(RemotePath.isValidName(bad), isFalse, reason: bad);
      }
      for (final good in ['a', '.env', 'ä ö', '-rf', r'$(x)', "it's"]) {
        expect(RemotePath.isValidName(good), isTrue, reason: good);
      }
    });

    test('inside means below, not the same beginning', () {
      expect(RemotePath.isWithin('/srv/app/x', '/srv/app'), isTrue);
      expect(RemotePath.isWithin('/srv/apple', '/srv/app'), isFalse);
    });

    test('a free name keeps the ending', () {
      expect(RemotePath.free('a.txt', {'a.txt'}.contains), isNot('a.txt'));
      expect(RemotePath.free('a.txt', {'a.txt'}.contains), endsWith('.txt'));
      expect(RemotePath.free('b', {'a'}.contains), 'b');
    });
  });

  test('deceptive characters in a name are shown as what they are', () {
    expect(shown('a\u202egnp.sh'), 'a‹U+202E›gnp.sh');
    expect(shown('a\nb\u200b\u{e0041}'), 'a‹U+000A›b‹U+200B›‹U+E0041›');
    expect(shown('Übersicht (2) – 日本.txt'), 'Übersicht (2) – 日本.txt');
  });

  test('sorting: folders first, numbers as numbers, both directions', () {
    final files = [
      _file('b10', size: 1),
      _file('b2', size: 5),
      _file('zz', type: RemoteFileType.directory),
      _file('A', size: 9),
    ];
    expect(sortFiles(files, FileSort.name).map((f) => f.name), ['zz', 'A', 'b2', 'b10']);
    expect(sortFiles(files, FileSort.size, descending: true).map((f) => f.name), ['zz', 'A', 'b2', 'b10']);
    expect(sortFiles(files, FileSort.name, descending: true).map((f) => f.name).last, 'A');
  });

  test('text keeps what it was: line ends, byte order mark; binary is refused', () {
    for (final s in ['a\nb\n', 'a\r\nb\r\n', '\uFEFFx\n', '', 'ohne Ende']) {
      final file = TextFile.decode(_bytes(s))!;
      expect(file.text, isNot(contains('\r')));
      expect(file.encode(file.text), _bytes(s), reason: jsonEncode(s));
    }
    expect(TextFile.decode(Uint8List.fromList([0, 1, 2])), isNull);
    expect(TextFile.decode(Uint8List.fromList([0xc3, 0x28])), isNull);
  });

  group('operations', () {
    late DemoFiles demo;
    late RemoteFs fs;
    late FileOperations ops;
    setUp(() async {
      demo = DemoFiles(latency: Duration.zero, bytesPerSecond: 0);
      fs = await demo.open();
      ops = FileOperations(fs);
    });

    Future<String> text(String path) async => utf8.decode((await ops.openText(path)).bytes);
    Future<Set<String>> names(String path) async => {for (final f in await fs.list(path)) f.name};

    test('saving keeps the former version, owner and permissions', () async {
      final opened = await ops.openText('/opt/homepage/.env');
      final before = opened.file;
      final now = await ops.saveText(opened, _bytes('TZ=UTC\n'));
      expect(await text('/opt/homepage/.env'), 'TZ=UTC\n');
      expect((now.file.uid, now.file.gid, now.file.mode), (before.uid, before.gid, before.mode));
      final versions = await ops.versions('/opt/homepage/.env');
      expect(await text(versions.single.path), 'TZ=Europe/Berlin\n');
      expect(versions.single.octal, '0600', reason: 'nobody knows who could read the original');
      expect((await names('/opt/homepage')).where((n) => n.endsWith('.tmp')), isEmpty);
    });

    test('a change by someone else is never overwritten unasked', () async {
      final mine = await ops.openText('/etc/hosts');
      await ops.saveText(await ops.openText('/etc/hosts'), _bytes('theirs\n'));
      await expectLater(ops.saveText(mine, _bytes('mine\n')), _fails(FileFailure.changed));
      expect(await text('/etc/hosts'), 'theirs\n');
      await ops.saveText(mine, _bytes('mine\n'), force: true);
      expect(await text((await ops.versions('/etc/hosts')).first.path), 'theirs\n');
    });

    test('wherever the connection breaks while saving, the file is whole', () async {
      final original = await text('/etc/hosts');
      var completed = false;
      for (var n = 0; n < 60 && !completed; n++) {
        final d = DemoFiles(latency: Duration.zero, bytesPerSecond: 0);
        final left = <String>{};
        FileOperations on(RemoteFs fs) => FileOperations(
          fs,
          onTemporary: (path, _, {required exists}) => exists ? left.add(path) : left.remove(path),
        );
        final o = on(await d.open());
        final opened = await o.openText('/etc/hosts');
        d.breaksAfter = n;
        try {
          await o.saveText(opened, _bytes('new\n'));
          completed = true;
        } on RemoteFsException catch (e) {
          expect(e.kind, FileFailure.lost);
        }
        d.repair();
        // What the app does with the next connection.
        final again = on(await d.open());
        for (final path in left.toList()) {
          await again.discard(path, '/etc/hosts');
        }
        expect(left, isEmpty);
        final now = utf8.decode((await again.openText('/etc/hosts')).bytes);
        expect(now, anyOf(original, 'new\n'), reason: 'step $n');
        // A former version is whole, or not there.
        for (final v in await again.versions('/etc/hosts')) {
          expect(utf8.decode((await again.openText(v.path)).bytes), original, reason: 'step $n');
        }
        // Saving again settles it, whatever had happened.
        await again.saveText(opened, _bytes('new\n'));
        expect(utf8.decode((await again.openText('/etc/hosts')).bytes), 'new\n');
      }
      expect(completed, isTrue);
    });

    test('deleting: exactly what was counted, never through links', () async {
      await fs.makeDirectory('/tmp/d');
      await ops.createText('/tmp/d/a', _bytes('1'));
      await fs.makeLink('/tmp/d/etc', '/etc');
      final scan = await ops.scan([await fs.stat('/tmp/d', followLinks: false)], forDeletion: true);
      expect(scan.entries, hasLength(3));
      await ops.createText('/tmp/d/later', _bytes('2'));
      await expectLater(ops.delete(scan), throwsA(isA<RemoteFsException>()));
      expect(await names('/tmp/d'), contains('later'));
      expect(await names('/etc'), contains('hosts'));
    });

    test('parts of the system and mounted file systems stay', () async {
      Future<TreeScan> scan(String p) async => ops.scan([await fs.stat(p, followLinks: false)], forDeletion: true);
      for (final p in ['/etc', '/usr', '/var', '/root', '/etc/pve']) {
        await expectLater(scan(p), _fails(FileFailure.protected), reason: p);
        await expectLater(ops.move(p, '/tmp/x'), _fails(FileFailure.protected), reason: p);
      }
      await expectLater(scan('/mnt/pve'), throwsA(isA<RemoteFsException>()));
      await expectLater(scan('/mnt/pve/nas'), throwsA(isA<RemoteFsException>()));
    });

    test('moving: not over others, not into itself, not silently to another disk', () async {
      await expectLater(ops.move('/etc/hosts', '/etc/hostname'), _fails(FileFailure.exists));
      await expectLater(ops.move('/opt/homepage', '/opt/homepage/config/x'), _fails(FileFailure.intoItself));
      await expectLater(ops.move('/opt/homepage', '/mnt/pve/nas/homepage'), _fails(FileFailure.crossDevice));
      await ops.move('/opt/homepage', '/opt/start');
      expect(await names('/opt'), {'start'});
    });

    test('copies are private unless the user wants it otherwise', () async {
      final root = await fs.stat('/opt/homepage', followLinks: false);
      final scan = await ops.scan([root]);
      await ops.copy(root, scan, '/mnt/pve/nas/homepage');
      expect((await fs.stat('/mnt/pve/nas/homepage')).octal, '0700');
      expect((await fs.stat('/mnt/pve/nas/homepage/compose.yaml')).octal, '0600');
      await ops.copy(root, scan, '/tmp/same', keepAccess: true);
      expect((await fs.stat('/tmp/same')).mode, root.mode);
      expect((await fs.stat('/tmp/same/compose.yaml')).mode, (await fs.stat('/opt/homepage/compose.yaml')).mode);
      expect(await text('/mnt/pve/nas/homepage/config/settings.yaml'), contains('Homelab'));
    });

    test('an interrupted upload goes on where it stopped and is checked', () async {
      final content = Uint8List.fromList(List.generate(400000, (i) => i * 7 & 0xff));
      Stream<Uint8List> open(int offset) async* {
        for (var i = offset; i < content.length; i += 50000) {
          yield Uint8List.sublistView(content, i, i + 50000 > content.length ? content.length : i + 50000);
        }
      }

      PartialFile? temporary;
      demo.breaksAfter = 16;
      await expectLater(
        ops.writeFile(target: '/tmp/up', open: open, size: content.length, onStarted: (t) => temporary = t),
        _fails(FileFailure.lost),
      );
      demo.repair();
      ops = FileOperations(fs = await demo.open());
      expect(await names('/tmp'), isNot(contains('up')));
      await ops.writeFile(target: '/tmp/up', open: open, size: content.length, resume: temporary);
      expect((await ops.openText('/tmp/up')).bytes, content);
      expect(await names('/tmp'), {'up'});
      await expectLater(ops.writeFile(target: '/tmp/up', open: open, size: content.length), _fails(FileFailure.exists));
    });

    test('what a broken attempt leaves is told from what others wrote', () {
      bool partly(String there) => FileOperations.isPartlyWritten(_bytes(there), _bytes('NEW'), _bytes('older'));
      expect(['Nlder', 'NEder', 'NEWer'].every(partly), isTrue);
      expect(['older', 'NEW', 'NEWex', 'NElderly', 'xEder', ''].any(partly), isFalse);
      bool longer(String there) => FileOperations.isPartlyWritten(_bytes(there), _bytes('NEWER!'), _bytes('old'));
      expect(['Nld', 'NEW', 'NEWE'].every(longer), isTrue);
      expect(['old', 'oldNEW', 'NEWx', 'NE'].any(longer), isFalse);
    });

    test('search finds below, hides hidden ones and can be stopped', () async {
      expect((await ops.search('/opt', 'SETT').toList()).single.path, '/opt/homepage/config/settings.yaml');
      expect(await ops.search('/opt', 'env').toList(), isEmpty);
      expect(await ops.search('/opt', 'env', hidden: true).toList(), hasLength(1));
      expect(await ops.search('/', 'hosts', cancel: CancelToken()..cancel()).toList(), isEmpty);
    });
  });
}
