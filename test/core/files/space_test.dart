import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/data/demo/demo_files.dart';

Uint8List _bytes(String s) => Uint8List.fromList(utf8.encode(s));
Matcher _fails(FileFailure kind) => throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', kind));

void main() {
  late DemoFiles demo;
  late RemoteFs fs;
  late FileOperations ops;
  setUp(() async {
    fs = await (demo = DemoFiles(latency: Duration.zero, bytesPerSecond: 0)).open();
    ops = FileOperations(fs);
  });
  Future<Set<String>> names(String path) async => {for (final f in await fs.list(path)) f.name};

  test('mounts are read as the kernel writes them', () {
    final mounts = Mount.parse(
      'sysfs /sys sysfs rw 0 0\n/dev/sda1 / ext4 rw 0 0\nnas:/x /mnt/my\\040nas\\303\\244 nfs4 rw 0 0\n\nbroken\n',
    );
    expect(mounts.map((m) => m.path), ['/sys', '/', '/mnt/my nasä']);
    expect((mounts[0].isVirtual, mounts[2].isNetwork), (true, true));
    expect(Mount.of('/mnt/my nasä/a', mounts)!.type, 'nfs4');
    expect(Mount.of('/mnt/my', mounts)!.type, 'ext4');
  });

  group('what takes the space', () {
    test('sums, the largest first, without other disks and without links', () async {
      await fs.makeLink('/var/lib/vz/self', '/var/lib/vz');
      final u = await DiskUsage.scan(fs, '/');
      final vz = u.find('/var/lib/vz')!;
      expect(vz.bytes, greaterThan((783 + 412) * 1024 * 1024));
      expect(u.top.bytes, u.bytes);
      expect(u.top.children.first.name, 'var');
      expect(vz.children.map((c) => c.name), ['template', 'dump']);
      expect(u.largest.first.name, contains('netinst.iso'));
      expect(u.largestDirectories().first.pathIn('/'), '/var/lib/vz/template/iso');
      expect(u.find('/mnt/pve/nas'), isNull);
      expect(u.skipped.map((s) => s.path), containsAll(['/proc', '/sys', '/dev', '/run', '/mnt/pve/nas']));
      expect(u.largest.map((f) => f.path), isNot(contains(contains('qcow2'))));
    });

    test('another disk is looked at when it is asked for', () async {
      final u = await DiskUsage.scan(fs, '/mnt/pve/nas');
      expect(u.bytes, 1536 * 1024 * 1024);
    });

    test('the files of the kernel are none', () async {
      await expectLater(DiskUsage.scan(fs, '/proc'), _fails(FileFailure.unsupported));
    });

    test('can be stopped', () async {
      final cancel = CancelToken();
      await expectLater(
        DiskUsage.scan(fs, '/', cancel: cancel, onProgress: (_, _) => cancel.cancel()),
        _fails(FileFailure.cancelled),
      );
    });

    test('says when the connection broke', () async {
      demo.breaksAfter = 12;
      await expectLater(DiskUsage.scan(fs, '/'), _fails(FileFailure.lost));
    });
  });

  group('trash', () {
    late Trash trash;
    setUp(() => trash = Trash(ops, clock: () => DateTime(2026, 5, 4, 3, 2, 1)));

    test('takes something and gives it back as it was', () async {
      final f = await fs.stat('/opt/homepage', followLinks: false);
      await trash.put(f);
      expect(await names('/opt'), {'homepage-before-update.tar.gz'});
      final item = (await trash.list()).single;
      expect((item.original, item.deleted, item.name), ('/opt/homepage', DateTime(2026, 5, 4, 3, 2, 1), 'homepage'));
      expect((await fs.stat('/root/.local/share/Trash')).octal, '0700');
      await trash.restore(item);
      final back = await fs.stat('/opt/homepage', followLinks: false);
      expect((back.uid, back.mode, back.modified), (f.uid, f.mode, f.modified));
      expect(await trash.list(), isEmpty);
      expect(await names('/root/.local/share/Trash/info'), isEmpty);
    });

    test('the same name twice, and never over what is there now', () async {
      for (final text in ['one', 'two']) {
        await ops.createText('/tmp/x y.txt', _bytes(text));
        await trash.put(await fs.stat('/tmp/x y.txt'));
      }
      final items = await trash.list();
      expect(items.map((i) => i.original), ['/tmp/x y.txt', '/tmp/x y.txt']);
      await trash.restore(items.first);
      await expectLater(trash.restore(items.last), _fails(FileFailure.exists));
      expect(await trash.list(), hasLength(1));
      await trash.restore(items.last, to: '/tmp/other');
      expect(await names('/tmp'), {'x y.txt', 'other'});
    });

    test('emptying deletes what was shown and nothing else', () async {
      await trash.put(await fs.stat('/opt/homepage', followLinks: false));
      final shown = await trash.list();
      await trash.put(await fs.stat('/etc/motd', followLinks: false));
      await trash.purge(shown, await trash.scan(shown));
      expect((await trash.list()).single.original, '/etc/motd');
    });

    test('what the system needs and other disks stay', () async {
      for (final p in ['/etc', '/var/lib/vz', '/root', '/mnt/pve/nas', '/mnt/pve']) {
        await expectLater(
          trash.put(await fs.stat(p, followLinks: false)),
          throwsA(isA<RemoteFsException>()),
          reason: p,
        );
      }
    });

    test('a disk keeps its own trash, if nobody else can write there', () async {
      final image = await fs.stat('/mnt/backup/photos/2025-summer.mov', followLinks: false);
      await fs.setMode('/mnt/backup', 0x1ff);
      await expectLater(
        trash.put(image),
        throwsA(isA<TrashException>().having((e) => e.why, 'why', NoTrash.notPrivate)),
      );
      expect(await names('/mnt/backup'), {'photos'});
      await fs.setMode('/mnt/backup', 0x1ed);
      final item = await trash.put(image);
      expect(item.file.path, '/mnt/backup/.Trash-0/files/2025-summer.mov');
      expect((await trash.list()).single.original, image.path);
      final shared = await fs.stat('/mnt/pve/nas/images', followLinks: false);
      await expectLater(trash.put(shared), throwsA(isA<TrashException>()));
    });

    test('a trash others can look into is not used', () async {
      await trash.put(await fs.stat('/etc/motd', followLinks: false));
      await fs.setMode('/root/.local/share/Trash', 0x1ed);
      await expectLater(trash.put(await fs.stat('/etc/hosts', followLinks: false)), throwsA(isA<TrashException>()));
      expect(await names('/etc'), contains('hosts'));
    });

    test('wherever the connection breaks, nothing is gone', () async {
      var completed = false;
      for (var n = 0; n < 200 && !completed; n++) {
        final d = DemoFiles(latency: Duration.zero, bytesPerSecond: 0);
        final f = await (await d.open()).stat('/etc/motd', followLinks: false);
        d.breaksAfter = n;
        try {
          await Trash(FileOperations(await d.open())).put(f);
          completed = true;
        } on RemoteFsException catch (e) {
          expect(e.kind, FileFailure.lost);
        }
        d.repair();
        final again = await d.open();
        final there = (await again.list('/etc')).any((f) => f.name == 'motd');
        final items = await Trash(FileOperations(again)).list();
        expect(there, items.isEmpty, reason: 'step $n');
        if (!there) expect(items.single.original, '/etc/motd');
      }
      expect(completed, isTrue);
    });
  });

  test('parts of a large file follow each other line by line', () async {
    final log = [for (var i = 0; i < 5000; i++) 'line $i ä'].join('\n');
    await ops.createText('/tmp/log', _bytes(log));
    final all = StringBuffer();
    var at = 0;
    while (true) {
      final p = await ops.readPart('/tmp/log', at, length: 1000);
      all.write(p.text);
      if (p.end >= p.size) break;
      at = p.end;
    }
    expect(all.toString(), log);
  });
}
