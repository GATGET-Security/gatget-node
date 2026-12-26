import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/files/archive_tar.dart';
import 'package:gatget_node/core/files/archive_zip.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/data/demo/demo_files.dart';

Uint8List _bytes(String s) => Uint8List.fromList(utf8.encode(s));

/// Writes entries as they are, also those no honest program makes.
Future<Uint8List> _pack(
  ArchiveFormat format,
  List<ArchiveEntry> entries, [
  Map<String, String> content = const {},
]) async {
  final items = Stream.fromIterable([
    for (final e in entries) (entry: e, open: () => Stream.value(_bytes(content[e.path] ?? 'x' * e.size))),
  ]);
  final out = BytesBuilder();
  await for (final c in switch (format) {
    ArchiveFormat.zip => ZipWriter().write(items),
    ArchiveFormat.tar => TarWriter().write(items),
    ArchiveFormat.tarGz => gzip(TarWriter().write(items)),
  }) {
    out.add(c);
  }
  return out.takeBytes();
}

ArchiveEntry _file(String path, [int size = 3]) =>
    ArchiveEntry(path: path, kind: ArchiveKind.file, size: size, mode: 0x1ff);
ArchiveEntry _link(String path, String to) => ArchiveEntry(path: path, kind: ArchiveKind.link, target: to);

Matcher _fault(ArchiveFault f) => throwsA(isA<ArchiveException>().having((e) => e.problem, 'problem', f));

void main() {
  late DemoFiles demo;
  late RemoteFs fs;
  late FileOperations ops;
  setUp(() async {
    fs = await (demo = DemoFiles(latency: Duration.zero, bytesPerSecond: 0)).open();
    ops = FileOperations(fs);
  });

  Future<RemoteFile> put(String path, Uint8List content) async {
    await ops.createText(path, content);
    return fs.stat(path);
  }

  Future<String> text(String path) async => utf8.decode((await ops.openText(path)).bytes);

  test('nothing is packed and unpacked like anything else, every time', () async {
    // What the platform does without any input depends on what was in the
    // memory before.
    for (var i = 0; i < 400; i++) {
      await deflate(Stream.value(Uint8List(5000)..fillRange(0, 5000, i & 255)), gzip: false).drain<void>();
      final none = [await for (final c in deflate(const Stream.empty(), gzip: false)) ...c];
      expect(none, [3, 0]);
      expect(await inflate(Stream.value(Uint8List.fromList(none)), raw: true).isEmpty, isTrue);
    }
  });

  for (final format in ArchiveFormat.values) {
    group(format.name, () {
      test('packed and unpacked again it is the same', () async {
        await fs.makeLink('/opt/homepage/config/up', '../compose.yaml');
        final long = 'long-${'ä' * 90}';
        await fs.makeDirectory('/opt/homepage/$long', mode: 0x1ed);
        await ops.createText('/opt/homepage/$long/$long', _bytes('deep'));
        await ops.createText('/opt/homepage/empty', Uint8List(0));
        final scan = await ops.scan([await fs.stat('/opt/homepage'), await fs.stat('/etc/hosts')]);
        final to = '/tmp/a${format.ending}';
        await ArchiveCreation(scan, format, to).run(ops);
        final archive = await fs.stat(to);
        expect(archive.octal, '0600');

        final list = await ArchiveReader(fs, archive, format).list();
        expect(list.refused, 0);
        expect(
          list.entries.map((e) => e.path),
          containsAll(['homepage', 'homepage/.env', 'homepage/$long/$long', 'hosts']),
        );
        expect(list.bytes, scan.bytes);

        final out = ArchiveExtraction(archive, format, '/tmp/out', keepAccess: true);
        await out.run(ops);
        expect((out.refused, out.bytes), (0, scan.bytes));
        expect(await text('/tmp/out/homepage/compose.yaml'), await text('/opt/homepage/compose.yaml'));
        expect(await text('/tmp/out/homepage/$long/$long'), 'deep');
        expect(await text('/tmp/out/homepage/empty'), '');
        expect(await fs.readLink('/tmp/out/homepage/config/up'), '../compose.yaml');
        expect((await fs.stat('/tmp/out/homepage/.env')).octal, '0600');
        expect((await fs.stat('/tmp/out/homepage/compose.yaml')).octal, '0644');
        expect(
          (await fs.stat('/tmp/out/homepage/compose.yaml')).modified,
          (await fs.stat('/opt/homepage/compose.yaml')).modified,
        );
      });

      test('private unless wanted otherwise', () async {
        final a = await put('/tmp/a', await _pack(format, [_file('d/x')]));
        await ArchiveExtraction(a, format, '/tmp/out').run(ops);
        expect((await fs.stat('/tmp/out')).octal, '0700');
        expect((await fs.stat('/tmp/out/d')).octal, '0700');
        expect((await fs.stat('/tmp/out/d/x')).octal, '0700');
        await ArchiveExtraction(a, format, '/tmp/open', keepAccess: true).run(ops);
        expect((await fs.stat('/tmp/open/d/x')).octal, '0755', reason: 'others never write');
      });

      test('nothing reaches out of the folder', () async {
        final evil = [
          _file('../out'),
          _file('/etc/evil'),
          _file('a/../../out'),
          _file('a\nb'),
          _link('l', '/etc'),
          _link('d/m', '../../etc'),
          _file('good'),
          _file('good'),
          _file('good/below'),
          _link('n', 'good'),
          _file('n/through'),
        ];
        final a = await put('/tmp/a', await _pack(format, evil));
        final list = await ArchiveReader(fs, a, format).list();
        expect({for (final e in list.entries.where((e) => e.problem == null)) e.path}, {'good', 'n'});
        expect(list.refused, evil.length - 2);
        final out = ArchiveExtraction(a, format, '/tmp/out');
        await out.run(ops);
        expect(out.refused, evil.length - 2);
        expect((await fs.list('/tmp/out')).map((f) => f.name).toSet(), {'good', 'n'});
        expect((await fs.list('/tmp')).map((f) => f.name).toSet(), {'a', 'out'});
        expect((await fs.list('/etc')).map((f) => f.name), isNot(contains('evil')));
      });

      test('damaged or cut off, nothing is left', () async {
        final whole = await _pack(format, [_file('a', 5000), _file('b', 5000)], {'a': 'ab' * 2500, 'b': 'cd' * 2500});
        for (final bad in [
          Uint8List.sublistView(whole, 0, whole.length ~/ 2),
          Uint8List.fromList(whole)..fillRange(40, 60, 7),
          _bytes('no archive at all' * 100),
        ]) {
          final a = await put('/tmp/a', bad);
          final out = ArchiveExtraction(a, format, '/tmp/out');
          await expectLater(out.run(ops), throwsA(anything));
          await out.discard(ops);
          expect((await fs.list('/tmp')).map((f) => f.name), ['a']);
          await fs.removeFile('/tmp/a');
        }
      });

      test('too large for the disk is refused before anything is unpacked', () async {
        final a = await put('/tmp/a', await _pack(format, [_file('a', 100)]));
        final small = FileOperations(_Small(fs));
        final out = ArchiveExtraction(a, format, '/tmp/out');
        await expectLater(
          out.run(small),
          throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', FileFailure.noSpace)),
        );
      });

      test('an interrupted unpacking goes on', () async {
        final names = [for (var i = 0; i < 12; i++) 'd${i % 3}/f$i'];
        final content = await _pack(format, [for (final n in names) _file(n, 9), _link('z', 'd0/f0')]);
        var completed = false;
        for (var n = 0; n < 400 && !completed; n += 7) {
          final d = DemoFiles(latency: Duration.zero, bytesPerSecond: 0);
          var session = await d.open();
          final left = <HiddenFiles>{};
          FileOperations on(RemoteFs fs) =>
              FileOperations(fs, onHidden: (h, {required exists}) => exists ? left.add(h) : left.remove(h));
          await on(session).createText('/tmp/a', content);
          final out = ArchiveExtraction(await session.stat('/tmp/a'), format, '/tmp/out');
          d.breaksAfter = n;
          try {
            await out.run(on(session));
            completed = true;
          } on RemoteFsException catch (e) {
            expect(e.kind, FileFailure.lost);
          }
          d.repair();
          session = await d.open();
          if (!completed) await out.run(on(session));
          final found = await on(session).scan([await session.stat('/tmp/out')]);
          expect((found.files, found.bytes), (13, 108), reason: 'step $n');
          expect(left, isEmpty);
          expect((await session.list('/tmp')).map((f) => f.name).toSet(), {'a', 'out'}, reason: 'step $n');
        }
        expect(completed, isTrue);
        expect(demo.isClosed, isFalse);
      });
    });
  }

  test('an entry that unpacks to more than it says is stopped', () async {
    final whole = await _pack(ArchiveFormat.zip, [_file('a', 100000)], {'a': '0' * 100000});
    // The size in the list at the end.
    final d = ByteData.sublistView(whole);
    final list = d.getUint32(whole.length - 6, Endian.little);
    d.setUint32(list + 24, 10, Endian.little);
    final a = await put('/tmp/a', whole);
    await expectLater(ArchiveExtraction(a, ArchiveFormat.zip, '/tmp/out').run(ops), _fault(ArchiveFault.hostile));
  });

  test('entries that share their content are stopped', () async {
    final whole = await _pack(ArchiveFormat.zip, [_file('a', 300), _file('b', 300)], {'a': 'q' * 300, 'b': 'q' * 300});
    final d = ByteData.sublistView(whole);
    final list = d.getUint32(whole.length - 6, Endian.little);
    // The second begins one byte behind the first.
    d.setUint32(list + 46 + 1 + 42, 1, Endian.little);
    final a = await put('/tmp/a', whole);
    await expectLater(ArchiveExtraction(a, ArchiveFormat.zip, '/tmp/out').run(ops), throwsA(isA<ArchiveException>()));
  });

  test('formats by their name, and the folder made of it', () {
    expect(ArchiveFormat.of('a.TAR.GZ'), ArchiveFormat.tarGz);
    expect(ArchiveFormat.of('a.tgz'), ArchiveFormat.tarGz);
    expect(ArchiveFormat.of('a.tar.zst'), isNull);
    expect(ArchiveFormat.folderFor('backup.tar.gz'), 'backup');
    expect(ArchiveFormat.folderFor('.zip'), '.zip.d');
  });

  // Whether others understand what is written, and the other way round.
  group('with the programs of this computer', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('gn-archive'));
    tearDown(() => dir.deleteSync(recursive: true));
    bool has(String program) => Process.runSync('sh', ['-c', 'command -v $program']).exitCode == 0;

    Future<void> run(String command) async {
      final r = await Process.run('sh', ['-ec', command], workingDirectory: dir.path);
      expect(r.exitCode, 0, reason: '$command\n${r.stdout}\n${r.stderr}');
    }

    final entries = [
      const ArchiveEntry(path: 'd', kind: ArchiveKind.directory, mode: 0x1ed),
      _file('d/ümlaut ${'x' * 120}', 70000),
      _file('d/empty', 0),
      _link('d/l', 'empty'),
    ];
    for (final format in ArchiveFormat.values) {
      final tool = format == ArchiveFormat.zip ? 'unzip' : 'tar';
      test('$tool reads ${format.name}', () async {
        File('${dir.path}/a').writeAsBytesSync(await _pack(format, entries));
        await run(format == ArchiveFormat.zip ? 'unzip -tq a && unzip -q a' : 'tar xf a');
        expect(File('${dir.path}/d/ümlaut ${'x' * 120}').lengthSync(), 70000);
        expect(Link('${dir.path}/d/l').targetSync(), 'empty');
      }, skip: has(tool) ? false : '$tool is not installed');
    }

    test('what tar and zip write is read', () async {
      await run('mkdir -p s/k; seq 1 9000 >s/k/n; ln s/k/n s/hard; ln -s k/n s/soft; printf x >"s/${'y' * 150}"');
      await run(
        'tar --format=gnu -cf gnu.tar s; tar --format=pax -czf pax.tar.gz s; tar --format=ustar -C s -cf dot.tar ./k',
      );
      if (has('zip')) await run('zip -qry a.zip s');
      for (final (name, files) in [('gnu.tar', 4), ('pax.tar.gz', 4), ('dot.tar', 1), if (has('zip')) ('a.zip', 4)]) {
        final a = await put('/tmp/$name', File('${dir.path}/$name').readAsBytesSync());
        final out = ArchiveExtraction(a, ArchiveFormat.of(name)!, '/tmp/$name.d');
        await out.run(ops);
        expect(out.refused, 0, reason: name);
        final found = await ops.scan([await fs.stat('/tmp/$name.d')]);
        expect(found.files, files, reason: name);
        final n = found.entries.firstWhere((f) => f.name == 'n');
        expect(await text(n.path), startsWith('1\n2\n3\n'));
        expect(n.size, 43893);
      }
    }, skip: has('tar') ? false : 'tar is not installed');
  });
}

/// A disk with hardly any room.
final class _Small implements RemoteFs {
  _Small(this._fs);
  final RemoteFs _fs;
  @override
  FileTraits get traits => _fs.traits;
  @override
  Future<FileSystemInfo?> fileSystem(String path) async => const FileSystemInfo(id: 'small', total: 2000, free: 150);
  @override
  Object? noSuchMethod(Invocation invocation) => throw UnimplementedError();
  @override
  Stream<Uint8List> read(String path, {int offset = 0, int? length, RemoteFile? expect}) =>
      _fs.read(path, offset: offset, length: length, expect: expect);
  @override
  Future<String> resolve(String path) => _fs.resolve(path);
  @override
  Future<RemoteFile> stat(String path, {bool followLinks = true}) => _fs.stat(path, followLinks: followLinks);
  @override
  Future<void> makeDirectory(String path, {int? mode}) => _fs.makeDirectory(path, mode: mode);
}
