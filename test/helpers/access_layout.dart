import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/restart_providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/demo/demo_maintenance.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'access_backend.dart';
import 'faulty_repository.dart';
import 'layout.dart';

/// Access setup and restarts in every state, on a server without access.
Future<void> checkAccessLayout(WidgetTester tester, LayoutConfig c) async {
  final repo = FaultyRepository(taskDuration: const Duration(hours: 1))..rootShell = false;
  await checkLayout(
    tester,
    c,
    connector: FaultyConnector(
      repo,
      client: ProxmoxClient(
        endpoint: testServer.endpoint,
        httpClient: MockClient((_) async => http.Response('{"data":{"version":"9.1.2","release":"9.1"}}', 200)),
      ),
    ),
    prefs: {
      'servers': ServerProfile.encodeList(const [testServer]),
      'servers.active': 'one',
      'ssh.hosts': SshHost.encodeList(const [
        SshHost(id: 'a', name: 'Proxmox im Keller neben dem Router', host: 'pve.example.invalid', username: 'root'),
        SshHost(id: 'b', name: 'nas', host: 'nas.example.invalid', username: 'root'),
      ]),
    },
    overrides: [
      maintenanceBackendProvider.overrideWith(
        (ref) => AccessBackend(
          DemoMaintenanceBackend(ref.watch(repositoryProvider) as FaultyRepository, jobDuration: Duration.zero),
          repo,
          (key) => linkedHost(ref, 'one', key),
        ),
      ),
    ],
    (w) async {
      final l = w.l;
      await w.app.read(boundSecretsProvider).write(testServer.secretKey, testServer.credentialBinding, 'example');
      await w.app.read(sessionProvider.notifier).reconnect();
      await w.settle();
      Future<void> tap(Finder f) async {
        await Scrollable.ensureVisible(tester.element(f.first), alignment: 0.5);
        await w.settle(steps: 2);
        await tester.tap(f.first);
        await w.settle();
      }

      await w.visit(Routes.maintenance, 'overview without access');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 4000));
      await w.settle(steps: 2);
      await tap(find.text(l.accNodeRow('pve')));
      expect(find.text(l.accTitle('pve')), findsOneWidget);
      await w.scrollThrough('access sheet');
      await tap(find.text(l.accOtherHosts(1)));
      await tester.enterText(find.byType(TextField), 'nope');
      await w.settle(steps: 2);
      await tap(find.text(l.mntSignIn));
      await w.scrollThrough('access sheet, wrong password');
      await w.closePushed();
      await w.visit(Routes.nodeUpdates('pve'), 'node without access');
      await w.visit(Routes.instanceUpdates(105), 'container without access');

      // Restart: something is running, something forbids it, under way, done.
      repo
        ..rootShell = true
        ..extraTasks.addAll([runningTask('vzdump', id: '101'), runningTask('qmigrate', id: '200')]);
      final node = MaintenanceTarget.node('pve');
      final restart = w.app.read(restartProvider.notifier);
      Future<void> openSheet() async {
        w.router.go(Routes.node('pve'));
        await w.settle();
        await tester.scrollUntilVisible(find.text(l.nodeReboot), 300, scrollable: find.byType(Scrollable).first);
        await tap(find.text(l.nodeReboot));
      }

      await openSheet();
      expect(find.text(l.rstTitle('pve')), findsOneWidget);
      await w.scrollThrough('restart sheet');
      await w.closePushed();
      repo.granted = const PermissionSet({'Sys.Audit'});
      w.router.go(Routes.instance(100));
      await w.settle();
      await tap(find.text(l.actionReboot));
      expect(find.textContaining('VM.PowerMgmt'), findsOneWidget);
      await w.scrollThrough('restart sheet, no rights');
      await w.closePushed();
      repo.granted = PermissionSet.all;

      final checked = restart.preflight(node);
      await w.settle(steps: 2);
      expect(restart.restart(node, await checked, serverId: 'one'), isTrue);
      await w.settle(steps: 2);
      await w.visit(Routes.nodeUpdates('pve'), 'node restarting');
      await w.visit(Routes.maintenance, 'overview while restarting');
      await w.visit(Routes.node('pve'), 'node page while restarting');
      // Another server ends the watching of this one.
      await w.app.read(serversProvider.notifier).addDemo();
      await tester.pump(const Duration(seconds: 5));
      await w.settle();
      expect(w.app.read(restartProvider), isEmpty);
      repo.dispose();
    },
  );
}
