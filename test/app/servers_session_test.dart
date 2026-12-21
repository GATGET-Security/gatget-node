import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/settings/app_settings.dart';
import 'package:gatget_node/data/storage/stores.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../helpers/test_app.dart';

ProviderContainer makeContainer({FakeConnector? connector, MemorySecretStore? secrets, MemoryKeyValueStore? kv}) {
  final c = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      keyValueStoreProvider.overrideWithValue(kv ?? MemoryKeyValueStore()),
      secretStoreProvider.overrideWithValue(secrets ?? MemorySecretStore()),
      serverConnectorProvider.overrideWithValue(connector ?? FakeConnector()),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

const tokenProfile = ServerProfile(id: 'lab', name: 'Lab', host: 'pve.example.invalid', tokenId: 'root@pam!gatget');

Future<SessionState> settled(ProviderContainer c) async {
  for (var i = 0; i < 20; i++) {
    final s = c.read(sessionProvider);
    if (s is! SessionConnecting) return s;
    await Future<void>.delayed(Duration.zero);
  }
  return c.read(sessionProvider);
}

/// Client whose HTTP layer is a mock: no network is ever touched.
ProxmoxClient fakeClient() => ProxmoxClient(
  endpoint: const ProxmoxEndpoint(host: 'pve.example.invalid'),
  httpClient: MockClient((_) async => http.Response('{"data":{}}', 200)),
);

void main() {
  group('ServersController', () {
    test('stores secrets only in the secret store', () async {
      final secrets = MemorySecretStore();
      final kv = MemoryKeyValueStore();
      final c = makeContainer(secrets: secrets, kv: kv);
      await c.read(serversProvider.notifier).save(tokenProfile, secret: 's3cr3t-uuid');

      expect(secrets.data[tokenProfile.secretKey], endsWith(':s3cr3t-uuid'));
      expect(kv.getString('servers'), isNot(contains('s3cr3t')));
      expect(c.read(serversProvider).activeId, 'lab');
    });

    test('remove deletes secret and favorites, activates next', () async {
      final secrets = MemorySecretStore();
      final kv = MemoryKeyValueStore({'favorites.lab': '[100]'});
      final c = makeContainer(secrets: secrets, kv: kv);
      final servers = c.read(serversProvider.notifier);
      await servers.addDemo();
      await servers.save(tokenProfile, secret: 'x');
      await servers.remove('lab');

      expect(secrets.data, isEmpty);
      expect(kv.getString('favorites.lab'), isNull);
      expect(c.read(serversProvider).activeId, ServerProfile.demo.id);
    });

    test('profiles survive a restart', () async {
      final kv = MemoryKeyValueStore();
      final c1 = makeContainer(kv: kv);
      await c1.read(serversProvider.notifier).save(tokenProfile.copyWith(pinnedFingerprint: 'AA:BB'));
      final c2 = makeContainer(kv: kv);
      final restored = c2.read(serversProvider).active!;
      expect(restored.host, tokenProfile.host);
      expect(restored.pinnedFingerprint, 'AA:BB');
    });
  });

  group('SessionController', () {
    test('demo connects immediately', () {
      final c = makeContainer();
      c.read(serversProvider.notifier).addDemo();
      expect(c.read(sessionProvider), isA<SessionConnected>());
      expect(c.read(repositoryProvider).isDemo, isTrue);
    });

    test('token profile without saved secret fails with a clear error', () async {
      final c = makeContainer();
      await c.read(serversProvider.notifier).save(tokenProfile);
      final s = await settled(c);
      expect(s, isA<SessionFailed>());
      expect((s as SessionFailed).error, isA<MissingSecretException>());
    });

    test('password profile without saved password asks for it', () async {
      final c = makeContainer();
      await c
          .read(serversProvider.notifier)
          .save(const ServerProfile(id: 'pw', name: 'PW', host: 'h.invalid', authMethod: AuthMethod.password));
      expect(await settled(c), isA<SessionNeedsPassword>());
    });

    test('adopted client is used without a second login', () async {
      final connector = FakeConnector();
      final c = makeContainer(connector: connector);
      c.read(sessionProvider.notifier).adopt(tokenProfile.id, fakeClient());
      await c.read(serversProvider.notifier).save(tokenProfile, secret: 'x');
      expect(c.read(sessionProvider), isA<SessionConnected>());
      expect(connector.repositories, hasLength(1));
    });
  });

  group('AppSettings', () {
    test('round-trips through JSON and tolerates garbage', () {
      const s = AppSettings(
        themeMode: AppThemeMode.dark,
        languageCode: 'de',
        refreshSeconds: 30,
        appLock: true,
        lockAfterSeconds: 60,
      );
      final r = AppSettings.decode(s.encode());
      expect(r.themeMode, AppThemeMode.dark);
      expect(r.languageCode, 'de');
      expect(r.refreshSeconds, 30);
      expect(r.appLock, isTrue);
      expect(r.lockAfterSeconds, 60);
      expect(AppSettings.decode('{not json').refreshSeconds, 10);
      expect(AppSettings.decode('[]').themeMode, AppThemeMode.system);
    });
  });

  test('ServerProfile ids are random and url-safe', () {
    final ids = {for (var i = 0; i < 50; i++) ServerProfile.newId()};
    expect(ids, hasLength(50));
    expect(ids.every((id) => RegExp(r'^[a-z0-9]{12}$').hasMatch(id)), isTrue);
  });
}
