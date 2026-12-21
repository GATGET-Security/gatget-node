import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/data/demo/demo_maintenance.dart';
import 'package:gatget_node/data/demo/demo_repository.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/features/maintenance/guided_page.dart';
import 'package:gatget_node/features/maintenance/job_view.dart';
import 'package:gatget_node/features/maintenance/maintenance_page.dart';
import 'package:gatget_node/features/maintenance/upgrade_page.dart';
import 'package:gatget_node/features/terminal/console_guide.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/layout.dart';

const _configs = <LayoutConfig>[
  (size: Size(320, 568), scale: 1.0, lang: 'en'),
  (size: Size(320, 568), scale: 1.3, lang: 'de'),
  (size: Size(360, 640), scale: 1.5, lang: 'en'),
  (size: Size(393, 852), scale: 1.0, lang: 'de'),
];

/// Every maintenance page in its interesting states.
void main() {
  for (final c in _configs) {
    testWidgets('no overflow at ${c.size.width.toInt()} dp, text ×${c.scale}, ${c.lang}', (tester) async {
      late DemoMaintenanceBackend backend;
      await checkLayout(
        tester,
        c,
        overrides: [
          maintenanceBackendProvider.overrideWith(
            (ref) => backend = DemoMaintenanceBackend(
              ref.watch(repositoryProvider) as DemoProxmoxRepository,
              jobDuration: Duration.zero,
            ),
          ),
        ],
        (w) async {
          final l = w.l;
          final controller = w.app.read(maintenanceProvider.notifier);
          // Listened to, so the values stay loaded.
          final targets = w.app.listen(maintenanceTargetsProvider, (_, _) {});
          await w.settle();
          MaintenanceTarget target(String key) => targets.read().value!.firstWhere((t) => t.key == key);

          // First the overview and pages before any check, then after it.
          await w.visit(Routes.maintenance, 'overview');
          await w.visit(Routes.instanceUpdates(105), 'not checked');
          await w.visit(Routes.instanceUpdates(201), 'stopped');
          for (final id in [105, 106, 200]) {
            final checked = controller.check(target('guest/$id'));
            await w.settle(steps: 3);
            await checked;
          }
          await w.visit(Routes.maintenance, 'overview, checked');
          await tester.drag(find.byType(Scrollable).first, const Offset(0, 4000));
          await w.settle(steps: 2);
          for (final id in [100, 103, 106, 200]) {
            await w.visit(Routes.instanceUpdates(id), 'updates $id');
          }
          await w.visit(Routes.nodeUpdates('pve'), 'updates node');

          final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
          void push(Widget page) => unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => page)));

          // Install sheet, package sheet.
          w.router.go(Routes.instanceUpdates(100));
          await w.settle(steps: 4);
          await tester.drag(find.byType(Scrollable).first, const Offset(0, 4000));
          await w.settle(steps: 2);
          await Scrollable.ensureVisible(tester.element(find.text(l.mntInstall)), alignment: 0.5);
          await w.settle(steps: 2);
          await tester.tap(find.text(l.mntInstall));
          await w.scrollThrough('install sheet');
          expect(find.byType(BottomSheet), findsOneWidget);
          await w.closePushed();

          // Finished and failed installations.
          for (final id in [100, 105]) {
            final report = w.app.read(maintenanceViewProvider).reports['guest/$id']!;
            final job = await controller.startUpdate(target('guest/$id'), report, serverId: ServerProfile.demo.id);
            push(JobPage(target: target('guest/$id'), jobId: job.id));
            await w.settle();
            await w.scrollThrough('job $id');
            await w.closePushed();
          }
          // Without connection.
          final report = w.app.read(maintenanceViewProvider).reports['guest/103']!;
          final fresh = controller.check(target('guest/103'));
          await w.settle(steps: 3);
          final job = await controller.startUpdate(
            target('guest/103'),
            (await fresh) ?? report,
            serverId: ServerProfile.demo.id,
          );
          backend.offline = true;
          push(JobPage(target: target('guest/103'), jobId: job.id));
          await w.settle();
          await w.scrollThrough('job without connection');
          await w.closePushed();
          backend.offline = false;

          await w.visit(Routes.maintenance, 'overview with results');
          push(const UpdateHistoryPage());
          await w.scrollThrough('history');
          await w.closePushed();
          push(const GuidedMaintenancePage());
          await w.scrollThrough('guided selection');
          await tester.tap(find.byType(FilledButton).last);
          await w.scrollThrough('guided run');
          await w.closePushed();

          // Upgrade assistant: blocked, and the steps.
          push(UpgradePage(target: target('guest/106')));
          await w.settle();
          await w.scrollThrough('upgrade');
          await w.closePushed();
          push(NodeReadinessPage(target: target('node/pve')));
          await w.settle();
          await w.scrollThrough('node readiness');
          await w.closePushed();

          // Guide above the console keys.
          w.app
              .read(consoleGuideProvider.notifier)
              .start(
                ConsoleGuide(
                  targetKey: 'guest:100',
                  title: l.mntSteps,
                  steps: [
                    GuideStep(
                      title: l.mntStepSwitchSources,
                      command: upgradeSteps(_path, releaseUpgrader: false).elementAt(1).command,
                    ),
                    GuideStep(title: l.mntStepHold, command: 'tmux', hint: l.mntStepHoldHint),
                  ],
                ),
              );
          w.router.go('${Routes.terminal}?target=guest:100');
          await w.settle(steps: 12);
          await w.scrollThrough('console guide');
          await tester.tap(find.byTooltip(l.guideNext));
          await w.scrollThrough('console guide, last step');
          targets.close();
        },
      );
    });
  }
}

final _path = nextUpgrade(const OsRelease(id: 'debian', version: '12'))!;
