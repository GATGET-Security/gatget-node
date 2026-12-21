import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/updates.dart';
import 'package:gatget_node/features/dashboard/history_data.dart';
import 'package:gatget_node/features/dashboard/history_page.dart';
import 'package:gatget_node/features/provisioning/download_page.dart';
import 'package:gatget_node/data/updates/release.dart';
import 'package:gatget_node/features/terminal/ssh_host_page.dart';
import 'package:gatget_node/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';
import 'management_flows_test.dart' show settle;

/// Small and common phone sizes (logical pixels), text scales and languages.
/// German labels are the longest, so the narrowest phones run in German too.
const _configs = [
  (size: Size(320, 568), scale: 1.0, lang: 'en'),
  (size: Size(320, 568), scale: 1.0, lang: 'de'),
  (size: Size(320, 568), scale: 1.3, lang: 'de'),
  (size: Size(360, 640), scale: 1.0, lang: 'en'),
  (size: Size(360, 640), scale: 1.5, lang: 'en'),
  (size: Size(360, 640), scale: 1.3, lang: 'de'),
  (size: Size(393, 852), scale: 1.0, lang: 'de'),
  (size: Size(393, 852), scale: 1.3, lang: 'en'),
];

/// Walks through every main view and both creation wizards and collects
/// layout overflows instead of failing at the first one.
void main() {
  for (final c in _configs) {
    testWidgets('no overflow at ${c.size.width.toInt()} dp, text ×${c.scale}, ${c.lang}', (tester) async {
      final l = lookupAppLocalizations(Locale(c.lang));
      final problems = <String>[];
      var screen = 'start';
      final original = FlutterError.onError;
      FlutterError.onError = (details) {
        final text = details.exceptionAsString();
        if (text.contains('overflowed') || text.contains('OVERFLOWING')) {
          final where = RegExp(r'lib/[\w/]+\.dart:\d+').firstMatch(details.toString())?.group(0) ?? '?';
          problems.add('$screen: ${text.split('\n').first} @ $where');
        } else {
          original?.call(details);
        }
      };
      tester.platformDispatcher.textScaleFactorTestValue = c.scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      try {
        final container = await pumpApp(
          tester,
          prefs: {'settings': '{"lang":"${c.lang}"}'},
          size: c.size,
          overrides: [updateControllerProvider.overrideWith(_BusyUpdates.new)],
        );
        await settle(tester, steps: 4);
        screen = 'welcome';
        await settle(tester, steps: 2);
        await container.read(serversProvider.notifier).addDemo();
        await settle(tester);
        final router = container.read(routerProvider);

        Future<void> scrollThrough(String name) async {
          screen = name;
          await settle(tester, steps: 3);
          final scrollables = find.byType(Scrollable);
          if (scrollables.evaluate().isEmpty) return;
          for (var i = 0; i < 6; i++) {
            await tester.drag(scrollables.first, const Offset(0, -400), warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 100));
          }
        }

        Future<void> visit(String route, String name) async {
          router.go(route);
          await scrollThrough(name);
        }

        await visit(Routes.dashboard, 'dashboard');
        await visit(Routes.tasks, 'tasks');
        await visit(Routes.instances, 'instances');
        await visit(Routes.instance(100), 'detail LXC');
        await visit(Routes.instance(201), 'detail VM');
        await visit('${Routes.instance(100)}/hardware', 'hardware');
        await visit('${Routes.instance(100)}/network', 'network');
        await visit('${Routes.instance(100)}/backups', 'backups');
        await visit('${Routes.instance(100)}/config', 'config LXC');
        await visit('${Routes.instance(201)}/config', 'config VM');
        await visit('${Routes.instance(100)}/snapshots', 'snapshots');
        await visit(Routes.storage, 'storage');
        await visit(Routes.settings, 'settings');
        await visit(Routes.servers, 'servers');
        await visit(Routes.certificates, 'certificates');
        await visit(Routes.diagnostics, 'diagnostics');
        await visit(Routes.updates, 'updates');

        // Guest action sheet.
        router.go(Routes.instance(100));
        await settle(tester, steps: 3);
        await tester.tap(find.byTooltip(l.actions));
        await scrollThrough('actions sheet');
        await systemBack(tester);
        await settle(tester, steps: 3);

        // Terminal: empty state, then several sessions with long names.
        router.go(Routes.terminal);
        await scrollThrough('terminal targets');
        router.go('${Routes.terminal}?target=node:pve');
        await settle(tester);
        screen = 'terminal session';
        for (final vmid in [100, 101, 103]) {
          router.go('${Routes.terminal}?target=guest:$vmid');
          await settle(tester);
        }
        screen = 'terminal sessions';
        await tester.tap(find.byTooltip(l.terminalFullscreen));
        await settle(tester, steps: 3);
        screen = 'terminal full screen';
        await systemBack(tester);
        await settle(tester, steps: 3);

        // SSH host editor and download page.
        final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
        Future<void> closePushed() async {
          nav.popUntil((r) => r.isFirst);
          await settle(tester, steps: 3);
        }

        for (final metric in HistoryMetric.values) {
          unawaited(openHistoryPage(nav.context, metric));
          await scrollThrough('history ${metric.name}');
          await closePushed();
        }
        unawaited(openSshHostPage(nav.context));
        await scrollThrough('ssh host');
        await closePushed();
        unawaited(openDownloadPage(nav.context, node: 'pve'));
        await scrollThrough('downloads');
        await tester.tap(find.byType(Tab).last);
        await scrollThrough('downloads URL');
        await closePushed();

        // Container wizard.
        router.go(Routes.instances);
        await settle(tester);
        await tester.tap(find.byType(FloatingActionButton));
        await scrollThrough('create sheet');
        await reveal(tester, find.text(l.newContainer));
        await tester.tap(find.text(l.newContainer));
        await scrollThrough('LXC general');
        await tester.enterText(find.widgetWithText(TextFormField, l.hostname), 'wiki');
        Future<void> next(String name) async {
          await tester.ensureVisible(find.text(l.next));
          await tester.tap(find.text(l.next));
          await scrollThrough(name);
        }

        await next('LXC template');
        await next('LXC access');
        await tester.enterText(find.widgetWithText(TextFormField, l.rootPassword), 'correct-horse');
        await tester.enterText(find.widgetWithText(TextFormField, l.repeatPassword), 'correct-horse');
        await next('LXC resources');
        await next('LXC network');
        await next('LXC summary');
        await closePushed();

        // VM wizard.
        router.go(Routes.instances);
        await settle(tester);
        await tester.tap(find.byType(FloatingActionButton));
        await settle(tester, steps: 3);
        await reveal(tester, find.text(l.newVm));
        await tester.tap(find.text(l.newVm));
        await scrollThrough('VM general');
        await tester.enterText(find.widgetWithText(TextFormField, l.name), 'web');
        await next('VM medium');
        await next('VM system');
        await next('VM resources');
        await next('VM network');
        await next('VM summary');
        await closePushed();

        await unmountApp(tester);
      } finally {
        FlutterError.onError = original;
      }
      if (problems.isNotEmpty) debugPrint(problems.toSet().join('\n'));
      expect(problems.toSet(), isEmpty);
    });
  }
}

/// Scrolls [finder] to the middle of its scrollable, so a tap is not swallowed
/// by a sheet's drag handle or an app bar at the edge.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pump(const Duration(milliseconds: 300));
}

/// The update page's fullest state: a release, a rejected APK with every
/// notice, and an issue.
class _BusyUpdates extends UpdateController {
  @override
  UpdateState build() => UpdateState(
    phase: UpdatePhase.rejected,
    lastChecked: DateTime(2026, 12, 20, 9, 30),
    check: UpdateAvailable(
      GithubRelease.fromJson({
        'tag_name': 'v0.10.12-beta.3',
        'html_url': 'https://github.com/$releaseRepository/releases/tag/v0.10.12-beta.3',
        'published_at': '2026-12-20T10:00:00Z',
        'assets': [
          {
            'name': 'gatget-node-0.10.12-beta.3.apk',
            'size': 26 * 1024 * 1024,
            'browser_download_url': 'https://github.com/$releaseRepository/releases/download/v0/x.apk',
          },
        ],
      })!,
    ),
    problems: const [ApkProblem.checksumMissing, ApkProblem.signatureMismatch, ApkProblem.unreadable],
    issue: UpdateIssue.needsPermission,
  );
}
