import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/container_files.dart';
import 'package:gatget_node/app/file_tabs.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/features/files/trash_page.dart';
import 'package:gatget_node/ui/widgets/secret_field.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/files_app.dart';
import '../helpers/test_app.dart';
import 'backup_flows_test.dart' show settle;

MaintenanceTarget _ct(String name) => MaintenanceTarget.guest(
  Guest.fromResource({'vmid': 100, 'type': 'lxc', 'node': 'pve', 'name': name, 'status': 'running'}),
);

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f.last);
  await settle(tester, steps: 2);
  await tester.tap(f.last);
  await settle(tester);
}

Future<void> _show(WidgetTester tester, Finder f) async {
  for (var i = 0; i < 25 && f.hitTestable().evaluate().isEmpty; i++) {
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -200));
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(f, findsWidgets);
}

Future<ProviderContainer> _demo(WidgetTester tester, {Size size = const Size(412, 915)}) async {
  final app = await pumpApp(tester, prefs: {'settings': '{"lang":"en","refresh":0}'}, size: size);
  await app.read(serversProvider.notifier).addDemo();
  await settle(tester);
  return app;
}

/// Reads and agrees; without the tick nothing goes on.
Future<void> _agree(WidgetTester tester) async {
  expect(find.text('Container files via Proxmox'), findsWidgets);
  final on = find.widgetWithText(FilledButton, 'Turn on');
  expect(tester.widget<FilledButton>(on).onPressed, isNull);
  await _tap(tester, find.byType(CheckboxListTile));
  expect(tester.widget<FilledButton>(on).onPressed, isNotNull);
  await _tap(tester, on);
}

void main() {
  testWidgets('a container opens through its node after the risks were read, and says so', (tester) async {
    final app = await _demo(tester);
    final server = app.read(activeServerProvider)!.id;
    await _tap(tester, find.text('Files'));
    expect(app.read(containerFilesProvider(server)).enabled, isFalse);
    expect(app.read(containerHostsProvider), isEmpty);

    // Turned down: nothing is switched on.
    final offer = find.textContaining('could open via Proxmox');
    await _show(tester, offer);
    await _tap(tester, offer);
    await systemBack(tester);
    await settle(tester);
    expect(app.read(containerFilesProvider(server)).enabled, isFalse);

    await _tap(tester, offer);
    await _agree(tester);
    expect(app.read(containerFilesProvider(server)).enabled, isTrue);
    expect(offer, findsNothing);

    // Every running container is there now. Nothing connected so far.
    final row = find.textContaining('Via Proxmox · ');
    await _show(tester, row);
    expect(app.read(fileTabsProvider).all, isEmpty);
    await _tap(tester, row);
    if (find.byType(AlertDialog).evaluate().isNotEmpty) await _tap(tester, find.byType(FilledButton));
    final place = app.read(containerHostsProvider).single;
    // Which one, where, and with which rights.
    expect(find.textContaining('CT ${place.container!.vmid}'), findsWidgets);
    expect(find.byIcon(LucideIcons.shieldUser), findsWidgets);
    expect(find.byTooltip('You work here with the rights of root'), findsWidgets);

    // Off again: its tab goes.
    expect(app.read(fileTabsProvider).all, isNotEmpty);
    await app.read(containerFilesProvider(server).notifier).setEnabled(enabled: false);
    await settle(tester);
    expect(app.read(containerHostsProvider), isEmpty);
    expect(app.read(fileTabsProvider).all.where((t) => t.hostId == place.id), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('another container with the same number starts anew; a changed name does not', (tester) async {
    final app = await _demo(tester);
    final server = app.read(activeServerProvider)!.id;
    final files = app.read(containerFilesProvider(server).notifier);
    final target = _ct('a');
    final first = await files.use(target, {'bc:24:11:00:00:01'});
    final again = await files.use(_ct('b'), {'bc:24:11:00:00:01', 'bc:24:11:00:00:02'});
    expect((again.id, again.replaced), (first.id, false));
    final other = await files.use(target, {'bc:24:11:00:00:99'});
    expect(other.replaced, isTrue);
    expect(other.id, isNot(first.id));
    await unmountApp(tester);
  });

  testWidgets('a real server: without SSH to the node it is said and set up, for this server only', (tester) async {
    final t = await realFilesApp(tester);
    await _tap(tester, find.text('Files'));
    final offer = find.textContaining('could open via Proxmox');
    if (offer.evaluate().isEmpty) {
      // Only offered where the node has a connection already.
      expect(t.app.read(containerWayProvider(_ct('x'))), isNull);
    }
    await t.app.read(containerFilesProvider('home').notifier).setEnabled(enabled: true);
    expect(t.app.read(containerFilesProvider('other')).enabled, isFalse);
    // Kept, but no secret and no address in it.
    final kept = t.app.read(keyValueStoreProvider).getString(ContainerFiles.keyOf('home'))!;
    expect(kept, contains('"on":true'));
    await t.app.read(serversProvider.notifier).remove('home');
    expect(t.app.read(keyValueStoreProvider).getString(ContainerFiles.keyOf('home')), isNull);
    await unmountApp(tester);
  });

  testWidgets('a system folder asks before something lands there; everything else does not', (tester) async {
    final app = await _demo(tester);
    app.read(routerProvider).go(Routes.filesOf(SshHost.demoHost.id, path: '/etc/ssh'));
    await settle(tester);
    if (find.byType(AlertDialog).evaluate().isNotEmpty) await _tap(tester, find.byType(FilledButton));
    Future<void> folder(String name) async {
      await _tap(tester, find.byTooltip('Upload or create'));
      await _tap(tester, find.text('New folder'));
      await tester.enterText(find.byType(TextField).last, name);
      await tester.pump();
      await _tap(tester, find.text('Create'));
    }

    await folder('keys.d');
    expect(find.text('Put this into a system folder?'), findsOneWidget);
    expect(find.textContaining('/etc/ssh/keys.d'), findsOneWidget);
    expect(find.textContaining('root@pve.example'), findsWidgets);
    await systemBack(tester);
    await settle(tester);
    expect(find.byTooltip('Actions for keys.d'), findsNothing);
    await folder('keys.d');
    await _tap(tester, find.widgetWithText(FilledButton, 'Create'));
    expect(find.byTooltip('Actions for keys.d'), findsOneWidget);

    // Neither does an archive land there in passing.
    await _tap(tester, find.byTooltip('Actions for keys.d'));
    await tester.ensureVisible(find.text('Pack as archive'));
    await _tap(tester, find.text('Pack as archive'));
    await _tap(tester, find.byType(FilledButton));
    expect(find.text('Put this into a system folder?'), findsOneWidget);
    await systemBack(tester);
    await settle(tester);

    // Nor does something from the trash come back in passing.
    // The demo takes its time, which only passes while the test pumps.
    Future<T> wait<T>(Future<T> f) async {
      var done = false;
      unawaited(f.whenComplete(() => done = true));
      for (var i = 0; !done && i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(done, isTrue);
      return f;
    }

    final trashed = FileOperations(await wait(app.read(demoFilesProvider).open()));
    await wait(trashed.fs.stat('/etc/ssh/keys.d').then(Trash(trashed).put));
    unawaited(openTrashPage(tester.element(find.byType(Scaffold).last), SshHost.demoHost));
    await settle(tester);
    for (final yes in [false, true]) {
      await _tap(tester, find.byWidgetPredicate((w) => w is PopupMenuButton));
      await _tap(tester, find.text('Restore'));
      expect(find.text('Put this into a system folder?'), findsOneWidget);
      yes ? await _tap(tester, find.widgetWithText(FilledButton, 'Restore')) : await systemBack(tester);
      await settle(tester);
      expect(await wait(trashed.look('/etc/ssh/keys.d')), yes ? isNotNull : isNull);
    }

    await systemBack(tester);
    await settle(tester);

    app.read(routerProvider).go(Routes.filesOf(SshHost.demoHost.id, path: '/srv'));
    await settle(tester);
    await folder('plain');
    expect(find.text('Put this into a system folder?'), findsNothing);
    expect(find.byTooltip('Actions for plain'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('deleting an SSH connection says what goes with it and touches nothing else', (tester) async {
    const nas = SshHost(id: 'nas', name: 'NAS', host: 'nas.invalid', username: 'files');
    final t = await realFilesApp(tester, hosts: [nas]);
    await t.app.read(sshHostsProvider.notifier).save(nas, password: 'not-a-real-password');
    await _tap(tester, find.text('Files'));
    final menu = find.byTooltip('Actions for NAS');
    await _show(tester, menu);
    await _tap(tester, menu);
    // Right below editing, and red.
    final edit = tester.getCenter(find.text('Edit SSH host').last).dy;
    final delete = find.text('Delete SSH connection');
    expect(tester.getCenter(delete).dy, inExclusiveRange(edit, edit + 80));
    await _tap(tester, delete);
    expect(find.text('Delete NAS?'), findsOneWidget);
    expect(find.textContaining('Nothing is deleted on the server'), findsOneWidget);
    await systemBack(tester);
    await settle(tester);
    expect(t.app.read(sshHostsProvider), hasLength(1));

    await _tap(tester, menu);
    await _tap(tester, delete);
    await _tap(tester, find.widgetWithText(FilledButton, 'Delete SSH connection'));
    expect(t.app.read(sshHostsProvider), isEmpty);
    expect(t.app.read(serversProvider).profiles.map((p) => p.id), contains('home'));
    await unmountApp(tester);
  });

  testWidgets('a secret is hidden, shown on request, and hidden when the user looks away', (tester) async {
    final secret = TextEditingController(text: 'typed');
    addTearDown(secret.dispose);
    await pumpApp(tester, prefs: {'settings': '{"lang":"en","refresh":0}'});
    final context = tester.element(find.byType(Navigator).first);
    final navigator = Navigator.of(context);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: SecretField(controller: secret, label: 'Password'),
        ),
      ),
    );
    await settle(tester);
    bool hidden() => tester.widget<EditableText>(find.byType(EditableText, skipOffstage: false).last).obscureText;
    expect(hidden(), isTrue);
    await _tap(tester, find.byTooltip('Show'));
    expect(hidden(), isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(hidden(), isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(hidden(), isTrue);

    await _tap(tester, find.byTooltip('Show'));
    navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await settle(tester);
    navigator.pop();
    await settle(tester);
    expect(hidden(), isTrue);
    await unmountApp(tester);
  });

  testWidgets('recent activity is folded, opens by its whole heading, and stays that way', (tester) async {
    final app = await _demo(tester, size: const Size(393, 851));
    final heading = find.text('Recent activity');
    await _show(tester, heading);
    expect(find.text('Show all'), findsNothing);
    final row = find.ancestor(of: heading, matching: find.byType(ListTile));
    await tester.tapAt(tester.getTopRight(row) + const Offset(-60, 20));
    await settle(tester);
    expect(app.read(settingsProvider).activityExpanded, isTrue);
    await _show(tester, find.text('Show all'));
    await _tap(tester, heading);
    expect(app.read(settingsProvider).activityExpanded, isFalse);
    expect(find.text('Show all'), findsNothing);
    await unmountApp(tester);
  });
}
