import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/file_browser.dart';
import 'package:gatget_node/app/file_clipboard.dart';
import 'package:gatget_node/app/file_tabs.dart';
import 'package:gatget_node/app/file_transfers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/features/files/files_home_page.dart';
import 'package:gatget_node/features/files/files_page.dart';
import 'package:gatget_node/features/files/open_system.dart';
import 'package:gatget_node/features/files/picture_page.dart';
import 'package:gatget_node/features/files/space_page.dart';
import 'package:gatget_node/features/files/system_list.dart';
import 'package:gatget_node/features/files/trash_page.dart';
import 'package:gatget_node/features/terminal/terminal_sessions.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';
import 'backup_flows_test.dart' show settle;

final _node = SshHost.demoHost;
final _guest = SshHost.demoGuestHost;

typedef _App = ({ProviderContainer app, DemoFiles node, DemoFiles guest});

/// The file manager of the demo at [path].
Future<_App> _open(WidgetTester tester, String path, {SshHost? host, Size size = const Size(400, 860)}) async {
  final node = DemoFiles(latency: Duration.zero, bytesPerSecond: 0);
  final guest = DemoFiles.guest(latency: Duration.zero, bytesPerSecond: 0);
  final app = await pumpApp(
    tester,
    size: size,
    prefs: {'settings': '{"lang":"en","refresh":0}'},
    overrides: [demoFilesProvider.overrideWithValue(node), demoGuestFilesProvider.overrideWithValue(guest)],
  );
  await app.read(serversProvider.notifier).addDemo();
  await settle(tester);
  app.read(routerProvider).go(Routes.filesOf((host ?? _node).id, path: path));
  await settle(tester);
  await _trust(tester);
  return (app: app, node: node, guest: guest);
}

Future<void> _trust(WidgetTester tester) async {
  if (find.byType(AlertDialog).evaluate().isEmpty) return;
  await tester.tap(find.byType(FilledButton).last);
  await settle(tester);
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f.last);
  await settle(tester, steps: 2);
  await tester.tap(f.last);
  await settle(tester);
}

Future<void> _menu(WidgetTester tester, String name, String entry) async {
  await _tap(tester, find.byTooltip('Actions for $name'));
  final entries = find.descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable)).first;
  await tester.scrollUntilVisible(find.text(entry), 100, scrollable: entries);
  await _tap(tester, find.text(entry));
}

/// Until the transfers are through. Streams of archives end outside of the
/// simulated time.
Future<void> _transfers(WidgetTester tester, ProviderContainer app) async {
  for (var i = 0; i < 60 && app.read(fileTransfersProvider).any((t) => !t.status.isOver); i++) {
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
  expect(app.read(fileTransfersProvider).map((t) => (t.status, t.error)), everyElement((TransferStatus.done, null)));
  await settle(tester);
}

Future<Set<String>> _names(DemoFiles files, String path) async => {
  for (final f in await (await files.open()).list(path)) f.name,
};

Future<String> _text(DemoFiles files, String path) async =>
    utf8.decode((await FileOperations(await files.open()).openText(path)).bytes);

void main() {
  testWidgets('from one system to another: both are named, and the original stays', (tester) async {
    final t = await _open(tester, '/opt');
    await _menu(tester, 'homepage', 'Copy to …');
    expect(t.app.read(fileClipboardProvider)!.host.id, _node.id);
    t.app.read(routerProvider).go(Routes.filesOf(_guest.id, path: '/srv/media'));
    await settle(tester);
    await _trust(tester);
    await _tap(tester, find.text('Copy to ${_guest.displayName}'));
    expect(find.text('Copy to another system'), findsOneWidget);
    expect(find.descendant(of: find.byType(BottomSheet), matching: find.text(_node.displayName)), findsOneWidget);
    expect(find.descendant(of: find.byType(BottomSheet), matching: find.text(_guest.displayName)), findsOneWidget);
    await _tap(tester, find.text('Copy to ${_guest.displayName}'));
    await _transfers(tester, t.app);
    expect(await _names(t.guest, '/srv/media/homepage'), {'compose.yaml', '.env', 'config'});
    expect((await (await t.guest.open()).stat('/srv/media/homepage')).octal, '0700', reason: 'private at first');
    expect(await _names(t.node, '/opt'), contains('homepage'));
    expect(t.app.read(fileTransfersProvider).single.verified, isTrue);
    await unmountApp(tester);
  });

  testWidgets('moving between systems is not offered, only a copy', (tester) async {
    final t = await _open(tester, '/opt');
    await _menu(tester, 'homepage', 'Move to …');
    t.app.read(routerProvider).go(Routes.filesOf(_guest.id, path: '/tmp'));
    await settle(tester);
    await _trust(tester);
    expect(find.text('Move here'), findsNothing);
    await _tap(tester, find.text('Copy to ${_guest.displayName}'));
    expect(find.textContaining('The original stays'), findsOneWidget);
    await _tap(tester, find.text('Copy to ${_guest.displayName}'));
    await _transfers(tester, t.app);
    expect(await _names(t.node, '/opt'), contains('homepage'));
    await unmountApp(tester);
  });

  testWidgets('tabs keep their place, their scroll position and their selection', (tester) async {
    final t = await _open(tester, '/etc');
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -150));
    await settle(tester);
    double offset() => tester.state<ScrollableState>(find.byType(Scrollable).last).position.pixels;
    final before = offset();
    final browser = t.app.read(fileBrowserProvider(t.app.read(fileTabsProvider).current!.at).notifier);
    browser.toggle(t.app.read(fileBrowserProvider(t.app.read(fileTabsProvider).current!.at)).files!.first);
    await settle(tester);

    t.app.read(routerProvider).go(Routes.filesOf(_guest.id, path: '/srv/media'));
    await settle(tester);
    await _trust(tester);
    expect(t.app.read(fileTabsProvider).all, hasLength(2));
    expect(find.text('holiday.mp4'), findsOneWidget);
    await _tap(tester, find.byTooltip('etc on ${_node.displayName}'));
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.text('holiday.mp4'), findsNothing);
    expect(offset(), closeTo(before, 1));

    // Closing one leads to the other, closing the last one to the start page.
    await _tap(tester, find.byTooltip('Close tab etc'));
    expect(find.text('holiday.mp4'), findsOneWidget);
    t.app.read(fileTabsProvider.notifier).close(t.app.read(fileTabsProvider).current!.id);
    await settle(tester);
    expect(find.byType(FilesHomePage), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('the menu stays at the top right, with a new tab first, whatever is open', (tester) async {
    final t = await _open(tester, '/etc', size: const Size(400, 860));
    final tabs = t.app.read(fileTabsProvider.notifier);
    Offset? place;
    for (final n in [1, 2, 6]) {
      while (t.app.read(fileTabsProvider).all.length < n) {
        final host = t.app.read(fileTabsProvider).all.length.isOdd ? _guest : _node;
        tabs.open(host.id, path: '/', fresh: true);
        await settle(tester);
        await _trust(tester);
      }
      expect(find.byTooltip('More'), findsOneWidget);
      final at = tester.getCenter(find.byTooltip('More'));
      expect(at, place ?? at, reason: '$n tabs');
      place = at;
      expect(at.dx, greaterThan(360));
      expect(at.dy, lessThan(56));
      expect(find.byTooltip('New tab'), findsNothing, reason: 'only in the menu');
      expect(find.byType(FloatingActionButton), findsOneWidget);
      await _tap(tester, find.byTooltip('More'));
      final first = tester.widget<PopupMenuItem<void>>(find.byWidgetPredicate((w) => w is PopupMenuItem<void>).first);
      expect(find.descendant(of: find.byWidget(first), matching: find.text('New tab')), findsOneWidget);
      for (final entry in [
        'View',
        'Refresh',
        'Go to path',
        'Copy path',
        'Terminal in this folder',
        'What takes the space?',
        'Trash',
        'Transfers',
      ]) {
        expect(find.text(entry), findsOneWidget, reason: entry);
      }
      await systemBack(tester);
      await settle(tester);
    }
    // The same folder on two systems: both say where they are.
    expect(find.byTooltip('/ on ${_guest.displayName}'), findsWidgets);
    expect(find.byTooltip('/ on ${_node.displayName}'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('a system opens where it was left, not once more', (tester) async {
    final t = await _open(tester, '/etc');
    final app = t.app;
    app.read(routerProvider).go(Routes.filesOf(_node.id, path: '/opt'));
    await settle(tester);
    app.read(routerProvider).go(Routes.filesOf(_guest.id, path: '/srv'));
    await settle(tester);
    await _trust(tester);
    final before = app.read(fileTabsProvider).all;
    app.read(routerProvider).go(Routes.files);
    await settle(tester);
    expect(find.textContaining(' · 1 tab'), findsWidgets);
    await _tap(tester, find.widgetWithText(SystemRow, 'pve'));
    final now = app.read(fileTabsProvider);
    expect(now.all, before);
    expect(app.read(fileBrowserProvider(now.current!.at)).path, '/opt');
    await unmountApp(tester);
  });

  testWidgets('two directories next to each other where there is room', (tester) async {
    final t = await _open(tester, '/etc', size: const Size(1100, 700));
    await _tap(tester, find.byTooltip('More'));
    await _tap(tester, find.text('Two windows'));
    expect(find.byType(FilePane), findsNWidgets(2));
    final tabs = t.app.read(fileTabsProvider);
    expect(tabs.all.map((x) => x.hostId), everyElement(_node.id));
    // One menu and one way back for both, about the side in use.
    expect(find.byTooltip('More'), findsOneWidget);
    expect(find.byType(FilesBackButton), findsOneWidget);
    await _tap(tester, find.byTooltip('More'));
    await _tap(tester, find.text('One window'));
    expect(find.byType(FilePane), findsOneWidget);
    await _tap(tester, find.byTooltip('More'));
    await _tap(tester, find.text('Two windows'));
    tester.view.physicalSize = const Size(400, 860) * tester.view.devicePixelRatio;
    await settle(tester);
    expect(find.byType(FilePane), findsOneWidget);
    expect(t.app.read(fileTabsProvider).all, hasLength(2), reason: 'both stay open');
    await unmountApp(tester);
  });

  testWidgets('into the trash, back again, and for good only when asked', (tester) async {
    final t = await _open(tester, '/opt');
    await _menu(tester, 'homepage', 'Delete');
    await _tap(tester, find.text('Move to trash'));
    expect(await _names(t.node, '/opt'), isNot(contains('homepage')));
    await _tap(tester, find.byTooltip('More'));
    await _tap(tester, find.text('Trash'));
    expect(find.byType(TrashPage), findsOneWidget);
    expect(find.textContaining('from /opt'), findsOneWidget);
    await _tap(tester, find.byTooltip('Actions for homepage'));
    await _tap(tester, find.text('Restore'));
    expect(await _names(t.node, '/opt'), contains('homepage'));
    expect(await _text(t.node, '/opt/homepage/config/settings.yaml'), contains('theme: dark'));
    expect(find.text('The trash is empty'), findsOneWidget);
    await systemBack(tester);
    await settle(tester);

    await _menu(tester, 'homepage-before-update.tar.gz', 'Delete');
    await _tap(tester, find.text('Move to trash'));
    await _tap(tester, find.byTooltip('More'));
    await _tap(tester, find.text('Trash'));
    await _tap(tester, find.text('Empty trash'));
    expect(find.text('Empty the trash?'), findsOneWidget);
    await _tap(tester, find.text('Cancel'));
    expect(find.textContaining('homepage-before-update'), findsOneWidget);
    await _tap(tester, find.text('Empty trash'));
    await _tap(tester, find.text('Delete permanently'));
    expect(find.text('The trash is empty'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('for good out of the trash: with numbers, and exactly what was counted', (tester) async {
    final t = await _open(tester, '/opt');
    final fs = await t.node.open();
    final ops = FileOperations(fs);
    await fs.makeDirectory('/opt/many');
    for (var i = 0; i < 120; i++) {
      await ops.createText('/opt/many/$i', utf8.encode('x' * 100));
    }
    await Trash(ops).put(await fs.stat('/opt/many', followLinks: false));
    await _tap(tester, find.byTooltip('More'));
    await _tap(tester, find.text('Trash'));
    await _tap(tester, find.text('Empty trash'));
    expect(find.textContaining('120 files in 1 folder'), findsOneWidget);
    expect(find.textContaining('${_node.displayName} · ${_node.address}'), findsOneWidget);
    await tester.ensureVisible(find.text('Delete permanently').last);
    await tester.tap(find.text('Delete permanently').last, warnIfMissed: false);
    await settle(tester);
    expect(await Trash(ops).list(), hasLength(1), reason: 'the number was not typed');
    await tester.enterText(find.byType(TextField).last, '121');
    await settle(tester);
    await _tap(tester, find.text('Delete permanently'));
    expect(await Trash(ops).list(), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('replacing a file once more takes a new yes', (tester) async {
    final t = await _open(tester, '/etc');
    final fs = await t.node.open();
    final transfers = t.app.read(fileTransfersProvider.notifier);
    t.node.breaksAfter = 6;
    transfers.copy(_node, await fs.stat('/etc/hosts'), '/etc/motd', overwrite: true);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    t.node.repair();
    await transfers.cancel(t.app.read(fileTransfersProvider).single);
    await settle(tester);
    // Somebody writes something new into it.
    final now = await t.node.open();
    await now.removeFile('/etc/motd');
    await FileOperations(now).createText('/etc/motd', utf8.encode('new'));
    t.app.read(routerProvider).go(Routes.files);
    await settle(tester);
    await _tap(tester, find.byTooltip('Transfer motd again'));
    expect(find.text('Overwrite motd?'), findsOneWidget);
    await _tap(tester, find.text('Cancel'));
    expect(await _text(t.node, '/etc/motd'), 'new');
    await _tap(tester, find.byTooltip('Transfer motd again'));
    await _tap(tester, find.text('Overwrite 1 file'));
    await _transfers(tester, t.app);
    expect(await _text(t.node, '/etc/motd'), await _text(t.node, '/etc/hosts'));
    await unmountApp(tester);
  });

  testWidgets('a move that stops halfway keeps the rest at hand', (tester) async {
    final t = await _open(tester, '/tmp');
    final fs = await t.node.open();
    final ops = FileOperations(fs);
    await fs.makeDirectory('/srv/in');
    for (final n in ['a', 'b', 'c']) {
      await ops.createText('/srv/in/$n', utf8.encode(n));
    }
    final files = await fs.list('/srv/in');
    t.app.read(fileClipboardProvider.notifier).take(_node, files, move: true);
    await settle(tester);
    // Somebody else took the second one away.
    await fs.removeFile('/srv/in/b');
    await _tap(tester, find.text('Move here'));
    expect(await _names(t.node, '/tmp'), {'a'});
    expect(await _names(t.node, '/srv/in'), {'c'});
    expect(t.app.read(fileClipboardProvider)!.files.map((f) => f.name), ['b', 'c']);
    await unmountApp(tester);
  });

  testWidgets('what takes the space, and from there to the folder', (tester) async {
    final t = await _open(tester, '/');
    await _tap(tester, find.byTooltip('More'));
    await _tap(tester, find.text('What takes the space?'));
    await settle(tester, steps: 20);
    expect(find.byType(SpacePage), findsOneWidget);
    // Shares, other disks and what the kernel makes up do not count.
    await tester.scrollUntilVisible(find.text('Not counted'), 200, scrollable: find.byType(Scrollable).last);
    await tester.scrollUntilVisible(find.textContaining('/mnt/backup'), 100, scrollable: find.byType(Scrollable).last);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 3000));
    await settle(tester);
    await _tap(tester, find.text('Largest files'));
    await tester.scrollUntilVisible(
      find.textContaining('debian-13.2.0'),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await _tap(tester, find.textContaining('debian-13.2.0'));
    expect(find.byType(SpacePage), findsNothing);
    final at = t.app.read(fileTabsProvider).current!.at;
    expect(t.app.read(fileBrowserProvider(at)).path, '/var/lib/vz/template/iso');
    await unmountApp(tester);
  });

  testWidgets('an archive shows what is in it before it is unpacked', (tester) async {
    final t = await _open(tester, '/opt');
    await _menu(tester, 'homepage-before-update.tar.gz', 'Unpack');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await settle(tester);
    expect(find.textContaining('homepage/config/settings.yaml'), findsOneWidget);
    expect(find.textContaining('2 files'), findsOneWidget);
    expect(await _names(t.node, '/opt'), hasLength(2), reason: 'only looked at');
    await _tap(tester, find.widgetWithText(FilledButton, 'Unpack'));
    await _transfers(tester, t.app);
    expect(await _text(t.node, '/opt/homepage-before-update/homepage/compose.yaml'), contains('homepage:v1.4'));
    await unmountApp(tester);
  });

  testWidgets('a folder is packed, readable only by the user', (tester) async {
    final t = await _open(tester, '/opt');
    await _menu(tester, 'homepage', 'Pack as archive');
    await _tap(tester, find.widgetWithText(FilledButton, 'Pack'));
    await _transfers(tester, t.app);
    final made = (await _names(t.node, '/opt')).difference({'homepage', 'homepage-before-update.tar.gz'}).single;
    expect((await (await t.node.open()).stat('/opt/$made')).octal, '0600');
    await unmountApp(tester);
  });

  testWidgets('a picture is shown', (tester) async {
    await _open(tester, '/srv/media/photos', host: _guest);
    await _tap(tester, find.text('evening.png'));
    expect(find.byType(PicturePage), findsOneWidget);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await settle(tester);
    expect(find.byType(RawImage), findsOneWidget);
    expect(find.textContaining('cannot be shown'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('find and replace, undo, and the changes before saving', (tester) async {
    final t = await _open(tester, '/opt/homepage/config');
    await _tap(tester, find.text('settings.yaml'));
    await _tap(tester, find.byTooltip('Find'));
    await tester.enterText(find.widgetWithText(TextField, 'Find'), 'dark');
    await settle(tester, steps: 3);
    expect(find.text('1 of 1'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Replace with'), 'light');
    await settle(tester, steps: 2);
    await _tap(tester, find.text('Replace'));
    await _tap(tester, find.byTooltip('Save'));
    expect(find.text('theme: dark'), findsOneWidget);
    expect(find.text('theme: light'), findsOneWidget);
    expect(find.text('Lines added: 1, removed: 1'), findsOneWidget);
    await systemBack(tester);
    await settle(tester);
    expect(await _text(t.node, '/opt/homepage/config/settings.yaml'), contains('dark'), reason: 'nothing saved yet');
    await _tap(tester, find.byTooltip('Save'));
    await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(await _text(t.node, '/opt/homepage/config/settings.yaml'), 'title: Homelab\ntheme: light\n');
    await unmountApp(tester);
  });

  testWidgets('all are replaced, also those that are not marked', (tester) async {
    final t = await _open(tester, '/opt/homepage/config');
    final ops = FileOperations(await t.node.open());
    await ops.createText('/opt/homepage/config/a.txt', utf8.encode('ab\n' * 6000));
    await t.app.read(fileBrowserProvider((host: _node.id, tab: 1)).notifier).changed();
    await settle(tester);
    await _tap(tester, find.text('a.txt'));
    await _tap(tester, find.byTooltip('Find'));
    await tester.enterText(find.widgetWithText(TextField, 'Find'), 'b');
    await tester.enterText(find.widgetWithText(TextField, 'Replace with'), r'$1');
    await settle(tester, steps: 2);
    await _tap(tester, find.byTooltip('Replace all'));
    await _tap(tester, find.byTooltip('Save'));
    await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(await _text(t.node, '/opt/homepage/config/a.txt'), 'a\$1\n' * 6000);
    await unmountApp(tester);
  });

  testWidgets('the terminal starts in the folder, and leads back to it', (tester) async {
    final t = await _open(tester, '/etc/network');
    await _tap(tester, find.byTooltip('More'));
    await _tap(tester, find.text('Terminal in this folder'));
    await settle(tester);
    await _trust(tester);
    final tab = t.app.read(terminalSessionsProvider).active!;
    expect(tab.target.key, 'ssh:${_node.id}/etc/network');
    expect(tab.session, isNotNull);
    // The first one may be anywhere by now.
    t.app.read(routerProvider).go(Routes.sshTerminal(_node.id, directory: '/etc/network'));
    await settle(tester);
    expect(t.app.read(terminalSessionsProvider).tabs, hasLength(2));
    await unmountApp(tester);
  });

  testWidgets('own places are added, renamed, sorted and removed', (tester) async {
    final t = await _open(tester, '/etc');
    final own = t.app.read(fileFavoritesProvider(_node.id).notifier);
    await own.toggle('/opt/homepage');
    await own.toggle('/srv');
    t.app.read(routerProvider).go(Routes.files);
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Quick access'), 200, scrollable: find.byType(Scrollable).last);
    await _tap(tester, find.text('Edit'));
    await _tap(tester, find.widgetWithText(ListTile, 'homepage'));
    await tester.enterText(find.widgetWithText(TextField, 'Name (optional)'), 'Start page');
    await settle(tester, steps: 2);
    await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(
      t.app.read(fileFavoritesProvider(_node.id)).map((p) => (p.name, p.path)),
      contains(('Start page', '/opt/homepage')),
    );
    await _tap(tester, find.byTooltip('Remove Start page'));
    expect(t.app.read(fileFavoritesProvider(_node.id)).map((p) => p.path), ['/srv']);
    await unmountApp(tester);
  });

  test('only what is certain leads to a directory', () {
    expect(storageDirectory('local', 'dir'), '/var/lib/vz');
    expect(storageDirectory('nas', 'nfs'), '/mnt/pve/nas');
    expect(storageDirectory('nas', 'cifs'), '/mnt/pve/nas');
    expect(storageDirectory('data', 'dir'), isNull, reason: 'its path is in the configuration');
    expect(storageDirectory('local-zfs', 'zfspool'), isNull);
    expect(storageDirectory('../etc', 'nfs'), isNull);

    expect(composeDirectory(['/opt/a/compose.yaml']), '/opt/a');
    expect(composeDirectory(['/opt/a/compose.yaml', '/opt/a/override.yaml']), '/opt/a');
    expect(composeDirectory(['/opt/a/compose.yaml', '/opt/b/compose.yaml']), isNull);
    for (final odd in ['compose.yaml', '/opt/../etc/x.yaml', '/opt//x.yaml', '/${'x' * 900}']) {
      expect(composeDirectory([odd]), isNull, reason: odd);
    }
    expect(composeDirectory([]), isNull);
  });
}
