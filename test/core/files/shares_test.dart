import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/files/file_host.dart';

/// The rules of the file manager where there are no Unix rights, and where a
/// file only arrives as a whole.
void main() {
  DemoFiles share(FileHostKind kind) => DemoFiles.share(kind, latency: Duration.zero, bytesPerSecond: 0);
  DemoFiles machine() => DemoFiles(latency: Duration.zero, bytesPerSecond: 0);
  Uint8List bytes(String s) => Uint8List.fromList(utf8.encode(s));
  Future<String> text(RemoteFs fs, String path) async => utf8.decode([await for (final c in fs.read(path)) ...c]);
  Matcher fails(FileFailure kind) => throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', kind));
  Future<List<String>> names(RemoteFs fs, String path) async => [for (final f in await fs.list(path)) f.name]..sort();

  for (final kind in [FileHostKind.smb, FileHostKind.webdav, FileHostKind.device]) {
    group(kind.name, () {
      const top = {FileHostKind.smb: '/Documents', FileHostKind.webdav: '/Notes', FileHostKind.device: '/Notes'};
      final at = top[kind]!;
      late DemoFiles demo;
      late RemoteFs fs;
      late FileOperations ops;
      setUp(() async {
        demo = share(kind);
        fs = await demo.open();
        ops = FileOperations(fs);
      });

      test('a new file arrives whole and leaves nothing behind', () async {
        final before = await names(fs, at);
        final content = Uint8List.fromList(List.generate(100000, (i) => i % 251));
        await ops.writeFile(
          target: '$at/new.bin',
          open: (o) => Stream.value(Uint8List.sublistView(content, o)),
          size: content.length,
          verify: true,
        );
        expect([await for (final c in fs.read('$at/new.bin')) ...c], content);
        expect(await names(fs, at), [...before, 'new.bin']..sort());
      });

      test('an existing file is never replaced without being asked to', () async {
        await ops.createText('$at/a.txt', bytes('one'));
        Future<void> write({required bool overwrite}) =>
            ops.writeFile(target: '$at/a.txt', open: (o) => Stream.value(bytes('two')), size: 3, overwrite: overwrite);
        await expectLater(write(overwrite: false), fails(FileFailure.exists));
        expect(await text(fs, '$at/a.txt'), 'one');
        await write(overwrite: true);
        expect(await text(fs, '$at/a.txt'), 'two');
        expect((await names(fs, at)).where((n) => n.contains('gatget')), isEmpty);
      });

      test('the editor keeps the former version and notices changes', () async {
        await ops.createText('$at/a.txt', bytes('one'));
        final opened = await ops.openText('$at/a.txt');
        final saved = await ops.saveText(opened, bytes('longer than one'));
        expect(await text(fs, '$at/a.txt'), 'longer than one');
        final versions = await ops.versions('$at/a.txt');
        expect(await text(fs, versions.single.path), 'one');
        await expectLater(ops.saveText(opened, bytes('mine')), fails(FileFailure.changed));
        await ops.saveText(saved, bytes('two'));
        expect(await text(fs, '$at/a.txt'), 'two');
      });

      test('a broken transfer goes on or starts again, and never leaves half a file', () async {
        final content = Uint8List.fromList(List.generate(300000, (i) => i * 7 % 253));
        HiddenFiles? hidden;
        Stream<Uint8List> open(int offset) async* {
          for (var i = offset; i < content.length; i += 32768) {
            yield Uint8List.sublistView(content, i, (i + 32768).clamp(0, content.length));
          }
        }

        demo.breaksAfter = 6;
        await expectLater(
          ops.writeFile(target: '$at/big.bin', open: open, size: content.length, onStarted: (h) => hidden = h),
          fails(FileFailure.lost),
        );
        demo.repair();
        final again = FileOperations(await demo.open());
        expect(await again.look('$at/big.bin'), isNull);
        // As after a restart of the app.
        final kept = HiddenFiles.fromJson(
          hidden!.path,
          (jsonDecode(jsonEncode(hidden!.toJson())) as Map).cast<String, Object?>(),
        );
        expect(await again.isGone(kept), isFalse);
        await again.writeFile(target: '$at/big.bin', open: open, size: content.length, resume: kept, verify: true);
        expect([await for (final c in again.fs.read('$at/big.bin')) ...c], content);
        expect((await names(again.fs, at)).where((n) => n.contains('gatget')), isEmpty);
      });

      test('folders are copied there and back', () async {
        final linux = FileOperations(await machine().open());
        Future<TreeCopy> copy(FileOperations from, String path, FileOperations to, String target) async {
          final scan = await from.scan([await from.fs.stat(path, followLinks: false)]);
          final copy = TreeCopy(scan, target, verify: true, betweenSystems: true);
          await copy.run(from.fs, to);
          return copy;
        }

        await copy(linux, '/opt/homepage', ops, '$at/homepage');
        expect(await text(fs, '$at/homepage/config/settings.yaml'), contains('dark'));
        await copy(ops, '$at/homepage', linux, '/tmp/back');
        expect(await text(linux.fs, '/tmp/back/compose.yaml'), contains('services'));
        expect((await names(fs, at)).where((n) => n.contains('gatget')), isEmpty);
      });

      test('deletes what was looked at, and never the top', () async {
        await fs.makeDirectory('$at/etc');
        await ops.createText('$at/etc/passwd', bytes('x'));
        final scan = await ops.scan([await fs.stat('$at/etc')], forDeletion: true);
        expect((scan.critical, scan.mountsUnknown, scan.storage), (false, false, null));
        await ops.delete(scan);
        expect(await ops.look('$at/etc'), isNull);
        await expectLater(ops.scan([await fs.stat('/')], forDeletion: true), fails(FileFailure.protected));
        if (kind == FileHostKind.smb) {
          await expectLater(ops.scan([await fs.stat('/Media')], forDeletion: true), fails(FileFailure.protected));
          await expectLater(ops.move('/Media', '/Other'), fails(FileFailure.protected));
        }
      });

      test('says no to rights and links', () async {
        await ops.createText('$at/a.txt', bytes('x'));
        await expectLater(fs.makeLink('$at/l', 'a.txt'), fails(FileFailure.unsupported));
        await expectLater(ops.changeMode(await fs.stat('$at/a.txt'), 0x180), fails(FileFailure.unsupported));
        await expectLater(Trash(ops).put(await fs.stat('$at/a.txt')), throwsA(isA<TrashException>()));
        expect(await text(fs, '$at/a.txt'), 'x');
      });
    });
  }

  test('a copy on a WebDAV server never passes through the phone', () async {
    final fs = await share(FileHostKind.webdav).open();
    final ops = FileOperations(fs);
    final scan = await ops.scan([await fs.stat('/Photos/2026-summer.mov')]);
    await ops.copy(scan, '/Notes/film.mov');
    expect((await fs.stat('/Notes/film.mov')).size, 318 * 1024 * 1024);
    await expectLater(ops.copy(scan, '/Notes/film.mov'), fails(FileFailure.exists));
  });

  test('names that a system does not take', () {
    const smb = ShareHost.smbTraits;
    for (final bad in ['a:b', 'con', 'CON.txt', 'end.', 'end ', r'a\b', 'what?']) {
      expect(smb.accepts(bad), isFalse, reason: bad);
      if (bad != r'a\b') expect(FileTraits.unix.accepts(bad), isTrue, reason: bad);
    }
    expect(smb.accepts('Größe – final (2).txt'), isTrue);
  });

  test('a read-only file that broke off at the end is finished (0400)', () async {
    final demo = machine();
    final fs = await demo.open();
    final ops = FileOperations(fs);
    final content = bytes('secret' * 100);
    HiddenFiles? hidden;
    var stops = true;
    await expectLater(
      ops.writeFile(
        target: '/tmp/key',
        open: (o) => Stream.value(Uint8List.sublistView(content, o)),
        size: content.length,
        like: const RemoteFile(path: '/x', type: RemoteFileType.file, mode: 0x100),
        onStarted: (h) => hidden = h,
        onFinishing: (_) {
          if (stops) demo.breaksAfter = 0;
          stops = false;
        },
      ),
      fails(FileFailure.lost),
    );
    demo.repair();
    final again = FileOperations(_ReadOnly(await demo.open()));
    await again.writeFile(
      target: '/tmp/key',
      open: (o) => Stream.value(Uint8List.sublistView(content, o)),
      size: content.length,
      like: const RemoteFile(path: '/x', type: RemoteFileType.file, mode: 0x100),
      resume: hidden,
    );
    expect([await for (final c in fs.read('/tmp/key')) ...c], content);
    expect((await fs.stat('/tmp/key')).mode, 0x100);
  });
}

/// Refuses to write into files their owner may only read, as for anybody but
/// root.
final class _ReadOnly implements RemoteFs {
  _ReadOnly(this._fs);
  final RemoteFs _fs;

  @override
  FileTraits get traits => _fs.traits;
  @override
  bool get isClosed => _fs.isClosed;
  @override
  Future<RemoteWriter> openForWriting(String path, {int offset = 0, bool readable = false}) async {
    if ((await _fs.stat(path)).mode! & 0x80 == 0) throw RemoteFsException(FileFailure.permission, path);
    return _fs.openForWriting(path, offset: offset, readable: readable);
  }

  @override
  Future<String> resolve(String path) => _fs.resolve(path);
  @override
  Future<RemoteFile> stat(String path, {bool followLinks = true}) => _fs.stat(path, followLinks: followLinks);
  @override
  Stream<Uint8List> read(String path, {int offset = 0, int? length, RemoteFile? expect}) =>
      _fs.read(path, offset: offset, length: length, expect: expect);
  @override
  Future<RemoteWriter> openForAttributes(String path) => _fs.openForAttributes(path);
  @override
  Future<void> rename(String from, String to) => _fs.rename(from, to);
  @override
  Future<void> removeFile(String path) => _fs.removeFile(path);
  @override
  Future<void> removeDirectory(String path) => _fs.removeDirectory(path);
  @override
  Object? noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}
