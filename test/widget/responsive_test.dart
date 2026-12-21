import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/updates.dart';
import 'package:gatget_node/features/dashboard/history_data.dart';
import 'package:gatget_node/features/dashboard/history_page.dart';
import 'package:gatget_node/features/provisioning/download_page.dart';
import 'package:gatget_node/data/updates/release.dart';
import 'package:gatget_node/features/terminal/ssh_host_page.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/layout.dart';
import '../helpers/test_app.dart';

/// Small and common phone sizes (logical pixels), text scales and languages.
/// German labels are the longest, so the narrowest phones run in German too.
const _configs = <LayoutConfig>[
  (size: Size(320, 568), scale: 1.0, lang: 'en'),
  (size: Size(320, 568), scale: 1.0, lang: 'de'),
  (size: Size(320, 568), scale: 1.3, lang: 'de'),
  (size: Size(360, 640), scale: 1.0, lang: 'en'),
  (size: Size(360, 640), scale: 1.5, lang: 'en'),
  (size: Size(360, 640), scale: 1.3, lang: 'de'),
  (size: Size(393, 852), scale: 1.0, lang: 'de'),
  (size: Size(393, 852), scale: 1.3, lang: 'en'),
];

/// Walks through every main view and both creation wizards. The pages for
/// updates and maintenance have their own test.
void main() {
  for (final c in _configs) {
    testWidgets('no overflow at ${c.size.width.toInt()} dp, text ×${c.scale}, ${c.lang}', (tester) async {
      await checkLayout(tester, c, overrides: [updateControllerProvider.overrideWith(_BusyUpdates.new)], (w) async {
        final l = w.l;
        await w.visit(Routes.dashboard, 'dashboard');
        await w.visit(Routes.tasks, 'tasks');
        await w.visit(Routes.instances, 'instances');
        await w.visit(Routes.instance(100), 'detail LXC');
        await w.visit(Routes.instance(201), 'detail VM');
        await w.visit('${Routes.instance(100)}/hardware', 'hardware');
        await w.visit('${Routes.instance(100)}/network', 'network');
        await w.visit('${Routes.instance(100)}/backups', 'backups');
        await w.visit('${Routes.instance(100)}/config', 'config LXC');
        await w.visit('${Routes.instance(201)}/config', 'config VM');
        await w.visit('${Routes.instance(100)}/snapshots', 'snapshots');
        await w.visit(Routes.storage, 'storage');
        await w.visit(Routes.settings, 'settings');
        await w.visit(Routes.servers, 'servers');
        await w.visit(Routes.certificates, 'certificates');
        await w.visit(Routes.diagnostics, 'diagnostics');
        await w.visit(Routes.updates, 'updates');

        // Guest action sheet.
        w.router.go(Routes.instance(100));
        await w.settle(steps: 3);
        await tester.tap(find.byTooltip(l.actions));
        await w.scrollThrough('actions sheet');
        await systemBack(tester);
        await w.settle(steps: 3);

        // Terminal: empty state, then several sessions with long names.
        w.router.go(Routes.terminal);
        await w.scrollThrough('terminal targets');
        w.router.go('${Routes.terminal}?target=node:pve');
        await w.settle();
        w.screen = 'terminal session';
        for (final vmid in [100, 101, 103]) {
          w.router.go('${Routes.terminal}?target=guest:$vmid');
          await w.settle();
        }
        w.screen = 'terminal sessions';
        await tester.tap(find.byTooltip(l.terminalFullscreen));
        await w.settle(steps: 3);
        w.screen = 'terminal full screen';
        await systemBack(tester);
        await w.settle(steps: 3);

        // SSH host editor and download page.
        final nav = tester.state<NavigatorState>(find.byType(Navigator).first);

        for (final metric in HistoryMetric.values) {
          unawaited(openHistoryPage(nav.context, metric));
          await w.scrollThrough('history ${metric.name}');
          await w.closePushed();
        }
        unawaited(openSshHostPage(nav.context));
        await w.scrollThrough('ssh host');
        await w.closePushed();
        unawaited(openDownloadPage(nav.context, node: 'pve'));
        await w.scrollThrough('downloads');
        await tester.tap(find.byType(Tab).last);
        await w.scrollThrough('downloads URL');
        await w.closePushed();

        // Container wizard.
        w.router.go(Routes.instances);
        await w.settle();
        await tester.tap(find.byType(FloatingActionButton));
        await w.scrollThrough('create sheet');
        await reveal(tester, find.text(l.newContainer));
        await tester.tap(find.text(l.newContainer));
        await w.scrollThrough('LXC general');
        await tester.enterText(find.widgetWithText(TextFormField, l.hostname), 'wiki');
        Future<void> next(String name) async {
          await tester.ensureVisible(find.text(l.next));
          await tester.tap(find.text(l.next));
          await w.scrollThrough(name);
        }

        await next('LXC template');
        await next('LXC access');
        await tester.enterText(find.widgetWithText(TextFormField, l.rootPassword), 'correct-horse');
        await tester.enterText(find.widgetWithText(TextFormField, l.repeatPassword), 'correct-horse');
        await next('LXC resources');
        await next('LXC network');
        await next('LXC summary');
        await w.closePushed();

        // VM wizard.
        w.router.go(Routes.instances);
        await w.settle();
        await tester.tap(find.byType(FloatingActionButton));
        await w.settle(steps: 3);
        await reveal(tester, find.text(l.newVm));
        await tester.tap(find.text(l.newVm));
        await w.scrollThrough('VM general');
        await tester.enterText(find.widgetWithText(TextFormField, l.name), 'web');
        await next('VM medium');
        await next('VM system');
        await next('VM resources');
        await next('VM network');
        await next('VM summary');
        await w.closePushed();
      });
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
