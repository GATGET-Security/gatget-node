import 'dart:async';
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

  @override
  Stream<Uint8List> read(DeviceFile f, {int offset = 0}) async* {
    for (var i = offset; i < f.size!; i += 1000) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      reads++;
      yield Uint8List(1000);
    }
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

void main() {
  late _Phone phone;
  late DemoFiles files;
  late List<String> connected;

  Future<ProviderContainer> start(WidgetTester tester) async {
    phone = _Phone();
    files = DemoFiles(latency: Duration.zero, bytesPerSecond: 0);
    connected = [];
    final app = await pumpApp(
      tester,
      overrides: [
        deviceFilesProvider.overrideWithValue(phone),
        fileConnectionsProvider.overrideWith((ref) {
          ref.watch(activeServerProvider.select((s) => s?.id));
          final connections = FileConnections((host, _) async {
            connected.add(host.host);
            return _Connection(files);
          }, (id) => ref.read(sshHostsProvider.notifier).byId(id));
          ref
            ..listen(sshHostsProvider, (_, _) => connections.recheck())
            ..onDispose(connections.dispose);
          return connections;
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
}
