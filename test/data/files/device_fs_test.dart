import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/file_connections.dart';
import 'package:gatget_node/app/sync_runner.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/core/sync/sync.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/files/device_fs.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/data/files/share_exception.dart';
import 'package:gatget_node/data/sync/sync_files.dart';
import 'package:gatget_node/data/sync/sync_pair.dart';
import 'package:gatget_node/data/sync/sync_platform.dart';

import '../../helpers/phone_folder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;
  late PhoneFolder phone;
  const folders = PlatformDeviceFolders();

  setUp(() {
    temp = Directory.systemTemp.createTempSync('gatget-folder');
    phone = PhoneFolder(temp)..install();
  });
  tearDown(() {
    PhoneFolder.uninstall();
    temp.deleteSync(recursive: true);
  });

  Future<RemoteFs> open() async => (await folders.open(PhoneFolder.tree)).open();
  Uint8List bytes(int n, [int seed = 7]) => Uint8List.fromList([for (var i = 0; i < n; i++) (i * seed) & 0xff]);
  Future<Uint8List> all(Stream<Uint8List> s) async {
    final out = BytesBuilder();
    await s.forEach(out.add);
    return out.takeBytes();
  }

  test('a folder is called what the user knows it as', () {
    String at(String id) => ShareHost(
      id: 'x',
      kind: FileHostKind.device,
      name: 'x',
      path: 'content://com.android.externalstorage.documents/tree/${Uri.encodeComponent(id)}',
    ).address;
    expect(at('primary:Documents/My notes'), 'Documents/My notes');
    expect(at('home:My notes'), 'Documents/My notes');
    expect(at('home:'), 'Documents');
    expect(at('12F3-4567:DCIM'), 'DCIM');
  });

  test('writes, reads, goes on and compares', () async {
    final fs = await open();
    final ops = FileOperations(fs);
    final content = bytes(700 * 1024);
    await fs.makeDirectory('/Notes');
    await ops.writeFile(
      target: '/Notes/a.bin',
      open: (o) => Stream.value(Uint8List.sublistView(content, o)),
      size: content.length,
    );
    expect((await fs.list('/')).map((f) => (f.path, f.isDirectory)), [('/Notes', true)]);
    expect((await fs.list('/Notes')).map((f) => (f.name, f.size)), [('a.bin', content.length)]);
    expect(await all(fs.read('/Notes/a.bin')), content);
    expect(await all(fs.read('/Notes/a.bin', offset: 300000, length: 400)), content.sublist(300000, 300400));

    final w = await fs.openForWriting('/Notes/a.bin', offset: content.length);
    await w.add(bytes(10));
    expect(await w.read(5), content.sublist(0, 5));
    // What was read did not move the place to write.
    await w.add(bytes(10));
    await w.close();
    expect((await fs.stat('/Notes/a.bin')).size, content.length + 20);
    expect(phone.open, isEmpty);
  });

  test('nothing is replaced or deleted by accident', () async {
    final fs = await open();
    await (await fs.create('/a')).close();
    await (await fs.create('/b')).close();
    Matcher failsWith(FileFailure kind) => throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', kind));
    await expectLater(fs.create('/a'), failsWith(FileFailure.exists));
    await expectLater(fs.rename('/a', '/b'), failsWith(FileFailure.exists));
    await expectLater(fs.removeDirectory('/a'), failsWith(FileFailure.changed));
    await expectLater(fs.stat('/c'), failsWith(FileFailure.notFound));
    for (final name in ['what?', 'a:b', 'end.', 'x*']) {
      if (fs.traits.accepts(name)) continue;
      final before = phone.calls.length;
      await expectLater(fs.create('/$name'), failsWith(FileFailure.failed));
      await expectLater(fs.rename('/a', '/$name'), failsWith(FileFailure.failed));
      expect(phone.calls.length, before, reason: 'Android would change the name');
    }
    await expectLater(fs.setModified('/a', DateTime.now()), failsWith(FileFailure.unsupported));
    phone.failing['write'] = 'full';
    final w = await fs.openForWriting('/a');
    await expectLater(w.add(bytes(3)), failsWith(FileFailure.deviceFull));
    await w.abort();
  });

  test('a folder that was taken back is gone, not empty', () async {
    final fs = await open();
    phone.held.clear();
    await expectLater(
      fs.list('/'),
      throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', FileFailure.permission)),
    );
    await expectLater(
      folders.open(PhoneFolder.tree),
      throwsA(isA<ShareException>().having((e) => e.kind, 'kind', ShareFailure.folderGone)),
    );
    expect(await folders.held(), isEmpty);
  });

  test('a run that is stopped deletes nothing more', () async {
    const host = ShareHost(id: 'phone', kind: FileHostKind.device, name: 'Notes', path: PhoneFolder.tree);
    final connections = FileConnections((_, _) => folders.open(PhoneFolder.tree), (_) => host);
    final runner = SyncRunner(
      connections: connections,
      host: (_) => host,
      files: DiskSyncFiles(() async => '${temp.path}-state'),
      platform: NoSyncPlatform(),
      pause: Duration.zero,
    );
    addTearDown(() => Directory('${temp.path}-state').deleteSync(recursive: true));
    const pair = SyncPair(
      id: 'p',
      name: 'p',
      left: SyncPlace('phone', '/In'),
      right: SyncPlace('phone', '/Out'),
      rules: SyncRules(deletion: SyncDeletion.forever),
    );
    final left = Directory('${temp.path}/In')..createSync(), right = Directory('${temp.path}/Out')..createSync();
    for (var i = 0; i < 40; i++) {
      File('${left.path}/$i.txt').writeAsStringSync('$i');
    }
    await runner.run(pair, prompter: null, stopper: SyncStopper());
    expect(right.listSync(), hasLength(40));
    for (var i = 0; i < 18; i++) {
      File('${left.path}/$i.txt').deleteSync();
    }
    final stopper = SyncStopper();
    final run = await runner.run(
      pair,
      prompter: null,
      stopper: stopper,
      onProgress: (p) => p.done == 2 ? stopper.stop() : null,
    );
    expect((run.stop, run.report!.deleted), (SyncStop.cancelled, 2));
    expect(right.listSync(), hasLength(38));
    expect((await runner.run(pair, prompter: null, stopper: SyncStopper())).report!.deleted, 16);
    expect(phone.open, isEmpty);
    connections.dispose();
  });

  test('is kept the same as a folder on a NAS, and a lost folder deletes nothing', () async {
    final nas = DemoFiles.share(FileHostKind.smb, latency: Duration.zero, bytesPerSecond: 0);
    final right = await nas.open();
    await right.makeDirectory('/Documents/sync');
    File('${temp.path}/one.txt').writeAsStringSync('one');
    Directory('${temp.path}/sub').createSync();
    File('${temp.path}/sub/two.txt').writeAsStringSync('two');
    await FileOperations(right).createText('/Documents/sync/three.txt', bytes(1, 3));
    var state = SyncState();
    Future<SyncReport> run() async {
      final engine = SyncEngine(
        left: await folders.open(PhoneFolder.tree).then((c) => c.open()),
        right: right,
        state: state,
        save: () async {},
      );
      const rules = SyncRules(
        direction: SyncDirection.both,
        deletion: SyncDeletion.keep,
        conflict: SyncConflict.keepBoth,
      );
      final report = await engine.run(await engine.prepare('/', '/Documents/sync', rules));
      state = engine.state;
      return report;
    }

    var report = await run();
    expect(report.trouble, isEmpty);
    expect(File('${temp.path}/three.txt').readAsBytesSync(), bytes(1, 3));
    expect((await right.stat('/Documents/sync/sub/two.txt')).size, 3);
    report = await run();
    expect((report.toLeft, report.toRight, report.deleted), (0, 0, 0));

    phone.held.clear();
    await expectLater(run(), throwsA(anything));
    expect((await right.list('/Documents/sync')).map((f) => f.name), containsAll(['one.txt', 'sub', 'three.txt']));
  });
}
