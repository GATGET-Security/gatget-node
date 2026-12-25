import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/file_home.dart';
import 'package:gatget_node/app/file_links.dart';
import 'package:gatget_node/app/file_tabs.dart';
import 'package:gatget_node/app/file_transfers.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/recent_files.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/features/files/file_access.dart';
import 'package:gatget_node/features/files/file_editor_page.dart';
import 'package:gatget_node/features/files/files_home_page.dart';
import 'package:gatget_node/features/files/files_page.dart';
import 'package:gatget_node/features/files/space_page.dart';
import 'package:gatget_node/features/files/system_list.dart';
import 'package:gatget_node/ui/widgets/cards.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/files_app.dart';
import '../helpers/test_app.dart';
import 'backup_flows_test.dart' show settle;

const _nas = SshHost(
  id: 'nas',
  name: 'NAS',
  host: 'nas.invalid',
  username: 'files',
  hostKeyFingerprint: 'SHA256:x',
  hostKeyType: 'ssh-ed25519',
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

Future<void> _trust(WidgetTester tester) async {
  expect(find.byType(AlertDialog), findsOneWidget);
  await tester.tap(find.byType(FilledButton).last);
  await settle(tester);
}

Future<({ProviderContainer app, DemoFiles files})> _demo(WidgetTester tester) async {
  final files = DemoFiles(latency: Duration.zero, bytesPerSecond: 0);
  final guest = DemoFiles.guest(latency: Duration.zero, bytesPerSecond: 0);
  final app = await pumpApp(
    tester,
    prefs: {'settings': '{"lang":"en","refresh":0}'},
    overrides: [demoFilesProvider.overrideWithValue(files), demoGuestFilesProvider.overrideWithValue(guest)],
  );
  await app.read(serversProvider.notifier).addDemo();
  await settle(tester);
  await _tap(tester, find.text('Files'));
  return (app: app, files: files);
}

void main() {
  testWidgets('a recent file opens in its folder, and back leads home', (tester) async {
    final t = await _demo(tester);
    expect(find.text('Demo SSH'), findsWidgets);
    expect(find.textContaining('Fileserver'), findsWidgets);
    // Folded up at first, and it stays the way the user leaves it.
    expect(find.text('Continue'), findsNothing);
    expect(find.text('smb.conf'), findsNothing);
    final history = find.text('Recently opened (${t.app.read(recentFilesProvider).files.length})');
    await _show(tester, history);
    await _tap(tester, history);
    await _show(tester, find.text('smb.conf'));
    await _tap(tester, find.text('smb.conf'));
    await _trust(tester);
    expect(find.textContaining('workgroup = HOMELAB'), findsOneWidget);
    await systemBack(tester);
    await settle(tester);
    expect(find.byTooltip('Actions for smb.conf'), findsOneWidget);
    await systemBack(tester);
    await settle(tester);
    expect(history, findsOneWidget);

    // Once more right away, while the old page is still leaving.
    await _tap(tester, find.text('smb.conf'));
    await systemBack(tester);
    await settle(tester);
    await systemBack(tester);
    await tester.pump(const Duration(milliseconds: 50));
    t.app
        .read(routerProvider)
        .go(Routes.filesOf(SshHost.demoGuestHost.id, path: '/etc/samba', file: '/etc/samba/smb.conf'));
    await settle(tester);
    expect(find.textContaining('workgroup = HOMELAB'), findsOneWidget);
    await systemBack(tester);
    await settle(tester);
    expect(find.byTooltip('Actions for smb.conf'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('an opened file is remembered; the history can be cleared and switched off', (tester) async {
    final t = await _demo(tester);
    await _tap(tester, find.text('Personal folder'));
    await _trust(tester);
    await _tap(tester, find.text('notes.md'));
    await systemBack(tester);
    await settle(tester);
    await systemBack(tester);
    await settle(tester);
    expect(t.app.read(recentFilesProvider).files.first.path, '/root/notes.md');
    // The connection told which places there are.
    expect(find.text('Proxmox configuration'), findsOneWidget);
    await _show(tester, find.byTooltip('History options'));
    await _tap(tester, find.byTooltip('History options'));
    await _tap(tester, find.text('Clear history'));
    expect(t.app.read(recentFilesProvider).files, isEmpty);
    // The message above it goes.
    await tester.pump(const Duration(seconds: 6));
    await settle(tester);
    await _tap(tester, find.byTooltip('History options'));
    await _tap(tester, find.text('Remember opened files'));
    expect(t.app.read(recentFilesProvider).enabled, isFalse);
    await _tap(tester, find.text('Recently opened (0)'));
    expect(find.textContaining('The history is off'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('favorites of all hosts lead to their folder', (tester) async {
    await _demo(tester);
    await _tap(tester, find.text('Entire file system'));
    await _trust(tester);
    await _show(tester, find.text('srv'));
    await _tap(tester, find.text('srv'));
    await _tap(tester, find.byTooltip('Add to favorites'));
    await systemBack(tester);
    await settle(tester);
    await systemBack(tester);
    await settle(tester);
    await _show(tester, find.byIcon(Icons.star_rounded));
    await _tap(tester, find.text('Data of services'));
    expect(find.byTooltip('Remove from favorites'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('systems with a connection are listed, the others wait below', (tester) async {
    final t = await realFilesApp(
      tester,
      hosts: const [
        SshHost(id: 'a', name: '', host: '192.0.2.1', username: 'root', hostKeyFingerprint: 'SHA256:a'),
        SshHost(id: 'b', name: 'root', host: '192.0.2.2', username: 'root', hostKeyFingerprint: 'SHA256:b'),
        SshHost(id: 'c', name: 'NAS', host: '192.0.2.3', username: 'files', hostKeyFingerprint: 'SHA256:c'),
        SshHost(id: 'd', name: 'NAS', host: '192.0.2.4', username: 'files', hostKeyFingerprint: 'SHA256:d'),
      ],
    );
    final app = t.app;
    await _tap(tester, find.text('Files'));
    // Nothing is called "root", and two of the same name can be told apart.
    expect(find.text('root'), findsNothing);
    expect(find.widgetWithText(SystemRow, '192.0.2.1'), findsOneWidget);
    expect(find.text('NAS (files@192.0.2.3)'), findsWidgets);
    expect(find.text('NAS (files@192.0.2.4)'), findsWidgets);
    final waiting = find.textContaining('systems without SSH connection');
    expect(waiting, findsOneWidget);
    expect(find.widgetWithText(SystemRow, 'pve'), findsNothing);
    await _tap(tester, waiting);
    expect(find.widgetWithText(SystemRow, 'pve'), findsOneWidget);

    // Once it is assigned, the connection goes by the name of the system.
    await _tap(tester, find.widgetWithText(SystemRow, 'pve'));
    await _tap(tester, find.descendant(of: find.byType(BottomSheet), matching: find.text('192.0.2.1')));
    expect(app.read(sshHostsProvider.notifier).byId('a')!.name, 'pve');
    expect(app.read(sshHostsProvider.notifier).byId('a')!.address, 'root@192.0.2.1');
    app.read(routerProvider).go(Routes.files);
    await settle(tester);
    expect(find.widgetWithText(SystemRow, 'pve'), findsOneWidget);

    // Pinned ones come first, and only once.
    app.read(fileHomeProvider.notifier).togglePin('d');
    await settle(tester);
    expect(find.widgetWithText(SystemRow, 'NAS (files@192.0.2.4)'), findsOneWidget);
    expect(
      tester.getTopLeft(find.widgetWithText(SystemRow, 'NAS (files@192.0.2.4)')).dy,
      lessThan(tester.getTopLeft(find.widgetWithText(SystemRow, 'pve')).dy),
    );

    // The search finds those without a connection as well.
    await _tap(tester, find.byTooltip('Search systems'));
    await tester.enterText(find.byType(TextField), 'nextcl');
    await settle(tester);
    expect(find.byType(SystemRow), findsOneWidget);
    expect(find.widgetWithText(SystemRow, 'Nextcloud'), findsOneWidget);
    expect(t.backend.checksOfHosts, 1, reason: 'looking at the list connects to nothing');
    await unmountApp(tester);
  });

  testWidgets('connections assigned before get the name of their system, own names stay', (tester) async {
    final t = await realFilesApp(
      tester,
      hosts: const [
        SshHost(id: 'a', name: '', host: '192.0.2.1', username: 'root', hostKeyFingerprint: 'SHA256:a'),
        SshHost(id: 'b', name: 'Box', host: '192.0.2.2', username: 'root', hostKeyFingerprint: 'SHA256:b'),
      ],
    );
    final hosts = t.app.read(sshHostsProvider.notifier);
    final systems = t.app.listen(knownSystemsProvider('home'), (_, _) {});
    await settle(tester);
    for (final (i, id) in ['a', 'b'].indexed) {
      await t.app.read(fileLinksProvider).assign('home', systems.read()[i].target, (
        state: LinkState.proven,
        host: hosts.byId(id)!,
        marks: const {},
      ));
    }
    systems.close();
    expect(hosts.byId('a')!.displayName, '192.0.2.1');
    await _tap(tester, find.text('Files'));
    expect(hosts.byId('a')!.name, 'pve');
    expect(hosts.byId('b')!.name, 'Box');
    expect(t.backend.checksOfHosts, 0);
    await unmountApp(tester);
  });

  testWidgets('quick access: two columns, the rest behind "More places"', (tester) async {
    await _demo(tester);
    await _tap(tester, find.text('Personal folder'));
    await _trust(tester);
    await systemBack(tester);
    await settle(tester);
    expect(tester.getTopLeft(find.text('~')).dy, tester.getTopLeft(find.text('/')).dy);
    final more = find.textContaining('More places');
    await _show(tester, more);
    final tiles = find.textContaining(RegExp('^/')).evaluate().length;
    await _tap(tester, more);
    expect(find.textContaining(RegExp('^/')).evaluate().length, greaterThan(tiles));
    await unmountApp(tester);
  });

  testWidgets('open transfers show on the tab and its first page', (tester) async {
    final t = await _demo(tester);
    await _tap(tester, find.text('Personal folder'));
    await _trust(tester);
    await systemBack(tester);
    await settle(tester);
    t.files.breaksAfter = 0;
    final transfers = t.app.read(fileTransfersProvider.notifier);
    for (final f in await t.app.read(deviceFilesProvider).pickFiles()) {
      transfers.upload(SshHost.demoHost, f, '/tmp/${f.name}');
    }
    for (final s in [1, 4, 10, 1]) {
      await tester.pump(Duration(seconds: s));
    }
    // The section appears above what is on the screen.
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 1000));
    await settle(tester);
    final open = t.app.read(fileTransfersProvider).where((x) => !x.status.isOver).length;
    expect(open, greaterThan(0));
    expect(find.widgetWithText(Badge, '$open'), findsWidgets);
    expect(find.byTooltip('Resume'), findsWidgets);
    t.files.repair();
    for (var i = 0; i < 20 && t.app.read(fileTransfersProvider).any((x) => !x.status.isOver); i++) {
      if (find.byTooltip('Resume').evaluate().isNotEmpty) await _tap(tester, find.byTooltip('Resume'));
      await settle(tester);
    }
    expect(t.app.read(fileTransfersProvider).map((x) => x.status), everyElement(TransferStatus.done));
    expect(find.widgetWithText(Badge, '$open').hitTestable(), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('without a connection the page says what it takes', (tester) async {
    await realFilesApp(tester);
    await _tap(tester, find.text('Files'));
    expect(find.textContaining('All it takes is an SSH connection'), findsOneWidget);
    await _tap(tester, find.text('Add SSH host'));
    await _tap(tester, find.text('Other SSH server'));
    expect(find.byType(TextField), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('a recent file the user did not wait for never opens by itself', (tester) async {
    final t = await realFilesApp(tester, hosts: [_nas], latency: const Duration(milliseconds: 300));
    final router = t.app.read(routerProvider);
    final location = Routes.filesOf('nas', path: '/etc', file: '/etc/hosts');
    router.go(location);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    router.go(Routes.terminal);
    await settle(tester, steps: 30);
    router.go(location);
    await settle(tester, steps: 30);
    expect(find.byType(FilePane), findsOneWidget);
    expect(find.byType(FileEditorPage), findsNothing);
    router.go(Routes.terminal);
    await settle(tester);

    // Another server closes all tabs.
    const away = ServerProfile(id: 'away', name: 'away', host: 'away.invalid');
    await t.app.read(serversProvider.notifier).save(away);
    await t.app.read(boundSecretsProvider).write(away.secretKey, away.credentialBinding, 'not-a-real-token');
    await t.app.read(sessionProvider.notifier).reconnect();
    await settle(tester);
    router.go(location);
    await settle(tester, steps: 30);
    expect(find.byType(FilesHomePage), findsOneWidget);
    expect(t.app.read(fileTabsProvider).all, isEmpty);
    expect(find.byType(FileEditorPage), findsNothing);
    await unmountApp(tester);
  });

  group('from a system', () {
    Future<void> openNode(WidgetTester tester, ProviderContainer app) async {
      app.read(routerProvider).go(Routes.node('pve'));
      await settle(tester);
      await _show(tester, find.text('Choose or set up an SSH connection'));
      await _tap(tester, find.text('Choose or set up an SSH connection'));
    }

    testWidgets('a proven connection is assigned and opens', (tester) async {
      final t = await realFilesApp(tester, hosts: [_nas]);
      await openNode(tester, t.app);
      await _tap(tester, find.text('NAS'));
      expect(find.byTooltip('Actions for notes.md'), findsOneWidget);
      expect(t.app.read(maintenanceViewProvider).fileLinks.keys, ['node/pve']);
      expect(t.app.read(maintenanceViewProvider).links, isEmpty);
      await systemBack(tester);
      await settle(tester);
      expect(find.text('SSH · NAS'), findsOneWidget);
      await _tap(tester, find.byTooltip('Change SSH connection'));
      await _tap(tester, find.text('Remove assignment'));
      expect(find.text('Choose or set up an SSH connection'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('an unproven one only after the user confirmed it', (tester) async {
      final t = await realFilesApp(tester, hosts: [_nas]);
      t.backend.error = const MaintenanceException(AccessProblem.notRoot);
      await openNode(tester, t.app);
      await _tap(tester, find.text('NAS'));
      expect(find.text('Does this lead to pve?'), findsOneWidget);
      await systemBack(tester);
      await settle(tester);
      expect(t.app.read(maintenanceViewProvider).fileLinks, isEmpty);
      await _tap(tester, find.text('NAS'));
      await _tap(tester, find.text('Yes, use it'));
      expect(find.byTooltip('Actions for notes.md'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('the host has to be the system each time', (tester) async {
      const nas = SshHost(
        id: 'nas',
        name: 'NAS',
        host: 'nas.invalid',
        username: 'files',
        hostKeyFingerprint: 'SHA256:a',
      );
      final t = await realFilesApp(tester, hosts: [nas]);
      final repo = t.app.read(repositoryProvider);
      final files = find.byTooltip('Actions for notes.md');
      final row = find.byType(FilesRow);
      Future<void> back() async {
        await systemBack(tester);
        await settle(tester);
      }

      t.app.read(routerProvider).go(Routes.instance(100));
      await settle(tester);
      await _show(tester, row);
      await _tap(tester, row);
      await _tap(tester, find.text('NAS'));
      expect(files, findsOneWidget);
      await back();
      await _tap(tester, row);
      expect(files, findsOneWidget);
      await back();

      // Another machine has the address now, with the same host key.
      t.backend.error = const MaintenanceException(AccessProblem.wrongMachine, 'other');
      await _tap(tester, row);
      expect(files, findsNothing);
      // The error, then the choice of another host.
      await back();
      expect(find.text('NAS'), findsWidgets);
      await back();

      // If nobody can tell, the user decides, once.
      t.backend.error = const MaintenanceException(AccessProblem.notRoot);
      await _tap(tester, row);
      expect(files, findsNothing);
      await _tap(tester, find.text('Yes, use it'));
      expect(files, findsOneWidget);
      await back();
      await _tap(tester, row);
      expect(files, findsOneWidget);
      await back();

      // Until guest 100 is a new one.
      const ref = GuestRef(node: 'pve', type: GuestType.lxc, vmid: 100);
      final networks = (await tester.runAsync(() => repo.editableConfig(ref)))!.networks;
      await tester.runAsync(
        () => repo.updateConfig(ref, {
          for (final n in networks.keys) n: 'name=eth0,bridge=vmbr0,hwaddr=BC:24:11:99:99:99,ip=dhcp',
        }),
      );
      await _tap(tester, row);
      expect(files, findsNothing);
      expect(find.textContaining('has changed since this connection was chosen'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('on the first page every way to a system asks whether it still is that one', (tester) async {
      const nas = SshHost(
        id: 'nas',
        name: 'NAS',
        host: 'nas.invalid',
        username: 'files',
        hostKeyFingerprint: 'SHA256:a',
      );
      final t = await realFilesApp(tester, hosts: [nas]);
      await openNode(tester, t.app);
      await _tap(tester, find.text('NAS'));
      final router = t.app.read(routerProvider)..go(Routes.files);
      await settle(tester);
      expect(find.byType(FilesHomePage), findsOneWidget);
      t.app.read(fileTabsProvider.notifier).close(t.app.read(fileTabsProvider).all.firstOrNull?.id ?? 0);

      t.backend.error = const MaintenanceException(AccessProblem.wrongMachine, 'other');
      final row = find.widgetWithText(SystemRow, 'pve');
      Future<void> refused(String? entry) async {
        await _show(tester, row);
        if (entry == null) {
          await _tap(tester, find.descendant(of: row, matching: find.text('pve')));
        } else {
          await _tap(tester, find.byTooltip('Actions for pve'));
          await _tap(tester, find.text(entry));
        }
        final checks = t.backend.checksOfHosts;
        expect(checks, greaterThan(0), reason: entry);
        t.backend.checksOfHosts = 0;
        // The error, then the choice of another host.
        await systemBack(tester);
        await settle(tester);
        await systemBack(tester);
        await settle(tester);
        expect(router.state.uri.path, Routes.files, reason: entry);
        expect(find.byType(FilePane), findsNothing);
        expect(find.byType(SpacePage), findsNothing);
      }

      t.backend.checksOfHosts = 0;
      for (final entry in [null, 'Quick access', 'Terminal of pve', 'What takes the space?']) {
        await refused(entry);
      }
      t.backend.error = null;
      await _tap(tester, find.byTooltip('Actions for pve'));
      await _tap(tester, find.text('What takes the space?'));
      expect(find.byType(SpacePage), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('nothing pops up for a user who went on', (tester) async {
      final t = await realFilesApp(tester, hosts: [_nas]);
      await openNode(tester, t.app);
      await _tap(tester, find.text('NAS'));
      await systemBack(tester);
      await settle(tester);
      for (final error in [null, const MaintenanceException(AccessProblem.notRoot)]) {
        final gate = Completer<void>();
        t.backend
          ..error = error
          ..gate = gate.future;
        await tester.tap(find.byType(FilesRow));
        await tester.pump();
        t.app.read(routerProvider).go(Routes.terminal);
        await settle(tester);
        gate.complete();
        await settle(tester);
        expect(find.byType(FilesPage), findsNothing);
        expect(find.text('Does this lead to pve?'), findsNothing);
        t.app.read(routerProvider).go(Routes.node('pve'));
        await settle(tester);
        await _show(tester, find.byType(FilesRow));
      }
      await unmountApp(tester);
    });

    testWidgets('another machine is never assigned', (tester) async {
      final t = await realFilesApp(tester, hosts: [_nas]);
      t.backend.error = const MaintenanceException(AccessProblem.wrongMachine, 'other');
      await openNode(tester, t.app);
      await _tap(tester, find.text('NAS'));
      expect(find.text('Yes, use it'), findsNothing);
      expect(t.app.read(maintenanceViewProvider).fileLinks, isEmpty);
      expect(t.app.read(fileHostProvider('node/pve')), isNull);
      await unmountApp(tester);
    });
  });

  testWidgets('storage and backups are one tap from the overview, and back leads there', (tester) async {
    final app = await pumpApp(tester, prefs: {'settings': '{"lang":"en","refresh":0}'});
    await app.read(serversProvider.notifier).addDemo();
    await settle(tester);
    await _show(tester, find.text('Storage and backups'));
    await _tap(tester, find.widgetWithText(NavRow, 'Storage'));
    expect(find.textContaining('rpool'), findsWidgets);
    await systemBack(tester);
    await settle(tester);
    expect(find.text('Storage and backups'), findsOneWidget);
    await _tap(tester, find.text('Backup management'));
    expect(find.text('Storage and backups'), findsNothing);
    await systemBack(tester);
    await settle(tester);
    expect(find.text('Storage and backups'), findsOneWidget);
    await unmountApp(tester);
  });
}
