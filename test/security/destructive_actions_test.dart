import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/data_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/features/dashboard/dashboard_page.dart';
import 'package:gatget_node/features/manage/clone_delete.dart';
import 'package:gatget_node/features/tasks/task_runner.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';
import '../widget/management_flows_test.dart' show settle;

void main() {
  group('Access', () {
    test('unknown is never reported as granted', () {
      const known = PermissionSet({Privilege.vmAllocate});
      expect(known.access(Privilege.vmAllocate), Access.granted);
      expect(known.access(Privilege.vmBackup), Access.denied);
      expect(known.has(Privilege.vmBackup), isFalse);

      expect(PermissionSet.unknown.access(Privilege.vmAllocate), Access.unknown);
      expect(PermissionSet.unknown.has(Privilege.vmAllocate), isTrue, reason: 'may be tried; the server decides');
      expect(PermissionSet.unknown.grants(Privilege.vmAllocate), isFalse);
      expect(PermissionSet.unknown.isKnown, isFalse);

      expect(PermissionSet.all.access(Privilege.sysModify), Access.granted);
    });

    test('combining: denied wins, then unknown', () {
      expect(Access.all([Access.granted, Access.unknown]), Access.unknown);
      expect(Access.all([Access.unknown, Access.denied]), Access.denied);
      expect(Access.all([Access.granted, Access.granted]), Access.granted);
      const known = PermissionSet({Privilege.vmAllocate});
      expect(known.accessAll([Privilege.vmAllocate, Privilege.vmBackup]), Access.denied);
    });
  });

  group('TaskOutcome', () {
    test('distinguishes ok, warnings, failed, unknown and running', () {
      expect(taskOutcome(running: true), TaskOutcome.running);
      expect(taskOutcome(running: false, exitStatus: 'OK'), TaskOutcome.ok);
      expect(taskOutcome(running: false, exitStatus: 'WARNINGS: 2'), TaskOutcome.warning);
      expect(taskOutcome(running: false, exitStatus: 'job errors'), TaskOutcome.failed);
      expect(taskOutcome(running: false, exitStatus: 'unexpected status'), TaskOutcome.failed);
      expect(taskOutcome(running: false), TaskOutcome.unknown);
      expect(taskOutcome(running: false, exitStatus: '  '), TaskOutcome.unknown);
      expect(TaskOutcome.warning.succeeded, isTrue);
      expect(TaskOutcome.unknown.succeeded, isFalse);
    });
  });

  group('runTask', () {
    Future<(BuildContext, WidgetRef, ProviderContainer)> app(WidgetTester tester) async {
      final container = await pumpApp(tester, prefs: {});
      await container.read(serversProvider.notifier).addDemo();
      await settle(tester);
      final element = tester.element(find.byType(DashboardPage));
      return (element as BuildContext, element as WidgetRef, container);
    }

    final demo = ServerProfile.demo.id;

    testWidgets('a double tap starts the action only once', (tester) async {
      final (context, ref, _) = await app(tester);
      var starts = 0;
      final gate = Completer<String?>();
      Future<String?> start(_) {
        starts++;
        return gate.future;
      }

      final first = runTask(
        context,
        ref,
        title: 'Delete',
        node: 'pve',
        vmid: 100,
        start: start,
        showProgress: false,
        serverId: demo,
      );
      final second = runTask(
        context,
        ref,
        title: 'Delete',
        node: 'pve',
        vmid: 100,
        start: start,
        showProgress: false,
        serverId: demo,
      );
      expect(await second, isFalse);
      gate.complete(null);
      expect(await first, isTrue);
      expect(starts, 1);
      await settle(tester);

      // Once finished, the same action may run again.
      expect(
        await runTask(
          context,
          ref,
          title: 'Delete',
          node: 'pve',
          vmid: 100,
          start: (_) async => null,
          showProgress: false,
          serverId: demo,
        ),
        isTrue,
      );
      await unmountApp(tester);
    });

    testWidgets('nothing is sent when the active server changed after confirming', (tester) async {
      final (context, ref, container) = await app(tester);
      var starts = 0;
      final ok = await runTask(
        context,
        ref,
        title: 'Rollback',
        node: 'pve',
        vmid: 100,
        serverId: 'another-server',
        start: (_) async {
          starts++;
          return null;
        },
      );
      await tester.pump();
      expect(ok, isFalse);
      expect(starts, 0);
      expect(find.text('The active server changed. Nothing was done.'), findsOneWidget);
      expect(activeServerId(ref), container.read(activeServerProvider)!.id);
      await unmountApp(tester);
    });
  });

  testWidgets('deleting re-reads the guest: a stale "stopped" is not trusted', (tester) async {
    final container = await pumpApp(tester, prefs: {});
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    final overview = await container.read(overviewProvider.future);
    final running = overview.value.guests.firstWhere((g) => g.state == GuestState.running && !g.template);
    final stale = Guest(ref: running.ref, name: running.name, state: GuestState.stopped);

    final element = tester.element(find.byType(DashboardPage));
    unawaited(confirmDeleteGuest(element, element as WidgetRef, stale));
    await settle(tester);
    expect(find.textContaining('Type'), findsNothing, reason: 'no confirmation for a running guest');
    expect(find.textContaining('Only stopped instances can be deleted'), findsOneWidget);
    await unmountApp(tester);
  });
}
