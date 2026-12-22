import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/connection/server_connector.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/settings/app_settings.dart';
import 'package:gatget_node/data/storage/stores.dart';
import 'package:gatget_node/features/lock/app_lock.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';
import '../widget/management_flows_test.dart' show settle;

/// Records what would be sent; servers without a matching pin fail like a
/// self-signed certificate does.
final class _Connector implements ServerConnector {
  _Connector(this.certificate);

  final CertificateInfo certificate;
  final sent = <String?>[];
  final _inner = FakeConnector();

  @override
  Future<CertificateInfo> probeCertificate(ProxmoxEndpoint endpoint) async => certificate;

  @override
  ProxmoxClient createClient(ServerProfile profile) => ProxmoxClient(
    endpoint: profile.endpoint,
    pinnedFingerprint: profile.pinnedFingerprint,
    httpClient: MockClient((r) async {
      if (!certificate.systemTrusted && profile.pinnedFingerprint != certificate.sha256) {
        throw const HandshakeException('CERTIFICATE_VERIFY_FAILED');
      }
      sent.add(r.headers['Authorization']);
      return http.Response(
        '{"data":{"version":"9.1.2","release":"9.1","ticket":"T","CSRFPreventionToken":"c","username":"root@pam"}}',
        200,
      );
    }),
  );

  @override
  ProxmoxRepository createRepository(ServerProfile profile, ProxmoxClient? client) =>
      _inner.createRepository(profile, client);
}

final class _SlowStore implements SecretStore {
  final data = <String, String>{};

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    data[key] = value;
  }

  @override
  Future<void> delete(String key) async => data.remove(key);
}

CertificateInfo _cert(String byte, {bool trusted = false}) => CertificateInfo(
  sha256: List.filled(32, byte).join(':'),
  subject: '/CN=lab',
  issuer: '/CN=issuer',
  validFrom: DateTime(2026),
  validUntil: DateTime(2036),
  systemTrusted: trusted,
);

const _lab = ServerProfile(id: 'lab', name: 'Lab', host: 'lab.example.invalid', tokenId: 'root@pam!x');

void main() {
  testWidgets('a saved server without a pin does not get the friendly first-use text', (tester) async {
    final connector = _Connector(_cert('EE'));
    final app = await pumpApp(
      tester,
      connector: connector,
      prefs: {
        'settings': '{"lang":"en","refresh":0}',
        'servers': ServerProfile.encodeList([_lab]),
        'servers.active': 'lab',
      },
    );
    await app.read(secretStoreProvider).write(_lab.secretKey, 'gnb1:${_lab.credentialBinding}:saved');
    await app.read(sessionProvider.notifier).reconnect();
    await settle(tester);
    await tester.tap(find.text('Review certificate'));
    await settle(tester);
    expect(find.textContaining('is already saved, but nobody has confirmed'), findsOneWidget);
    expect(find.textContaining('That is normal for Proxmox'), findsNothing);
    expect(connector.sent, isEmpty);
    await unmountApp(tester);
  });

  for (final (name, cert, asks) in [
    ('another certificate, even from a known authority, is asked about', _cert('BB', trusted: true), true),
    ('the pinned certificate stays pinned', _cert('AA', trusted: true), false),
  ]) {
    testWidgets('editing a pinned server: $name', (tester) async {
      final connector = _Connector(cert);
      final pinned = _lab.copyWith(pinnedFingerprint: _cert('AA').sha256);
      final app = await pumpApp(
        tester,
        connector: connector,
        prefs: {
          'settings': '{"lang":"en","refresh":0}',
          'servers': ServerProfile.encodeList([ServerProfile.demo, pinned]),
          'servers.active': 'demo',
        },
      );
      await settle(tester);
      unawaited(app.read(routerProvider).push(Routes.editServer('lab')));
      await settle(tester);
      await tester.enterText(find.byType(TextFormField).at(3), 'new-token-secret');
      await tester.scrollUntilVisible(find.byType(FilledButton), 200, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.byType(FilledButton).last);
      await settle(tester);
      expect(find.text('Certificate changed'), asks ? findsOneWidget : findsNothing);
      if (asks) expect(connector.sent, isEmpty);
      expect(
        app.read(serversProvider).profiles.last.pinnedFingerprint,
        pinned.pinnedFingerprint,
        reason: 'only a decision changes the pin',
      );
      await unmountApp(tester);
    });
  }

  test('a server switch while the password is being stored does not connect the old one', () async {
    const a = ServerProfile(id: 'a', name: 'A', host: 'a.example.invalid', authMethod: AuthMethod.password);
    const b = ServerProfile(id: 'b', name: 'B', host: 'b.example.invalid', authMethod: AuthMethod.password);
    final connector = _Connector(_cert('AA', trusted: true));
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        keyValueStoreProvider.overrideWithValue(
          MemoryKeyValueStore({
            'servers': ServerProfile.encodeList([a.copyWith(savePassword: true), b]),
            'servers.active': 'a',
          }),
        ),
        secretStoreProvider.overrideWithValue(_SlowStore()),
        serverConnectorProvider.overrideWithValue(connector),
      ],
    );
    addTearDown(c.dispose);
    c.listen(sessionProvider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final login = c.read(sessionProvider.notifier).submitPassword('pw', remember: true);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await c.read(serversProvider.notifier).setActive('b');
    await login;
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(c.read(sessionProvider).profile?.id, 'b');
    expect(connector.sent, isEmpty);
  });

  group('app lock and the clock', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    late ProviderContainer c;
    var uptime = const Duration(hours: 1);

    Future<AppLockController> unlocked(int seconds) async {
      const channel = MethodChannel('dev.gatget.node/platform');
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => call.method == 'uptime' ? uptime.inMilliseconds : null,
      );
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      addTearDown(() => lockClock = DateTime.now);
      c = ProviderContainer(
        overrides: [
          keyValueStoreProvider.overrideWithValue(
            MemoryKeyValueStore({
              'settings': const AppSettings().copyWith(appLock: true, lockAfterSeconds: seconds).encode(),
            }),
          ),
          deviceAuthenticatorProvider.overrideWithValue(FakeAuthenticator()),
        ],
      );
      addTearDown(c.dispose);
      final lock = c.read(appLockProvider.notifier);
      await lock.unlock('');
      return lock;
    }

    Future<bool> away(int graceSeconds, {required Duration clock, required Duration real}) async {
      final lock = await unlocked(graceSeconds);
      final start = DateTime(2026, 12, 22, 12);
      lockClock = () => start;
      lock.backgrounded();
      await pumpEventQueue();
      lockClock = () => start.add(clock);
      uptime += real;
      lock.resumed();
      await pumpEventQueue();
      return c.read(appLockProvider);
    }

    const minute = Duration(minutes: 1);
    const second = Duration(seconds: 1);
    test('normal use', () async {
      expect(await away(60, clock: second * 10, real: second * 10), isFalse);
      expect(await away(60, clock: minute * 2, real: minute * 2), isTrue);
      expect(await away(0, clock: Duration.zero, real: Duration.zero), isTrue);
    });
    test('a clock set back does not keep it open', () async {
      expect(await away(60, clock: -minute, real: minute * 5), isTrue);
      expect(await away(0, clock: -minute, real: second), isTrue);
      // Set to a time within the grace period.
      expect(await away(60, clock: second * 10, real: minute * 5), isTrue);
    });
  });
}
