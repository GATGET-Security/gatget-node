import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/file_browser.dart';
import 'package:gatget_node/app/file_clipboard.dart';
import 'package:gatget_node/app/file_home.dart';
import 'package:gatget_node/app/file_tabs.dart';
import 'package:gatget_node/app/file_transfers.dart';
import 'package:gatget_node/app/recent_files.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/features/files/add_connection.dart';
import 'package:gatget_node/features/files/archive_sheets.dart';
import 'package:gatget_node/features/files/file_sheets.dart';
import 'package:gatget_node/features/files/places.dart';
import 'package:gatget_node/features/files/space_page.dart';
import 'package:gatget_node/features/files/transfers.dart';
import 'package:gatget_node/features/files/trash_page.dart';
import 'package:gatget_node/ui/widgets/app_sheet.dart';
import 'package:material_ui/material_ui.dart';

import 'layout.dart';

/// The file manager in every state.
Future<void> checkFilesLayout(WidgetTester tester, LayoutConfig c) async {
  final files = DemoFiles(latency: Duration.zero, bytesPerSecond: 0);
  await checkLayout(tester, c, overrides: [demoFilesProvider.overrideWithValue(files)], (w) async {
    final l = w.l;
    final id = SshHost.demoHost.id;
    final app = w.app;
    FileBrowser browser() => app.read(fileBrowserProvider((host: id, tab: 0)).notifier);
    BrowserState state() => app.read(fileBrowserProvider((host: id, tab: 0)));
    BuildContext context() => tester.element(find.byType(Scaffold).last);

    /// The page on top goes.
    Future<void> closeTop() async {
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await w.settle(steps: 4);
    }

    /// Whatever is open above the page goes.
    Future<void> close() async {
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav.popUntil((r) => r is! PopupRoute);
      await w.settle(steps: 4);
    }

    w.router.go(Routes.terminal);
    await w.scrollThrough('terminal with files');
    unawaited(w.router.push(Routes.filesAbove(id)));
    await w.settle();
    w.screen = 'host key';
    await tester.tap(find.byType(FilledButton).last);
    await w.scrollThrough('files');
    await app.read(fileFavoritesProvider(id).notifier).toggle('/var/lib/vz/template/iso');
    unawaited(browser().open('/var/lib/vz/template/iso'));
    await w.scrollThrough('long names, favorites');

    final file = state().files!.first;
    for (final (name, show) in <(String, Future<void> Function())>[
      ('details', () => showFileSheet(context(), file, tabs: true)),
      ('view', () => showFileViewSheet(context())),
      ('permissions', () => showPermissionsSheet(context(), file)),
      ('versions', () => showVersionsSheet(context(), file.name, [file])),
      (
        'conflict',
        () => askConflict(
          context(),
          host: SshHost.demoHost,
          directory: '/opt',
          names: [file.name, 'x'],
          overwrite: Overwriting.possible,
        ),
      ),
      (
        'too large',
        () => askConflict(
          context(),
          host: SshHost.demoHost,
          directory: '/opt',
          names: [file.name],
          overwrite: Overwriting.tooLarge,
        ),
      ),
      ('copies', () => askCopyAccess(context())),
      ('name', () => askFileName(context(), title: l.fmRenameTitle(file.name), action: l.fmRename)),
    ]) {
      w.screen = name;
      unawaited(show());
      await w.settle();
      await close();
    }

    w.screen = 'selection';
    browser().toggle(file);
    await w.settle(steps: 3);
    w.screen = 'clipboard';
    browser().take([file], move: true);
    await w.settle(steps: 3);
    app.read(fileClipboardProvider.notifier).clear();

    w.screen = 'search';
    unawaited(browser().open('/opt'));
    await w.settle(steps: 3);
    await tester.tap(find.byTooltip(l.fmSearch));
    await w.settle(steps: 3);
    browser().filter('settings');
    unawaited(browser().searchBelow());
    await w.settle();
    await tester.tap(find.byTooltip(l.fmSearch));
    await w.settle(steps: 3);

    w.screen = 'delete';
    await tester.tap(find.byTooltip(l.fmActionsFor('homepage')));
    await w.settle();
    final entries = find.descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text(l.delete), 100, scrollable: entries);
    await w.settle(steps: 2);
    await tester.tap(find.text(l.delete));
    await w.scrollThrough('delete');
    await close();

    w.screen = 'trash';
    final there = await files.open();
    final ops = FileOperations(there);
    await Trash(ops).put(await there.stat('/var/log/pveam.log'));
    unawaited(openTrashPage(context(), SshHost.demoHost));
    await w.scrollThrough('trash');
    await closeTop();
    unawaited(openSpacePage(context(), SshHost.demoHost, '/'));
    await w.scrollThrough('space');
    await closeTop();
    final archive = await there.stat('/opt/homepage-before-update.tar.gz');
    final listing = (await tester.runAsync(() => ArchiveReader(there, archive, ArchiveFormat.tarGz).list()))!;
    unawaited(
      showExtractPage(
        context(),
        archive.name,
        listing,
        directory: '/opt',
        folder: 'homepage-before-update',
        host: SshHost.demoHost,
      ),
    );
    await w.scrollThrough('unpack');
    await closeTop();
    unawaited(showCompressSheet(context(), [archive, file], taken: {'homepage.zip'}));
    await w.scrollThrough('pack');
    await close();
    unawaited(askDelete(context(), l.fmDeleteTitle(file.name), SshHost.demoHost));
    await w.scrollThrough('trash or for good');
    await close();
    unawaited(showPlacesSheet(context(), SshHost.demoHost));
    await w.scrollThrough('quick access');
    await close();
    unawaited(showPlacesEditor(context(), SshHost.demoHost));
    await w.scrollThrough('own places');
    await closeTop();
    unawaited(
      askCrossCopy(
        context(),
        FileClipboard(SshHost.demoGuestHost, [file, archive], move: true),
        SshHost.demoHost,
        '/var/lib/vz/template/iso',
      ),
    );
    await w.scrollThrough('to another system');
    await close();

    w.screen = 'editor';
    unawaited(browser().open('/etc'));
    await w.settle(steps: 4);
    await tester.scrollUntilVisible(find.text('fstab'), 100, scrollable: find.byType(Scrollable).last);
    await w.settle(steps: 2);
    await tester.tap(find.text('fstab'));
    await w.settle();
    if (c.size.width < 380) {
      await tester.tap(find.byTooltip(l.more));
      await w.settle();
      await tester.tap(find.textContaining(l.fmFind).last);
    } else {
      await tester.tap(find.byTooltip(l.fmFind));
    }
    await w.settle();
    await tester.enterText(find.byType(TextField).first, 'e');
    await w.settle(steps: 3);
    await tester.tap(find.byTooltip(l.close));
    await w.settle();
    await tester.enterText(find.byType(TextField), 'x' * 400);
    await w.settle(steps: 3);
    files.breaksAfter = 0;
    await tester.tap(find.byTooltip(l.save));
    await w.scrollThrough('changes');
    await tester.tap(find.widgetWithText(FilledButton, l.save));
    await w.settle();
    files.repair();
    w.screen = 'unsaved';
    await tester.binding.handlePopRoute();
    await w.settle();
    await tester.tap(find.text(l.fmDiscard));
    await w.settle();

    w.screen = 'transfers';
    files.breaksAfter = 0;
    final transfers = app.read(fileTransfersProvider.notifier);
    for (final f in await app.read(deviceFilesProvider).pickFiles()) {
      transfers.upload(SshHost.demoHost, f, '/tmp/${f.name}');
    }
    for (final seconds in [1, 4, 10, 1]) {
      await tester.pump(Duration(seconds: seconds));
    }
    await w.settle();
    await tester.tap(find.byType(TransferBar));
    await w.scrollThrough('transfers');
    await close();

    // On the first page of the tab too, together with everything else.
    await w.closePushed();
    await app.read(recentFilesProvider.notifier).opened(id, '/var/lib/vz/template/iso/${file.name}');
    await w.visit(Routes.files, 'files home');
    // Everything that is folded up at first.
    for (final group in ['recent', 'places', 'rest']) {
      app.read(fileHomeProvider.notifier).toggleGroup(group);
    }
    await w.visit(Routes.files, 'files home, unfolded');
    await w.visit(Routes.filesOf(id, path: '/etc'), 'files in the tab');
    app.read(fileTabsProvider.notifier).open(id, path: '/var/lib/vz/template/iso', fresh: true);
    await w.scrollThrough('two tabs');
    await tester.tap(find.byTooltip(l.more));
    await w.scrollThrough('menu of the files');
    await close();
    await app.read(fileViewProvider.notifier).set(const FileView(rights: true));
    await w.scrollThrough('with permissions');
    await w.visit(Routes.files, 'files home with tabs');
    await tester.tap(find.byTooltip(l.fmHomeSearch));
    await w.scrollThrough('search for systems');
    await tester.tap(find.byTooltip(l.fmHomeSearch));
    unawaited(
      showAppSheet<void>(context: context(), showDragHandle: true, builder: (_) => const ConnectionKindSheet()),
    );
    await w.scrollThrough('what to connect to');
    // The first of them may have scrolled away.
    tester
        .state<ScrollableState>(
          find.descendant(of: find.byType(ConnectionKindSheet), matching: find.byType(Scrollable)),
        )
        .position
        .jumpTo(0);
    await tester.pump();
    await tester.tap(find.text(l.shKindProxmox));
    await w.scrollThrough('which system');
    await close();
    await app.read(recentFilesProvider.notifier).setEnabled(enabled: false);
    await app.read(fileFavoritesProvider(id).notifier).toggle('/var/lib/vz/template/iso');
    await w.visit(Routes.files, 'files home, empty');
    unawaited(w.router.push(Routes.filesAbove(id)));
    await w.settle();

    w.screen = 'broken';
    unawaited(browser().open('/etc/network'));
    await w.settle();
    files.repair();
    await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    for (final kind in FileFailure.values) {
      w.screen = 'error ${kind.name}';
      expect(RemoteFsException(kind, '/x').toString(), isNot(contains('null')));
    }
    await w.closePushed();
    // Transfers that wait for their next attempt.
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 10));
  });
}
