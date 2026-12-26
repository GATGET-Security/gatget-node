import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/file_tabs.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/app/ui_state.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/settings/app_settings.dart';
import 'package:gatget_node/data/settings/dashboard_layout.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/features/backups/backups_page.dart';
import 'package:gatget_node/features/files/tabs_page.dart';
import 'package:gatget_node/features/files/files_home_page.dart';
import 'package:gatget_node/features/instances/node_card.dart';
import 'package:gatget_node/features/maintenance/maintenance_page.dart';
import 'package:gatget_node/features/nodes/node_page.dart';
import 'package:gatget_node/features/settings/settings_button.dart';
import 'package:gatget_node/features/storage/storage_page.dart';
import 'package:gatget_node/features/sync/sync_home_page.dart';
import 'package:gatget_node/ui/widgets/add_button.dart';
import 'package:gatget_node/ui/widgets/area_page.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/faulty_repository.dart';
import '../helpers/test_app.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<ProviderContainer> _open(WidgetTester tester, {String more = '', Size size = const Size(412, 915)}) async {
  final app = await pumpApp(tester, size: size, prefs: {'settings': '{"lang":"en","refresh":0$more}'});
  await app.read(serversProvider.notifier).addDemo();
  await settle(tester);
  return app;
}

Finder _tab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));
Finder _half(String label) => find.descendant(of: find.byType(AreaTabBar).hitTestable(), matching: find.text(label));

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.tap(what);
  await settle(tester);
}

double _scrolled(WidgetTester tester, Type page) => tester
    .state<ScrollableState>(find.descendant(of: find.byType(page), matching: find.byType(Scrollable)).first)
    .position
    .pixels;

void main() {
  group('halves of a main view', () {
    testWidgets('by tap and by swipe; heading and bar stay, each keeps its place', (tester) async {
      final app = await _open(tester, size: const Size(412, 700));
      await _tap(tester, _tab('Maintenance'));
      expect(find.byType(MaintenancePage).hitTestable(), findsOneWidget);
      expect(find.byType(AddButton), findsNothing);
      final bar = tester.getRect(find.byType(AreaTabBar));
      await tester.drag(find.byType(MaintenancePage), const Offset(0, -300));
      await settle(tester);
      final at = _scrolled(tester, MaintenancePage);
      expect(at, greaterThan(100));
      expect(tester.getRect(find.byType(AreaTabBar)), bar);

      await tester.fling(find.byType(MaintenancePage), const Offset(-300, 0), 1200);
      await settle(tester);
      expect(find.byType(BackupManagementPage).hitTestable(), findsOneWidget);
      expect(find.byType(AddButton), findsOneWidget);
      expect(tester.getRect(find.byType(AreaTabBar)), bar);
      expect(find.byType(SettingsButton), findsOneWidget);
      expect(app.read(settingsProvider).maintenanceTab, MaintenanceTab.backups);

      await _tap(tester, _tab('Overview'));
      await _tap(tester, _tab('Maintenance'));
      expect(find.byType(BackupManagementPage).hitTestable(), findsOneWidget);
      await _tap(tester, _half('Updates'));
      expect(_scrolled(tester, MaintenancePage), at);
      expect(find.byType(AddButton), findsNothing);
      await unmountApp(tester);
    });

    testWidgets('a second tap on the open main view leads to the next part', (tester) async {
      final app = await _open(tester, size: const Size(412, 700));
      final felt = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') felt.add(call.arguments);
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await _tap(tester, _tab('Maintenance'));
      await tester.drag(find.byType(MaintenancePage), const Offset(0, -300));
      await settle(tester);
      final at = _scrolled(tester, MaintenancePage);
      expect(at, greaterThan(100));

      felt.clear();
      await _tap(tester, _tab('Maintenance'));
      expect(find.byType(BackupManagementPage).hitTestable(), findsOneWidget);
      expect(felt, ['HapticFeedbackType.lightImpact']);
      expect(app.read(settingsProvider).maintenanceTab, MaintenanceTab.backups);
      await _tap(tester, _tab('Maintenance'));
      expect(find.byType(MaintenancePage).hitTestable(), findsOneWidget);
      expect(_scrolled(tester, MaintenancePage), at);

      // A page on top goes first; the half stays.
      app.read(routerProvider).go(Routes.updateHistory);
      await settle(tester);
      await _tap(tester, _tab('Maintenance'));
      expect(find.byType(MaintenancePage).hitTestable(), findsOneWidget);

      // Open directories stay open.
      await app.read(sshHostsProvider.notifier).pin('demo', SshConnector.demoHostKey);
      app.read(routerProvider).go(Routes.filesOf(SshHost.demoHost.id));
      await settle(tester);
      expect(find.byType(FileTabsPage), findsOneWidget);
      final tabs = app.read(fileTabsProvider).all.length;
      await _tap(tester, _tab('Data'));
      expect(find.byType(FilesHomePage).hitTestable(), findsOneWidget);
      await _tap(tester, _tab('Data'));
      expect(find.byType(SyncHomePage).hitTestable(), findsOneWidget);
      await _tap(tester, _tab('Data'));
      expect(find.byType(StoragePage).hitTestable(), findsOneWidget);
      await _tap(tester, _tab('Data'));
      expect(find.byType(FilesHomePage).hitTestable(), findsOneWidget);
      expect(app.read(fileTabsProvider).all, hasLength(tabs));

      // The others have no halves: nothing happens.
      await _tap(tester, _tab('Overview'));
      await _tap(tester, _tab('Overview'));
      expect(find.widgetWithText(AppBar, 'GATGET Node').hitTestable(), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('the one opened last comes back after a restart', (tester) async {
      await _open(tester, more: ',"maintenanceTab":"backups","dataTab":"storage"');
      await _tap(tester, _tab('Maintenance'));
      expect(find.byType(BackupManagementPage).hitTestable(), findsOneWidget);
      await _tap(tester, _tab('Data'));
      expect(find.byType(StoragePage).hitTestable(), findsOneWidget);
      expect(find.byTooltip('Search systems'), findsNothing, reason: 'belongs to the files');
      await unmountApp(tester);
    });

    testWidgets('links lead to the right one, also twice and over an open page', (tester) async {
      final app = await _open(tester);
      final router = app.read(routerProvider);
      BuildContext here() => tester.element(find.byType(AreaTabBar).first);
      router.go(Routes.backups);
      await settle(tester);
      expect(find.byType(BackupManagementPage).hitTestable(), findsOneWidget);
      await _tap(tester, _half('Updates'));
      here().openArea(Routes.backups);
      await settle(tester);
      expect(find.byType(BackupManagementPage).hitTestable(), findsOneWidget);
      await _tap(tester, _half('Updates'));
      await _tap(tester, find.text('Update several in a row'));
      expect(find.byType(AreaTabBar).hitTestable(), findsNothing);
      tester.element(find.byType(AreaTabBar, skipOffstage: false).first).openArea(Routes.backups);
      await settle(tester);
      expect(find.byType(BackupManagementPage).hitTestable(), findsOneWidget);
      // Below a page of the maintenance lie the updates.
      router.go(Routes.updateHistory);
      await settle(tester);
      await systemBack(tester);
      await settle(tester);
      expect(find.byType(MaintenancePage).hitTestable(), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('addresses of earlier versions still lead there', (tester) async {
      final app = await _open(tester);
      final router = app.read(routerProvider)..go('/dashboard/storage');
      await settle(tester);
      expect(find.byType(StoragePage).hitTestable(), findsOneWidget);
      router.go('/dashboard/storage/backups');
      await settle(tester);
      expect(find.byType(BackupManagementPage).hitTestable(), findsOneWidget);
      router.go('/dashboard/node/pve/updates');
      await settle(tester);
      expect(find.text('Updates · pve'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('open directories wait while the storage is looked at', (tester) async {
      final app = await _open(tester);
      final router = app.read(routerProvider)..go(Routes.filesOf(SshHost.demoHost.id, path: '/etc'));
      await settle(tester);
      expect(find.byType(FileTabsPage), findsOneWidget);
      await _tap(tester, find.text('Trust and connect'));
      final open = app.read(fileTabsProvider).current;
      expect(open, isNotNull);
      tester.element(find.byType(FileTabsPage)).openArea(Routes.storage);
      await settle(tester);
      expect(find.byType(StoragePage).hitTestable(), findsOneWidget);
      await _tap(tester, _half('Files'));
      expect(find.byType(FileTabsPage), findsOneWidget);
      expect(app.read(fileTabsProvider).current, open);
      // Back leads home as always, and stays there.
      router.go(Routes.files);
      await settle(tester);
      expect(find.byType(FilesHomePage).hitTestable(), findsOneWidget);
      await _tap(tester, _half('Storage'));
      await _tap(tester, _half('Files'));
      expect(find.byType(FilesHomePage).hitTestable(), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('a backup starts with the choice of the instance', (tester) async {
      final app = await _open(tester);
      app.read(routerProvider).go(Routes.backups);
      await settle(tester);
      await _tap(tester, find.byType(AddButton));
      expect(find.text('Back up which instance?'), findsOneWidget);
      await unmountApp(tester);
    });
  });

  group('storage', () {
    testWidgets('locations, pool, drives with every SMART value; no backups', (tester) async {
      final app = await _open(tester);
      app.read(routerProvider).go(Routes.storage);
      await settle(tester);
      final list = find.descendant(of: find.byType(StoragePage), matching: find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(find.byType(DiskRow).last, 200, scrollable: list);
      await settle(tester);
      await _tap(tester, find.byType(DiskRow).last);
      expect(find.text('SMART values'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Reallocated Sector Ct'),
        100,
        scrollable: find.descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable)).first,
      );
      expect(find.text('Value 200 · worst 200 · limit 140'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('a drive without SMART is explained, not reported as an error', (tester) async {
      final app = await pumpApp(
        tester,
        connector: FakeConnector(demo: () => FaultyRepository()..noSmart = true),
        prefs: {'settings': '{"lang":"en","refresh":0}'},
      );
      await app.read(serversProvider.notifier).addDemo();
      app.read(routerProvider).go(Routes.storage);
      await settle(tester);
      await tester.ensureVisible(find.text('Samsung SSD 990 PRO 4TB').first);
      await settle(tester);
      await tester.tap(find.text('Samsung SSD 990 PRO 4TB').first);
      await settle(tester);
      expect(find.text('SMART values'), findsOneWidget);
      expect(find.textContaining('This drive reports no SMART values'), findsOneWidget);
      expect(find.textContaining('Exit code'), findsNothing);
    });
  });

  group('systems', () {
    testWidgets('the node comes first and opens its page; back leads to the list', (tester) async {
      final app = await _open(tester);
      await _tap(tester, _tab('Systems'));
      expect(find.byType(NodeCard), findsOneWidget);
      expect(tester.getTopLeft(find.byType(NodeCard)).dy, lessThan(tester.getTopLeft(find.text('Home Assistant')).dy));
      expect(find.descendant(of: find.byType(NodeCard), matching: find.text('4 updates')), findsOneWidget);
      final list = app.read(instanceListProvider.notifier)..setQuery('assistant');
      await settle(tester);
      expect(find.byType(NodeCard), findsNothing);
      list.setQuery('pve');
      await settle(tester);
      expect(find.byType(NodeCard), findsOneWidget);
      list
        ..clear()
        ..setState(StateFilter.running);
      await settle(tester);
      expect(find.byType(NodeCard), findsNothing, reason: 'the filter asks for instances');
      list.clear();
      await settle(tester);
      await _tap(tester, find.byType(NodeCard));
      expect(find.byType(NodePage), findsOneWidget);
      await systemBack(tester);
      await settle(tester);
      expect(find.byType(NodeCard).hitTestable(), findsOneWidget);
      await unmountApp(tester);
    });
  });

  group('systems of a cluster', () {
    testWidgets('every node, the name of the cluster, and the way to another server', (tester) async {
      await pumpApp(
        tester,
        connector: FakeConnector(demo: ClusterRepository.new),
        prefs: {'settings': '{"lang":"en","refresh":0}'},
      ).then((app) async {
        await app.read(serversProvider.notifier).addDemo();
        await app
            .read(serversProvider.notifier)
            .save(const ServerProfile(id: 'other', name: 'Office', host: 'office.invalid'));
        final demo = app.read(serversProvider).profiles.firstWhere((p) => p.isDemo);
        await app.read(serversProvider.notifier).setActive(demo.id);
      });
      await settle(tester);
      await _tap(tester, _tab('Systems'));
      expect(find.text('Nodes · homelab'), findsOneWidget);
      expect(find.byType(NodeCard), findsNWidgets(3));
      expect(find.descendant(of: find.byType(NodeCard), matching: find.textContaining('Offline')), findsOneWidget);
      await _tap(tester, find.text('Homeserver'));
      expect(find.text('Office'), findsOneWidget);
      await unmountApp(tester);
    });
  });

  group('overview', () {
    Future<void> customize(WidgetTester tester) async {
      final entry = find.text('Customize overview');
      await tester.scrollUntilVisible(entry, 300, scrollable: find.byType(Scrollable).first);
      await settle(tester);
      await _tap(tester, entry);
    }

    testWidgets('no second way into other views; hints lead to the right one', (tester) async {
      await _open(tester);
      expect(find.text('Storage and backups'), findsNothing);
      final updates = find.textContaining('systems need maintenance');
      expect(updates, findsOneWidget);
      await _tap(tester, updates);
      expect(find.byType(MaintenancePage).hitTestable(), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('cards can be hidden, moved and brought back', (tester) async {
      final app = await _open(tester, size: const Size(412, 1400));
      DashboardLayout layout() => app.read(settingsProvider).dashboard;
      expect(find.text('Load'), findsOneWidget);
      await customize(tester);
      await _tap(tester, find.byType(Switch).first);
      expect(layout().hidden, {DashboardCard.load});
      await _tap(tester, find.byTooltip('Move up: Favorites'));
      expect(layout().order.indexOf(DashboardCard.favorites), 1);
      await tester.timedDrag(
        find.byIcon(LucideIcons.gripVertical).last,
        const Offset(0, -220),
        const Duration(milliseconds: 600),
      );
      await settle(tester);
      expect(layout().order.first, DashboardCard.activity);
      await systemBack(tester);
      await settle(tester);
      expect(find.text('Load'), findsNothing);
      expect(AppSettings.decode(app.read(settingsProvider).encode()).dashboard.encode(), layout().encode());
      await customize(tester);
      await _tap(tester, find.text('Restore default layout'));
      expect(layout().isStandard, isTrue);
      await unmountApp(tester);
    });

    testWidgets('press and hold moves a card, a tap still opens it', (tester) async {
      final app = await _open(tester, size: const Size(412, 1800));
      DashboardLayout layout() => app.read(settingsProvider).dashboard;
      final hint = find.textContaining('systems need maintenance');
      final alerts = tester.getTopLeft(hint);

      Future<void> hold(Finder card, double by) async {
        final finger = await tester.startGesture(tester.getCenter(card));
        await tester.pump(const Duration(milliseconds: 700));
        for (var i = 0; i < 10; i++) {
          await finger.moveBy(Offset(0, by / 10));
          await tester.pump(const Duration(milliseconds: 50));
        }
        await finger.up();
        await settle(tester);
      }

      // On a row with an action of its own.
      await hold(find.text('Recent activity'), -700);
      expect(layout().order.first, DashboardCard.activity);
      expect(tester.getTopLeft(hint), alerts, reason: 'problems stay on top');
      expect(app.read(settingsProvider).activityExpanded, isFalse, reason: 'held, not tapped');
      expect(AppSettings.decode(app.read(settingsProvider).encode()).dashboard.encode(), layout().encode());
      await hold(hint, 500);
      expect(layout().order.first, DashboardCard.activity);
      expect(tester.getTopLeft(hint), alerts);

      // Without holding, the same movement scrolls and moves nothing.
      final before = layout().encode();
      await tester.drag(find.text('Load'), const Offset(0, -200));
      await settle(tester);
      expect(layout().encode(), before);
      await _tap(tester, find.text('Recent activity'));
      expect(app.read(settingsProvider).activityExpanded, isTrue);
      await unmountApp(tester);
    });
  });

  test('layout: moving what is shown leaves hidden cards in their place', () {
    final l = DashboardLayout.of(['load', '-instances', 'favorites', 'activity']);
    expect(l.moveShown(2, 0).encode(), ['activity', '-instances', 'load', 'favorites']);
    expect(l.moveShown(0, 1).encode(), ['favorites', '-instances', 'load', 'activity']);
    expect(l.moveShown(5, 0).encode(), l.encode());
    expect(l.moveShown(0, 9).encode(), ['favorites', '-instances', 'activity', 'load']);
  });

  test('layout: unknown names go, missing ones appear at their usual place', () {
    final l = DashboardLayout.of(['activity', '-gone', '-load', 'activity']);
    expect(l.order, [DashboardCard.activity, DashboardCard.load, DashboardCard.instances, DashboardCard.favorites]);
    expect(l.hidden, {DashboardCard.load});
    expect(DashboardLayout.of(l.encode()).encode(), l.encode());
    expect(DashboardLayout.of(const []).isStandard, isTrue);
    expect(DashboardLayout.standard.move(9, 0).isStandard, isTrue);
  });
}
