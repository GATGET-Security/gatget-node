import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/remote_access.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/vpn_profiles.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/core/vpn/vpn.dart';
import 'package:gatget_node/data/storage/stores.dart';
import 'package:gatget_node/data/vpn/vpn_platform.dart';
import 'package:gatget_node/features/vpn/vpn_actions.dart';
import 'package:gatget_node/features/vpn/vpn_editor_page.dart';
import 'package:gatget_node/features/vpn/vpn_import.dart';
import 'package:gatget_node/l10n/generated/app_localizations_en.dart';
import 'package:gatget_node/ui/widgets/add_button.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_vpn.dart';
import '../helpers/test_app.dart';
import '../helpers/vpn_app.dart';

final l = AppLocalizationsEn();

final _selfSigned = CertificateInfo(
  sha256: 'ab' * 32,
  systemTrusted: false,
  subject: 'CN=pve',
  issuer: 'CN=pve',
  validFrom: DateTime(2026),
  validUntil: DateTime(2036),
);

void main() {
  late FakeVpn phone;
  late ProviderContainer app;

  Future<void> start(WidgetTester tester, {bool withProfile = false, bool auto = true}) async {
    final import = sampleConfig();
    final vpn = sampleProfile(import, auto: auto);
    app = await pumpApp(
      tester,
      prefs: vpnPrefs(profiles: [if (withProfile) vpn]),
      connector: vpnConnector(phone),
      overrides: vpnOverrides(phone),
    );
    await storeSecrets(app, vpn: (vpn, import));
    unawaited(app.read(sessionProvider.notifier).reconnect());
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder f, [int seconds = 2]) async {
    await tester.ensureVisible(f);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(f);
    await settle(tester, seconds);
  }

  setUp(() => phone = FakeVpn());

  testWidgets('QR code to a working connection in three taps', (tester) async {
    phone
      ..goMobile()
      ..qr = sampleConfigText(allowed: '0.0.0.0/0, ::/0', endpoint: 'abc123.myfritz.net:51820');
    await start(tester);
    expect(app.read(sessionProvider), isA<SessionFailed>());
    // The way to remote access is right where it is missing.
    await tap(tester, find.text(l.vpnSetUp));
    await tap(tester, find.byType(AddButton));
    await tap(tester, find.text(l.vpnAddQr));
    // Everything is filled in: name, home network only, the server.
    expect(find.byType(VpnImportPage), findsOneWidget);
    expect(find.text('FRITZ!Box'), findsOneWidget);
    expect(find.text('192.168.178.0/24'), findsOneWidget);
    await tester.scrollUntilVisible(find.text(l.vpnSaveTest), 200, scrollable: find.byType(Scrollable).last);
    await tap(tester, find.text(l.vpnSaveTest), 4);
    expect(find.text(l.vpnTestOk), findsOneWidget);
    await tap(tester, find.text(l.close));
    final saved = app.read(vpnProfilesProvider).single;
    expect(saved.serverIds, {'s1'});
    expect(saved.config.routesInternet, isFalse);
    // And the server is there, without another step.
    expect(app.read(remoteAccessProvider).path, ServerPath.tunnel);
    app.read(routerProvider).go(Routes.dashboard);
    await settle(tester);
    expect(app.read(sessionProvider), isA<SessionConnected>());
    expect(find.text(l.vpnStTunnel), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('a file with several connections asks which one', (tester) async {
    await start(tester);
    app.read(routerProvider).go(Routes.vpn);
    await settle(tester, 1);
    final text = sampleConfigText();
    phone.file = PickedFile('Office.conf', Uint8List.fromList(utf8.encode(text)));
    await tap(tester, find.byType(AddButton));
    await tap(tester, find.text(l.vpnAddFile));
    expect(find.text('Office'), findsOneWidget);
    // Nothing that was read shows a key.
    final key = RegExp('PrivateKey = (.*)').firstMatch(text)![1]!;
    expect(find.textContaining(key), findsNothing);
    await tester.pageBack();
    await settle(tester, 1);

    phone.file = PickedFile('photo.png', Uint8List.fromList(List.filled(100, 137)));
    await tap(tester, find.byType(AddButton));
    await tap(tester, find.text(l.vpnAddFile));
    expect(find.text(l.vpnErNotConfig), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('manual setup: checks the fields, keeps keys hidden', (tester) async {
    await start(tester);
    app.read(routerProvider).go(Routes.vpn);
    await settle(tester, 1);
    await tap(tester, find.byType(AddButton));
    await tap(tester, find.text(l.vpnAddManual));
    // Text fields scroll as well; the page is the outermost.
    final list = find.descendant(of: find.byType(VpnEditorPage), matching: find.byType(Scrollable)).first;
    Future<void> save() async {
      await tester.scrollUntilVisible(find.text(l.save), 300, scrollable: list);
      await tap(tester, find.text(l.save));
    }

    await save();
    expect(app.read(vpnProfilesProvider), isEmpty);
    await tester.drag(list, const Offset(0, 3000));
    await settle(tester, 1);
    expect(find.text(l.vpnErPrivateKey), findsOneWidget);
    await tap(tester, find.byTooltip(l.vpnGenerate));
    expect(find.text(l.vpnPublicKeyHint, findRichText: true), findsNothing);
    expect(find.textContaining(l.vpnPublicKeyHint), findsOneWidget);
    Future<void> fill(String label, String text) async {
      final f = find.widgetWithText(TextFormField, label);
      await tester.scrollUntilVisible(f, 200, scrollable: list);
      await tester.enterText(f, text);
      await settle(tester, 1);
    }

    await fill(l.vpnAddresses, '192.168.178.202/24');
    await fill(l.vpnPublicKey, WgKeys.publicOf(WgKeys.generatePrivate())!);
    await fill(l.vpnEndpointField, 'home.example.net:51820');
    await fill(l.vpnAllowedIps, '192.168.178.0/24');
    await save();
    final saved = app.read(vpnProfilesProvider).single;
    expect(saved.config.covers(parseIp('192.168.178.10')!), isTrue);
    expect(await app.read(vpnProfileStoreProvider).readKeys(saved), isNotNull);

    // Assign it on the page that opened.
    await tap(tester, find.text('Homeserver'));
    expect(app.read(vpnProfilesProvider).single.serverIds, {'s1'});
    // Editing keeps the key.
    final before = (await app.read(vpnProfileStoreProvider).readKeys(saved))!.privateKey;
    await tap(tester, find.byTooltip(l.edit));
    expect(find.text(l.vpnKeepSecret), findsOneWidget);
    await save();
    expect((await app.read(vpnProfileStoreProvider).readKeys(saved))!.privateKey, before);
    await unmountApp(tester);
  });

  testWidgets('another VPN: one clear notice with the way out, one message', (tester) async {
    phone.goMobile();
    await start(tester, withProfile: true);
    expect(find.text(l.vpnStTunnel), findsOneWidget);
    phone.startOther();
    await settle(tester);
    expect(find.byType(ConnectionNotice), findsOneWidget);
    expect(find.text(l.vpnPrDisplaced), findsWidgets);
    expect(find.text(l.vpnPrOtherHint), findsOneWidget);
    expect(find.text(l.vpnStBlocked), findsOneWidget);
    await tap(tester, find.text(l.vpnOpenSettings));
    expect(phone.settingsOpened, isTrue);
    expect(phone.displacedOther, isFalse);
    phone.stopOther();
    await settle(tester);
    expect(find.text(l.vpnStTunnel), findsOneWidget);
    expect(find.text(l.vpnPrOtherHint), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('connecting by hand replaces another VPN only after a clear question', (tester) async {
    phone
      ..goMobile()
      ..startOther();
    await start(tester, withProfile: true);
    app.read(routerProvider).go(Routes.vpnProfile('vpn1'));
    await settle(tester, 1);
    await tap(tester, find.text(l.vpnConnect));
    expect(find.text(l.vpnReplaceTitle), findsOneWidget);
    await tap(tester, find.text(l.cancel));
    expect(phone.displacedOther, isFalse);
    await tap(tester, find.text(l.vpnConnect));
    await tap(tester, find.text(l.vpnReplaceDo), 4);
    expect(phone.displacedOther, isTrue);
    expect(find.text(l.vpnStTunnel), findsOneWidget);
    // By hand means by hand: it stays off afterwards.
    await tap(tester, find.text(l.vpnDisconnect), 4);
    expect(phone.tunnel, isNull);
    expect(app.read(vpnProfilesProvider).single.paused, isTrue);
    expect(find.text(l.vpnPrPausedHint), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('automatic off: explained, and one tap connects', (tester) async {
    phone.goMobile();
    await start(tester, withProfile: true, auto: false);
    expect(find.text(l.vpnPrAutoOff), findsOneWidget);
    await tap(tester, find.text(l.vpnConnect), 4);
    expect(app.read(sessionProvider), isA<SessionConnected>());
    expect(find.text(l.vpnStTunnel), findsOneWidget);
    await unmountApp(tester);
  });

  // Real storage takes a moment. The main views open meanwhile and close the
  // page that is still saving.
  for (final slow in [false, true]) {
    testWidgets('first setup away from home: VPN and server on one page${slow ? ', slow storage' : ''}', (
      tester,
    ) async {
      phone
        ..goMobile()
        ..qr = sampleConfigText();
      app = await pumpApp(
        tester,
        store: _Storage({'settings': '{"lang":"en","refresh":0}'}, slow: slow),
        // Behind a tunnel that just started, the first packets can be lost.
        connector: vpnConnector(phone, certificate: _selfSigned)..lostProbes = 2,
        overrides: vpnOverrides(phone),
      );
      await settle(tester, 1);
      await tap(tester, find.text(l.welcomeProxmox));
      await tester.enterText(find.widgetWithText(TextField, l.addressLabel), '192.168.178.10');
      await tap(tester, find.text(l.vpnWay));
      await tap(tester, find.text(l.vpnAddQr));
      await tester.scrollUntilVisible(find.text(l.save), 200, scrollable: find.byType(Scrollable).last);
      await tap(tester, find.text(l.save), 3);
      // Back on the form, with the profile chosen and nothing lost.
      expect(find.text(l.addServer), findsWidgets);
      expect(find.text('WireGuard'), findsOneWidget);
      expect(phone.tunnel, isNull);
      await tester.enterText(find.widgetWithText(TextField, l.tokenIdLabel), 'app@pve!phone');
      await tester.enterText(find.widgetWithText(TextField, l.tokenSecretLabel), 'not-a-real-secret');
      await tester.scrollUntilVisible(find.text(l.connect), 200, scrollable: find.byType(Scrollable).first);
      await tap(tester, find.text(l.connect), 5);
      if (find.text(l.certTrust).evaluate().isNotEmpty) await tap(tester, find.text(l.certTrust), 6);
      final server = app.read(activeServerProvider)!;
      expect(app.read(vpnProfilesProvider).single.serverIds, {server.id});
      expect(app.read(remoteAccessProvider).path, ServerPath.tunnel);
      expect(app.read(sessionProvider), isA<SessionConnected>());
      await unmountApp(tester);
    });
  }

  testWidgets('adding a server never goes on without the chosen VPN', (tester) async {
    phone
      ..goForeignWifi(behind: Behind.stranger)
      ..qr = sampleConfigText();
    app = await pumpApp(
      tester,
      prefs: {'settings': '{"lang":"en","refresh":0}'},
      connector: vpnConnector(phone, certificate: _selfSigned),
      overrides: vpnOverrides(phone),
    );
    await settle(tester, 1);
    await tap(tester, find.text(l.welcomeProxmox));
    await tester.enterText(find.widgetWithText(TextField, l.addressLabel), '192.168.178.10');
    await tap(tester, find.text(l.vpnWay));
    await tap(tester, find.text(l.vpnAddQr));
    await tester.scrollUntilVisible(find.text(l.save), 200, scrollable: find.byType(Scrollable).last);
    await tap(tester, find.text(l.save));
    await tester.enterText(find.widgetWithText(TextField, l.tokenIdLabel), 'app@pve!phone');
    await tester.enterText(find.widgetWithText(TextField, l.tokenSecretLabel), 'not-a-real-secret');
    await tester.scrollUntilVisible(find.text(l.connect), 200, scrollable: find.byType(Scrollable).first);
    await tap(tester, find.text(l.connect), 3);
    expect(find.text(l.certTrust), findsOneWidget);
    expect(phone.tunnel, isNotNull);
    // Not now. Meanwhile the tunnel ends, e.g. in the background.
    Navigator.of(tester.element(find.text(l.certTrust))).pop();
    await settle(tester, 1);
    phone.stopInSettings();
    await settle(tester, 1);
    await tap(tester, find.text(l.connect), 3);
    expect(find.text(l.certTrust), findsOneWidget);
    expect(phone.tunnel, isNotNull, reason: 'the certificate has to come through the VPN');
    expect(phone.starts, 2);
    await unmountApp(tester);
  });

  testWidgets("a stranger's certificate is not on offer, and forgotten once the server is found", (tester) async {
    phone.goForeignWifi(behind: Behind.stranger);
    await start(tester, withProfile: true, auto: false);
    expect(find.text(l.certReviewAction), findsNothing);
    expect(app.read(sessionProvider), isA<SessionFailed>());
    await app.read(remoteAccessProvider.notifier).connect();
    await settle(tester);
    expect(app.read(remoteAccessProvider).path, ServerPath.tunnel);
    expect(app.read(sessionProvider), isA<SessionConnected>());
    await unmountApp(tester);
  });

  testWidgets('without a profile the status is shown too', (tester) async {
    await start(tester);
    expect(find.text(l.vpnStLocal), findsOneWidget);
    await unmountApp(tester);
  });
}

final class _Storage implements KeyValueStore {
  _Storage(Map<String, String> values, {required this.slow}) : _memory = MemoryKeyValueStore(values);

  final bool slow;
  final MemoryKeyValueStore _memory;

  Future<void> _wait() => Future<void>.delayed(slow ? const Duration(milliseconds: 600) : Duration.zero);

  @override
  String? getString(String key) => _memory.getString(key);

  @override
  Future<void> setString(String key, String value) async {
    await _memory.setString(key, value);
    await _wait();
  }

  @override
  Future<void> remove(String key) async {
    await _memory.remove(key);
    await _wait();
  }
}
