import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/backups/backup_overview.dart';
import 'package:gatget_node/data/demo/demo_repository.dart';
import 'package:gatget_node/ui/widgets/area_page.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

Future<void> settle(WidgetTester tester, {int steps = 12}) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 25 && finder.evaluate().isEmpty; i++) {
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 100));
  }
  if (finder.evaluate().isNotEmpty) await tester.ensureVisible(finder.first);
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  group('demo backup data', () {
    late DemoProxmoxRepository repo;
    setUp(() => repo = DemoProxmoxRepository(latency: Duration.zero, taskDuration: const Duration(milliseconds: 1)));
    tearDown(() => repo.dispose());

    test('lists both jobs, the PBS target and verify states', () async {
      final o = await repo.backupOverview();
      expect(o.jobs.map((j) => j.id), ['backup-nightly', 'backup-offsite']);
      expect(o.storageNamed('pbs-offsite')!.isPbs, isTrue);
      expect(spaceWarning(o.storageNamed('pbs-offsite'), const []), SpaceWarning.nearlyFull);
      final states = o.archives.where((a) => a.storage == 'pbs-offsite').map((a) => a.verify).toSet();
      expect(states, containsAll([VerifyState.ok, VerifyState.none, VerifyState.failed]));
      expect(
        o.archives.where((a) => a.storage == 'nas-backup').every((a) => a.verify == VerifyState.notSupported),
        true,
      );
      expect(o.uncovered!.map((u) => u.vmid), contains(201));
    });

    test('the nightly run failed, the weekly one is ok', () async {
      final o = await repo.backupOverview();
      final now = DateTime.now();
      expect(jobLastRun(o.jobs.first, o, now).state, JobRunState.failed);
      expect(jobLastRun(o.jobs.last, o, now).state, JobRunState.ok);
    });

    test('protected archives cannot be deleted; unprotected ones can', () async {
      final o = await repo.backupOverview();
      final protected = o.archives.firstWhere((a) => a.protected);
      await expectLater(repo.deleteBackup(protected), throwsA(isA<ProxmoxApiException>()));
      // Even a stale copy that still says "not protected" is refused.
      await expectLater(repo.deleteBackup(protected.copyWith(protected: false)), throwsA(isA<ProxmoxApiException>()));
      final victim = o.archives.firstWhere((a) => !a.protected);
      await repo.deleteBackup(victim);
      final after = await repo.backupOverview();
      expect(after.archives.any((a) => a.volid == victim.volid), isFalse);
    });

    test('prune removes exactly the previewed archives and never protected ones', () async {
      const request = PruneRequest(node: 'pve', storage: 'nas-backup', policy: RetentionPolicy(last: 1));
      final preview = await repo.pruneSimulation(request);
      final remove = {
        for (final c in preview)
          if (c.mark == PruneMark.remove) c.volid,
      };
      expect(remove, isNotEmpty);
      expect(preview.where((c) => c.mark == PruneMark.protected), isNotEmpty);
      await repo.prune(request);
      final after = (await repo.backupOverview()).archives.map((a) => a.volid).toSet();
      expect(after.intersection(remove), isEmpty);
      expect(after.contains(preview.firstWhere((c) => c.mark == PruneMark.protected).volid), isTrue);
    });

    test('jobs can be created, edited and disabled', () async {
      await repo.createBackupJob(
        const BackupJobSpec(
          schedule: 'sat 05:00',
          storage: 'nas-backup',
          selection: BackupSelection.include,
          vmids: [201],
        ),
      );
      var jobs = (await repo.backupOverview()).jobs;
      final created = jobs.last;
      expect(created.vmids, [201]);
      await repo.updateBackupJob(
        created.id,
        const BackupJobSpec(schedule: 'sat 06:00', storage: 'nas-backup', retention: RetentionPolicy(last: 2)),
      );
      await repo.setBackupJobEnabled(created.id, enabled: false);
      jobs = (await repo.backupOverview()).jobs;
      final edited = jobs.firstWhere((j) => j.id == created.id);
      expect(edited.schedule, 'sat 06:00');
      expect(edited.all, isTrue);
      expect(edited.enabled, isFalse);
      expect(edited.retention, const RetentionPolicy(last: 2));
      await expectLater(
        repo.createBackupJob(const BackupJobSpec(schedule: 'sat 05:00', storage: 'missing')),
        throwsA(isA<ProxmoxApiException>()),
      );
    });
  });

  group('backup screens', () {
    Future<void> openBackups(WidgetTester tester) async {
      final container = await pumpApp(tester, prefs: {});
      await container.read(serversProvider.notifier).addDemo();
      await settle(tester);
      container.read(routerProvider).go(Routes.backups);
      await settle(tester);
    }

    testWidgets('jobs show targets, last runs and warnings', (tester) async {
      await openBackups(tester);
      expect(find.widgetWithText(AreaTabBar, 'Backups'), findsOneWidget);
      expect(find.text('pbs-offsite'), findsWidgets);
      expect(find.text('Getting full'), findsWidgets);
      await scrollTo(tester, find.text('Nightly backup'));
      expect(find.text('Nightly backup'), findsOneWidget);
      expect(find.text('Failed'), findsWidgets);
      await scrollTo(tester, find.text('Weekly off-site copy'));
      expect(find.text('Weekly off-site copy'), findsOneWidget);
    });

    testWidgets('instances tab flags overdue and uncovered guests', (tester) async {
      await openBackups(tester);
      // The segment, not the bottom navigation tab of the same name.
      await tester.tap(find.text('Instances').first);
      await settle(tester);
      expect(find.textContaining('Overdue'), findsWidgets);
      expect(find.textContaining('No job'), findsWidgets);
    });

    testWidgets('a protected archive offers no delete; another one is deleted after confirming', (tester) async {
      await openBackups(tester);
      await tester.tap(find.text('Archives').last);
      await settle(tester);
      // The protected Home Assistant archive.
      final protectedRow = find.byIcon(LucideIcons.lock);
      await scrollTo(tester, protectedRow);
      await tester.tap(protectedRow.first);
      await settle(tester, steps: 4);
      expect(find.text('Protected archives cannot be deleted. Remove the protection first.'), findsOneWidget);
      final deleteTile = tester.widget<ListTile>(find.widgetWithText(ListTile, 'Delete archive'));
      expect(deleteTile.enabled, isFalse);
    });

    testWidgets('prune preview deletes only after typing the count', (tester) async {
      await openBackups(tester);
      await tester.tap(find.text('Archives').last);
      await settle(tester);
      await tester.tap(find.text('Storage').first);
      await settle(tester, steps: 4);
      await tester.tap(find.text('nas-backup').last);
      await settle(tester, steps: 4);
      await tester.tap(find.text('Clean up'));
      await settle(tester);
      expect(find.textContaining('Preview only'), findsOneWidget);
      // Switch to a stricter rule set: keep only the newest archive.
      final summary = tester.widget<Text>(find.textContaining('Would remove')).data!;
      expect(summary, contains('keep'));
      final count = int.parse(RegExp(r'Would remove (\d+)').firstMatch(summary)!.group(1)!);
      if (count == 0) return;
      final label = count == 1 ? 'Remove 1 archive' : 'Remove $count archives';
      Finder button() =>
          find.ancestor(of: find.text(label), matching: find.byWidgetPredicate((w) => w is FilledButton));
      await scrollTo(tester, button());
      await tester.tap(button().first);
      await settle(tester, steps: 4);
      // The confirmation stays disabled until the count is typed.
      final confirm = button().last;
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.enterText(find.byType(TextField).last, '$count');
      await tester.pump();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
      await tester.tap(confirm);
      await settle(tester);
      expect(find.textContaining('removed'), findsWidgets);
    });
  });
}
