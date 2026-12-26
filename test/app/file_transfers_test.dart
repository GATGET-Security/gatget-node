import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/app.dart';
import 'package:gatget_node/app/file_connections.dart';
import 'package:gatget_node/app/file_transfers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/files/device_files.dart';
import 'package:gatget_node/data/files/file_connection.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';

import '../helpers/test_app.dart';

/// Gives its content slowly, and remembers whether anyone still reads.
final class _Phone implements DeviceFiles {
  int reads = 0;
  int? changedAt = 1;
  final deleted = <(String, bool)>[];

  /// Seconds the last piece takes to be followed by the end.
  int tail = 0;
  bool readOnly = false;

  @override
  Future<DeviceWriter> write(DevicePlace file) async {
    if (readOnly) throw const RemoteFsException(FileFailure.device);
    return _Sink();
  }

  @override
  Stream<Uint8List> read(DeviceFile f, {int offset = 0}) async* {
    for (var i = offset; i < f.size!; i += 1000) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      reads++;
      yield Uint8List(1000);
    }
    if (tail > 0) await Future<void>.delayed(Duration(seconds: tail));
  }

  @override
  Future<int?> modified(DeviceFile file) async => changedAt;
  @override
  Future<void> delete(DevicePlace file, {bool onlyEmpty = false}) async => deleted.add((file.ref, onlyEmpty));
  @override
  Future<void> keepAwake({required bool enabled}) async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

final class _Sink implements DeviceWriter {
  @override
  Future<void> add(Uint8List bytes) async {}
  @override
  Future<void> close() async {}
}

final class _Connection implements FileConnection {
  _Connection(this.files);
  final DemoFiles files;
  @override
  bool isClosed = false;
  final _sessions = <RemoteFs>[];
  @override
  Future<RemoteFs> open() async {
    final fs = await files.open();
    _sessions.add(fs);
    return fs;
  }

  @override
  Future<void> close() async {
    isClosed = true;
    for (final s in _sessions) {
      await s.close();
    }
  }
}

SshHost _host(String address) =>
    SshHost(id: 'h', name: 'h', host: address, port: 22, username: 'u', hostKeyFingerprint: 'k');

/// Lets time pass until [result] is there.
Future<T> waitFor<T>(WidgetTester tester, Future<T> result) async {
  var done = false;
  unawaited(result.whenComplete(() => done = true));
  for (var i = 0; i < 1000 && !done; i++) {
    await tester.pump(const Duration(milliseconds: 1));
  }
  return result;
}

void main() {
  late _Phone phone;
  late DemoFiles files;
  late List<String> connected;
  late List<_Connection> connections;

  Future<ProviderContainer> start(WidgetTester tester, {Duration latency = Duration.zero}) async {
    phone = _Phone();
    files = DemoFiles(latency: latency, bytesPerSecond: 0);
    connected = [];
    connections = [];
    final app = await pumpApp(
      tester,
      overrides: [
        deviceFilesProvider.overrideWithValue(phone),
        fileConnectionsProvider.overrideWith((ref) {
          ref.watch(activeServerProvider.select((s) => s?.id));
          final all = FileConnections(
            (host, _) async {
              connected.add((host as SshHost).host);
              final c = _Connection(files);
              connections.add(c);
              return c;
            },
            (id) => ref.read(sshHostsProvider.notifier).byId(id),
            store: ref.read(keyValueStoreProvider),
          );
          ref
            ..listen(sshHostsProvider, (_, _) => all.recheck())
            ..onDispose(all.dispose);
          return all;
        }),
      ],
    );
    for (final id in ['b', 'a']) {
      await app.read(serversProvider.notifier).save(ServerProfile(id: id, name: id, host: '$id.invalid'));
    }
    await app.read(sshHostsProvider.notifier).save(_host('one.invalid'), password: 'x');
    await tester.pump(const Duration(milliseconds: 100));
    return app;
  }

  Future<List<String>> names() async => [for (final f in await (await files.open()).list('/tmp')) f.name];
  const file = DeviceFile(name: 'x', ref: 'x', size: 60000, modified: 1);

  testWidgets('switching the server ends transfers although no page shows them', (tester) async {
    final app = await start(tester);
    expect(find.byType(GatgetApp), findsOneWidget);
    app.read(fileTransfersProvider.notifier).upload(_host('one.invalid'), file, '/tmp/x');
    await tester.pump(const Duration(seconds: 1));
    expect(phone.reads, greaterThan(3));
    await app.read(serversProvider.notifier).setActive('b');
    await tester.pump(const Duration(seconds: 1));
    final read = phone.reads;
    await tester.pump(const Duration(seconds: 10));
    expect(phone.reads, lessThanOrEqualTo(read + 1));
    expect(await names(), isNot(contains('x')));
  });

  testWidgets('a host that now is another system gets nothing of what was queued', (tester) async {
    final app = await start(tester);
    final transfers = app.read(fileTransfersProvider.notifier)
      ..upload(_host('one.invalid'), file, '/tmp/x')
      ..upload(_host('one.invalid'), file, '/tmp/y');
    await tester.pump(const Duration(seconds: 1));
    await app.read(sshHostsProvider.notifier).save(_host('two.invalid'), password: 'x');
    await tester.pump(const Duration(seconds: 30));
    expect(connected, ['one.invalid']);
    expect(await names(), isNot(anyOf(contains('x'), contains('y'))));
    expect(app.read(fileTransfersProvider).map((t) => t.status.isOver), everyElement(isTrue));
    transfers.clearFinished();
  });

  testWidgets('a file on the phone that changed meanwhile is not patched together', (tester) async {
    final app = await start(tester);
    app.read(fileTransfersProvider.notifier).upload(_host('one.invalid'), file, '/tmp/x');
    await tester.pump(const Duration(seconds: 1));
    phone.changedAt = 2;
    files.breaksAfter = 0;
    await tester.pump(const Duration(milliseconds: 300));
    files.repair();
    await tester.pump(const Duration(seconds: 20));
    final t = app.read(fileTransfersProvider).single;
    expect((t.error! as RemoteFsException).kind, FileFailure.changed);
    expect(await names(), isNot(contains('x')));
  });

  testWidgets('a download that never began leaves a chosen file with content alone', (tester) async {
    final app = await start(tester);
    app
        .read(fileTransfersProvider.notifier)
        .download(
          _host('one.invalid'),
          const RemoteFile(path: '/tmp/missing', type: RemoteFileType.file, size: 5),
          const DevicePlace('picked'),
          folder: false,
        );
    await tester.pump(const Duration(seconds: 5));
    expect(phone.deleted, [('picked', true)]);
  });

  Future<RemoteFile> put(String path, int size, int value) async {
    final fs = await files.open();
    final w = await fs.create(path);
    await w.add(Uint8List(size)..fillRange(0, size, value));
    await w.close();
    return fs.stat(path);
  }

  testWidgets('a picked file that cannot be opened is only deleted if it is empty', (tester) async {
    final app = await start(tester);
    phone.readOnly = true;
    final f = await put('/tmp/r', 5, 1);
    app
        .read(fileTransfersProvider.notifier)
        .download(_host('one.invalid'), f, const DevicePlace('picked'), folder: false);
    await tester.pump(const Duration(seconds: 5));
    expect(phone.deleted, [('picked', true)]);
  });

  for (final tail in [0, 8]) {
    testWidgets('the browser reconnecting first does not tidy away a running upload ($tail)', (tester) async {
      final app = await start(tester);
      phone.tail = tail;
      await put('/tmp/x', 60000, 7);
      app.read(fileTransfersProvider.notifier).upload(_host('one.invalid'), file, '/tmp/x', overwrite: true);
      for (var i = 0; i < (tail == 0 ? 30 : 70); i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await connections.last.close();
      final browser = app.read(fileConnectionsProvider).open('h', prompter: null);
      for (var i = 0; i < 300; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await browser;
      expect(app.read(fileTransfersProvider).single.status, TransferStatus.done);
      final content = [await for (final c in (await files.open()).read('/tmp/x')) ...c];
      expect(content, List.filled(60000, 0));
      expect((await names()).where((n) => n.contains('gatget')), isEmpty);
    });
  }

  testWidgets('what the end of the app left is put in order at the next connection', (tester) async {
    final app = await start(tester);
    // After the first byte was overwritten.
    final fs = await files.open();
    await fs.makeDirectory('/tmp/.f.1.gatget.tmp', mode: 0x1c0);
    await put('/tmp/.f.1.gatget.tmp/k.former', 3, 65);
    await put('/tmp/f', 3, 65);
    await (await fs.openForWriting('/tmp/f')).add(Uint8List.fromList([66]));
    await put('/tmp/.f.1.gatget.tmp/k.ready', 3, 66);
    await app
        .read(keyValueStoreProvider)
        .setString(
          FileConnections.leftoversKey('h'),
          jsonEncode({
            'host': _host('one.invalid').credentialBinding,
            'hidden': {
              '/tmp/.f.1.gatget.tmp': {
                'target': '/tmp/f',
                'key': 'k',
                'directory': true,
                'in': '/tmp',
                'was': [0x1a4, 0, 0],
              },
            },
          }),
        );
    await (await app.read(fileConnectionsProvider).open('h', prompter: null)).close();
    expect(await names(), contains('f'));
    expect((await names()).where((n) => n.endsWith('.gatget.tmp')), isEmpty);
    expect([await for (final c in fs.read('/tmp/f')) ...c], [66, 66, 66]);
    final former = (await FileOperations(fs).versions('/tmp/f')).single;
    expect([await for (final c in fs.read(former.path)) ...c], [65, 65, 65]);
    expect(app.read(keyValueStoreProvider).getString(FileConnections.leftoversKey('h')), isNull);
  });

  for (final pausing in [true, false]) {
    testWidgets('cancelled while ${pausing ? 'waiting to try again' : 'interrupted'}: the old content is back', (
      tester,
    ) async {
      Future<List<int>> now() async => [await for (final c in (await files.open()).read('/tmp/x')) ...c];
      var torn = false;
      for (var n = 100; n < 250 && !torn; n++) {
        final app = await start(tester);
        await put('/tmp/x', 90000, 65);
        final transfers = app.read(fileTransfersProvider.notifier);
        transfers.upload(_host('one.invalid'), file, '/tmp/x', overwrite: true);
        await tester.pump(const Duration(milliseconds: 100));
        files.breaksAfter = n;
        Future<void> pump(int steps, {bool Function()? until}) async {
          for (var i = 0; i < steps && !(until?.call() ?? false); i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
        }

        await pump(200, until: () => files.isClosed);
        expect(files.isClosed, isTrue);
        for (final c in connections) {
          c.isClosed = true;
        }
        final t = app.read(fileTransfersProvider).single;
        if (!pausing) await pump(400, until: () => t.status == TransferStatus.interrupted);
        await pump(2);
        files.repair();
        final left = await now();
        torn = left.contains(0) && left.contains(65);
        if (!torn) continue;
        expect(t.status, pausing ? TransferStatus.running : TransferStatus.interrupted);
        await transfers.cancel(t);
        await pump(20);
        expect(t.status, TransferStatus.cancelled);
        expect(await now(), List.filled(90000, 65));
        expect((await names()).where((n) => n.contains('gatget')), isEmpty);
      }
      expect(torn, isTrue);
      await tester.pump(const Duration(minutes: 1));
    });
  }

  testWidgets('a cancelled copy is taken back as well', (tester) async {
    Future<List<int>> now() async => [await for (final c in (await files.open()).read('/tmp/x')) ...c];
    var torn = false;
    // Before that nothing of the old file is touched yet.
    for (var n = 90; n < 200 && !torn; n++) {
      final app = await start(tester, latency: const Duration(milliseconds: 1));
      final ready = Future.wait([put('/tmp/x', 90000, 65), put('/tmp/source', 80000, 66)]);
      await tester.pump(const Duration(milliseconds: 1));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 1));
      }
      await ready;
      final transfers = app.read(fileTransfersProvider.notifier);
      files.breaksAfter = n;
      final source = RemoteFile(
        path: '/tmp/source',
        type: RemoteFileType.file,
        size: 80000,
        mode: 0x1a4,
        uid: 0,
        gid: 0,
      );
      transfers.copy(_host('one.invalid'), source, '/tmp/x', overwrite: true);
      final t = app.read(fileTransfersProvider).single;
      // The user cancels while the last answer does not come.
      for (var i = 0; i < 400 && files.breaksAfter! > 0; i++) {
        await tester.pump(const Duration(milliseconds: 1));
      }
      expect(files.breaksAfter, lessThanOrEqualTo(0));
      await transfers.cancel(t);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      for (final c in connections) {
        c.isClosed = true;
      }
      files.repair();
      final left = await waitFor(tester, now());
      torn = left.contains(66) && left.contains(65) && t.status == TransferStatus.cancelled;
      if (!torn) continue;
      final session = await waitFor(tester, app.read(fileConnectionsProvider).open('h', prompter: null));
      await session.close();
      expect(await waitFor(tester, now()), List.filled(90000, 65));
      expect((await waitFor(tester, names())).where((n) => n.contains('gatget')), isEmpty);
    }
    expect(torn, isTrue);
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('before a file is overwritten, the way back is written down', (tester) async {
    final app = await start(tester);
    final all = app.read(fileConnectionsProvider);
    final old = Uint8List(100000);
    final fresh = Uint8List(100000)..fillRange(0, 100000, 9);
    var torn = 0;
    for (var n = 0; n < 200; n++) {
      final fs = await all.open('h', prompter: null);
      await put('/tmp/f$n', old.length, 0);
      final ops = all.operations('h', fs);
      final opened = await ops.openText('/tmp/f$n');
      files.breaksAfter = n;
      var lost = false;
      try {
        await ops.saveText(opened, fresh);
      } on RemoteFsException {
        lost = true;
      }
      files.repair();
      if (!lost) break;
      final now = [await for (final c in (await files.open()).read('/tmp/f$n')) ...c];
      if (now.first == 9 && now.last == 0) {
        torn++;
        final saved = app.read(keyValueStoreProvider).getString(FileConnections.leftoversKey('h'));
        expect(saved, contains('"/tmp/f$n"'));
      }
      await connections.last.close();
    }
    expect(torn, greaterThan(1));
  });
}
