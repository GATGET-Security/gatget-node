import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/share_providers.dart';
import 'package:gatget_node/app/sync_providers.dart';
import 'package:gatget_node/core/sync/sync.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/data/sync/sync_pair.dart';
import 'package:gatget_node/features/files/add_connection.dart';
import 'package:gatget_node/features/files/share_page.dart';
import 'package:gatget_node/features/sync/folder_picker_page.dart';
import 'package:gatget_node/features/sync/sync_editor_page.dart';
import 'package:gatget_node/features/sync/sync_page.dart';
import 'package:gatget_node/ui/widgets/app_sheet.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'layout.dart';

/// The synchronisation and the pages of the connections in every state.
Future<void> checkSyncLayout(WidgetTester tester, LayoutConfig c) async {
  final demos = {
    for (final h in DemoShares.hosts) h.id: DemoFiles.share(h.kind, latency: Duration.zero, bytesPerSecond: 0),
  };
  await checkLayout(tester, c, overrides: [demoShareFilesProvider.overrideWith((_, id) => demos[id]!)], (w) async {
    final app = w.app, l = w.l;
    BuildContext context() => tester.element(find.byType(Scaffold).last);
    Future<void> closeTop() async {
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await w.settle(steps: 4);
    }

    final files = app.read(syncFilesProvider);
    for (final stop in [SyncStop.trust, null]) {
      await files.addRun(
        'demo-notes',
        SyncRun(
          at: DateTime.now(),
          scheduled: true,
          stop: stop,
          report: SyncReport()
            ..toRight = 1234
            ..toLeft = 99
            ..deleted = 12
            ..open = 2
            ..bytes = 1 << 32
            ..trouble.addAll([
              for (final t in SyncTrouble.values) (path: 'a/very long/name of ${t.name}.txt', what: t),
            ]),
        ),
      );
    }
    app.invalidate(syncRunsProvider('demo-notes'));
    await w.visit(Routes.sync, 'pairs');
    openSyncPage(context(), 'demo-notes', compare: true);
    await w.settle(steps: 20);
    w.screen = 'preview';
    expect(find.text(l.syNow), findsOneWidget);
    for (var i = 0; i < 12; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300), warnIfMissed: false);
      await w.settle(steps: 1);
      final closed = find.byIcon(LucideIcons.chevronDown);
      if (closed.hitTestable().evaluate().isNotEmpty) await tester.tap(closed.hitTestable().first);
    }
    await closeTop();

    unawaited(openSyncEditor(context()));
    await w.scrollThrough('new pair');
    await closeTop();
    final pair = app.read(syncPairsProvider).first;
    unawaited(
      openSyncEditor(
        context(),
        pair: pair.copyWith(schedule: const SyncSchedule(every: Duration(minutes: 30))),
      ),
    );
    await w.scrollThrough('edit pair');
    await closeTop();
    final cloud = DemoShares.hosts.firstWhere((h) => h.kind == FileHostKind.webdav);
    unawaited(
      Navigator.of(
        context(),
        rootNavigator: true,
      ).push(MaterialPageRoute<void>(builder: (_) => FolderPickerPage(host: cloud))),
    );
    await w.scrollThrough('folder');
    await closeTop();

    unawaited(
      showAppSheet<void>(context: context(), isScrollControlled: true, builder: (_) => const ConnectionKindSheet()),
    );
    await w.scrollThrough('kinds');
    await closeTop();
    for (final kind in [FileHostKind.smb, FileHostKind.webdav]) {
      unawaited(openSharePage(context(), kind: kind));
      await w.scrollThrough('new ${kind.name}');
      await closeTop();
    }
  });
}
