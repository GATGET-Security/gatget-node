import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/file_connections.dart';
import 'package:gatget_node/app/sync_runner.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/core/sync/sync.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/storage/stores.dart';
import 'package:gatget_node/data/sync/sync_files.dart';
import 'package:gatget_node/data/sync/sync_pair.dart';
import 'package:gatget_node/data/sync/sync_platform.dart';

final class _World {
  _World(this.directory);
  final Directory directory;
  final hosts = {for (final h in DemoShares.hosts) h.id: h};
  final demos = {
    for (final h in DemoShares.hosts) h.id: DemoFiles.share(h.kind, latency: Duration.zero, bytesPerSecond: 0),
  };
  final platform = NoSyncPlatform();
  Object? refuses;

  /// What happens while a broken connection is opened again.
  Future<void> Function()? onRepair;

  late final files = DiskSyncFiles(() async => '${directory.path}/sync');
  late final connections = FileConnections((h, _) async {
    if (refuses case final e?) throw e;
    final demo = demos[h.id]!;
    if (demo.isClosed) {
      demo.repair();
      await onRepair?.call();
    }
    return demo;
  }, (id) => hosts[id]);
  late final runner = SyncRunner(
    connections: connections,
    host: (id) => hosts[id],
    files: files,
    platform: platform,
    pause: Duration.zero,
  );

  Future<void> write(String host, String path, String text) async {
    final fs = await demos[host]!.open();
    final parent = RemotePath.parent(path);
    if (parent != RemotePath.root) {
      try {
        await fs.makeDirectory(parent);
      } on RemoteFsException {
        // It is there.
      }
    }
    final bytes = Uint8List.fromList(utf8.encode(text));
    await FileOperations(fs).writeFile(target: path, open: (_) => Stream.value(bytes), size: bytes.length);
    await fs.close();
  }

  Future<List<String>> names(String host, String path) async {
    final fs = await demos[host]!.open();
    final found = [for (final f in await fs.list(path)) f.name]..sort();
    await fs.close();
    return found;
  }

  Future<SyncRun> run(SyncPair pair, {SyncPlan? seen, bool scheduled = false}) =>
      runner.run(pair, seen: seen, scheduled: scheduled, prompter: null, stopper: SyncStopper());
}

const _pair = SyncPair(
  id: 'p',
  name: 'Fotos',
  left: SyncPlace('demo-phone', '/In'),
  right: SyncPlace('demo-cloud', '/Out'),
  rules: SyncRules(direction: SyncDirection.both, deletion: SyncDeletion.keep),
);

void main() {
  late _World w;
  setUp(() async {
    w = _World(await Directory.systemTemp.createTemp('gatget-sync'));
    for (var i = 0; i < 12; i++) {
      await w.write('demo-phone', '/In/$i.txt', 'number $i');
    }
    await w.write('demo-cloud', '/Out/there.txt', 'there');
  });
  tearDown(() async {
    w.connections.dispose();
    await w.directory.delete(recursive: true);
  });

  test('a scheduled run needs nobody, and remembers what both agreed on', () async {
    final first = await w.run(_pair, scheduled: true);
    expect((first.stop, first.report!.toRight, first.report!.toLeft), (null, 12, 1));
    expect(await w.names('demo-cloud', '/Out'), await w.names('demo-phone', '/In'));
    // Another start of the app: only what is on the disk counts.
    final again = DiskSyncFiles(() async => '${w.directory.path}/sync');
    expect((await again.state('p')).of, isNotNull);
    expect((await again.runs('p')).single.report!.toRight, 12);
    final second = await w.run(_pair);
    expect((second.report!.toRight, second.report!.toLeft, second.report!.bytes), (0, 0, 0));
    expect(await w.platform.acquire(), isTrue);
  });

  test('a lost connection is opened again, and nothing is copied twice', () async {
    w.demos['demo-cloud']!.breaksAfter = 40;
    final run = await w.run(_pair);
    expect(run.stop, isNull);
    // The one whose answer got lost is found finished, and not counted.
    expect(run.report!.toRight, inInclusiveRange(11, 12));
    expect(await w.names('demo-cloud', '/Out'), await w.names('demo-phone', '/In'));
  });

  test('an empty side is no reason to empty the other one, unless somebody has seen it', () async {
    await w.run(_pair);
    final fs = await w.demos['demo-phone']!.open();
    for (final f in await fs.list('/In')) {
      await fs.removeFile(f.path);
    }
    await fs.close();
    final run = await w.run(_pair, scheduled: true);
    expect((run.stop, run.report), (SyncStop.alarm, null));
    expect(run.alarms, contains(SyncAlarm.leftEmpty));
    expect(await w.names('demo-cloud', '/Out'), hasLength(13));

    final plan = await w.runner.compare(_pair, prompter: null, stopper: SyncStopper());
    final seen = await w.run(_pair, seen: plan);
    expect((seen.stop, seen.report!.deleted), (null, 13));
    expect(await w.names('demo-cloud', '/Out'), [SyncTree.removed]);
  });

  test('more than the user saw is not deleted because a connection broke', () async {
    for (var i = 12; i < 100; i++) {
      await w.write('demo-phone', '/In/$i.txt', 'number $i');
    }
    await w.run(_pair);
    Future<void> remove(int from, int to) async {
      final fs = await w.demos['demo-phone']!.open();
      for (var i = from; i < to; i++) {
        await fs.removeFile('/In/$i.txt');
      }
      await fs.close();
    }

    await remove(0, 26);
    final seen = await w.runner.compare(_pair, prompter: null, stopper: SyncStopper());
    expect(seen.deletions, 26);
    expect(seen.alarms, {SyncAlarm.manyDeletions});
    w.demos['demo-cloud']!.breaksAfter = 10;
    w.onRepair = () => remove(26, 99);
    final run = await w.run(_pair, seen: seen);
    expect(run.stop, SyncStop.alarm);
    expect(run.alarms, {SyncAlarm.manyDeletions});
    expect(run.report!.deleted, lessThan(26));

    // Less than that is what they agreed to.
    final all = await w.runner.compare(_pair, prompter: null, stopper: SyncStopper());
    w.onRepair = null;
    w.demos['demo-cloud']!.breaksAfter = 10;
    expect((await w.run(_pair, seen: all)).stop, isNull);
    expect(await w.names('demo-cloud', '/Out'), [SyncTree.removed, '99.txt', 'there.txt']);
  });

  test('a run in the background leaves alone what the open app is writing', () async {
    final store = MemoryKeyValueStore();
    const host = ShareHost(id: 'nas', kind: FileHostKind.smb, name: 'NAS', host: 'nas.invalid', port: 445);
    final demo = DemoFiles.share(FileHostKind.smb, latency: Duration.zero, bytesPerSecond: 0);
    FileConnections make(KeyValueStore? store) => FileConnections((_, _) async => demo, (_) => host, store: store);
    final app = make(store), background = make(null);
    final fs = await app.open('nas', prompter: null);
    final bytes = Uint8List(64 * 1024);
    await app
        .operations('nas', fs)
        .writeFile(
          target: '/Documents/upload.bin',
          size: bytes.length * 4,
          onStarted: (h) => app.need('nas', h.path),
          open: (_) async* {
            for (var i = 0; i < 4; i++) {
              yield bytes;
              if (i == 1) await background.open('nas', prompter: null);
            }
          },
        );
    expect((await fs.stat('/Documents/upload.bin')).size, bytes.length * 4);
    app.dispose();
    background.dispose();
    final container = ProviderContainer(overrides: [leftoversStoreProvider.overrideWithValue(null)]);
    expect(container.read(leftoversStoreProvider), isNull);
    container.dispose();
  });

  test('other folders are a new beginning: nothing counts as deleted', () async {
    await w.run(_pair);
    final fs = await w.demos['demo-phone']!.open();
    await fs.makeDirectory('/Empty');
    await fs.close();
    final moved = await w.run(_pair.copyWith(left: const SyncPlace('demo-phone', '/Empty')));
    expect((moved.stop, moved.report!.deleted, moved.report!.toLeft), (null, 0, 13));
  });

  test('why a run could not begin', () async {
    const nowhere = SyncPlace('gone', '/');
    expect((await w.run(_pair.copyWith(right: nowhere))).stop, SyncStop.noHost);
    expect((await w.run(_pair.copyWith(right: const SyncPlace('demo-cloud', '/None')))).stop, SyncStop.gone);
    for (final (error, stop) in [
      (const SshException(SshFailure.timeout), SyncStop.offline),
      (const SshException(SshFailure.hostKeyMismatch), SyncStop.trust),
      (const SshException(SshFailure.authFailed), SyncStop.signIn),
    ]) {
      final other = _World(w.directory)..refuses = error;
      expect((await other.run(_pair)).stop, stop);
      other.connections.dispose();
    }
    // The same trouble again is one line of the history.
    expect((await w.files.runs('p')).map((r) => r.stop).toSet(), hasLength(5));
  });

  test('only one run at a time', () async {
    expect(await w.platform.acquire(), isTrue);
    await expectLater(w.run(_pair), throwsA(isA<SyncBusyException>()));
    await w.platform.release();
    expect((await w.run(_pair)).stop, isNull);
  });

  test('stopping leaves a state the next run goes on from', () async {
    final stopper = SyncStopper();
    final run = await w.runner.run(
      _pair,
      prompter: null,
      stopper: stopper,
      onProgress: (p) => p.done >= 5 ? stopper.stop() : null,
    );
    expect(run.stop, SyncStop.cancelled);
    expect((await w.run(_pair)).stop, isNull);
    expect(await w.names('demo-cloud', '/Out'), await w.names('demo-phone', '/In'));
  });

  test('a damaged memory is no memory, and secrets are never in it', () async {
    await w.run(_pair);
    final state = File('${w.directory.path}/sync/p.state.json');
    expect(state.readAsStringSync(), isNot(contains('number')));
    state.writeAsStringSync('{"of": 7');
    expect((await w.run(_pair)).stop, isNull);
    await w.files.forget('p');
    expect(Directory('${w.directory.path}/sync').listSync(), isEmpty);
  });

  test('pairs survive being saved, broken entries do not harm the others', () {
    const pair = SyncPair(
      id: 'a',
      name: 'Alben',
      left: SyncPlace('x', '/a'),
      right: SyncPlace('y', '/b'),
      rules: SyncRules(
        conflict: SyncConflict.newer,
        filter: SyncFilter(exclude: ['*.tmp'], maxBytes: 5),
      ),
      schedule: SyncSchedule(every: Duration(hours: 1), charging: true),
    );
    final raw = jsonDecode(SyncPair.encodeList([pair])) as List;
    final back = SyncPair.decodeList(
      jsonEncode([
        ...raw,
        3,
        <String, Object?>{'id': 'b'},
      ]),
    );
    expect(jsonDecode(SyncPair.encodeList(back)), raw);
    expect(back.single.schedule.every, const Duration(hours: 1));
  });

  test('a decision counts for the versions it was made for', () async {
    await w.write('demo-phone', '/In/note.txt', 'mine');
    await w.write('demo-cloud', '/Out/note.txt', 'theirs, longer');
    final before = await w.runner.compare(_pair, prompter: null, stopper: SyncStopper());
    final key = before.conflicts.single.key;
    final same = await w.runner.compare(_pair, prompter: null, stopper: SyncStopper());
    expect(SyncRunner.stillMeant({key: SyncChoice.left}, before, same), {key: SyncChoice.left});
    final fs = await w.demos['demo-cloud']!.open();
    await fs.removeFile('/Out/note.txt');
    await fs.close();
    await w.write('demo-cloud', '/Out/note.txt', 'something else by now');
    final now = await w.runner.compare(_pair, prompter: null, stopper: SyncStopper());
    expect(SyncRunner.stillMeant({key: SyncChoice.left}, before, now), isEmpty);
  });
}
