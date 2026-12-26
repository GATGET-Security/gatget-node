import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/docker_providers.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/maintenance_summary.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/remote_access.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/vpn_profiles.dart';
import 'package:gatget_node/data/maintenance/backend.dart';
import 'package:gatget_node/data/maintenance/records.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/features/maintenance/system_page.dart';
import 'package:gatget_node/features/onboarding/welcome_page.dart';
import 'package:gatget_node/features/standalone/standalone.dart';
import 'package:gatget_node/l10n/generated/app_localizations_en.dart';

import '../helpers/fake_vpn.dart';
import '../helpers/standalone.dart';
import '../helpers/test_app.dart';
import '../helpers/vpn_app.dart';

final l = AppLocalizationsEn();

void main() {
  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(f);
    await settle(tester, 1);
  }

  String location(ProviderContainer app) =>
      app.read(routerProvider).routerDelegate.currentConfiguration.last.matchedLocation;

  testWidgets('from the first start to all five views without a server', (tester) async {
    final app = await pumpApp(tester, prefs: {'settings': '{"lang":"en","refresh":0}'});
    await settle(tester, 1);
    expect(find.byType(WelcomePage), findsOneWidget);
    await tap(tester, find.text(l.welcomeAlone));
    expect(find.byType(StandaloneOverview), findsOneWidget);
    expect(find.text(l.saEmpty), findsOneWidget);
    expect(find.text(l.welcomeProxmox), findsOneWidget);

    await tap(tester, find.text(l.navSystems));
    expect(find.text(l.saSystemsEmpty), findsOneWidget);
    await tap(tester, find.text(l.navMaintenance));
    expect(find.text(l.saSystemsEmpty).hitTestable(), findsOneWidget);
    // Not what only Proxmox has.
    expect(find.text(l.mntCertificates), findsNothing);
    expect(find.text(l.mntTemplates), findsNothing);
    await tap(tester, find.text(l.backups));
    expect(find.text(l.noServerHint), findsOneWidget);
    await tap(tester, find.text(l.terminalTitle).last);
    expect(find.text(l.sshAddHost), findsOneWidget);
    await tap(tester, find.text(l.navData));
    expect(find.text(l.shHomeEmpty), findsOneWidget);
    await tap(tester, find.text(l.storage));
    expect(find.text(l.noServerHint).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Another start does not ask again.
    final kv = app.read(keyValueStoreProvider);
    await unmountApp(tester);
    await pumpApp(tester, store: kv);
    await settle(tester, 1);
    expect(find.byType(WelcomePage), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('systems over SSH: list, maintenance, terminal and files', (tester) async {
    final app = await pumpApp(tester, prefs: standalonePrefs());
    await settle(tester, 1);
    expect(find.textContaining('Debian'), findsOneWidget);
    expect(find.text('Diskstation im Keller'), findsOneWidget);
    // What is due is found without asking anybody.
    expect(find.textContaining(l.mntSumUpdates(1)), findsOneWidget);
    expect(app.read(maintenanceBadgeProvider), 1);

    await tap(tester, find.text(l.navSystems));
    expect(find.text('Diskstation im Keller').hitTestable(), findsNothing);
    await tap(tester, find.text('Webserver').hitTestable());
    expect(location(app), Routes.sshSystem('h1'));
    expect(find.byType(SystemMaintenancePage), findsOneWidget);
    expect(find.text(l.mntUpdatesOf('Webserver')), findsOneWidget);
    await systemBack(tester);
    await settle(tester, 1);
    expect(find.byType(StandaloneSystems), findsOneWidget);

    // The real way: a check of a system that does not answer.
    expect(app.read(maintenanceBackendProvider), isA<MaintenanceBackend>());
    expect(() => app.read(dockerBackendProvider), returnsNormally);
    final keep = app.listen(maintenanceSummaryProvider, (_, _) {});
    await tester.runAsync(() => app.read(maintenanceProvider.notifier).check(MaintenanceTarget.ssh(mediaHost)));
    await settle(tester, 1);
    final failures = app.read(maintenanceRecordsProvider(MaintenanceStore.sshScope)).failures;
    expect(failures.keys, ['ssh/h2']);
    expect(app.read(maintenanceSummaryProvider).value!.systems, hasLength(2));
    keep.close();

    await tap(tester, find.text(l.terminalTitle).last);
    expect(find.text('Webserver').hitTestable(), findsOneWidget);
    await tap(tester, find.text(l.navSystems));
    await tap(tester, find.byTooltip(l.fmFilesOf('Media')).hitTestable());
    expect(location(app), '/files/h2');
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
  });

  testWidgets('without the last server its place is the overview, not the start', (tester) async {
    final app = await pumpApp(tester, prefs: {...standalonePrefs(), 'settings': '{"lang":"en","refresh":0}'});
    await settle(tester, 1);
    expect(find.byType(StandaloneOverview), findsOneWidget);
    await app.read(serversProvider.notifier).addDemo();
    await settle(tester, 1);
    expect(find.byType(StandaloneOverview), findsNothing);
    // The demo knows nothing of the real hosts.
    expect(find.text('Webserver'), findsNothing);
    await app.read(serversProvider.notifier).remove('demo');
    await settle(tester, 1);
    expect(find.byType(StandaloneOverview), findsOneWidget);
    expect(find.text('Webserver'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('the terminal offers SSH while Proxmox does not answer', (tester) async {
    final phone = FakeVpn()..goMobile();
    final app = await pumpApp(
      tester,
      prefs: {
        ...vpnPrefs(),
        'ssh.hosts': SshHost.encodeList(const [webHost]),
      },
      connector: vpnConnector(phone),
      overrides: vpnOverrides(phone),
    );
    await storeSecrets(app);
    unawaited(app.read(sessionProvider.notifier).reconnect());
    await settle(tester);
    expect(app.read(sessionProvider), isA<SessionFailed>());
    app.read(routerProvider).go(Routes.terminal);
    await settle(tester, 1);
    expect(find.text('Webserver'), findsOneWidget);
    expect(find.text(l.errorConnectionTitle), findsOneWidget);
    await unmountApp(tester);
  });

  group('the own VPN', () {
    late FakeVpn phone;
    late ProviderContainer app;

    Future<void> start(WidgetTester tester) async {
      phone = FakeVpn()..goMobile();
      final import = sampleConfig();
      final vpn = sampleProfile(import, auto: true);
      app = await pumpApp(
        tester,
        prefs: {
          ...standalonePrefs(),
          'vpn.profiles': vpnPrefs(profiles: [vpn])['vpn.profiles']!,
        },
        overrides: vpnOverrides(phone),
      );
      await app.read(vpnProfileStoreProvider).writeKeys(vpn, import.secrets);
      await settle(tester);
    }

    testWidgets('is connected and ended by hand only', (tester) async {
      await start(tester);
      phone.goForeignWifi();
      await settle(tester);
      expect(phone.starts, 0);
      final vpn = app.read(vpnProfilesProvider).single;
      await tap(tester, find.text(vpn.name));
      await tap(tester, find.text(l.vpnConnect));
      await settle(tester);
      expect(phone.tunnel, vpn.id);
      expect(find.text(l.vpnUpHint), findsOneWidget);
      // It stays, wherever the phone goes.
      phone.goHome();
      await settle(tester);
      phone.goMobile();
      await settle(tester);
      expect((phone.tunnel, phone.starts), (vpn.id, 1));
      await tap(tester, find.text(l.vpnDisconnect));
      await settle(tester);
      expect(phone.tunnel, null);
      phone.goForeignWifi();
      await settle(tester);
      expect((phone.tunnel, phone.starts), (null, 1));
      expect(app.read(remoteAccessProvider).path, ServerPath.none);
      await unmountApp(tester);
    });

    testWidgets('ends when Android stops it, and when a server takes over', (tester) async {
      await start(tester);
      final vpn = app.read(vpnProfilesProvider).single;
      await app.read(remoteAccessProvider.notifier).connect(alone: vpn);
      await settle(tester);
      expect(phone.tunnel, vpn.id);
      phone.stopInSettings();
      await settle(tester, 8);
      expect((phone.tunnel, phone.starts), (null, 1));
      expect(app.read(remoteAccessProvider).path, ServerPath.none);

      await app.read(remoteAccessProvider.notifier).connect(alone: vpn);
      await settle(tester);
      expect(phone.tunnel, vpn.id);
      await app.read(serversProvider.notifier).addDemo();
      await settle(tester);
      expect(phone.tunnel, null);
      await unmountApp(tester);
    });

    testWidgets('says why it does not start', (tester) async {
      await start(tester);
      phone.dnsWorks = false;
      final vpn = app.read(vpnProfilesProvider).single;
      await app.read(remoteAccessProvider.notifier).connect(alone: vpn);
      await settle(tester);
      expect(app.read(remoteAccessProvider).problem, PathProblem.dns);
      expect(phone.tunnel, null);
      await unmountApp(tester);
    });
  });
}
