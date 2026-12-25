import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/file_browser.dart';
import 'package:gatget_node/app/file_transfers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/storage/stores.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';
import 'backup_flows_test.dart' show settle;

final _host = SshHost.demoHost.id;

Future<({ProviderContainer app, DemoFiles files})> _open(
  WidgetTester tester, {
  String? path,
  KeyValueStore? store,
}) async {
  final files = DemoFiles(latency: Duration.zero, bytesPerSecond: 0);
  final app = await pumpApp(
    tester,
    store: store,
    prefs: {'settings': '{"lang":"en","refresh":0}'},
    overrides: [demoFilesProvider.overrideWithValue(files)],
  );
  await app.read(serversProvider.notifier).addDemo();
  await settle(tester);
  unawaited(app.read(routerProvider).push(Routes.filesAbove(_host)));
  await settle(tester);
  // The host is unknown at first, as in the terminal.
  if (find.byType(AlertDialog).evaluate().isNotEmpty) {
    await tester.tap(find.byType(FilledButton).last);
    await settle(tester);
  }
  if (path != null) {
    unawaited(app.read(fileBrowserProvider((host: _host, tab: 0)).notifier).open(path));
    await settle(tester);
  }
  return (app: app, files: files);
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

/// Saves after a look at the changes.
Future<void> _save(WidgetTester tester) async {
  await _tap(tester, find.byTooltip('Save'));
  expect(find.text('Your changes'), findsOneWidget);
  await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
}

Future<Set<String>> _names(DemoFiles files, String path) async => {
  for (final f in await (await files.open()).list(path)) f.name,
};

Future<String> _text(DemoFiles files, String path) async =>
    utf8.decode((await FileOperations(await files.open()).openText(path)).bytes);

void main() {
  testWidgets('two items with one name: overwriting is for what is there, not for each other', (tester) async {
    final t = await _open(tester, path: '/tmp');
    final fs = await t.files.open();
    final ops = FileOperations(fs);
    for (final d in ['a', 'b', 'c']) {
      await fs.makeDirectory('/tmp/$d');
      await ops.createText('/tmp/$d/app.log', utf8.encode('from $d'));
    }
    final browser = t.app.read(fileBrowserProvider((host: _host, tab: 0)).notifier)
      ..take([await fs.stat('/tmp/a/app.log'), await fs.stat('/tmp/b/app.log')], move: false);
    unawaited(browser.open('/tmp/c'));
    await settle(tester);
    await _tap(tester, find.text('Copy here'));
    await _tap(tester, find.textContaining('Overwrite'));
    await _tap(tester, find.text('Only the owner'));
    await settle(tester, steps: 20);
    final contents = {for (final f in await fs.list('/tmp/c')) utf8.decode((await ops.openText(f.path)).bytes)};
    expect(contents, {'from a', 'from b'});
  });

  testWidgets('from the terminal tab through directories, and back', (tester) async {
    final files = DemoFiles(latency: Duration.zero, bytesPerSecond: 0);
    final app = await pumpApp(
      tester,
      prefs: {'settings': '{"lang":"en","refresh":0}'},
      overrides: [demoFilesProvider.overrideWithValue(files)],
    );
    await app.read(serversProvider.notifier).addDemo();
    await settle(tester);
    app.read(routerProvider).go(Routes.terminal);
    await settle(tester);
    await _tap(tester, find.byTooltip('Files of ${SshHost.demoHost.displayName}'));
    expect(find.byType(AlertDialog), findsOneWidget, reason: 'the host key is confirmed here as well');
    await tester.tap(find.byType(FilledButton).last);
    await settle(tester);
    expect(find.text('notes.md'), findsOneWidget);
    expect(find.textContaining('.bashrc'), findsNothing);
    // Permissions and owner show on request.
    expect(find.textContaining('root:root'), findsNothing);
    await _tap(tester, find.byTooltip('More'));
    await _tap(tester, find.text('View'));
    await _tap(tester, find.text('Show permissions and owner'));
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.textContaining('root:root'), findsWidgets);
    await _tap(tester, find.text('/'));
    await _tap(tester, find.text('etc'));
    expect(find.text('hosts'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(app.read(fileBrowserProvider((host: _host, tab: 0))).path, '/');
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('notes.md'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('edit, save, conflict, former version', (tester) async {
    final t = await _open(tester, path: '/etc');
    await _tap(tester, find.text('hosts'));
    await tester.enterText(find.byType(TextField), 'one\n');
    await settle(tester, steps: 2);
    // Leaving asks.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Discard changes?'), findsOneWidget);
    await _tap(tester, find.text('Keep editing'));
    // The system depends on this file: asked once, with the whole path.
    final before = await _text(t.files, '/etc/hosts');
    await _save(tester);
    expect(find.text('Save system file hosts?'), findsOneWidget);
    expect(find.textContaining('/etc/hosts'), findsWidgets);
    await _tap(tester, find.text('Cancel'));
    expect(await _text(t.files, '/etc/hosts'), before);
    await _save(tester);
    await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(await _text(t.files, '/etc/hosts'), 'one\n');

    final ops = FileOperations(await t.files.open());
    await ops.saveText(await ops.openText('/etc/hosts'), Uint8List.fromList(utf8.encode('theirs\n')));
    await tester.enterText(find.byType(TextField), 'two\n');
    await settle(tester, steps: 2);
    await _save(tester);
    expect(find.text('Changed in the meantime'), findsOneWidget);
    expect(await _text(t.files, '/etc/hosts'), 'theirs\n');
    await _tap(tester, find.text('Save anyway'));
    expect(await _text(t.files, '/etc/hosts'), 'two\n');
    expect(await ops.versions('/etc/hosts'), hasLength(3));
  });

  testWidgets('a lost connection while saving keeps the text', (tester) async {
    final t = await _open(tester, path: '/etc');
    await _tap(tester, find.text('hosts'));
    await tester.enterText(find.byType(TextField), 'before\n');
    await settle(tester, steps: 2);
    await _save(tester);
    await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
    await tester.enterText(find.byType(TextField), 'mine\n');
    await settle(tester, steps: 2);
    t.files.breaksAfter = 4;
    await _save(tester);
    expect(find.textContaining('not certain whether the file was saved'), findsOneWidget);
    expect(find.text('mine\n'), findsOneWidget);
    t.files.repair();
    await _save(tester);
    expect(await _text(t.files, '/etc/hosts'), 'mine\n');
  });

  testWidgets('deleting asks with numbers and does nothing without a yes', (tester) async {
    final t = await _open(tester, path: '/opt');
    await _menu(tester, 'homepage', 'Delete');
    await _tap(tester, find.text('Delete permanently'));
    expect(find.text('Delete homepage?'), findsOneWidget);
    expect(find.textContaining('3 files in 2 folders'), findsOneWidget);
    await _tap(tester, find.text('Cancel'));
    expect(await _names(t.files, '/opt'), contains('homepage'));
    await _menu(tester, 'homepage', 'Delete');
    await _tap(tester, find.text('Delete permanently'));
    await _tap(tester, find.text('Delete permanently'));
    expect(await _names(t.files, '/opt'), {'homepage-before-update.tar.gz'});
    expect(find.text('homepage'), findsNothing);
  });

  testWidgets('system folders are refused before any question', (tester) async {
    final t = await _open(tester, path: '/');
    await _menu(tester, 'boot', 'Delete');
    expect(find.textContaining('Part of the system'), findsOneWidget);
    expect(await _names(t.files, '/'), contains('boot'));
  });

  testWidgets('select several, copy, answer the conflict; move by hand', (tester) async {
    final t = await _open(tester, path: '/etc');
    await tester.longPress(find.text('hosts'));
    await settle(tester, steps: 3);
    await _tap(tester, find.text('hostname'));
    expect(find.text('2 selected'), findsOneWidget);
    await _tap(tester, find.text('Copy'));
    await _tap(tester, find.text('Copy here'));
    expect(find.text('2 names already exist'), findsOneWidget);
    await _tap(tester, find.text('Keep both'));
    expect(find.text('Who may open the copies?'), findsOneWidget);
    await _tap(tester, find.text('Same permissions as the original'));
    await settle(tester, steps: 20);
    final fs = await t.files.open();
    expect((await fs.stat('/etc/hosts (2)')).octal, (await fs.stat('/etc/hosts')).octal);
    expect((await _names(t.files, '/etc')).where((n) => n.startsWith('host')), hasLength(4));

    await _menu(tester, 'motd', 'Move to …');
    unawaited(t.app.read(fileBrowserProvider((host: _host, tab: 0)).notifier).open('/tmp'));
    await settle(tester);
    await _tap(tester, find.text('Move here'));
    expect(await _names(t.files, '/tmp'), {'motd'});
    expect(await _names(t.files, '/etc'), isNot(contains('motd')));
  });

  testWidgets('a move to another file system asks first', (tester) async {
    final t = await _open(tester, path: '/opt');
    await _menu(tester, 'homepage', 'Move to …');
    unawaited(t.app.read(fileBrowserProvider((host: _host, tab: 0)).notifier).open('/mnt/pve/nas'));
    await settle(tester);
    await _tap(tester, find.text('Move here'));
    expect(find.text('On another file system'), findsOneWidget);
    expect(await _names(t.files, '/opt'), contains('homepage'));
    await _tap(tester, find.text('Copy instead'));
    await _tap(tester, find.text('Only the owner'));
    await settle(tester, steps: 20);
    expect(await _names(t.files, '/mnt/pve/nas'), contains('homepage'));
    expect((await (await t.files.open()).stat('/mnt/pve/nas/homepage')).octal, '0700');
    expect(await _names(t.files, '/opt'), contains('homepage'), reason: 'the original stays');
  });

  testWidgets('overwriting is not offered for moves and large files', (tester) async {
    final t = await _open(tester, path: '/tmp');
    final fs = await t.files.open();
    final ops = FileOperations(fs);
    await fs.makeDirectory('/tmp/a');
    for (final p in ['/tmp/x', '/tmp/a/x']) {
      await ops.createText(p, utf8.encode(p));
    }
    final browser = t.app.read(fileBrowserProvider((host: _host, tab: 0)).notifier)
      ..take([await fs.stat('/tmp/a/x')], move: true);
    unawaited(browser.open('/tmp'));
    await settle(tester);
    await _tap(tester, find.text('Move here'));
    expect(find.textContaining('Moving never replaces anything'), findsOneWidget);
    expect(find.textContaining('Overwrite'), findsNothing);
    await _tap(tester, find.text('Leave out'));

    await (await fs.openForWriting('/tmp/x')).setSize(9 << 20);
    browser.take([await fs.stat('/tmp/a/x')], move: false);
    await settle(tester);
    await _tap(tester, find.text('Copy here'));
    expect(find.textContaining('does not overwrite files over 8 MiB'), findsOneWidget);
    expect(find.textContaining('Overwrite'), findsNothing);
  });

  testWidgets('upload and download with progress; an interruption is continued', (tester) async {
    final t = await _open(tester, path: '/tmp');
    t.files.breaksAfter = 40;
    await _tap(tester, find.byTooltip('Upload or create'));
    await _tap(tester, find.text('Upload from the phone'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 10));
    await settle(tester);
    final stuck = t.app.read(fileTransfersProvider).where((x) => x.status == TransferStatus.interrupted);
    expect(stuck, isNotEmpty);
    t.files.repair();
    await _tap(tester, find.textContaining('Interrupted at'));
    await _tap(tester, find.byTooltip('Resume'));
    await settle(tester, steps: 30);
    expect(t.app.read(fileTransfersProvider).map((x) => x.status).toSet(), {TransferStatus.done});
    expect(await _names(t.files, '/tmp'), {'whoami.yaml', 'rack-video.mp4'});
    expect(await _text(t.files, '/tmp/whoami.yaml'), contains('traefik/whoami'));
  });

  testWidgets('new folder and file, rename, permissions, favorites, search', (tester) async {
    final store = MemoryKeyValueStore({'settings': '{"lang":"en","refresh":0}'});
    final t = await _open(tester, path: '/tmp', store: store);
    await _tap(tester, find.byTooltip('Upload or create'));
    await _tap(tester, find.text('New folder'));
    await tester.enterText(find.byType(TextField), 'a/b');
    await settle(tester, steps: 2);
    await tester.enterText(find.byType(TextField), 'site');
    await settle(tester, steps: 2);
    await _tap(tester, find.widgetWithText(FilledButton, 'Create'));
    expect(await _names(t.files, '/tmp'), {'site'});
    await _menu(tester, 'site', 'Rename');
    await tester.enterText(find.byType(TextField), 'web');
    await settle(tester, steps: 2);
    await _tap(tester, find.widgetWithText(FilledButton, 'Rename'));
    expect(await _names(t.files, '/tmp'), {'web'});

    await _tap(tester, find.byTooltip('Add to favorites'));
    expect(t.app.read(fileFavoritesProvider(_host)).map((p) => p.path), ['/tmp']);
    expect(store.getString(FileFavorites.keyOf(_host)), contains('/tmp'));

    unawaited(t.app.read(fileBrowserProvider((host: _host, tab: 0)).notifier).open('/opt'));
    await settle(tester);
    await _tap(tester, find.byTooltip('Search'));
    await tester.enterText(find.byType(TextField), 'settings');
    await settle(tester, steps: 3);
    expect(find.text('Nothing found'), findsOneWidget);
    await _tap(tester, find.text('Search subfolders too'));
    expect(find.text('settings.yaml'), findsOneWidget);
    expect(find.text('/opt/homepage/config'), findsOneWidget);
  });

  testWidgets('switching the server ends browsing and transfers', (tester) async {
    final t = await _open(tester, path: '/tmp');
    await t.app.read(serversProvider.notifier).addDemo();
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(t.app.read(fileTransfersProvider), isEmpty);
  });
}
