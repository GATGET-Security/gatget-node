import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/file_clipboard.dart';
import 'package:gatget_node/app/file_connections.dart';
import 'package:gatget_node/app/file_transfers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/data/demo/demo_device_files.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/files/file_connection.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';

import '../helpers/test_app.dart';

final class _Connection implements FileConnection {
  _Connection(this.files);
  final DemoFiles files;
  @override
  bool isClosed = false;
  @override
  Future<RemoteFs> open() => files.open();
  @override
  Future<void> close() async => isClosed = true;
}

SshHost _host(String id, {String? address}) =>
    SshHost(id: id, name: id, host: address ?? '$id.invalid', username: 'u', hostKeyFingerprint: 'SHA256:$id');

void main() {
  late DemoFiles from, to;
  late ProviderContainer app;
  late FileTransfers transfers;
  late List<String> connected;
  final source = _host('from');
  final target = _host('to');

  Future<void> start(WidgetTester tester) async {
    from = DemoFiles.guest(latency: Duration.zero, bytesPerSecond: 0);
    to = DemoFiles(latency: Duration.zero, bytesPerSecond: 0);
    connected = [];
    app = await pumpApp(
      tester,
      overrides: [
        deviceFilesProvider.overrideWithValue(const DemoDeviceFiles()),
        fileConnectionsProvider.overrideWith((ref) {
          ref.watch(activeServerProvider.select((s) => s?.id));
          final all = FileConnections(
            (host, _) async {
              connected.add((host as SshHost).host);
              return _Connection(host.id == 'from' ? from : to);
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
    await app.read(serversProvider.notifier).save(const ServerProfile(id: 'home', name: 'home', host: 'home.invalid'));
    for (final h in [source, target]) {
      await app.read(sshHostsProvider.notifier).save(h, password: 'x');
    }
    await tester.pump(const Duration(milliseconds: 100));
    transfers = app.read(fileTransfersProvider.notifier);
  }

  Future<Set<String>> names(DemoFiles files, String path) async => {
    for (final f in await (await files.open()).list(path)) f.name,
  };
  Future<String> text(DemoFiles files, String path) async =>
      utf8.decode((await FileOperations(await files.open()).openText(path)).bytes);
  Transfer last() => app.read(fileTransfersProvider).last;

  /// A folder with a few files and links on the source.
  Future<RemoteFile> site() async {
    final fs = await from.open();
    final ops = FileOperations(fs);
    await fs.makeDirectory('/srv/site');
    await fs.makeDirectory('/srv/site/conf');
    for (var i = 0; i < 12; i++) {
      await ops.createText('/srv/site/conf/$i.conf', utf8.encode('value = $i\n' * 40));
    }
    await fs.makeLink('/srv/site/main.conf', 'conf/0.conf');
    await fs.makeLink('/srv/site/secrets', '/etc/shadow');
    return fs.stat('/srv/site', followLinks: false);
  }

  Future<void> wait(WidgetTester tester, [int seconds = 5]) async {
    for (var i = 0; i < seconds * 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
      // Ending a stream early answers outside of the simulated time.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
  }

  testWidgets('a folder goes to another system, is compared, and the original stays', (tester) async {
    await start(tester);
    transfers.copy(target, await site(), '/tmp/site', source: source, verify: true);
    await wait(tester);
    final t = last();
    expect(t.status, TransferStatus.done);
    expect((t.host.id, t.source!.id, t.place, t.sourcePlace), ('to', 'from', '/tmp', '/srv'));
    expect(t.verified, isTrue);
    expect(t.linksOut, 1, reason: 'a link out of the folder would lead to something else there');
    expect(await names(to, '/tmp'), {'site'}, reason: 'nothing hidden is left');
    expect(await names(to, '/tmp/site'), {'conf', 'main.conf'});
    expect(await names(to, '/tmp/site/conf'), hasLength(12));
    expect(await text(to, '/tmp/site/conf/7.conf'), 'value = 7\n' * 40);
    expect(await names(from, '/srv/site'), {'conf', 'main.conf', 'secrets'});
  });

  testWidgets('it goes on by itself after either side was lost', (tester) async {
    await start(tester);
    final folder = await site();
    for (final (i, files) in [from, to].indexed) {
      for (final after in [0, 3, 9, 20, 33]) {
        final name = 'site-$i-$after';
        files.breaksAfter = after;
        transfers.copy(target, folder, '/tmp/$name', source: source, verify: true);
        await wait(tester, 1);
        expect(last().status.isOver, isFalse, reason: name);
        files.repair();
        await wait(tester, 6);
        expect(last().status, TransferStatus.done, reason: name);
        expect(await names(to, '/tmp/$name/conf'), hasLength(12));
        for (var n = 0; n < 12; n++) {
          expect(await text(to, '/tmp/$name/conf/$n.conf'), 'value = $n\n' * 40);
        }
      }
    }
    expect((await names(to, '/tmp')).where((n) => n.startsWith('.')), isEmpty);
  });

  testWidgets('cancelled, it leaves nothing on the target; again it starts over', (tester) async {
    await start(tester);
    to.breaksAfter = 14;
    transfers.copy(target, await site(), '/tmp/site', source: source);
    await wait(tester, 30);
    expect(last().status, TransferStatus.interrupted);
    to.repair();
    await transfers.cancel(last());
    await wait(tester, 2);
    expect(last().status, TransferStatus.cancelled);
    expect(await names(to, '/tmp'), isEmpty);
    expect(last().canRetry, isTrue);
    transfers.retry(last());
    await wait(tester);
    expect(app.read(fileTransfersProvider), hasLength(1));
    expect(last().status, TransferStatus.done);
    expect(await names(to, '/tmp/site/conf'), hasLength(12));
  });

  testWidgets('nothing that is there is replaced without being asked for', (tester) async {
    await start(tester);
    final there = FileOperations(await to.open());
    await there.fs.makeDirectory('/tmp/site');
    await there.createText('/tmp/hosts', utf8.encode('mine'));
    transfers.copy(target, await site(), '/tmp/site', source: source);
    await wait(tester);
    expect((last().error! as RemoteFsException).kind, FileFailure.exists);
    transfers.copy(target, await (await from.open()).stat('/etc/hosts'), '/tmp/hosts', source: source);
    await wait(tester);
    expect((last().error! as RemoteFsException).kind, FileFailure.exists);
    expect(await text(to, '/tmp/hosts'), 'mine');
    expect(await names(to, '/tmp/site'), isEmpty);
    expect(await names(to, '/tmp'), {'site', 'hosts'});
  });

  testWidgets('a source or target that now is another system is not touched', (tester) async {
    for (final changed in ['from', 'to']) {
      await start(tester);
      final folder = await site();
      // A first transfer holds the queue while the host changes.
      to.breaksAfter = 6;
      transfers
        ..copy(target, folder, '/tmp/a', source: source)
        ..copy(target, folder, '/tmp/b', source: source);
      await wait(tester, 1);
      await app.read(sshHostsProvider.notifier).save(_host(changed, address: 'elsewhere.invalid'), password: 'x');
      to.repair();
      await wait(tester, 60);
      expect(connected, isNot(contains('elsewhere.invalid')));
      expect(app.read(fileTransfersProvider).map((t) => t.status), isNot(contains(TransferStatus.done)));
      expect((await names(to, '/tmp')).where((n) => !n.startsWith('.')), isEmpty);
      await unmountApp(tester);
    }
  });

  testWidgets('an archive is unpacked and packed as a transfer, also after a break', (tester) async {
    await start(tester);
    final fs = await to.open();
    final archive = await fs.stat('/opt/homepage-before-update.tar.gz');
    to.breaksAfter = 9;
    transfers.extract(target, archive, ArchiveFormat.tarGz, '/tmp/before');
    await wait(tester, 1);
    to.repair();
    await wait(tester);
    expect(last().status, TransferStatus.done);
    expect(await text(to, '/tmp/before/homepage/config/settings.yaml'), contains('theme: light'));

    for (final format in ArchiveFormat.values) {
      transfers.compress(target, [await fs.stat('/opt/homepage')], format, '/tmp/homepage${format.ending}');
      await wait(tester);
      expect(last().status, TransferStatus.done, reason: '$format ${last().error}');
      transfers.extract(target, await fs.stat('/tmp/homepage${format.ending}'), format, '/tmp/${format.name}');
      await wait(tester);
      expect(last().status, TransferStatus.done, reason: '$format ${last().error}');
      expect(await text(to, '/tmp/${format.name}/homepage/.env'), 'TZ=Europe/Berlin\n');
    }
  });

  testWidgets('the clipboard follows a confirmed key and forgets another machine', (tester) async {
    await start(tester);
    final file = await (await from.open()).stat('/etc/hosts');
    final clip = app.read(fileClipboardProvider.notifier);
    final hosts = app.read(sshHostsProvider.notifier);
    clip.take(source, [file], move: false);
    await hosts.save(source.copyWith(name: 'Another name'));
    expect(app.read(fileClipboardProvider), isNotNull);
    await hosts.save(_host('from', address: 'elsewhere.invalid'));
    expect(app.read(fileClipboardProvider), isNull);
    clip.take(target, [file], move: false);
    await hosts.remove('to');
    expect(app.read(fileClipboardProvider), isNull);
  });
}
