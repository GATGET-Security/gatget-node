import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/docker_providers.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/core/docker/docker.dart';
import 'package:gatget_node/data/demo/demo_docker.dart';
import 'package:gatget_node/data/demo/demo_maintenance.dart';
import 'package:gatget_node/data/demo/demo_repository.dart';
import 'package:gatget_node/data/maintenance/records.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/faulty_docker.dart';
import '../helpers/test_app.dart';
import 'backup_flows_test.dart' show settle;
import 'maintenance_flows_test.dart' show scrollTo, tapText;

Future<({ProviderContainer app, FaultyDocker docker})> _open(
  WidgetTester tester,
  String route, {
  Duration jobDuration = Duration.zero,
}) async {
  late FaultyDocker docker;
  final app = await pumpApp(
    tester,
    prefs: {'settings': '{"lang":"en","refresh":0}'},
    overrides: [
      maintenanceBackendProvider.overrideWith(
        (ref) =>
            DemoMaintenanceBackend(ref.watch(repositoryProvider) as DemoProxmoxRepository, jobDuration: jobDuration),
      ),
      dockerBackendProvider.overrideWith(
        (ref) => docker = FaultyDocker(
          DemoDockerBackend(
            ref.watch(repositoryProvider) as DemoProxmoxRepository,
            ref.watch(maintenanceBackendProvider),
          ),
        ),
      ),
    ],
  );
  await app.read(serversProvider.notifier).addDemo();
  await settle(tester);
  app.read(routerProvider).go(route);
  await settle(tester);
  app.read(dockerBackendProvider);
  return (app: app, docker: docker);
}

DockerContainer _named(ProviderContainer app, String name) =>
    app.read(dockerViewProvider('guest/100')).inventory!.containers.firstWhere((c) => c.name == name);

/// Menu of a Compose project.
Future<void> _menu(WidgetTester tester, String project, String entry) async {
  final menu = find.byTooltip('Actions for $project');
  await scrollTo(tester, menu);
  await tester.tap(menu);
  await settle(tester, steps: 5);
  await tester.tap(find.text(entry).last);
  await settle(tester);
}

void main() {
  testWidgets('from the maintenance center to an updated project, and back to the former version', (tester) async {
    final t = await _open(tester, Routes.maintenance);
    expect(find.textContaining('6 image updates'), findsWidgets);
    // Nobody is asked by opening overviews.
    expect(t.docker.asked, isEmpty);
    final entry = find.textContaining('systems with Docker');
    await scrollTo(tester, entry);
    await tester.tap(entry);
    await settle(tester);
    expect(find.textContaining('4 image updates'), findsOneWidget);
    expect(t.docker.asked, isEmpty);

    await tapText(tester, 'Fileserver');
    await settle(tester);
    // The containers first, then the answers the user had asked for before.
    expect(t.docker.asked, [false, true]);
    expect(find.text('4 image updates'), findsOneWidget);

    await scrollTo(tester, find.text('Update immich …'));
    await tester.tap(find.text('Update immich …').first);
    await settle(tester);
    expect(find.text('Update immich?'), findsOneWidget);
    expect(find.text('ghcr.io/example/immich-server:release'), findsWidgets);
    expect(find.textContaining('Nothing is deleted'), findsOneWidget);
    expect(t.docker.starts, 0);
    await tapText(tester, 'Update now');
    await settle(tester, steps: 30);
    expect(t.docker.starts, 1);
    expect(find.text('Containers updated'), findsOneWidget);
    expect(find.textContaining('immich · 2 containers'), findsOneWidget);
    final image = _named(t.app, 'immich-server-1').imageId;

    await systemBack(tester);
    await settle(tester);
    await _menu(tester, 'immich', 'Previous version …');
    expect(find.text('Go back to the previous version of immich?'), findsOneWidget);
    expect(find.textContaining('Data does not go back with it'), findsOneWidget);
    await tapText(tester, 'Go back now');
    await settle(tester, steps: 30);
    expect(find.text('Previous version is running again'), findsOneWidget);
    expect(_named(t.app, 'immich-server-1').imageId, isNot(image));
    expect(t.docker.starts, 2);
    await unmountApp(tester);
  });

  testWidgets('stopping is confirmed, a lost answer is not sent again', (tester) async {
    final t = await _open(tester, Routes.docker);
    await tapText(tester, 'Fileserver');
    await tapText(tester, 'syncthing');
    await tapText(tester, 'Stop');
    expect(find.text('Stop syncthing?'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(t.docker.acts, 0);

    await tapText(tester, 'Stop');
    t.docker.loseAnswer = true;
    await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Stop')));
    await settle(tester);
    expect(find.text('No answer'), findsOneWidget);
    expect(t.docker.acts, 1);
    await tapText(tester, 'Close');
    // What really happened is read from the system.
    expect(find.text('Stopped'), findsWidgets);
    t.docker.loseAnswer = false;
    await tapText(tester, 'Start');
    expect(t.docker.acts, 2);
    expect(find.text('Running'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('software that does not run properly afterwards is reported', (tester) async {
    final t = await _open(tester, Routes.docker);
    await tapText(tester, 'Fileserver');
    unawaited(
      t.app
          .read(maintenanceProvider.notifier)
          .startDocker(
            t.app.read(maintenanceTargetsProvider).value!.firstWhere((x) => x.key == 'guest/100'),
            const DockerUnit.project('paperless'),
            await t.docker.plan(
              t.app.read(maintenanceTargetsProvider).value!.firstWhere((x) => x.key == 'guest/100'),
              const DockerUnit.project('paperless'),
            ),
            name: 'paperless',
            serverId: t.app.read(activeServerProvider)!.id,
          ),
    );
    await settle(tester);
    await tester.pump(openJobsInterval);
    await settle(tester);
    expect(t.app.read(maintenanceViewProvider).jobs.first.kind, JobKind.dockerUpdate);
    t.app.read(routerProvider).go(Routes.maintenance);
    tester.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
    await settle(tester);
    expect(find.text('Update failed'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('what cannot be updated from here says why, and offers no way around', (tester) async {
    final t = await _open(tester, Routes.docker);
    t.docker.editPlan = (p) =>
        DockerPlan(ident: p.ident, at: p.at, digest: p.digest, items: p.items, blocks: const [DockerBlock.untrusted]);
    await tapText(tester, 'Fileserver');
    await settle(tester);
    await scrollTo(tester, find.text('Update immich …'));
    await tester.tap(find.text('Update immich …').first);
    await settle(tester);
    expect(find.textContaining('a container could have changed them'), findsOneWidget);
    expect(find.text('Update now'), findsNothing);
    expect(find.text('Back up first'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('a system without Docker says so, and gets no entry elsewhere', (tester) async {
    final t = await _open(tester, Routes.docker);
    await tapText(tester, 'Look for Docker on 5 systems', steps: 40);
    expect(t.docker.asked, everyElement(isFalse));
    expect(find.textContaining('Look for Docker'), findsNothing);
    t.app.read(routerProvider).go(Routes.instance(105));
    await settle(tester);
    expect(find.text('Docker'), findsNothing);
    t.app.read(routerProvider).go(Routes.instance(100));
    await settle(tester);
    await scrollTo(tester, find.text('Docker'));
    expect(find.text('Docker'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('logs are followed only while asked to', (tester) async {
    await _open(tester, Routes.docker);
    await tapText(tester, 'Fileserver');
    await tapText(tester, 'uptime-kuma');
    await tapText(tester, 'Logs');
    expect(find.textContaining('request finished'), findsWidgets);
    await tester.tap(find.text('Follow'));
    await settle(tester);
    await tester.pump(const Duration(seconds: 6));
    await settle(tester);
    expect(find.textContaining('request finished'), findsWidgets);
    await unmountApp(tester);
  });
}
