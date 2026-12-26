// What a review of the file operations found (ADR 0034): a source that
// changes while the connection is down, archives made to do harm, and other
// users who exchange directories.
import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/data/demo/demo_files.dart';

Matcher _fails(FileFailure kind) => throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', kind));

/// A session where something happens right before a file is created.
final class _Hooked implements RemoteFs {
  _Hooked(this._fs);
  final RemoteFs _fs;
  Future<void> Function(String path)? beforeCreate;
  Future<RemoteWriter> Function(String path, Future<RemoteWriter> Function() open)? aroundReopening;

  @override
  Future<RemoteWriter> create(String path, {bool private = false, int? size}) async {
    await beforeCreate?.call(path);
    return _fs.create(path, private: private, size: size);
  }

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
  Future<void> makeDirectory(String path, {int? mode}) => _fs.makeDirectory(path, mode: mode);
  @override
  Future<void> makeLink(String path, String target) => _fs.makeLink(path, target);
  @override
  Future<void> rename(String from, String to) => _fs.rename(from, to);
  @override
  Future<void> removeFile(String path) => _fs.removeFile(path);
  @override
  Future<void> removeDirectory(String path) => _fs.removeDirectory(path);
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
  Future<RemoteWriter> openForWriting(String path, {int offset = 0, bool readable = false}) {
    Future<RemoteWriter> open() => _fs.openForWriting(path, offset: offset, readable: readable);
    return aroundReopening?.call(path, open) ?? open();
  }

  @override
  FileTraits get traits => _fs.traits;
  @override
  bool get isClosed => _fs.isClosed;
  @override
  Future<void> close() => _fs.close();
}

DemoFiles _host() => DemoFiles(latency: Duration.zero, bytesPerSecond: 0);
Uint8List _bytes(String s) => Uint8List.fromList(utf8.encode(s));

Future<Uint8List> _content(RemoteFs fs, String path) async {
  final out = BytesBuilder();
  await fs.read(path).forEach(out.add);
  return out.takeBytes();
}

/// An archive entry by entry, also as no honest program writes it.
Uint8List _tar(List<({String path, String kind, List<int> content, String link})> entries, {int padding = 1024}) {
  final out = BytesBuilder();
  for (final e in entries) {
    final h = Uint8List(512);
    void text(int at, String s) => h.setAll(at, latin1.encode(s));
    text(0, e.path);
    text(100, '0000644\x00');
    text(124, e.content.length.toRadixString(8).padLeft(11, '0'));
    text(136, '14000000000');
    text(148, '        ');
    text(156, e.kind);
    text(157, e.link);
    text(257, 'ustar\x0000');
    text(148, '${h.fold(0, (a, b) => a + b).toRadixString(8).padLeft(6, '0')}\x00 ');
    out
      ..add(h)
      ..add(e.content)
      ..add(Uint8List(-e.content.length % 512));
  }
  out.add(Uint8List(padding));
  return out.takeBytes();
}

({String path, String kind, List<int> content, String link}) _entry(
  String path, {
  String kind = '0',
  List<int> content = const [],
  String link = '',
}) => (path: path, kind: kind, content: content, link: link);

List<int> _pax(String key, String value) {
  final rest = utf8.encode(' $key=$value\n');
  var n = rest.length;
  while (n != rest.length + '$n'.length) {
    n = rest.length + '$n'.length;
  }
  return [...utf8.encode('$n'), ...rest];
}

void main() {
  for (final between in [true, false]) {
    for (final folder in [true, false]) {
      final what = '${folder ? 'a folder' : 'one file'}, ${between ? 'to another system' : 'on the same system'}';
      test('a source that changes during a break never becomes a mixture: $what', () async {
        const size = 3 << 20;
        var resumed = 0;
        for (var n = 5; n < 75; n++) {
          final source = _host(), target = between ? _host() : source;
          final fs = await source.open();
          await fs.makeDirectory('/opt/d');
          await FileOperations(fs).createText('/opt/d/f', Uint8List(size)..fillRange(0, size, 65));
          final scan = await FileOperations(fs).scan([await fs.stat(folder ? '/opt/d' : '/opt/d/f')]);
          final copy = TreeCopy(scan, '/srv/out', betweenSystems: between);
          target.breaksAfter = n;
          try {
            await copy.run(await source.open(), FileOperations(await target.open()));
            break;
          } on RemoteFsException {
            // As intended.
          }
          target.repair();
          final later = await source.open();
          await later.removeFile('/opt/d/f');
          await FileOperations(later).createText('/opt/d/f', Uint8List(size)..fillRange(0, size, 66));
          await later.setModified('/opt/d/f', DateTime.utc(2030));
          resumed++;
          try {
            await copy.run(await source.open(), FileOperations(await target.open()));
          } on RemoteFsException catch (e) {
            expect(e.kind, FileFailure.changed, reason: '$n');
            continue;
          }
          final got = await _content(await target.open(), folder ? '/srv/out/f' : '/srv/out');
          expect(got.length, size);
          expect(got.toSet(), hasLength(1), reason: 'step $n');
          // The new version from the start, or the old one that had arrived.
          if (got.first == 66) expect(copy.changed, 1, reason: 'step $n');
        }
        expect(resumed, greaterThan(5));
      });
    }
  }

  test('an archive exchanged during a break is not mixed with the one before', () async {
    Uint8List three(String prefix) => _tar([
      for (final n in ['1', '2', '3']) _entry('$prefix$n', content: utf8.encode(n)),
    ]);
    var refused = 0;
    for (var n = 10; n < 200; n++) {
      final demo = _host();
      final fs = await demo.open();
      await FileOperations(fs).createText('/srv/a.tar', three('old'));
      final extraction = ArchiveExtraction(await fs.stat('/srv/a.tar'), ArchiveFormat.tar, '/srv/a');
      demo.breaksAfter = n;
      try {
        await extraction.run(FileOperations(await demo.open()));
        break;
      } on RemoteFsException {
        // As intended.
      }
      demo.repair();
      final later = await demo.open();
      await later.removeFile('/srv/a.tar');
      await FileOperations(later).createText('/srv/a.tar', three('new'));
      await later.setModified('/srv/a.tar', DateTime.utc(2030));
      await expectLater(extraction.run(FileOperations(await demo.open())), _fails(FileFailure.changed));
      refused++;
    }
    expect(refused, greaterThan(5));
  });

  group('archives made to do harm', () {
    late RemoteFs fs;
    late FileOperations ops;
    setUp(() async => ops = FileOperations(fs = await _host().open()));

    Future<ArchiveReader> reader(Uint8List tar) async {
      await ops.createText('/srv/a.tgz', Uint8List.fromList(gzip.encode(tar)));
      return ArchiveReader(fs, await fs.stat('/srv/a.tgz'), ArchiveFormat.tarGz);
    }

    test('endless paths are refused and not even kept', () async {
      final list = await (await reader(
        _tar([
          _entry('x', kind: 'x', content: _pax('path', '${'a/' * 100000}f')),
          _entry('f'),
          _entry('x', kind: 'x', content: _pax('path', '${'a/' * 200}f')),
          _entry('f'),
          _entry('x', kind: 'x', content: _pax('linkpath', 'a' * 100000)),
          _entry('l', kind: '2'),
          _entry('fine'),
        ]),
      )).list();
      expect(list.entries.map((e) => e.problem), [
        ArchiveProblem.unsafePath,
        ArchiveProblem.unsafePath,
        ArchiveProblem.unsafeLink,
        null,
      ]);
      expect(list.entries.map((e) => e.path.length + (e.target?.length ?? 0)), everyElement(lessThan(300)));
    });

    test('directories that are only named in paths count as well', () async {
      final r = await reader(
        _tar([
          for (var i = 0; i < FileOperations.maxEntries ~/ 40; i++) ...[
            _entry('x', kind: 'x', content: _pax('path', '${[for (var d = 0; d < 60; d++) '$i-$d'].join('/')}/f')),
            _entry('f'),
          ],
        ]),
      );
      await expectLater(r.list(), _fails(FileFailure.tooMany));
    });

    test('names that take more room than any real archive', () async {
      final r = await reader(
        _tar([
          for (var i = 0; i < 5000; i++) ...[
            _entry('x', kind: 'x', content: _pax('path', '$i${'/${'n' * 250}' * 15}')),
            _entry('f'),
          ],
        ]),
      );
      await expectLater(
        r.list(),
        throwsA(isA<ArchiveException>().having((e) => e.problem, 'problem', ArchiveFault.hostile)),
      );
    });

    test('headers for all entries apply, unknown ones are dropped', () async {
      final list = await (await reader(
        _tar([
          for (var i = 0; i < 20; i++) _entry('g', kind: 'g', content: _pax('k$i', 'v' * 100000)),
          _entry('g', kind: 'g', content: _pax('mtime', '1000000000')),
          _entry('f'),
        ]),
      )).list();
      expect(list.entries.single.modified, DateTime.utc(2001, 9, 9, 1, 46, 40));
    });

    test('endless padding is not read', () async {
      final r = await reader(_tar([_entry('f')], padding: 70 * 1024 * 1024));
      await expectLater(r.list(), throwsA(isA<ArchiveException>()));
    });

    test('a hard link to a link is that link', () async {
      final r = await reader(
        _tar([
          _entry('t', content: utf8.encode('data')),
          _entry('l', kind: '2', link: 't'),
          _entry('h', kind: '1', link: 'l'),
          _entry('d/up', kind: '2', link: '../t'),
          _entry('out', kind: '1', link: 'd/up'),
        ]),
      );
      final extraction = ArchiveExtraction(r.file, r.format, '/srv/a');
      await extraction.run(ops);
      expect(await fs.readLink('/srv/a/h'), 't');
      expect(await ops.look('/srv/a/out'), isNull, reason: 'there it would lead out');
      expect(extraction.refused, 1);
    });
  });

  test('damage is found whatever padding the archive has', () async {
    final random = Random(1);
    final content = Uint8List.fromList(List.generate(60000, (_) => random.nextInt(256)));
    for (var i = 0; i < 60; i++) {
      final whole = gzip.encode(_tar([_entry('f', content: content)], padding: 1024 + i * 512));
      final bad = Uint8List.fromList(whole)..[20000] ^= 1;
      final fs = await _host().open();
      final ops = FileOperations(fs);
      await ops.createText('/srv/a.tgz', bad);
      final file = await fs.stat('/srv/a.tgz');
      await expectLater(
        ArchiveExtraction(file, ArchiveFormat.tarGz, '/srv/a').run(ops),
        throwsA(isA<ArchiveException>()),
        reason: '$i',
      );
      expect(await ops.look('/srv/a'), isNull);
    }
  });

  test('a link goes into the trash, back, and out of it for good', () async {
    final fs = await _host().open();
    final trash = Trash(FileOperations(fs));
    Future<RemoteFile> listed() async => (await fs.list('/srv')).firstWhere((f) => f.name == 'l');
    await fs.makeLink('/srv/l', '/etc/hosts');
    expect((await listed()).size, isNot((await fs.stat('/srv/l', followLinks: false)).size));
    await trash.put(await listed());
    await trash.restore((await trash.list()).single);
    expect(await fs.readLink('/srv/l'), '/etc/hosts');
    await trash.put(await listed());
    final items = await trash.list();
    await trash.purge(await trash.scan(items));
    expect(await trash.list(), isEmpty);
    expect((await fs.stat('/etc/hosts')).size, greaterThan(0));
  });

  test('what came into a folder of the trash after the question stays', () async {
    final fs = await _host().open();
    final trash = Trash(FileOperations(fs));
    await trash.put(await fs.stat('/opt/homepage', followLinks: false));
    final items = await trash.list();
    final scan = await trash.scan(items);
    expect((scan.files, scan.directories), (3, 2));
    await FileOperations(fs).createText('${items.single.file.path}/new', _bytes('x'));
    await expectLater(trash.purge(scan), throwsA(isA<RemoteFsException>()));
    final left = await trash.list();
    expect(left.single.original, '/opt/homepage', reason: 'its note stays with it');
    expect((await fs.list(left.single.file.path)).map((f) => f.name), ['new']);
  });

  test('what took the place of something in the trash after the question stays', () async {
    final fs = await _host().open();
    final ops = FileOperations(fs), trash = Trash(FileOperations(fs));
    await ops.createText('/srv/a', _bytes('old'));
    await trash.put(await fs.stat('/srv/a'));
    final items = await trash.list();
    final scan = await trash.scan(items);
    await trash.restore(items.single, to: '/srv/b');
    await ops.createText('/srv/a', _bytes('other'));
    await trash.put(await fs.stat('/srv/a'));
    await expectLater(trash.purge(scan), _fails(FileFailure.changed));
    expect((await trash.list()).single.file.size, 5);
  });

  test('what cannot be deleted does not hold up the rest of the trash', () async {
    final fs = await _host().open();
    final ops = FileOperations(fs), trash = Trash(FileOperations(fs));
    for (final n in ['a', 'b']) {
      await ops.createText('/srv/$n', _bytes(n));
      await trash.put(await fs.stat('/srv/$n'));
    }
    final items = await trash.list();
    final one = items.firstWhere((i) => i.name == 'a').file.path;
    await fs.setModified(one, DateTime.utc(2001));
    final scan = await trash.scan(items);
    expect(scan.left.single.$1.name, 'a');
    await trash.purge(scan);
    expect((await trash.list()).single.name, 'a');
  });

  test('a file that broke off is never continued in a file of somebody else', () async {
    // While it is opened again, the name leads to a file of the system.
    for (final system in ['/etc/passwd', '/etc/secret']) {
      var broke = 0;
      for (var n = 8; n < 60; n++) {
        final demo = _host();
        final raw = await demo.open();
        await raw.makeDirectory('/srv/theirs');
        await raw.setOwner('/srv/theirs', 1000, 1000);
        await FileOperations(raw).createText('/etc/secret', _bytes('of the system'));
        await raw.setMode('/etc/secret', 0x180);
        if (await FileOperations(raw).look('/etc/passwd') == null) {
          await FileOperations(raw).createText('/etc/passwd', _bytes('root:x:0:0'));
        }
        final before = await _content(raw, system);
        final name = RemotePath.name(system);
        await raw.makeDirectory('/opt/d');
        await FileOperations(raw).createText('/opt/d/$name', Uint8List(3 << 20));
        final scan = await FileOperations(raw).scan([await raw.stat('/opt/d')]);
        final copy = TreeCopy(scan, '/srv/theirs/d');
        demo.breaksAfter = n;
        try {
          await copy.run(await demo.open(), FileOperations(await demo.open()));
          break;
        } on RemoteFsException {
          broke++;
        }
        demo.repair();
        final later = await demo.open();
        final fs = _Hooked(later);
        fs.aroundReopening = (path, open) async {
          final hidden = RemotePath.parent(path);
          await later.rename(hidden, '/srv/theirs/away');
          await later.makeLink(hidden, '/etc');
          final writer = await open();
          await later.removeFile(hidden);
          await later.rename('/srv/theirs/away', hidden);
          return writer;
        };
        try {
          await copy.run(await demo.open(), FileOperations(fs));
        } on RemoteFsException {
          // Refused or complete, both are fine.
        }
        expect(await _content(await demo.open(), system), before, reason: 'step $n');
      }
      expect(broke, greaterThan(5));
    }
  });

  test('into a directory of another user a copy goes on after any break', () async {
    var broke = 0;
    for (var n = 8; n < 200; n++) {
      final demo = _host();
      final raw = await demo.open();
      await raw.makeDirectory('/srv/theirs');
      await raw.setOwner('/srv/theirs', 1000, 1000);
      await raw.setMode('/opt/homepage/compose.yaml', 0x124); // 0444
      final scan = await FileOperations(raw).scan([await raw.stat('/opt/homepage')]);
      final copy = TreeCopy(scan, '/srv/theirs/d', keepAccess: true, verify: true);
      demo.breaksAfter = n;
      try {
        await copy.run(await demo.open(), FileOperations(await demo.open()));
        break;
      } on RemoteFsException {
        broke++;
      }
      demo.repair();
      await copy.run(await demo.open(), FileOperations(await demo.open()));
      final fs = await demo.open();
      expect((await fs.stat('/srv/theirs/d/compose.yaml')).octal, '0444', reason: 'step $n');
      expect(await _content(fs, '/srv/theirs/d/.env'), await _content(fs, '/opt/homepage/.env'));
    }
    expect(broke, greaterThan(40));
  });

  test('a directory exchanged by its owner gets no content', () async {
    final raw = await _host().open();
    final fs = _Hooked(raw);
    final ops = FileOperations(fs);
    await raw.makeDirectory('/srv/theirs');
    await raw.setOwner('/srv/theirs', 1000, 1000);
    await raw.makeDirectory('/etc/cron.d');
    await ops.createText('/srv/a.tar', _tar([_entry('job', content: utf8.encode('* * * * * root id\n'))]));
    fs.beforeCreate = (path) async {
      if (!path.endsWith('/job')) return;
      fs.beforeCreate = null;
      final hidden = RemotePath.parent(path);
      await raw.rename(hidden, '/srv/theirs/away');
      await raw.makeLink(hidden, '/etc/cron.d');
    };
    final extraction = ArchiveExtraction(await fs.stat('/srv/a.tar'), ArchiveFormat.tar, '/srv/theirs/a');
    await expectLater(extraction.run(ops), _fails(FileFailure.changed));
    for (final f in await raw.list('/etc/cron.d')) {
      expect(f.size, 0);
    }
  });

  test('half a folder is tidied away, however early the app ended', () async {
    final fs = await _host().open();
    final notes = <String>[];
    late HiddenFiles hidden;
    final ops = FileOperations(fs, remember: (h) async => notes.add(jsonEncode(h)));
    final tree = NewTree('/srv/t');
    await tree.begin(ops, onStarted: (h) => notes.add(jsonEncode(hidden = h)));
    HiddenFiles note(String json) => HiddenFiles.fromJson(hidden.path, jsonDecode(json) as Map<String, Object?>);
    // Ended before it was known who made it: it is still empty.
    expect(note(notes.first).uid, isNull);
    await FileOperations(fs).discard(note(notes.first));
    expect(await ops.look(hidden.path), isNull);

    final next = NewTree('/srv/u');
    await next.begin(ops, onStarted: (h) => hidden = h);
    await next.file(ops, 'f', open: (_) => Stream.value(_bytes('half')), size: 4);
    expect(note(notes.last).uid, 0);
    await FileOperations(fs).discard(note(notes.last));
    expect(await ops.look(hidden.path), isNull);
  });

  test('names stay whole below the root', () async {
    final from = await _host().open(), to = await _host().open();
    final scan = TreeScan([await from.stat('/')])
      ..add(await from.stat('/'))
      ..add(await from.stat('/etc'))
      ..add(await from.stat('/etc/hosts'));
    await TreeCopy(scan, '/srv/all', betweenSystems: true).run(from, FileOperations(to));
    expect((await to.list('/srv/all')).map((f) => f.name), ['etc']);
    expect(await _content(to, '/srv/all/etc/hosts'), await _content(from, '/etc/hosts'));
  });

  test('colors take no time, whatever a text looks like', () {
    final watch = Stopwatch()..start();
    for (final syntax in Syntax.values) {
      for (final piece in ['[', r'\"', '"', "'", '`', '<a b="', '- ', '# ', r'${', '**']) {
        for (final line in [90, 900, 1 << 30]) {
          final text = StringBuffer();
          while (text.length < 96 * 1024) {
            text.write(piece);
            if (text.length % line < piece.length) text.write('\n');
          }
          syntax.spans(text.toString());
        }
      }
    }
    expect(watch.elapsed, lessThan(const Duration(seconds: 30)));
    // Lines nobody reads stay plain, all others keep their colors.
    final spans = Syntax.ini.spans('a = 1\n${'x' * 2000} = 2\nb = 3\n');
    expect(spans.where((s) => s.kind == SyntaxKind.key), hasLength(2));
  });
}
