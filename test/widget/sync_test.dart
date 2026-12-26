import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/file_connections.dart';
import 'package:gatget_node/app/share_providers.dart';
import 'package:gatget_node/app/sync_providers.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/core/sync/sync.dart';
import 'package:gatget_node/data/sync/sync_pair.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/features/provisioning/form_widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';
import 'backup_flows_test.dart' show settle;

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f.last);
  await settle(tester, steps: 2);
  await tester.tap(f.last);
  await settle(tester);
}

/// Until nothing is compared or copied any more.
Future<void> _done(WidgetTester tester, ProviderContainer app) async {
  for (var i = 0; i < 100 && app.read(syncProvider).values.any((v) => v.isBusy); i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await settle(tester);
}

Future<void> _show(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find.descendant(of: find.byType(ListView).last, matching: find.byType(Scrollable)).first,
  );
  await settle(tester, steps: 2);
}

/// The demo, without its delays.
Future<ProviderContainer> _demo(WidgetTester tester) async {
  final files = {
    for (final h in DemoShares.hosts) h.id: DemoFiles.share(h.kind, latency: Duration.zero, bytesPerSecond: 0),
  };
  final app = await pumpApp(
    tester,
    prefs: {'settings': '{"lang":"en","refresh":0}'},
    overrides: [demoShareFilesProvider.overrideWith((_, id) => files[id]!)],
  );
  await app.read(serversProvider.notifier).addDemo();
  await settle(tester);
  return app;
}

void main() {
  testWidgets('two folders: preview, run, conflict and history', (tester) async {
    final app = await _demo(tester);
    await _tap(tester, find.text('Data'));
    await _tap(tester, find.text('Sync'));
    expect(find.text('Notes to the NAS'), findsOneWidget);
    expect(find.textContaining('Not synchronised yet'), findsNWidgets(2));

    // The first time everything is shown before anything happens.
    await _tap(tester, find.byTooltip('Synchronise Notes'));
    await _done(tester, app);
    expect(find.text('Synchronise'), findsOneWidget);
    expect(find.textContaining('new file to GATGET'), findsOneWidget);
    expect(find.text('1 conflict'), findsWidgets);
    expect(app.read(syncRunsProvider('demo-notes')).value, isEmpty);
    await _show(tester, find.text('Both'));
    await _tap(tester, find.text('Both'));
    await _tap(tester, find.text('Synchronise'));
    await _done(tester, app);
    final run = app.read(syncRunsProvider('demo-notes')).value!.single;
    expect((run.stop, run.report!.open, run.isGood), (null, 0, true));
    final connections = app.read(fileConnectionsProvider);
    final phone = await connections.open('demo-phone', prompter: null);
    final cloud = await connections.open('demo-cloud', prompter: null);
    Future<List<String>> names(RemoteFs fs) async => [for (final f in await fs.list('/Notes')) f.name]..sort();
    expect(await names(phone), await names(cloud));
    expect(await names(phone), contains(startsWith('shopping (conflict ')));
    await unmountApp(tester);
  });

  testWidgets('a pair is set up with two folders that are not in each other', (tester) async {
    final app = await _demo(tester);
    await _tap(tester, find.text('Data'));
    await _tap(tester, find.text('Sync'));
    await _tap(tester, find.byTooltip('New sync'));
    FilledButton save() => tester.widget(find.widgetWithText(FilledButton, 'Save'));
    expect(save().onPressed, isNull);

    await _tap(tester, find.widgetWithText(PickerField, 'First folder'));
    await _tap(tester, find.text('NAS'));
    // The list of the shares is no folder.
    expect(find.text('Choose a folder, not everything there is.'), findsOneWidget);
    await _tap(tester, find.text('Documents'));
    await _tap(tester, find.text('Use this folder'));
    await _tap(tester, find.widgetWithText(PickerField, 'Second folder'));
    await _tap(tester, find.text('NAS'));
    await _tap(tester, find.text('Documents'));
    await _tap(tester, find.text('Notes'));
    await _tap(tester, find.text('Use this folder'));
    expect(find.textContaining('lies inside the other'), findsOneWidget);
    expect(save().onPressed, isNull);
    await _tap(tester, find.widgetWithText(PickerField, 'Second folder'));
    await _tap(tester, find.text('Nextcloud'));
    await _tap(tester, find.text('Use this folder'));
    await _tap(tester, find.text('Both ways'));
    await _show(tester, find.widgetWithText(PickerField, 'Only when I tap'));
    await _tap(tester, find.widgetWithText(PickerField, 'Only when I tap'));
    await _tap(tester, find.text('Every 6 hours'));
    await _tap(tester, find.text('Save'));
    await _done(tester, app);
    final pair = app.read(syncPairsProvider).last;
    expect((pair.name, pair.left.path, pair.right.path), ('Documents', '/Documents', '/'));
    expect(pair.rules.direction, SyncDirection.both);
    expect(pair.rules.deletion, SyncDeletion.never);
    expect(pair.schedule.every, const Duration(hours: 6));
    expect(app.read(syncProvider)[pair.id]?.phase, SyncPhase.ready);
    await unmountApp(tester);
  });

  test('when a pair is due', () {
    final now = DateTime(2026, 5, 1, 12);
    SyncRun run(Duration ago, [SyncStop? stop]) => SyncRun(at: now.subtract(ago), scheduled: true, stop: stop);
    const day = Duration(days: 1);
    expect(SyncController.isDue(const [], day, now), isTrue);
    expect(SyncController.isDue([run(const Duration(hours: 20))], day, now), isFalse);
    expect(SyncController.isDue([run(day)], day, now), isTrue);
    expect(SyncController.isDue([run(const Duration(minutes: 20), SyncStop.offline)], day, now), isTrue);
    expect(SyncController.isDue([run(const Duration(minutes: 5), SyncStop.offline)], day, now), isFalse);
  });
}
