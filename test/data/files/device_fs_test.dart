import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/core/sync/sync.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/files/device_fs.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/data/files/share_exception.dart';

/// FolderBridge.kt with a directory of this computer behind it: the same
/// calls, answers and errors.
final class _Phone {
  _Phone(this.root);
  final Directory root;
  static const tree = 'content://com.android.externalstorage.documents/tree/primary%3Ax';

  final held = {tree};
  final open = <int, (RandomAccessFile, int)>{};
  var _next = 1;
  final calls = <String>[];

  /// The code Android answers a method with.
  final failing = <String, String>{};

  Never _problem(String code) => throw PlatformException(code: code);
  String _at(String path) => '${root.path}$path';

  Map<String, Object?>? _find(String path) {
    final s = FileStat.statSync(_at(path));
    if (s.type == FileSystemEntityType.notFound) return null;
    return {
      'name': path.split('/').last,
      'directory': s.type == FileSystemEntityType.directory,
      'size': s.size,
      'modified': s.modified.millisecondsSinceEpoch,
    };
  }

  Future<Object?> handle(MethodCall call) async {
    final a = (call.arguments as Map?) ?? const {};
    calls.add(call.method);
    if (failing[call.method] case final code?) _problem(code);
    if (a['tree'] != null && call.method != 'release' && !held.contains(a['tree'])) _problem('gone');
    String path([String n = 'path']) => a[n] as String;
    (RandomAccessFile, int) h() => open[a['id']] ?? _problem('closed');
    switch (call.method) {
      case 'folders':
        return held.toList();
      case 'release':
        held.remove(a['tree']);
      case 'stat':
        return _find(path()) ?? _problem('notFound');
      case 'list':
        final base = path() == '/' ? '' : path();
        return [
          for (final e in Directory(_at(path())).listSync())
            _find('$base/${e.uri.pathSegments.lastWhere((s) => s.isNotEmpty)}'),
        ];
      case 'create':
        if (_find(path()) != null) _problem('exists');
        a['directory'] == true ? Directory(_at(path())).createSync() : File(_at(path())).createSync();
      case 'rename':
        if (_find(path('to')) != null) _problem('exists');
        (_find(path('from')) ?? _problem('notFound'))['directory'] == true
            ? Directory(_at(path('from'))).renameSync(_at(path('to')))
            : File(_at(path('from'))).renameSync(_at(path('to')));
      case 'delete':
        final directory = a['directory'] == true;
        if ((_find(path()) ?? _problem('notFound'))['directory'] != directory) _problem('changed');
        if (directory && Directory(_at(path())).listSync().isNotEmpty) _problem('notEmpty');
        directory ? Directory(_at(path())).deleteSync() : File(_at(path())).deleteSync();
      case 'space':
        return {'total': 1 << 36, 'free': 1 << 35};
      case 'open':
        if (_find(path()) == null) _problem('notFound');
        final file = File(_at(path())).openSync(mode: a['write'] == true ? FileMode.append : FileMode.read);
        open[_next] = (file, a['offset'] as int? ?? 0);
        return _next++;
      case 'read':
        final (file, at) = h();
        final bytes = File(file.path).openSync();
        try {
          bytes.setPositionSync(a['at'] as int? ?? at);
          final chunk = bytes.readSync(a['max'] as int);
          if (a['at'] == null) open[a['id'] as int] = (file, at + chunk.length);
          return chunk;
        } finally {
          bytes.closeSync();
        }
      case 'write':
        final (file, at) = h();
        final bytes = a['bytes'] as Uint8List;
        file
          ..setPositionSync(at)
          ..writeFromSync(bytes);
        open[a['id'] as int] = (file, at + bytes.length);
      case 'seek':
        open[a['id'] as int] = (h().$1, a['offset'] as int);
      case 'setSize':
        h().$1.truncateSync(a['size'] as int);
      case 'sync':
        h().$1.flushSync();
      case 'fstat':
        return _find(h().$1.path.substring(root.path.length));
      case 'close':
        open.remove(a['id'])?.$1.closeSync();
      default:
        throw MissingPluginException();
    }
    return null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.gatget.node/folders');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory temp;
  late _Phone phone;
  const folders = PlatformDeviceFolders();

  setUp(() {
    temp = Directory.systemTemp.createTempSync('gatget-folder');
    phone = _Phone(temp);
    messenger.setMockMethodCallHandler(channel, phone.handle);
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    temp.deleteSync(recursive: true);
  });

  Future<RemoteFs> open() async => (await folders.open(_Phone.tree)).open();
  Uint8List bytes(int n, [int seed = 7]) => Uint8List.fromList([for (var i = 0; i < n; i++) (i * seed) & 0xff]);
  Future<Uint8List> all(Stream<Uint8List> s) async {
    final out = BytesBuilder();
    await s.forEach(out.add);
    return out.takeBytes();
  }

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
      folders.open(_Phone.tree),
      throwsA(isA<ShareException>().having((e) => e.kind, 'kind', ShareFailure.folderGone)),
    );
    expect(await folders.held(), isEmpty);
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
        left: await folders.open(_Phone.tree).then((c) => c.open()),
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
