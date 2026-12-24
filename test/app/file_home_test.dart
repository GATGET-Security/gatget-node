import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/file_browser.dart';
import 'package:gatget_node/app/file_connections.dart';
import 'package:gatget_node/app/file_links.dart';
import 'package:gatget_node/app/file_places.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/recent_files.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/files/file_connection.dart';
import 'package:gatget_node/data/maintenance/backend.dart';
import 'package:gatget_node/data/maintenance/records.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';
import 'package:gatget_node/data/storage/stores.dart';

import '../helpers/faulty_repository.dart';
import '../helpers/test_app.dart';

const _nas = SshHost(id: 'nas', name: 'NAS', host: 'nas.invalid', username: 'files', rememberPassword: true);
final _node = MaintenanceTarget.node('pve');

ProviderContainer _app(MemoryKeyValueStore store, {_Backend? backend, _Connector? connector}) {
  final app = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      keyValueStoreProvider.overrideWithValue(store),
      secretStoreProvider.overrideWithValue(MemorySecretStore()),
      serverConnectorProvider.overrideWithValue(FakeConnector()),
      if (backend != null) maintenanceBackendProvider.overrideWithValue(backend),
      if (connector != null)
        fileConnectionsProvider.overrideWith((ref) {
          final all = FileConnections(
            (_, _) => connector.open(),
            (id) => id == _nas.id ? _nas : null,
            idle: Duration.zero,
          );
          ref.onDispose(all.dispose);
          return all;
        }),
    ],
  );
  addTearDown(app.dispose);
  return app;
}

final class _Backend implements MaintenanceBackend {
  Object? error;

  @override
  Future<void> verifyHost(MaintenanceTarget target, SshHost host, {SshPrompter? prompter}) async {
    if (error case final e?) throw e;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Stands for the connections to the files.
final class _Connector {
  Object? error;
  int opened = 0;

  Future<FileConnection> open() async {
    opened++;
    if (error case final e?) throw e;
    return DemoFiles(latency: Duration.zero);
  }
}

final class _Yes implements SshPrompter {
  @override
  Future<bool> confirmHostKey(SshHost host, SshHostKey key) async => true;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  group('recent files', () {
    test('newest first, once each, a limited number, over a restart', () async {
      final store = MemoryKeyValueStore();
      final app = _app(store);
      final recent = app.read(recentFilesProvider.notifier);
      for (var i = 0; i < RecentFiles.limit + 5; i++) {
        await recent.opened('nas', '/etc/$i');
      }
      await recent.opened('nas', '/etc/20');
      final files = _app(store).read(recentFilesProvider).files;
      expect(files, hasLength(RecentFiles.limit));
      expect(files.first.path, '/etc/20');
      expect(files.where((f) => f.path == '/etc/20'), hasLength(1));
      // Host, path and time: nothing about what is in the file.
      final saved = jsonDecode(store.getString(RecentFiles.storageKey)!) as Map;
      expect((saved['files'] as List).cast<Map<dynamic, dynamic>>().expand((f) => f.keys).toSet(), {
        'host',
        'path',
        'at',
      });
    });

    test('cleared, or switched off, leaves no path on the phone', () async {
      final store = MemoryKeyValueStore();
      final app = _app(store);
      final recent = app.read(recentFilesProvider.notifier);
      await recent.opened('nas', '/etc/secret');
      await recent.clear();
      expect(store.getString(RecentFiles.storageKey), isNull);

      await recent.opened('nas', '/etc/secret');
      await recent.setEnabled(enabled: false);
      expect(store.getString(RecentFiles.storageKey), isNot(contains('secret')));
      await recent.opened('nas', '/etc/secret');
      expect(store.getString(RecentFiles.storageKey), isNot(contains('secret')));
      expect(_app(store).read(recentFilesProvider).enabled, isFalse);
    });

    test('a removed or moved host takes its history and places along', () async {
      final store = MemoryKeyValueStore({'files.places.nas': '["/etc"]'});
      final app = _app(store);
      final hosts = app.read(sshHostsProvider.notifier);
      await hosts.save(_nas);
      final recent = app.read(recentFilesProvider.notifier);
      await recent.opened('nas', '/etc/a');
      await recent.opened('other', '/etc/b');
      expect(app.read(filePlacesProvider('nas')), ['/etc']);

      await hosts.save(const SshHost(id: 'nas', name: 'Renamed', host: 'nas.invalid', username: 'files'));
      expect(app.read(recentFilesProvider).files, hasLength(2));
      await hosts.save(const SshHost(id: 'nas', name: 'NAS', host: 'elsewhere.invalid', username: 'files'));
      expect(app.read(recentFilesProvider).files.map((f) => f.path), ['/etc/b']);
      expect(app.read(filePlacesProvider('nas')), isEmpty);
      expect(store.getString('files.places.nas'), isNull);

      await recent.opened('nas', '/etc/c');
      await hosts.remove('nas');
      expect(app.read(recentFilesProvider).files.map((f) => f.path), ['/etc/b']);
    });

    test('the demo neither shows nor changes the real history', () async {
      final store = MemoryKeyValueStore();
      final app = _app(store);
      await app.read(recentFilesProvider.notifier).opened('nas', '/etc/real');
      final before = store.getString(RecentFiles.storageKey);
      await app.read(serversProvider.notifier).addDemo();
      final demo = app.read(recentFilesProvider);
      expect(demo.files, isNotEmpty);
      expect(demo.files.map((f) => f.path), isNot(contains('/etc/real')));
      await app.read(recentFilesProvider.notifier).opened(SshHost.demoHost.id, '/etc/demo');
      await app.read(recentFilesProvider.notifier).clear();
      await app.read(recentFilesProvider.notifier).setEnabled(enabled: false);
      expect(store.getString(RecentFiles.storageKey), before);
    });

    test('unreadable entries are left out', () {
      final app = _app(MemoryKeyValueStore({RecentFiles.storageKey: '{"files":[{"host":"nas","path":"x","at":1},7]}'}));
      expect(app.read(recentFilesProvider).files, isEmpty);
      expect(_app(MemoryKeyValueStore({RecentFiles.storageKey: 'x'})).read(recentFilesProvider).enabled, isTrue);
    });
  });

  test('only places that are there are offered', () async {
    final store = MemoryKeyValueStore();
    final app = _app(store);
    await app.read(sshHostsProvider.notifier).save(_nas);
    final fs = await DemoFiles(latency: Duration.zero).open();
    await app.read(filePlacesProvider('nas').notifier).look(fs);
    expect(app.read(filePlacesProvider('nas')), containsAll(['/etc', '/etc/pve', '/var/log']));
    expect(app.read(filePlacesProvider('nas')), isNot(contains('/volume1')));
    expect(_app(store).read(filePlacesProvider('nas')), app.read(filePlacesProvider('nas')));
  });

  group('files of a system', () {
    late _Backend backend;
    late _Connector connector;
    late ProviderContainer app;
    setUp(() async {
      backend = _Backend();
      connector = _Connector();
      app = _app(MemoryKeyValueStore(), backend: backend, connector: connector);
      await app.read(sshHostsProvider.notifier).save(_nas);
    });
    Future<bool> verify() async => (await app.read(fileLinksProvider).verify(_node, _nas, _Yes())).proven;

    test('a proven host needs no second connection', () async {
      expect(await verify(), isTrue);
      expect(connector.opened, 0);
    });

    test('an account that cannot prove it is not refused, but said to be unproven', () async {
      for (final e in <Object>[
        const MaintenanceException(AccessProblem.notRoot),
        const MaintenanceException(AccessProblem.noShell),
        const UnprovenMachineException(),
        const FormatException(),
        const SshException(SshFailure.connection),
        const ProxmoxPermissionException('no'),
      ]) {
        backend.error = e;
        expect(await verify(), isFalse, reason: '$e');
      }
      expect(connector.opened, 1);
    });

    test('and its files must be reachable', () async {
      backend.error = const SshException(SshFailure.connection);
      connector.error = const SshException(SshFailure.connection);
      await expectLater(verify(), throwsA(isA<SshException>()));
    });

    test('another machine, a wrong key or a failed sign-in is refused', () async {
      for (final e in <Object>[
        const MaintenanceException(AccessProblem.wrongMachine),
        const SshException(SshFailure.hostKeyMismatch),
        const SshException(SshFailure.authFailed),
      ]) {
        backend.error = e;
        await expectLater(verify(), throwsA(same(e)));
      }
      expect(connector.opened, 0);
    });
  });

  test('a host chosen for files is not used by maintenance, and only while it leads to the same machine', () async {
    final store = MemoryKeyValueStore();
    final app = _app(store);
    await app.read(serversProvider.notifier).save(const ServerProfile(id: 'home', name: 'home', host: 'home.invalid'));
    await app.read(sshHostsProvider.notifier).save(_nas);
    final keep = app.listen(fileHostProvider(_node.key), (_, _) {});
    addTearDown(keep.close);
    final links = app.read(fileLinksProvider);
    await links.assign('home', _node, _nas, {'cert'});
    expect(app.read(fileHostProvider(_node.key))?.id, 'nas');
    expect(app.read(maintenanceLinkProvider(_node.key)), isNull);
    expect(app.read(fileSystemsProvider), {
      'nas': {_node.key: 'pve'},
    });

    final hosts = app.read(sshHostsProvider.notifier);
    await hosts.save(const SshHost(id: 'nas', name: 'NAS', host: 'nas.invalid', username: 'other'));
    expect(app.read(fileHostProvider(_node.key))?.id, 'nas');
    await hosts.save(const SshHost(id: 'nas', name: 'NAS', host: 'elsewhere.invalid', username: 'other'));
    expect(app.read(fileHostProvider(_node.key)), isNull);
    expect(app.read(fileSystemsProvider), isEmpty);

    // Not through maintenance either, which finds the host by its name.
    await app.read(maintenanceRecordsProvider('home').notifier).change((r) => r.copyWith(links: {_node.key: 'nas'}));
    expect(app.read(maintenanceLinkProvider(_node.key))?.id, 'nas');
    expect(app.read(fileHostProvider(_node.key)), isNull);
    expect(app.read(fileSystemsProvider), isEmpty);

    await links.remove('home', _node);
    expect(MaintenanceStore(store).load('home').fileLinks, isEmpty);
  });

  group('a number that is used again', () {
    late FaultyRepository repo;
    late ProviderContainer app;
    late FileLinks links;
    final guest = MaintenanceTarget.guest(
      Guest.fromResource(const {'type': 'lxc', 'vmid': 100, 'node': 'pve', 'name': 'web', 'status': 'running'}),
    );
    setUp(() async {
      repo = FaultyRepository();
      app = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
          secretStoreProvider.overrideWithValue(MemorySecretStore()),
          serverConnectorProvider.overrideWithValue(FakeConnector()),
          repositoryProvider.overrideWithValue(repo),
          maintenanceBackendProvider.overrideWithValue(_Backend()),
        ],
      );
      addTearDown(app.dispose);
      await app.read(sshHostsProvider.notifier).save(_nas);
      links = app.read(fileLinksProvider);
      final result = await links.verify(guest, _nas, _Yes());
      expect(result.marks, isNotEmpty);
      await links.assign('home', guest, _nas, result.marks);
    });
    Future<void> setNetwork(String mac) async {
      final ref = guest.guestRef!;
      final networks = (await repo.editableConfig(ref)).networks;
      await repo.updateConfig(ref, {networks.keys.first: 'name=eth0,bridge=vmbr0,hwaddr=$mac,ip=dhcp'});
    }

    test('does not inherit the SSH host', () async {
      expect(await links.check('home', guest, _nas), LinkState.current);
      await setNetwork('BC:24:11:99:99:99');
      expect(await links.check('home', guest, _nas), LinkState.changed);
      // Chosen again for the new one.
      await links.assign('home', guest, _nas, (await links.verify(guest, _nas, _Yes())).marks);
      expect(await links.check('home', guest, _nas), LinkState.current);
    });

    test('nothing is assumed without an answer, without marks, for another host or server', () async {
      expect(await links.check('other', guest, _nas), LinkState.unknown);
      expect(
        await links.check('home', guest, _nas.copyWith(name: 'x')),
        LinkState.current,
        reason: 'the name does not matter',
      );
      const moved = SshHost(id: 'nas', name: 'NAS', host: 'elsewhere.invalid', username: 'files');
      expect(await links.check('home', guest, moved), LinkState.unknown);
      const other = SshHost(id: 'b', name: 'B', host: 'nas.invalid', username: 'files');
      expect(await links.check('home', guest, other), LinkState.unknown);
      repo.unreadable.add(100);
      expect(await links.check('home', guest, _nas), LinkState.unknown);
      repo.unreadable.clear();
      await links.assign('home', guest, _nas, const {});
      expect(await links.check('home', guest, _nas), LinkState.unknown);
    });
  });

  test('a host that leads to another machine takes nothing along from the former one', () async {
    final app = _app(MemoryKeyValueStore(), connector: _Connector());
    final hosts = app.read(sshHostsProvider.notifier);
    await hosts.save(_nas);
    final browser = fileBrowserProvider((host: 'nas', tab: true));
    final keep = app.listen(browser, (_, _) {});
    addTearDown(keep.close);
    await app.read(browser.notifier).open('/etc');
    final file = app.read(browser).files!.first;
    app.read(browser.notifier)
      ..take([file], move: true)
      ..toggle(file);

    // Another name, or a confirmed host key, changes nothing.
    await hosts.save(_nas.copyWith(name: 'Other name'));
    await hosts.pin('nas', const SshHostKey(type: 'ssh-ed25519', fingerprint: 'SHA256:x'));
    expect(app.read(browser).clipboard, isNotNull);

    await hosts.save(const SshHost(id: 'nas', name: 'NAS', host: 'elsewhere.invalid', username: 'files'));
    final s = app.read(browser);
    expect((s.path, s.files, s.clipboard), (null, null, null));
    expect(s.selected, isEmpty);
  });

  test('the assignments survive a restart', () {
    const link = FileLink(host: 'nas', place: 'nas.invalid:22', name: 'web', marks: {'bc:24:11:00:00:01'});
    const records = MaintenanceRecords(fileLinks: {'guest/100': link});
    final read = MaintenanceRecords.decode(records.encode()).fileLinks['guest/100']!;
    expect(read.toJson(), link.toJson());
    expect(MaintenanceRecords.decode('{"files":{"guest/100":"nas"}}').fileLinks, isEmpty);
  });

  test('the tab and a page above it look around independently', () async {
    final app = _app(MemoryKeyValueStore());
    await app.read(serversProvider.notifier).addDemo();
    final id = SshHost.demoHost.id;
    final tab = fileBrowserProvider((host: id, tab: true));
    final above = fileBrowserProvider((host: id, tab: false));
    final subs = [app.listen(tab, (_, _) {}), app.listen(above, (_, _) {})];
    app.read(tab.notifier).prompter = _Yes();
    app.read(above.notifier).prompter = _Yes();
    await app.read(tab.notifier).open('/etc');
    await app.read(above.notifier).open('/opt');
    expect((app.read(tab).path, app.read(above).path), ('/etc', '/opt'));
    for (final s in subs) {
      s.close();
    }
  });
}
