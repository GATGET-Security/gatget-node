import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/data_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/demo/demo_repository.dart';
import 'package:gatget_node/features/dashboard/tasks_page.dart';
import 'package:gatget_node/features/instances/node_card.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

Future<void> settle(WidgetTester tester, {int steps = 12}) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 30 && finder.evaluate().isEmpty; i++) {
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 100));
  }
  if (finder.evaluate().isNotEmpty) await tester.ensureVisible(finder.first);
  await tester.pump(const Duration(milliseconds: 100));
}

ClusterTask _task(String type, String? id, DateTime start, String? status, {String node = 'pve'}) => ClusterTask(
  upid: 'UPID:$node:$type:$id:${start.millisecondsSinceEpoch}',
  node: node,
  type: type,
  id: id,
  startTime: start,
  endTime: status == null ? null : start.add(const Duration(seconds: 5)),
  status: status,
);

void main() {
  group('models', () {
    test('interfaces: address/netmask fallback, ports, VLANs, sort rank', () {
      final i = NodeInterface.fromJson({
        'iface': 'vmbr0',
        'type': 'bridge',
        'active': 1,
        'address': '192.0.2.10',
        'netmask': '24',
        'bridge_ports': 'eno1 eno2',
        'pending': {'mtu': 9000},
      });
      expect(i.cidr, '192.0.2.10/24');
      expect(i.ipv4, '192.0.2.10');
      expect(i.bridgePorts, ['eno1', 'eno2']);
      expect(i.pendingChanges, isTrue);
      final v = NodeInterface.fromJson({'iface': 'eno1.40', 'type': 'eth'});
      expect(v.isVlan, isTrue);
      expect(i.rank < v.rank, isTrue);
    });

    test('apt updates read the capitalized API fields', () {
      final u = AptUpdate.fromJson({'Package': 'pve-manager', 'OldVersion': '9.1.2', 'Version': '9.1.3'});
      expect(u.package, 'pve-manager');
      expect(u.version, '9.1.3');
    });

    test('task filter combines node, guest, type, period and result', () {
      final now = DateTime(2026, 12, 21, 12);
      final tasks = [
        _task('vzdump', '100', now.subtract(const Duration(hours: 1)), 'OK'),
        _task('vzdump', '101', now.subtract(const Duration(hours: 2)), 'job errors'),
        _task('qmstart', '200', now.subtract(const Duration(days: 3)), 'OK', node: 'pve2'),
        _task('vzdump', '100', now.subtract(const Duration(days: 9)), 'WARNINGS: 1'),
        _task('vzdump', '102', now, null),
      ];
      List<String> ids(TaskFilter f) => [for (final t in tasks.where((t) => f.matches(t, now))) t.id ?? ''];
      expect(ids(const TaskFilter(result: TaskResult.failed)), ['101']);
      expect(ids(const TaskFilter(node: 'pve2')), ['200']);
      expect(ids(const TaskFilter(vmid: 100, period: TaskPeriod.week)), ['100']);
      expect(ids(const TaskFilter(type: 'vzdump', result: TaskResult.warning)), ['100']);
      expect(ids(const TaskFilter(result: TaskResult.running)), ['102']);
      expect(ids(const TaskFilter(period: TaskPeriod.day)), ['100', '101', '102']);
    });

    test('merged task lists contain each task once, newest first', () {
      final now = DateTime(2026, 12, 21);
      final a = _task('vzdump', '1', now, 'OK');
      final b = _task('vzdump', '2', now.subtract(const Duration(hours: 1)), 'OK');
      expect(mergeTasks([a, b], [b]), [a, b]);
    });
  });

  group('demo node power', () {
    test('reboot stops guests, takes the node offline and brings it back', () async {
      final repo = DemoProxmoxRepository(latency: Duration.zero, taskDuration: const Duration(milliseconds: 20));
      addTearDown(repo.dispose);
      await repo.nodePower('pve', NodePowerAction.reboot);
      final down = await repo.overview();
      expect(down.nodes.single.online, isFalse);
      expect(down.guests.where((g) => g.isRunning), isEmpty);
      await expectLater(repo.nodeStatus('pve'), throwsA(isA<ProxmoxConnectionException>()));
      await Future<void>.delayed(const Duration(milliseconds: 150));
      final up = await repo.overview();
      expect(up.nodes.single.online, isTrue);
      expect(up.guests.where((g) => g.isRunning), isNotEmpty);
      expect(up.nodes.single.uptime, lessThan(const Duration(minutes: 1)));
    });
  });

  group('screens', () {
    testWidgets('the systems open the node page with system, network and updates', (tester) async {
      final container = await pumpApp(tester, prefs: {});
      await container.read(serversProvider.notifier).addDemo();
      await settle(tester);
      await tester.tap(find.text('Systems').last);
      await settle(tester);
      await tester.tap(find.byType(NodeCard));
      await settle(tester);
      expect(find.text('Proxmox VE'), findsOneWidget);
      expect(find.text('9.1.2'), findsOneWidget);
      await scrollTo(tester, find.text('vmbr1.30'));
      expect(find.textContaining('VLAN 30'), findsOneWidget);
      await scrollTo(tester, find.text('4 updates'));
      expect(find.text('4 updates'), findsOneWidget);
      await tester.tap(find.text('4 updates'));
      await settle(tester);
      expect(find.text('Updates · pve'), findsOneWidget);
      expect(find.text('proxmox-kernel-6.14'), findsOneWidget);
    });

    testWidgets('node reboot needs the typed node name', (tester) async {
      final container = await pumpApp(tester, prefs: {});
      await container.read(serversProvider.notifier).addDemo();
      await settle(tester);
      container.read(routerProvider).go(Routes.node('pve'));
      await settle(tester);
      await scrollTo(tester, find.text('Reboot node'));
      await tester.tap(find.text('Reboot node'));
      await settle(tester, steps: 6);
      expect(find.text('Restart pve?'), findsOneWidget);
      expect(find.textContaining('running instances are shut down'), findsOneWidget);
      final confirm = find.ancestor(
        of: find.text('Restart now'),
        matching: find.byWidgetPredicate((w) => w is FilledButton),
      );
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.enterText(find.byType(TextField).last, 'pve');
      await tester.pump();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await settle(tester, steps: 4);
      final o = await container.read(repositoryProvider).overview();
      expect(o.nodes.single.online, isFalse);
      // The demo runs on the real clock.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1300)));
      await tester.pump(const Duration(seconds: 5));
      await settle(tester, steps: 20);
      expect(find.text('Restarted'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('guest notes are edited with the config digest', (tester) async {
      final container = await pumpApp(tester, prefs: {});
      await container.read(serversProvider.notifier).addDemo();
      await settle(tester);
      container.read(routerProvider).go(Routes.instance(101));
      await settle(tester);
      await scrollTo(tester, find.byTooltip('Edit notes'));
      await tester.tap(find.byTooltip('Edit notes'));
      await settle(tester, steps: 6);
      await tester.enterText(find.byType(TextField).last, 'Reverse proxy for *.home.example');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await settle(tester);
      expect(find.text('Notes saved'), findsOneWidget);
      final repo = container.read(repositoryProvider);
      final cfg = await repo.editableConfig(GuestRef(node: 'pve', type: GuestType.lxc, vmid: 101));
      expect(cfg.raw['description'], 'Reverse proxy for *.home.example');
      // A stale digest is refused, not overwritten.
      await expectLater(
        repo.updateConfig(GuestRef(node: 'pve', type: GuestType.lxc, vmid: 101), {'description': 'x'}, digest: 'stale'),
        throwsA(isA<ProxmoxApiException>()),
      );
      container.invalidate(overviewProvider);
    });

    testWidgets('task center filters by result', (tester) async {
      final container = await pumpApp(tester, prefs: {});
      await container.read(serversProvider.notifier).addDemo();
      await settle(tester);
      container.read(routerProvider).go(Routes.tasksFor(node: 'pve'));
      await settle(tester);
      await tester.tap(find.text('Result'));
      await settle(tester, steps: 4);
      await tester.tap(find.text('Failed').last);
      await settle(tester, steps: 4);
      expect(find.text('Successful'), findsNothing);
      expect(find.textContaining('job errors'), findsWidgets);
    });
  });
}
