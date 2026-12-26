import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/data/settings/app_settings.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/features/instances/instances_page.dart';
import 'package:gatget_node/features/maintenance/guided_page.dart';
import 'package:gatget_node/features/maintenance/maintenance_page.dart';
import 'package:gatget_node/features/settings/settings_button.dart';
import 'package:gatget_node/features/settings/settings_page.dart';
import 'package:gatget_node/features/terminal/terminal_page.dart';
import 'package:gatget_node/l10n/generated/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:gatget_node/ui/widgets/cards.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../helpers/test_app.dart';
import 'backup_flows_test.dart' show settle;

Future<ProviderContainer> _open(WidgetTester tester, {Size size = const Size(412, 915), String lang = 'en'}) async {
  final app = await pumpApp(tester, prefs: {'settings': '{"lang":"$lang","refresh":0}'}, size: size);
  await app.read(serversProvider.notifier).addDemo();
  await settle(tester);
  return app;
}

Finder _tab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

final _settingsList = find.descendant(of: find.byType(SettingsPage), matching: find.byType(Scrollable)).first;

void main() {
  testWidgets('five tabs in order; the settings are one tap away on each and nowhere else', (tester) async {
    final app = await _open(tester);
    expect(tester.widgetList<NavigationDestination>(find.byType(NavigationDestination)).map((d) => d.label), [
      'Overview',
      'Systems',
      'Maintenance',
      'Terminal',
      'Data',
    ]);
    for (final label in ['Overview', 'Systems', 'Maintenance', 'Terminal', 'Data']) {
      await tester.tap(_tab(label));
      await settle(tester);
      expect(find.byType(SettingsButton), findsOneWidget, reason: label);
      final button = tester.getRect(find.byType(SettingsButton));
      expect(412 - button.right, lessThan(12), reason: '$label: top right');
      expect(button.top, lessThan(60), reason: label);
    }
    for (final route in [
      Routes.node('pve'),
      Routes.tasks,
      Routes.instance(100),
      Routes.instanceUpdates(100),
      Routes.maintenanceOf('node/pve'),
      Routes.upgrades,
      Routes.nodeCertificates,
      Routes.templates,
      Routes.updateHistory,
      Routes.filesOf(SshHost.demoHost.id),
    ]) {
      app.read(routerProvider).go(route);
      await settle(tester);
      expect(find.byType(SettingsButton), findsNothing, reason: route);
      expect(find.byType(NavigationBar), findsOneWidget, reason: route);
    }
    await unmountApp(tester);
  });

  testWidgets('everything of the settings is still there, and leaving them changes nothing', (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'GATGET Node',
      packageName: 'example.invalid',
      version: '9.9.9',
      buildNumber: '1',
      buildSignature: '',
    );
    await _open(tester, size: const Size(412, 700));
    // Each tab somewhere else than at its start.
    await tester.tap(_tab('Systems'));
    await settle(tester);
    await tester.tap(find.text('Fileserver').first);
    await settle(tester);
    await tester.tap(_tab('Maintenance'));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('Update history'),
      200,
      scrollable: find.descendant(of: find.byType(MaintenancePage), matching: find.byType(Scrollable)).first,
    );
    await settle(tester);
    final place = tester.getRect(find.text('Update history'));

    await tester.tap(find.byType(SettingsButton));
    await settle(tester);
    expect(find.byType(NavigationBar), findsNothing);
    for (final entry in [
      'Manage servers',
      'App updates',
      'Language',
      'Haptic feedback',
      'Font size',
      'Auto refresh',
      'App lock',
      'Certificates',
      'About',
      'Diagnostics',
      'Privacy',
      'Source code',
      'Open-source licenses',
    ]) {
      await tester.scrollUntilVisible(find.text(entry), 150, scrollable: _settingsList);
      expect(find.text(entry), findsOneWidget);
      if (entry != 'About') continue;
      await settle(tester);
      // Folded away, except for the version.
      final about = find.ancestor(of: find.text('About'), matching: find.byType(NavRow));
      expect(find.descendant(of: about, matching: find.text('9.9.9')), findsOneWidget);
      expect(find.text('Diagnostics'), findsNothing);
      await tester.tap(about);
      await settle(tester);
    }
    await tester.scrollUntilVisible(find.text('Manage servers'), -300, scrollable: _settingsList);
    await tester.tap(find.text('Manage servers'));
    await settle(tester);
    expect(find.text('Add server'), findsOneWidget);
    await systemBack(tester);
    await settle(tester);
    expect(find.text('Manage servers'), findsOneWidget);
    await systemBack(tester);
    await settle(tester);

    expect(tester.getRect(find.text('Update history')), place);
    await tester.tap(_tab('Systems'));
    await settle(tester);
    expect(find.text('Resources'), findsOneWidget, reason: 'the open instance');
    await unmountApp(tester);
  });

  testWidgets('tapping the active tab closes everything above its start', (tester) async {
    await _open(tester);
    await tester.tap(_tab('Maintenance'));
    await settle(tester);
    await tester.tap(find.text('Update several in a row'));
    await settle(tester);
    expect(find.byType(GuidedMaintenancePage), findsOneWidget);
    await tester.tap(_tab('Maintenance'));
    await settle(tester);
    expect(find.byType(GuidedMaintenancePage), findsNothing);
    expect(find.byType(SettingsButton), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Update history'),
      200,
      scrollable: find.descendant(of: find.byType(MaintenancePage), matching: find.byType(Scrollable)).first,
    );
    await settle(tester);
    await tester.tap(find.text('Update history'));
    await settle(tester);
    expect(find.widgetWithText(AppBar, 'Update history'), findsOneWidget);
    await tester.tap(_tab('Maintenance'));
    await settle(tester);
    expect(find.widgetWithText(AppBar, 'Maintenance'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('back leads from a tab to the overview', (tester) async {
    final app = await _open(tester);
    app.read(routerProvider).go(Routes.upgrades);
    await settle(tester);
    await systemBack(tester);
    await settle(tester);
    expect(find.widgetWithText(AppBar, 'Maintenance'), findsOneWidget);
    await systemBack(tester);
    await settle(tester);
    expect(find.widgetWithText(AppBar, 'GATGET Node'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('the badge shows the number of the maintenance view and is read out', (tester) async {
    final handle = tester.ensureSemantics();
    final app = await _open(tester);
    final badge = find.descendant(of: find.byType(NavigationBar), matching: find.byType(Badge));
    expect(find.descendant(of: badge, matching: find.text('3')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('3 systems need maintenance')), findsWidgets);
    await tester.tap(_tab('Maintenance'));
    await settle(tester);
    expect(find.text('3 systems need maintenance'), findsOneWidget);
    // Nothing left to do: no badge, not "0".
    await app
        .read(maintenanceRecordsProvider(app.read(activeServerProvider)!.id).notifier)
        .change(
          (r) => r.copyWith(
            reports: {
              for (final key in r.reports.keys)
                key: r.reports.values.firstWhere((v) => v.updates.isEmpty && v.reboot == RebootNeed.none),
            },
            docker: const {},
            jobs: const [],
          ),
        );
    await settle(tester);
    expect(tester.widget<Badge>(badge.first).isLabelVisible, isFalse);
    handle.dispose();
    await unmountApp(tester);
  });

  testWidgets('terminal: + at the bottom like for instances; with an open session at the top, without settings', (
    tester,
  ) async {
    await _open(tester, size: const Size(360, 640));
    await tester.tap(_tab('Systems'));
    await settle(tester);
    final other = tester.getRect(find.byType(FloatingActionButton));
    final style = tester.widget<FloatingActionButton>(find.byType(FloatingActionButton));
    await tester.tap(_tab('Terminal'));
    await settle(tester);
    expect(tester.getRect(find.byType(FloatingActionButton)), other);
    expect(
      tester.widget<FloatingActionButton>(find.byType(FloatingActionButton)).backgroundColor,
      style.backgroundColor,
    );
    final inBar = find.descendant(of: find.byType(AppBar), matching: find.byIcon(LucideIcons.plus));
    expect(inBar, findsNothing);

    // The last entry of the list can be scrolled clear of the button.
    await tester.fling(find.byType(Scrollable).first, const Offset(0, -3000), 5000);
    await settle(tester, steps: 20);
    final cards = find.descendant(of: find.byType(TerminalPage), matching: find.byType(Card));
    expect(tester.getRect(cards.last).bottom, lessThanOrEqualTo(other.top));

    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    await tester.tap(find.text('Shell on pve').last);
    await settle(tester);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(inBar, findsOneWidget);
    expect(find.byType(SettingsButton), findsNothing);
    // Other tabs keep theirs.
    await tester.tap(_tab('Systems'));
    await settle(tester);
    expect(find.descendant(of: find.byType(InstancesPage), matching: find.byType(SettingsButton)), findsOneWidget);
    await unmountApp(tester);
  });

  for (final lang in AppSettings.supportedLanguages) {
    testWidgets('labels of the tabs stay on one line: $lang', (tester) async {
      final l = lookupAppLocalizations(Locale(lang));
      for (final (size, scale) in [
        (const Size(320, 640), 1.0),
        (const Size(320, 640), 2.0),
        (const Size(412, 915), 1.0),
      ]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await _open(tester, size: size, lang: lang);
        for (final label in [l.navOverview, l.navSystems, l.navMaintenance, l.navTerminal, l.navData]) {
          final text = tester.renderObject<RenderBox>(_tab(label));
          expect(text.size.width, lessThanOrEqualTo(size.width / 5), reason: '$label $size $scale');
          // One line is about 1.5 times the largest font size.
          expect(text.size.height, lessThan(12.5 * 1.3 * 1.7), reason: '$label $size $scale');
        }
        await unmountApp(tester);
      }
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
  }
}
