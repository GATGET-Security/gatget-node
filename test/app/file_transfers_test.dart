import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crypto/crypto.dart' show sha256;
import 'package:flutter/widgets.dart' show SizedBox;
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

  /// What was downloaded.
  final stored = <String, List<int>>{};
  final opened = <(String, int)>[];

  @override
  Future<DeviceWriter> write(DevicePlace file, {int offset = 0}) async {
    if (readOnly) throw const RemoteFsException(FileFailure.device);
    final kept = stored[file.ref];
    stored[file.ref] = offset == 0 ? [] : kept!.sublist(0, offset);
    opened.add((file.ref, offset));
    return _Sink(stored[file.ref]!);
  }

  @override
  Stream<Uint8List> read(DeviceFile f, {int offset = 0}) async* {
    if (stored[f.ref] case final there?) {
      yield Uint8List.fromList(there.sublist(offset));
      return;
    }
    for (var i = offset; i < f.size!; i += 1000) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      reads++;
      yield Uint8List(1000);
    }
    if (tail > 0) await Future<void>.delayed(Duration(seconds: tail));
  }

  final held = <String>{};
  @override
  Future<bool> keep(String ref, {bool write = false}) async => held.add(ref);
  @override
  Future<void> release(String ref) async => held.remove(ref);
  @override
  Future<int?> size(DevicePlace file) async => stored[file.ref]?.length;
  @override
  Future<String?> digest(DevicePlace file) async =>
      damages ? 'something else' : '${sha256.convert(stored[file.ref] ?? const [])}';
  @override
  Future<DevicePlace> createFile(DevicePlace folder, String name) async =>
      DevicePlace('${folder.ref}/$name', tree: folder.tree);
  @override
  Future<DevicePlace> createFolder(DevicePlace folder, String name) => createFile(folder, name);
  bool damages = false;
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
  _Sink(this._into);
  final List<int> _into;
  @override
  Future<void> add(Uint8List bytes) async => _into.addAll(bytes);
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

  var address = 'one.invalid';
  Future<ProviderContainer> start(
    WidgetTester tester, {
    Duration latency = Duration.zero,
    Map<String, String> prefs = const {},
    DemoFiles? server,
    _Phone? device,
  }) async {
    phone = device ?? _Phone();
    files = server ?? DemoFiles(latency: latency, bytesPerSecond: 0);
    connected = [];
    connections = [];
    final app = await pumpApp(
      tester,
      prefs: prefs,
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
    await app.read(sshHostsProvider.notifier).save(_host(address), password: 'x');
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

  group('after the app has ended', () {
    /// The same storage with a new app, as after Android stopped it: nobody
    /// could tidy up.
    Future<ProviderContainer> again(WidgetTester tester, ProviderContainer app) async {
      final store = app.read(keyValueStoreProvider);
      final journal = store.getString(FileTransfers.journalKey)!;
      final leftovers = store.getString(FileConnections.leftoversKey('h'));
      final server = files, before = phone;
      await tester.pumpWidget(const SizedBox());
      app.dispose();
      await tester.pump(const Duration(seconds: 30));
      final next = await start(
        tester,
        prefs: {FileTransfers.journalKey: journal, FileConnections.leftoversKey('h'): ?leftovers},
        server: server,
        device: before,
      );
      return next;
    }

    Transfer only(ProviderContainer app) => app.read(fileTransfersProvider).single;

    testWidgets('an upload goes on where it was, when the user says so', (tester) async {
      var app = await start(tester);
      app.read(fileTransfersProvider.notifier).upload(_host('one.invalid'), file, '/tmp/x');
      await tester.pump(const Duration(seconds: 3));
      expect(phone.reads, greaterThan(10));
      expect(phone.held, {'x'});
      app = await again(tester, app);
      expect(only(app).status, TransferStatus.interrupted);
      expect(connected, isEmpty, reason: 'nothing connects by itself');
      // Another page connects first: it must not tidy the half away.
      final other = await waitFor(tester, app.read(fileConnectionsProvider).open('h', prompter: null));
      expect(await names(), contains(startsWith('.')));
      await other.close();
      final read = phone.reads;
      app.read(fileTransfersProvider.notifier).resume(only(app));
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(only(app).status, TransferStatus.done);
      // Once for the sum of what was there, once for the rest.
      expect(phone.reads - read, lessThan(62));
      expect((await (await files.open()).stat('/tmp/x')).size, 60000);
      expect(await names(), everyElement(isNot(startsWith('.'))));
      await tester.pump(const Duration(seconds: 5));
      expect(app.read(keyValueStoreProvider).getString(FileTransfers.journalKey), isNull);
      expect(phone.held, isEmpty);
    });

    testWidgets('replacing a file takes a new answer', (tester) async {
      var app = await start(tester);
      await put('/tmp/x', 100, 7);
      app.read(fileTransfersProvider.notifier).upload(_host('one.invalid'), file, '/tmp/x', overwrite: true);
      await tester.pump(const Duration(seconds: 3));
      app = await again(tester, app);
      expect((only(app).status, only(app).canRetry, only(app).overwrites), (TransferStatus.failed, true, true));
      final fs = await waitFor(tester, app.read(fileConnectionsProvider).open('h', prompter: null));
      expect((await fs.stat('/tmp/x')).size, 100);
      expect(await names(), everyElement(isNot(startsWith('.'))));
    });

    testWidgets('a folder is copied to the end, unless the original changed', (tester) async {
      for (final changes in [false, true]) {
        var app = await start(tester);
        final fs = await files.open();
        await fs.makeDirectory('/opt/many');
        await fs.makeDirectory('/opt/many/inside');
        for (var i = 0; i < 40; i++) {
          await put('/opt/many/inside/$i', 300 * 1024, i);
        }
        files = files..breaksAfter = 170;
        app
            .read(fileTransfersProvider.notifier)
            .copy(_host('one.invalid'), await fs.stat('/opt/many'), '/tmp/many', keepAccess: true);
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        files.repair();
        app = await again(tester, app);
        expect(only(app).status, TransferStatus.interrupted);
        final hidden = (await names()).single;
        expect(hidden, startsWith('.'));
        if (changes) await put('/opt/many/inside/new', 5, 1);
        app.read(fileTransfersProvider.notifier).resume(only(app));
        for (var i = 0; i < 50; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        if (changes) {
          expect((only(app).error! as RemoteFsException).kind, FileFailure.changed);
          expect(await names(), isEmpty);
          expect(only(app).canRetry, isTrue);
        } else {
          expect(only(app).status, TransferStatus.done);
          expect(await names(), ['many']);
          final now = await files.open();
          final all = await now.list('/tmp/many/inside');
          expect(all, hasLength(40));
          for (final f in all) {
            final first = await now.read(f.path, length: 1).first;
            expect((f.size, first.single), (300 * 1024, int.parse(f.name)));
          }
        }
        await unmountApp(tester);
      }
    });

    for (final damaged in [false, true]) {
      testWidgets('a folder comes to the phone to the end${damaged ? ', though the power failed' : ''}', (
        tester,
      ) async {
        const piece = 400 * 1024;
        FileTransfers.piece = piece;
        addTearDown(() => FileTransfers.piece = 8 << 20);
        var app = await start(tester);
        final fs = await files.open();
        await fs.makeDirectory('/opt/d');
        await put('/opt/d/a', 1000, 1);
        await put('/opt/d/b', 3 << 20, 2);
        await put('/opt/d/c', 1000, 3);
        files.breaksAfter = 9;
        app
            .read(fileTransfersProvider.notifier)
            .download(
              _host('one.invalid'),
              await fs.stat('/opt/d'),
              const DevicePlace('tree', tree: 'tree'),
              folder: true,
            );
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        files.repair();
        final part = phone.stored['tree/d/b']!.length;
        expect(part, inExclusiveRange(2 * piece, 3 << 20));
        // What was written last never reached the storage.
        if (damaged) phone.stored['tree/d/b']!.fillRange(piece + 1000, piece + 5000, 0);
        app = await again(tester, app);
        expect(phone.held, {'tree'});
        app.read(fileTransfersProvider.notifier).resume(only(app));
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(only(app).status, TransferStatus.done);
        expect(phone.opened, [
          ('tree/d/a', 0),
          ('tree/d/b', 0),
          ('tree/d/b', damaged ? piece : part ~/ piece * piece),
          ('tree/d/c', 0),
        ]);
        expect(
          {for (final e in phone.stored.entries) e.key: (e.value.length, e.value.toSet().single)},
          {'tree/d/a': (1000, 1), 'tree/d/b': (3 << 20, 2), 'tree/d/c': (1000, 3)},
        );
      });
    }

    testWidgets('with another system at its place there is nothing to go on with', (tester) async {
      var app = await start(tester);
      app.read(fileTransfersProvider.notifier).upload(_host('one.invalid'), file, '/tmp/x');
      await tester.pump(const Duration(seconds: 3));
      address = 'two.invalid';
      app = await again(tester, app);
      expect(app.read(fileTransfersProvider), isEmpty);
      address = 'one.invalid';
    });
  });

  testWidgets('pausing keeps what arrived; the queue can be changed', (tester) async {
    final app = await start(tester);
    final transfers = app.read(fileTransfersProvider.notifier);
    for (final n in ['a', 'b', 'c']) {
      transfers.upload(_host('one.invalid'), file, '/tmp/$n');
    }
    List<Transfer> all() => app.read(fileTransfersProvider);
    await tester.pump(const Duration(seconds: 2));
    transfers.first(all().last);
    expect([for (final t in all()) '${t.name}${transfers.placeOf(t)}'], ['a0', 'c1', 'b2']);
    transfers.pauseAll();
    await tester.pump(const Duration(seconds: 2));
    expect(all().map((t) => t.isPaused), everyElement(isTrue));
    expect(all().first.bytes, greaterThan(5000));
    final read = phone.reads;
    await tester.pump(const Duration(seconds: 30));
    expect(phone.reads, read);
    transfers.resumeAll();
    for (var i = 0; i < 150; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(all().map((t) => t.status), everyElement(TransferStatus.done));
    expect(await names(), unorderedEquals(['a', 'b', 'c']));
  });

  testWidgets('a download that did not arrive intact is no download', (tester) async {
    final app = await start(tester);
    phone.damages = true;
    app
        .read(fileTransfersProvider.notifier)
        .download(_host('one.invalid'), await put('/tmp/r', 5000, 1), const DevicePlace('picked'), folder: false);
    await tester.pump(const Duration(seconds: 5));
    final t = app.read(fileTransfersProvider).single;
    expect((t.status, (t.error! as RemoteFsException).kind), (TransferStatus.failed, FileFailure.incomplete));
    expect(phone.deleted, [('picked', false)]);
  });
}
