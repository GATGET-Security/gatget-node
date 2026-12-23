import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/docker_providers.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/core/docker/docker.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/data/demo/demo_maintenance.dart';
import 'package:gatget_node/data/demo/demo_repository.dart';
import 'package:gatget_node/data/maintenance/records.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/features/docker/container_page.dart';
import 'package:gatget_node/features/docker/docker_page.dart';
import 'package:gatget_node/features/maintenance/guided_page.dart';
import 'package:gatget_node/features/maintenance/job_view.dart';
import 'package:gatget_node/features/maintenance/upgrade_page.dart';
import 'package:gatget_node/features/terminal/console_guide.dart';
import 'package:gatget_node/ui/docker_labels.dart';
import 'package:material_ui/material_ui.dart';

import 'layout.dart';

/// Every maintenance page in its interesting states.
Future<void> checkMaintenanceLayout(WidgetTester tester, LayoutConfig c) async {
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

      // The lists build only what is near the view.
      Future<void> reach(Finder f) async {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, 9000));
        await w.settle(steps: 2);
        for (var i = 0; i < 40 && f.evaluate().isEmpty; i++) {
          await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
          await w.settle(steps: 1);
        }
        await tester.ensureVisible(f.first);
      }

      // Docker: every page and sheet, problems and results included.
      await w.visit(Routes.docker, 'docker area');
      final docker = w.app.read(dockerProvider.notifier);
      for (final id in [100, 103, 105, 200]) {
        push(DockerPage(target: target('guest/$id')));
        await w.settle();
        await docker.load(target('guest/$id'), updates: true);
        await w.scrollThrough('docker $id');
        final inventory = w.app.read(dockerViewProvider('guest/$id')).inventory!;
        if (inventory.state == DockerState.ok) {
          for (final section in [l.dkImages, l.dkVolumes, l.dkNetworks]) {
            await tester.drag(find.byType(Scrollable).first, const Offset(0, 6000));
            await w.settle(steps: 2);
            await tester.tap(find.text(section).first);
            await w.scrollThrough('docker $id $section');
          }
        }
        await w.closePushed();
        for (final container in inventory.containers) {
          push(ContainerPage(target: target('guest/$id'), id: container.id, name: container.name));
          await w.settle(steps: 4);
          await w.scrollThrough('container ${container.name}');
          await w.closePushed();
        }
      }
      push(
        ContainerLogsPage(
          target: target('guest/100'),
          id: w.app.read(dockerViewProvider('guest/100')).inventory!.containers.first.id,
          name: 'logs',
        ),
      );
      await w.scrollThrough('container logs');
      await w.closePushed();
      for (final (id, name) in [(100, 'paperless'), (100, 'uptime-kuma'), (103, 'homepage')]) {
        final t = target('guest/$id');
        final inventory = w.app.read(dockerViewProvider(t.key)).inventory!;
        final project = inventory.project(name);
        final unit = project?.unit ?? DockerUnit.container(inventory.containers.firstWhere((c) => c.name == name).id);
        Future<UpdateJob> change(DockerUnit unit, {bool restore = false}) async => controller.startDocker(
          t,
          unit,
          await w.app.read(dockerBackendProvider).plan(t, unit, restore: restore),
          name: name,
          serverId: ServerProfile.demo.id,
          restore: restore,
        );
        final updated = await change(unit);
        push(JobPage(target: t, jobId: updated.id));
        await w.settle();
        await w.scrollThrough('docker job $name');
        await w.closePushed();
        if (name != 'uptime-kuma') continue;
        // The kept former version on the page, the sheets, going back.
        await docker.load(t);
        push(ContainerPage(target: t, id: unit.id, name: name));
        await w.scrollThrough('container updated');
        final restore = find.text(l.dkRestore);
        await reach(restore);
        await w.settle(steps: 2);
        await tester.tap(restore);
        await w.scrollThrough('restore sheet');
        expect(find.byType(BottomSheet), findsOneWidget);
        await w.closePushed();
        final current = w.app.read(dockerViewProvider(t.key)).inventory!.containers.firstWhere((c) => c.name == name);
        final back = await change(DockerUnit.container(current.id), restore: true);
        push(JobPage(target: t, jobId: back.id));
        await w.settle();
        await w.scrollThrough('docker restored');
        await w.closePushed();
      }
      push(DockerPage(target: target('guest/100')));
      await w.settle();
      final update = find.text(l.dkUpdateNamed('immich'));
      await reach(update);
      await w.settle(steps: 2);
      await tester.tap(update.first);
      await w.scrollThrough('docker update sheet');
      expect(find.byType(BottomSheet), findsOneWidget);
      await w.closePushed();
      // Every reason against an update, as text.
      push(Scaffold(body: ListView(children: [for (final b in DockerBlock.values) Text(describeBlock(l, b))])));
      await w.scrollThrough('docker blocks');
      await w.closePushed();

      await w.visit(Routes.maintenance, 'overview with results');
      await w.visit(Routes.updateHistory, 'history');
      await w.visit(Routes.upgrades, 'upgrades');
      await w.visit(Routes.nodeCertificates, 'node certificates');
      await w.visit(Routes.templates, 'templates');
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
}

final _path = nextUpgrade(const OsRelease(id: 'debian', version: '12'))!;
