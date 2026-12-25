import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/connection/server_connector.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/storage/bound_secrets.dart';
import 'package:gatget_node/data/storage/stores.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../helpers/test_app.dart';

const _lab = ServerProfile(id: 'lab', name: 'Lab', host: 'pve.example.invalid', tokenId: 'root@pam!gatget');
const _fakeSecret = 'not-a-real-token-secret';

ProviderContainer _container({required MemorySecretStore secrets, ServerConnector? connector}) {
  final c = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
      secretStoreProvider.overrideWithValue(secrets),
      serverConnectorProvider.overrideWithValue(connector ?? FakeConnector()),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

/// Mock HTTP that records every request; nothing reaches a network.
final class _Recorder {
  final requests = <http.BaseRequest>[];
  late final client = ProxmoxClient(
    endpoint: const ProxmoxEndpoint(host: 'pve.example.invalid'),
    httpClient: MockClient((r) async {
      requests.add(r);
      return http.Response('{"data":{"version":"8.4.1","release":"8.4"}}', 200);
    }),
  );

  bool get leakedSecret =>
      requests.any((r) => r.headers.values.any((v) => v.contains(_fakeSecret)) || '${r.url}'.contains(_fakeSecret));
}

void main() {
  group('BoundSecrets', () {
    test('returns the secret only for the identity it was stored for', () async {
      final store = MemorySecretStore();
      final bound = BoundSecrets(store);
      final a = BoundSecrets.binding(['pve', 'a.example.invalid', 8006]);
      final b = BoundSecrets.binding(['pve', 'b.example.invalid', 8006]);
      await bound.write('k', a, 'value');

      expect(await bound.read('k', a), 'value');
      expect(await bound.read('k', b), isNull);
      expect(store.data, contains('k'), reason: 'a plain read never deletes');
      expect(await bound.read('k', b, purgeStale: true), isNull);
      expect(store.data, isNot(contains('k')));
    });

    test('adopts a legacy value for the identity it is first read with', () async {
      final store = MemorySecretStore()..data['k'] = 'legacy';
      final bound = BoundSecrets(store);
      final a = BoundSecrets.binding(['x']);
      expect(await bound.read('k', a), 'legacy');
      expect(store.data['k'], startsWith('gnb1:$a:'));
      expect(await bound.read('k', BoundSecrets.binding(['y'])), isNull);
    });

    test('a separator in a part cannot forge another identity', () {
      expect(BoundSecrets.binding(['a', 'b:c']), isNot(BoundSecrets.binding(['a:b', 'c'])));
    });
  });

  group('Proxmox profiles', () {
    test('host, port, user and method all belong to the identity', () {
      expect(_lab.sameIdentity(_lab.copyWith(name: 'Renamed')), isTrue);
      expect(_lab.sameIdentity(_lab.copyWith(host: 'PVE.example.invalid')), isTrue, reason: 'host names ignore case');
      expect(_lab.sameIdentity(_lab.copyWith(host: 'evil.example.invalid')), isFalse);
      expect(_lab.sameIdentity(_lab.copyWith(port: 443)), isFalse);
      expect(_lab.sameIdentity(_lab.copyWith(tokenId: 'admin@pve!gatget')), isFalse);
      expect(_lab.sameIdentity(_lab.copyWith(authMethod: AuthMethod.password)), isFalse);
    });

    test('changing the target without a new secret deletes the old one', () async {
      final secrets = MemorySecretStore();
      final c = _container(secrets: secrets);
      final servers = c.read(serversProvider.notifier);
      await servers.save(_lab, secret: _fakeSecret);
      await servers.save(_lab.copyWith(name: 'Renamed'));
      expect(secrets.data, contains(_lab.secretKey), reason: 'renaming keeps the secret');

      await servers.save(_lab.copyWith(host: 'other.example.invalid'));
      expect(secrets.data, isNot(contains(_lab.secretKey)));
    });

    test('the session never sends a secret bound to another target', () async {
      final secrets = MemorySecretStore();
      final recorder = _Recorder();
      final c = _container(
        secrets: secrets,
        connector: FakeConnector(client: recorder.client),
      );
      // Simulates a profile whose address changed outside the controller.
      await BoundSecrets(secrets).write(_lab.secretKey, _lab.credentialBinding, _fakeSecret);
      final moved = _lab.copyWith(host: 'other.example.invalid');
      final kv = c.read(keyValueStoreProvider);
      await kv.setString('servers', ServerProfile.encodeList([moved]));
      await kv.setString('servers.active', moved.id);
      c.invalidate(serversProvider);

      c.read(sessionProvider);
      for (var i = 0; i < 20; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      final state = c.read(sessionProvider);
      expect(state, isA<SessionFailed>());
      expect((state as SessionFailed).error, isA<MissingSecretException>());
      expect(recorder.requests, isEmpty);
      expect(secrets.data, isNot(contains(_lab.secretKey)), reason: 'stale secrets are purged');
    });
  });

  group('SSH hosts', () {
    const host = SshHost(id: 'h1', name: 'Box', host: 'ssh.example.invalid', username: 'root', rememberPassword: true);

    test('moving a host drops the saved password and key', () async {
      final secrets = MemorySecretStore();
      final c = _container(secrets: secrets);
      final hosts = c.read(sshHostsProvider.notifier);
      await hosts.save(host, password: 'not-a-real-password');
      expect(await c.read(boundSecretsProvider).read(host.secretKey('password'), host.credentialBinding), isNotNull);

      await hosts.save(host.copyWith(name: 'Renamed'));
      expect(secrets.data, contains(host.secretKey('password')));

      await hosts.save(host.copyWith(username: 'admin'));
      expect(secrets.data, isNot(contains(host.secretKey('password'))));
    });

    test('a key saved for one host is not used for another', () async {
      final secrets = MemorySecretStore();
      final c = _container(secrets: secrets);
      final keyHost = host.copyWith(auth: SshAuthMethod.key);
      await BoundSecrets(secrets).write(keyHost.secretKey('key'), keyHost.credentialBinding, 'not-a-real-key');
      final moved = keyHost.copyWith(host: 'other.example.invalid');
      await c.read(keyValueStoreProvider).setString('ssh.hosts', SshHost.encodeList([moved]));
      c.invalidate(sshHostsProvider);
      await expectLater(
        c.read(sshConnectorProvider).open(moved, prompter: null),
        throwsA(isA<SshException>().having((e) => e.kind, 'kind', SshFailure.keyInvalid)),
      );
    });
  });

  testWidgets('editing the address requires the secret again and never sends the old one', (tester) async {
    final recorder = _Recorder();
    final connector = FakeConnector(
      client: recorder.client,
      certificate: CertificateInfo(
        sha256: 'AA',
        subject: 'CN=pve',
        issuer: 'CN=ca',
        validFrom: DateTime(2026),
        validUntil: DateTime(2027),
        systemTrusted: true,
      ),
    );
    final container = await pumpApp(
      tester,
      connector: connector,
      prefs: {
        'servers': ServerProfile.encodeList([_lab, ServerProfile.demo]),
        'servers.active': 'demo',
      },
    );
    await container.read(boundSecretsProvider).write(_lab.secretKey, _lab.credentialBinding, _fakeSecret);
    container.read(routerProvider).go(Routes.editServer('lab'));
    await tester.pumpAndSettle();

    expect(find.text('Leave empty to keep the saved value'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'other.example.invalid');
    await tester.pump();
    expect(find.text('Leave empty to keep the saved value'), findsNothing);
    expect(find.textContaining('enter the credentials again'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Test & save'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Test & save'));
    await tester.pumpAndSettle();

    expect(recorder.leakedSecret, isFalse);
    expect(recorder.requests, isEmpty);
    expect(container.read(serversProvider).profiles.firstWhere((p) => p.id == 'lab').host, 'pve.example.invalid');
    await unmountApp(tester);
  });
}
