// Renders store/README screenshots of the demo mode with real fonts.
//
//   flutter test tool/screenshots/screenshots_test.dart --update-goldens
//
// Output: tool/screenshots/out/*.png (git-ignored). Not part of CI.
import 'dart:async';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/container_files.dart';
import 'package:gatget_node/app/file_browser.dart';
import 'package:gatget_node/app/file_clipboard.dart';
import 'package:gatget_node/app/file_home.dart';
import 'package:gatget_node/app/file_links.dart';
import 'package:gatget_node/app/file_tabs.dart';
import 'package:gatget_node/app/file_transfers.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/updates.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/demo/demo_maintenance.dart';
import 'package:gatget_node/data/demo/demo_repository.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/features/docker/docker_page.dart';
import 'package:gatget_node/features/files/add_connection.dart';
import 'package:gatget_node/features/files/archive_sheets.dart';
import 'package:gatget_node/features/files/container_access.dart';
import 'package:gatget_node/features/files/file_sheets.dart';
import 'package:gatget_node/features/files/found_shares.dart';
import 'package:gatget_node/features/files/places.dart';
import 'package:gatget_node/features/files/space_page.dart';
import 'package:gatget_node/features/files/trash_page.dart';
import 'package:gatget_node/features/storage/storage_page.dart';
import 'package:gatget_node/features/settings/settings_button.dart';
import 'package:gatget_node/features/settings/settings_page.dart';
import 'package:gatget_node/features/terminal/ssh_diagnosis_page.dart';
import 'package:gatget_node/features/terminal/terminal_sessions.dart';
import 'package:gatget_node/features/vpn/vpn_editor_page.dart';
import 'package:gatget_node/features/vpn/vpn_import.dart';
import 'package:gatget_node/features/vpn/vpn_profile_page.dart';
import 'package:gatget_node/ui/widgets/add_button.dart';
import 'package:gatget_node/ui/widgets/app_sheet.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:gatget_node/app/share_providers.dart';
import 'package:gatget_node/app/sync_providers.dart';
import 'package:gatget_node/features/sync/folder_picker_page.dart';
import 'package:gatget_node/features/sync/sync_editor_page.dart';
import 'package:gatget_node/features/sync/sync_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:xterm/xterm.dart';

import '../../test/helpers/access_backend.dart';
import '../../test/helpers/fake_shares.dart';
import '../../test/helpers/fake_vpn.dart';
import '../../test/helpers/faulty_repository.dart';
import '../../test/helpers/files_app.dart';
import '../../test/helpers/fonts.dart';
import '../../test/helpers/standalone.dart';
import '../../test/helpers/test_app.dart';
import '../../test/helpers/vpn_app.dart' hide settle;

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Roboto has no arrow. Phones take it from another font by themselves; here
/// it has to be told.
void _showArrows(WidgetTester tester) {
  InlineSpan mark(InlineSpan span) {
    if (span is! TextSpan) return span;
    final parts = span.text?.split('→') ?? const <String>[];
    return TextSpan(
      style: span.style,
      children: [
        for (final (i, part) in parts.indexed) ...[
          if (i > 0)
            const TextSpan(
              text: '→',
              style: TextStyle(fontFamily: 'monospace'),
            ),
          TextSpan(text: part),
        ],
        for (final child in span.children ?? const <InlineSpan>[]) mark(child),
      ],
    );
  }

  for (final p in tester.allRenderObjects.whereType<RenderParagraph>()) {
    if (p.text.toPlainText().contains('→')) p.text = mark(p.text);
  }
}

/// Scrolls what is on top until [f] can be tapped.
Future<void> _reach(WidgetTester tester, Finder f) async {
  for (var i = 0; i < 40 && f.hitTestable().evaluate().isEmpty; i++) {
    await tester.dragFrom(
      tester.view.physicalSize.center(Offset.zero) / tester.view.devicePixelRatio,
      Offset(0, i < 15 ? -90 : 90),
    );
    await settle(tester);
  }
}

/// The Docker page of the demo container with several Compose projects.
Future<void> _openDocker(WidgetTester tester, ProviderContainer container) async {
  container.read(routerProvider).go(Routes.docker);
  final targets = container.listen(maintenanceTargetsProvider, (_, _) {});
  await settle(tester);
  final target = targets.read().value!.firstWhere((t) => t.key == 'guest/100');
  targets.close();
  final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
  unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => DockerPage(target: target))));
  await settle(tester);
}

void main() {
  setUpAll(() async {
    final fonts = '${flutterRoot()}/bin/cache/artifacts/material_fonts';
    await loadFont('Roboto', [
      for (final w in ['Regular', 'Medium', 'Bold', 'Light']) '$fonts/Roboto-$w.ttf',
    ]);
    // Android has its own; without one here the terminal shows boxes.
    for (final mono in ['/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf', '/System/Library/Fonts/Menlo.ttc']) {
      if (File(mono).existsSync()) await loadFont('monospace', [mono]);
    }
    await loadFont('MaterialIcons', ['$fonts/MaterialIcons-Regular.otf']);
    final lucide = Directory('${pubCache()}/hosted/pub.dev')
        .listSync()
        .whereType<Directory>()
        .lastWhere((d) => d.path.contains('lucide_icons_flutter-'));
    await loadFont('packages/lucide_icons_flutter/Lucide', ['${lucide.path}/assets/lucide.ttf']);
  });

  // The pictures of the README: copy out/readme_*.png to docs/images/.
  for (final theme in ['dark', 'light']) {
    testWidgets('README $theme', (tester) async {
      debugDisableShadows = false;
      final container = await pumpApp(tester, prefs: {'settings': '{"theme":"$theme","lang":"en","refresh":0}'});
      Future<void> shot(String name) async {
        await settle(tester);
        _showArrows(tester);
        await tester.pump();
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/readme_$name.png'));
      }

      final router = container.read(routerProvider);
      await container.read(serversProvider.notifier).addDemo();
      if (theme == 'dark') {
        await shot('overview');
        router.go(Routes.instance(100));
        await shot('instance');
        router.go(Routes.terminal);
        await settle(tester);
        await tester.tap(find.text('Shell on pve'));
        await settle(tester);
        for (final command in ['uptime', 'pct list', 'df -h']) {
          container.read(terminalSessionsProvider).active!.terminal
            ..textInput(command)
            ..keyInput(TerminalKey.enter);
          await settle(tester);
        }
        await shot('terminal');
        await _openDocker(tester, container);
        await shot('docker');
      } else {
        router.go(Routes.instances);
        await shot('instances');
        router.go(Routes.maintenance);
        await shot('maintenance');
        router.go(Routes.instances);
        await settle(tester);
        await tester.tap(find.byType(FloatingActionButton));
        await settle(tester);
        await tester.tap(find.text('New container'));
        await shot('create');
        await systemBack(tester);
        await settle(tester);
        await _openDocker(tester, container);
        await tester.tap(find.text('Update immich …'));
        await shot('compose');
        tester.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
        await settle(tester);
        final id = SshHost.demoHost.id;
        await container.read(fileFavoritesProvider(id).notifier).toggle('/opt/homepage');
        await container.read(fileFavoritesProvider(id).notifier).toggle('/var/lib/vz/dump');
        unawaited(router.push(Routes.filesAbove(id)));
        await settle(tester);
        await tester.tap(find.byType(FilledButton).last);
        await settle(tester);
        unawaited(container.read(fileBrowserProvider((host: id, tab: 0)).notifier).open('/etc'));
        await shot('files');
        tester.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
        final server = container.read(activeServerProvider)!.id;
        await container.read(containerFilesProvider(server).notifier).setEnabled(enabled: true);
        router.go(Routes.files);
        await shot('files_home');
        router.go(Routes.sync);
        await shot('sync');
        router.go(Routes.filesOf(id, path: '/opt'));
        await settle(tester);
        router.go(Routes.filesOf(SshHost.demoGuestHost.id, path: '/srv/media/photos'));
        await settle(tester);
        await tester.tap(find.byType(FilledButton).last);
        await settle(tester);
        // The demo takes its time, and only the settling lets it pass.
        unawaited(() async {
          final homepage = await (await container.read(demoFilesProvider).open()).stat('/opt/homepage');
          container.read(fileClipboardProvider.notifier).take(SshHost.demoHost, [homepage], move: false);
        }());
        await settle(tester);
        await shot('files_tabs');
        unawaited(openSpacePage(tester.element(find.byType(Scaffold).last), SshHost.demoHost, '/'));
        await shot('files_space');
      }
      await unmountApp(tester);
      debugDisableShadows = true;
    });
  }

  for (final mode in ['dark', 'light']) {
    testWidgets('file tools $mode', (tester) async {
      debugDisableShadows = false;
      final node = DemoFiles(latency: Duration.zero, bytesPerSecond: 0);
      final guest = DemoFiles.guest(latency: Duration.zero, bytesPerSecond: 0);
      final container = await pumpApp(
        tester,
        prefs: {'settings': '{"theme":"$mode","lang":"de","refresh":0}'},
        overrides: [demoFilesProvider.overrideWithValue(node), demoGuestFilesProvider.overrideWithValue(guest)],
      );
      Future<void> shot(String name) async {
        await settle(tester);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/${mode}_$name.png'));
      }

      BuildContext top() => tester.element(find.byType(Scaffold).last);
      Future<void> back() async {
        await systemBack(tester);
        await settle(tester);
      }

      final router = container.read(routerProvider);
      await container.read(serversProvider.notifier).addDemo();
      await settle(tester);
      for (final (host, path) in [(SshHost.demoHost, '/opt'), (SshHost.demoGuestHost, '/srv/media/photos')]) {
        router.go(Routes.filesOf(host.id, path: path));
        await settle(tester);
        await tester.tap(find.byType(FilledButton).last);
        await settle(tester);
      }
      final fs = await node.open();
      final homepage = await fs.stat('/opt/homepage');
      container.read(fileClipboardProvider.notifier).take(SshHost.demoHost, [homepage], move: false);
      await shot('60_tabs_clipboard');
      unawaited(
        askCrossCopy(top(), container.read(fileClipboardProvider)!, SshHost.demoGuestHost, '/srv/media/photos'),
      );
      await shot('61_cross_copy');
      await back();
      container.read(fileClipboardProvider.notifier).clear();
      await settle(tester);
      await tester.tap(find.text('evening.png'));
      for (var i = 0; i < 4; i++) {
        await settle(tester);
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      }
      await shot('62_picture');
      await back();
      unawaited(openSpacePage(top(), SshHost.demoHost, '/'));
      await shot('63_space');
      await tester.tap(find.text('Größte Dateien'));
      await shot('63b_space_files');
      await back();
      final ops = FileOperations(fs);
      await Trash(ops).put(await fs.stat('/var/log/pveam.log'));
      await Trash(ops).put(homepage);
      unawaited(openTrashPage(top(), SshHost.demoHost));
      await shot('64_trash');
      await back();
      final archive = await fs.stat('/opt/homepage-before-update.tar.gz');
      final listing = (await tester.runAsync(() => ArchiveReader(fs, archive, ArchiveFormat.tarGz).list()))!;
      unawaited(
        showExtractPage(
          top(),
          archive.name,
          listing,
          directory: '/opt',
          folder: 'homepage-before-update',
          host: SshHost.demoHost,
        ),
      );
      await shot('65_unpack');
      await back();
      unawaited(showCompressSheet(top(), [archive], taken: const {}));
      await shot('66_pack');
      await back();
      unawaited(showPlacesSheet(top(), SshHost.demoHost));
      await shot('67_places');
      await back();
      unawaited(showAppSheet<void>(context: top(), showDragHandle: true, builder: (_) => const ConnectionKindSheet()));
      await shot('68_connect');
      await back();
      router.go(Routes.filesOf(SshHost.demoHost.id, path: '/etc/network', file: '/etc/network/interfaces'));
      await settle(tester);
      await tester.tap(find.byTooltip('Suchen'));
      await settle(tester);
      await tester.enterText(find.byType(TextField).first, 'vmbr0');
      await tester.enterText(find.byType(TextField).at(1), 'vmbr1');
      await shot('69_editor_find');
      await tester.tap(find.byTooltip('Alle ersetzen'));
      await settle(tester);
      await tester.tap(find.byTooltip('Speichern'));
      await shot('70_editor_changes');
      await back();
      await back();
      await tester.tap(find.text('Verwerfen'));
      await settle(tester);
      tester.view.physicalSize = const Size(1180, 760) * 2;
      container.read(fileTabsProvider.notifier)
        ..besides(container.read(fileTabsProvider).all.first.id)
        ..select(container.read(fileTabsProvider).all.last.id);
      await shot('71_two_panes');
      await unmountApp(tester);
      debugDisableShadows = true;
    });
  }

  for (final dark in [true, false]) {
    final mode = dark ? 'dark' : 'light';
    testWidgets('screens $mode', (tester) async {
      // flutter_test draws shadows as solid outlines by default.
      debugDisableShadows = false;
      final container = await pumpApp(tester, prefs: {'settings': '{"theme":"$mode","lang":"de","refresh":0}'});
      Future<void> shot(String name) async {
        await settle(tester);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/${mode}_$name.png'));
      }

      await shot('01_welcome');
      await container.read(serversProvider.notifier).addDemo();
      await shot('02_dashboard');

      await tester.tap(find.text('Systeme').last);
      await shot('03_instances');

      await tester.tap(find.byType(FloatingActionButton));
      await shot('03b_create');
      await tester.tap(find.text('Neuer Container'));
      await settle(tester);
      await tester.enterText(find.widgetWithText(TextFormField, 'Hostname'), 'wiki');
      await shot('03c_wizard');
      // System back leaves the wizard from its first step.
      await systemBack(tester);
      await settle(tester);

      await tester.tap(find.text('Fileserver'));
      await shot('04_detail');

      await tester.tap(find.text('Terminal').last);
      await settle(tester);
      await shot('05a_terminal_overview');
      await tester.tap(find.text('Shell auf pve'));
      await settle(tester);
      container.read(terminalSessionsProvider).active!.terminal
        ..textInput('pct list')
        ..keyInput(TerminalKey.enter);
      await shot('05_terminal');

      container.read(routerProvider).go(Routes.storage);
      await shot('06_storage');
      container.read(routerProvider).go(Routes.dashboard);
      await settle(tester);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
      await settle(tester);
      await tester.tap(find.byTooltip('Einstellungen'));
      await shot('07_settings');

      await unmountApp(tester);
      debugDisableShadows = true;
    });

    testWidgets('cluster $mode', (tester) async {
      debugDisableShadows = false;
      final container = await pumpApp(
        tester,
        size: const Size(360, 780),
        connector: FakeConnector(demo: ClusterRepository.new),
        prefs: {'settings': '{"theme":"$mode","lang":"de","refresh":0}'},
      );
      final servers = container.read(serversProvider.notifier);
      await servers.addDemo();
      final demo = container.read(serversProvider).profiles.single.id;
      await servers.save(const ServerProfile(id: 'other', name: 'Büro', host: 'office.invalid'));
      await servers.setActive(demo);
      container.read(routerProvider).go(Routes.instances);
      await settle(tester);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/areas/cluster_$mode.png'));
      await unmountApp(tester);
      debugDisableShadows = true;
    });

    for (final (name, size, scale) in [
      ('phone', const Size(393, 852), 1.0),
      ('small', const Size(320, 640), 1.3),
      ('tablet', const Size(1100, 760), 1.0),
    ]) {
      // Without Proxmox VE.
      testWidgets('alone $name $mode', (tester) async {
        debugDisableShadows = false;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        Future<void> shot(String shot) async {
          await settle(tester);
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/areas/${name}_${mode}_alone_$shot.png'));
        }

        await pumpApp(tester, size: size, prefs: {'settings': '{"theme":"$mode","lang":"de","refresh":0}'});
        await shot('0_welcome');
        await unmountApp(tester);
        for (final empty in [true, false]) {
          final container = await pumpApp(
            tester,
            size: size,
            prefs: standalonePrefs(
              lang: 'de',
              theme: mode,
              hosts: empty ? const [] : const [webHost, mediaHost],
              shares: empty ? const [] : const [nasShare],
            ),
          );
          for (final (i, route) in [
            Routes.dashboard,
            Routes.instances,
            Routes.maintenance,
            Routes.terminal,
            if (!empty) Routes.sshSystem(webHost.id),
          ].indexed) {
            container.read(routerProvider).go(route);
            await shot('${empty ? 'empty' : 'full'}_$i');
          }
          await unmountApp(tester);
        }
        debugDisableShadows = true;
      });

      // Folders that are kept the same: list, preview, editor, folder.
      testWidgets('sync $name $mode', (tester) async {
        debugDisableShadows = false;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final demos = {
          for (final h in DemoShares.hosts) h.id: DemoFiles.share(h.kind, latency: Duration.zero, bytesPerSecond: 0),
        };
        final container = await pumpApp(
          tester,
          size: size,
          overrides: [demoShareFilesProvider.overrideWith((_, id) => demos[id]!)],
          prefs: {'settings': '{"theme":"$mode","lang":"de","refresh":0}'},
        );
        await container.read(serversProvider.notifier).addDemo();
        Future<void> shot(String shot) async {
          await settle(tester);
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/areas/${name}_${mode}_sync_$shot.png'));
        }

        BuildContext context() => tester.element(find.byType(Scaffold).last);
        Future<void> back() async {
          tester.state<NavigatorState>(find.byType(Navigator).first).pop();
          await settle(tester);
        }

        container.read(routerProvider).go(Routes.sync);
        await settle(tester);
        final pairs = container.read(syncPairsProvider);
        await container.read(syncProvider.notifier).run(pairs.last);
        await shot('1_pairs');
        openSyncPage(context(), pairs.first.id, compare: true);
        await settle(tester);
        await settle(tester);
        await shot('2_preview');
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
        await shot('3_conflict');
        await back();
        unawaited(openSyncEditor(context(), pair: pairs.first));
        await shot('4_editor');
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
        await shot('5_editor_more');
        await back();
        final cloud = DemoShares.hosts.last;
        unawaited(
          Navigator.of(
            context(),
            rootNavigator: true,
          ).push(MaterialPageRoute<void>(builder: (_) => FolderPickerPage(host: cloud))),
        );
        await shot('6_folder');
        debugDisableShadows = true;
        await unmountApp(tester);
      });

      // Setting up a connection, with servers found on the systems of Proxmox.
      testWidgets('connect $name $mode', (tester) async {
        debugDisableShadows = false;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final finder = FakeShareFinder(
          there: {
            'Fileserver': [
              FakeShareFinder.smb('Fileserver', '192.168.178.11'),
              FakeShareFinder.cloud('Reverse-Proxy', 'cloud.example'),
            ],
            'Nextcloud': [
              FakeShareFinder.smb('Media', '192.168.178.20'),
              FakeShareFinder.cloud('Nextcloud-Test', '192.168.178.15', confirmed: false),
            ],
          },
        );
        final (:app, backend: _) = await realFilesApp(
          tester,
          size: size,
          finder: finder,
          hosts: const [webHost],
          settings: '{"theme":"$mode","lang":"de","refresh":0}',
        );
        Future<void> shot(String shot) async {
          await settle(tester);
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/areas/${name}_${mode}_connect_$shot.png'));
        }

        app.read(routerProvider).go(Routes.files);
        await shot('1_files');
        await tester.tap(find.widgetWithText(FilledButton, 'Verbindung hinzufügen'));
        await shot('2_kinds');
        await tester.tap(find.text('Netzwerkfreigabe (SMB)'));
        await shot('3_smb');
        await tester.tap(find.descendant(of: find.byType(FoundShares), matching: find.text('Fileserver')));
        await shot('4_smb_chosen');
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await settle(tester);
        await tester.tap(find.widgetWithText(FilledButton, 'Verbindung hinzufügen'));
        await settle(tester);
        await tester.tap(find.text('Nextcloud oder WebDAV'));
        await shot('5_cloud');
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await settle(tester);
        finder.there.clear();
        await tester.tap(find.widgetWithText(FilledButton, 'Verbindung hinzufügen'));
        await settle(tester);
        await tester.tap(find.text('Nextcloud oder WebDAV'));
        await shot('6_none');
        debugDisableShadows = true;
        await unmountApp(tester);
      });

      // The five main views with their halves.
      testWidgets('areas $name $mode', (tester) async {
        debugDisableShadows = false;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final container = await pumpApp(
          tester,
          size: size,
          overrides: [
            packageInfoProvider.overrideWith(
              (_) => PackageInfo(
                appName: 'GATGET Node',
                packageName: 'example.invalid',
                version: '0.12.1',
                buildNumber: '8',
              ),
            ),
          ],
          prefs: {'settings': '{"theme":"$mode","lang":"de","refresh":0}'},
        );
        await container.read(serversProvider.notifier).addDemo();
        final router = container.read(routerProvider);
        Future<void> shot(String shot) async {
          await settle(tester);
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/areas/${name}_${mode}_$shot.png'));
        }

        await shot('1_overview');
        await tester.scrollUntilVisible(find.text('Auslastung'), 200, scrollable: find.byType(Scrollable).first);
        await settle(tester);
        final finger = await tester.startGesture(tester.getCenter(find.text('Auslastung')));
        await tester.pump(const Duration(milliseconds: 700));
        for (var i = 0; i < 8; i++) {
          await finger.moveBy(const Offset(0, 12));
          await tester.pump(const Duration(milliseconds: 50));
        }
        await shot('1a_overview_drag');
        await finger.moveBy(const Offset(0, -96));
        await finger.up();
        final entry = find.text('Übersicht anpassen');
        await tester.scrollUntilVisible(entry, 300, scrollable: find.byType(Scrollable).first);
        await shot('1b_overview_end');
        await tester.tap(entry);
        await shot('1c_customize');
        await systemBack(tester);
        for (final (route, title) in [
          (Routes.instances, '2_systems'),
          (Routes.updatesArea, '3_updates'),
          (Routes.backups, '3b_backups'),
          (Routes.filesArea, '5_files'),
          (Routes.terminal, '4_terminal'),
          (Routes.storage, '5b_storage'),
        ]) {
          router.go(route);
          await shot(title);
          if (route != Routes.terminal) continue;
          await tester.tap(find.byTooltip('Hilfe zum Terminal'));
          await shot('4b_help');
          await systemBack(tester);
          await settle(tester);
          await tester.tap(find.byType(SettingsButton));
          await shot('6_settings');
          final list = find.descendant(of: find.byType(SettingsPage), matching: find.byType(Scrollable)).first;
          await tester.scrollUntilVisible(find.text('Über'), 200, scrollable: list);
          await tester.drag(list, const Offset(0, -400));
          await shot('6b_settings_end');
          await tester.tap(find.text('Über'));
          await shot('6c_settings_about');
          await systemBack(tester);
          await settle(tester);
        }
        final disk = find.byType(DiskRow);
        await tester.scrollUntilVisible(
          find.text('Physische Laufwerke'),
          200,
          scrollable: find.descendant(of: find.byType(StoragePage), matching: find.byType(Scrollable)).first,
        );
        await settle(tester);
        await tester.ensureVisible(disk.last);
        await settle(tester);
        await tester.tap(disk.last);
        await shot('5c_disk');
        await unmountApp(tester);
        debugDisableShadows = true;
      });
    }

    for (final (name, size, scale, hosts) in [
      ('phone', const Size(393, 852), 1.0, 14),
      ('small', const Size(320, 640), 1.3, 14),
      ('tablet', const Size(1100, 760), 1.0, 14),
      ('few', const Size(360, 780), 1.0, 2),
    ]) {
      // Several servers and systems, long names, one, two and many tabs.
      testWidgets('file pages $name $mode', (tester) async {
        debugDisableShadows = false;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        SshHost host(int i, String name, {String user = 'root'}) => SshHost(
          id: 'h$i',
          name: name,
          host: '192.0.2.${10 + i}',
          username: user,
          hostKeyFingerprint: 'SHA256:$i',
          hostKeyType: 'ssh-ed25519',
        );
        final all = [
          for (var i = 0; i < 5; i++) host(i, ''),
          host(5, 'NAS', user: 'files'),
          host(6, 'webserver-frankfurt.rechenzentrum.example', user: 'admin'),
          host(7, ''),
        ];
        final t = await realFilesApp(
          tester,
          size: size,
          hosts: hosts > 2 ? all : all.sublist(0, 2),
          settings: '{"theme":"$mode","lang":"de","refresh":0}',
          prefs: hosts > 2
              ? {
                  'files.systems.away':
                      '[{"kind":"node","name":"pve-keller"},{"kind":"lxc","name":"paperless","node":"pve-keller","id":201},'
                      '{"kind":"qemu","name":"windows-buchhaltung-archiv-2019","node":"pve-keller","id":202}]',
                }
              : const {},
        );
        final app = t.app;
        if (hosts > 2) {
          await app
              .read(serversProvider.notifier)
              .save(const ServerProfile(id: 'away', name: 'Büro', host: 'away.invalid'));
          await app.read(serversProvider.notifier).setActive('home');
          await app.read(sessionProvider.notifier).reconnect();
        }
        await settle(tester);
        final router = app.read(routerProvider);
        Future<void> shot(String step) async {
          await settle(tester);
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/${mode}_7_${name}_$step.png'));
        }

        router.go(Routes.files);
        await settle(tester);
        final systems = app.listen(knownSystemsProvider('home'), (_, _) {});
        final links = app.read(fileLinksProvider);
        for (final (i, s) in systems.read().take(hosts > 2 ? 5 : 1).indexed) {
          final h = app.read(sshHostsProvider.notifier).byId('h$i')!;
          await tester.runAsync(
            () => links.assign('home', s.target, (state: LinkState.proven, host: h, marks: const <String>{})),
          );
          await app.read(sshHostsProvider.notifier).nameAfter(h.id, s.target.name);
        }
        systems.close();
        await shot('home');
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -700));
        await shot('home_below');
        router.go(Routes.filesOf('h0', path: '/etc'));
        await shot('one_tab');
        router.go(Routes.filesOf('h1', path: '/var/lib/vz/template/iso'));
        await shot('two_tabs');
        await tester.tap(find.byTooltip('Mehr').last);
        await shot('menu');
        await systemBack(tester);
        if (hosts > 2) {
          if (size.width > 720) {
            app.read(fileTabsProvider.notifier).besides(app.read(fileTabsProvider).all.first.id);
            await shot('two_panes');
          }
          for (final (h, p) in [('h2', '/opt'), ('h3', '/var/log'), ('h5', '/srv'), ('h6', '/etc'), ('h7', '~')]) {
            app.read(fileTabsProvider.notifier).open(h, path: p);
            await settle(tester);
          }
          await shot('many_tabs');
          await tester.longPress(find.text('notes.md'));
          await shot('selection');
          router.go(Routes.files);
          app.read(fileHomeProvider.notifier)
            ..togglePin('h5')
            ..toggleGroup('rest');
          await tester.drag(find.byType(Scrollable).last, const Offset(0, 2000));
          await shot('home_rest');
        }
        await unmountApp(tester);
        debugDisableShadows = true;
      });
    }

    for (final (name, size, scale) in [
      ('phone', const Size(393, 852), 1.0),
      ('small', const Size(320, 640), 1.3),
      ('tablet', const Size(1100, 760), 1.0),
    ]) {
      // Files of containers through the node, questions, diagnosis, keys.
      testWidgets('container files $name $mode', (tester) async {
        debugDisableShadows = false;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        const own = SshHost(
          id: 'own',
          name: 'jellyfin',
          host: '127.0.0.1',
          port: 1,
          username: 'root',
          hostKeyFingerprint: 'SHA256:1',
          hostKeyType: 'ssh-ed25519',
        );
        const node = SshHost(
          id: 'n',
          name: 'pve',
          host: '192.0.2.2',
          username: 'root',
          hostKeyFingerprint: 'SHA256:2',
          hostKeyType: 'ssh-ed25519',
        );
        final t = await realFilesApp(
          tester,
          size: size,
          hosts: const [node, own],
          settings: '{"theme":"$mode","lang":"de","refresh":0}',
        );
        final app = t.app;
        t.backend.sshFacts = const SshServerFacts(
          program: SshProgram.openssh,
          running: false,
          enabled: false,
          ports: {2222},
          root: RootLogin.keysOnly,
          password: true,
          sftp: true,
        );
        final router = app.read(routerProvider);
        Future<void> shot(String step) async {
          await settle(tester);
          _showArrows(tester);
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/${mode}_8_${name}_$step.png'));
        }

        await shot('00_overview_folded');
        router.go(Routes.files);
        await settle(tester);
        final known = app.listen(knownSystemsProvider('home'), (_, _) {});
        final systems = known.read();
        known.close();
        Future<void> assign(bool Function(MaintenanceTarget t) which, SshHost h) => tester.runAsync(
          () => app.read(fileLinksProvider).assign('home', systems.firstWhere((s) => which(s.target)).target, (
            state: LinkState.proven,
            host: h,
            marks: const <String>{},
          )),
        );
        await assign((t) => t.kind == SystemKind.node, node);
        await assign((t) => t.vmid == 100, own);
        await shot('01_home_offer');
        BuildContext context() => tester.element(find.byType(Navigator).last);
        unawaited(showContainerAccess(context(), 'home'));
        await shot('02_risks');
        await systemBack(tester);
        await tester.runAsync(() => app.read(containerFilesProvider('home').notifier).setEnabled(enabled: true));
        await shot('03_home_containers');
        final row = find.textContaining('Über Proxmox · ');
        await tester.ensureVisible(row.first);
        await settle(tester);
        await tester.tap(row.first);
        await shot('04_container');
        final place = app.read(containerHostsProvider).first;
        router.go(Routes.filesOf(place.id, path: '/etc'));
        await settle(tester);
        Future<void> menu(String file, String entry) async {
          await _reach(tester, find.byTooltip('Aktionen für $file'));
          await tester.tap(find.byTooltip('Aktionen für $file').last);
          await settle(tester);
          if (entry.isEmpty) return;
          await _reach(tester, find.text(entry));
          await tester.tap(find.text(entry).last);
          await settle(tester);
        }

        await menu('hosts', '');
        await shot('05_menu');
        await systemBack(tester);
        await settle(tester);
        await menu('hosts', 'Eigentümer ändern');
        await shot('06_owner');
        await systemBack(tester);
        await settle(tester);
        await menu('hosts', 'Löschen');
        await shot('07_delete_critical');
        await systemBack(tester);
        await settle(tester);

        unawaited(
          tester
              .state<NavigatorState>(find.byType(Navigator).last)
              .push(MaterialPageRoute<void>(builder: (_) => const SshDiagnosisPage(host: own))),
        );
        await settle(tester);
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
        await shot('08_diagnosis');
        final look = find.text('Im System nachsehen');
        if (look.evaluate().isNotEmpty) {
          await tester.ensureVisible(look);
          await tester.tap(look);
          await shot('09_diagnosis_inside');
        }
        await systemBack(tester);
        await settle(tester);
        router.go(Routes.files);
        await settle(tester);
        await _reach(tester, find.byTooltip('Aktionen für Fileserver'));
        await tester.tap(find.byTooltip('Aktionen für Fileserver').last);
        await shot('10_host_menu');
        await _reach(tester, find.text('SSH-Verbindung löschen'));
        await tester.tap(find.text('SSH-Verbindung löschen').last);
        await shot('11_host_delete');
        await unmountApp(tester);
        debugDisableShadows = true;
      });

      testWidgets('terminal keys $name $mode', (tester) async {
        debugDisableShadows = false;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final app = await pumpApp(tester, size: size, prefs: {'settings': '{"theme":"$mode","lang":"de","refresh":0}'});
        await app.read(serversProvider.notifier).addDemo();
        await settle(tester);
        app.read(routerProvider).go(Routes.terminal);
        await settle(tester);
        await _reach(tester, find.text('Demo SSH'));
        await tester.tap(find.text('Demo SSH').hitTestable().first);
        await settle(tester);
        if (find.byType(AlertDialog).evaluate().isNotEmpty) {
          await tester.tap(find.byType(FilledButton).last);
          await settle(tester);
        }
        Future<void> shot(String step) async {
          await settle(tester);
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/${mode}_9_${name}_$step.png'));
        }

        await tester.tap(find.text('Ctrl').first);
        await tester.pump();
        await tester.tap(find.text('Shift').first);
        await shot('keys');
        await tester.tap(find.byTooltip('Vollbild').first);
        await shot('fullscreen');
        await unmountApp(tester);
        debugDisableShadows = true;
      });
    }

    testWidgets('files $mode', (tester) async {
      debugDisableShadows = false;
      final container = await pumpApp(
        tester,
        prefs: {'settings': '{"theme":"$mode","lang":"de","refresh":0}'},
        overrides: [demoFilesProvider.overrideWithValue(DemoFiles(latency: Duration.zero, bytesPerSecond: 6 << 20))],
      );
      Future<void> shot(String name) async {
        await settle(tester);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/${mode}_$name.png'));
      }

      final router = container.read(routerProvider);
      await container.read(serversProvider.notifier).addDemo();
      await settle(tester);
      router.go(Routes.terminal);
      await shot('40_terminal_files');
      final id = SshHost.demoHost.id;
      await container.read(fileFavoritesProvider(id).notifier).toggle('/opt/homepage');
      await container.read(fileFavoritesProvider(id).notifier).toggle('/var/lib/vz/dump');
      unawaited(router.push(Routes.filesAbove(id)));
      await settle(tester);
      await tester.tap(find.byType(FilledButton).last);
      await settle(tester);
      final browser = container.read(fileBrowserProvider((host: id, tab: 0)).notifier);
      unawaited(browser.open('/opt/homepage'));
      await shot('41_files');
      await tester.tap(find.byTooltip('Aktionen für compose.yaml'));
      await shot('42_file');
      await tester.tap(find.text('Als Text öffnen'));
      await shot('43_editor');
      await systemBack(tester);
      await settle(tester);
      browser.selectAll(container.read(fileViewProvider));
      await shot('44_selection');
      browser.clearSelection();
      await settle(tester);
      await tester.tap(find.byTooltip('Aktionen für config'));
      await settle(tester);
      await tester.ensureVisible(find.text('Löschen'));
      await settle(tester);
      await tester.tap(find.text('Löschen'));
      await shot('45_delete');
      await tester.tap(find.text('Endgültig löschen'));
      await shot('45b_delete_for_good');
      await tester.tap(find.text('Abbrechen'));
      await settle(tester);
      for (final f in await container.read(deviceFilesProvider).pickFiles()) {
        container.read(fileTransfersProvider.notifier).upload(SshHost.demoHost, f, '/opt/homepage/${f.name}');
      }
      await shot('46_transfer');
      await tester.tap(find.textContaining('rack-video').last);
      await shot('47_transfers');
      await systemBack(tester);
      await settle(tester);
      await systemBack(tester);
      router.go(Routes.files);
      await shot('48_files_home');
      await tester.pump(const Duration(seconds: 20));
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -900));
      await shot('49_files_home_more');
      tester.view.physicalSize = const Size(320, 640) * 2;
      await tester.drag(find.byType(Scrollable).last, const Offset(0, 2000));
      await shot('49b_files_home_small');
      router.go(Routes.instance(100));
      await settle(tester);
      await tester.scrollUntilVisible(find.text('SSH · Fileserver SSH'), 200, scrollable: find.byType(Scrollable).last);
      await shot('49c_instance_files');
      await unmountApp(tester);
      debugDisableShadows = true;
    });

    testWidgets('docker $mode', (tester) async {
      debugDisableShadows = false;
      late DemoMaintenanceBackend backend;
      final container = await pumpApp(
        tester,
        prefs: {'settings': '{"theme":"$mode","lang":"de","refresh":0}'},
        overrides: [
          maintenanceBackendProvider.overrideWith(
            (ref) => backend = DemoMaintenanceBackend(
              ref.watch(repositoryProvider) as DemoProxmoxRepository,
              jobDuration: const Duration(seconds: 2),
            ),
          ),
        ],
      );
      Future<void> shot(String name) async {
        await settle(tester);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/${mode}_$name.png'));
      }

      final router = container.read(routerProvider);
      await container.read(serversProvider.notifier).addDemo();
      await settle(tester);
      router.go(Routes.docker);
      await shot('30_docker_area');
      final targets = container.listen(maintenanceTargetsProvider, (_, _) {});
      await settle(tester);
      final target = targets.read().value!.firstWhere((t) => t.key == 'guest/100');
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => DockerPage(target: target))));
      await shot('31_docker');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
      await shot('32_docker_more');
      await tester.tap(find.text('uptime-kuma'));
      await shot('33_container');
      await tester.tap(find.text('Logs'));
      await shot('34_logs');
      nav.pop();
      nav.pop();
      await settle(tester);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
      await settle(tester);
      await tester.tap(find.text('Images'));
      await shot('35_images');
      await tester.tap(find.text('Container'));
      await settle(tester);
      await tester.tap(find.text('immich aktualisieren …'));
      await shot('36_update');
      await tester.tap(find.text('Jetzt aktualisieren'));
      await shot('37_progress');
      backend.jobDuration = Duration.zero;
      await tester.pump(const Duration(seconds: 6));
      await shot('38_result');
      nav.popUntil((r) => r.isFirst);
      router.go(Routes.maintenance);
      await shot('39_maintenance');
      targets.close();
      await unmountApp(tester);
      debugDisableShadows = true;
    });

    testWidgets('maintenance $mode', (tester) async {
      debugDisableShadows = false;
      final container = await pumpApp(
        tester,
        prefs: {'settings': '{"theme":"$mode","lang":"de","refresh":0}'},
        overrides: [
          maintenanceBackendProvider.overrideWith(
            (ref) => DemoMaintenanceBackend(
              ref.watch(repositoryProvider) as DemoProxmoxRepository,
              jobDuration: const Duration(hours: 1),
            ),
          ),
        ],
      );
      Future<void> shot(String name) async {
        await settle(tester);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/${mode}_$name.png'));
      }

      final router = container.read(routerProvider);
      await container.read(serversProvider.notifier).addDemo();
      (container.read(repositoryProvider) as DemoProxmoxRepository).systems['node/pve']!.rebootFlag = true;
      await settle(tester);
      router.go(Routes.maintenance);
      await shot('10_maintenance');
      router.go(Routes.instanceUpdates(100));
      await shot('11_guest_updates');
      await tester.tap(find.text('Updates installieren …'));
      await shot('12_install');
      await tester.tap(find.text('Jetzt installieren'));
      await shot('13_progress');
      await systemBack(tester);
      router.go(Routes.nodeUpdates('pve'));
      await shot('14_node_updates');
      router.go(Routes.instanceUpdates(103));
      await settle(tester);
      await tester.dragUntilVisible(
        find.textContaining('Upgrade auf'),
        find.byType(Scrollable).last,
        const Offset(0, -200),
      );
      await tester.tap(find.textContaining('Upgrade auf'));
      await shot('15_upgrade');
      await systemBack(tester);

      // An installation that failed, and its repair in the console.
      (container.read(maintenanceBackendProvider) as DemoMaintenanceBackend).jobDuration = Duration.zero;
      router.go(Routes.instanceUpdates(105));
      await settle(tester);
      await tester.tap(find.text('Nach Updates suchen'));
      await settle(tester);
      await tester.tap(find.text('Updates installieren …'));
      await settle(tester);
      await tester.tap(find.text('Jetzt installieren'));
      await settle(tester);
      await shot('16_failed');
      await tester.tap(find.text('Pakete nicht vollständig installiert'));
      await settle(tester);
      await tester.tap(find.text('Einfügen'));
      await shot('17_guide');
      router.go(Routes.dashboard);
      await shot('18_dashboard');
      router.go(Routes.instance(100));
      await shot('19_instance');
      router.go(Routes.maintenance);
      await settle(tester);
      await tester.dragUntilVisible(
        find.text('Mehrere nacheinander aktualisieren'),
        find.byType(Scrollable).first,
        const Offset(0, -200),
      );
      await shot('20_maintenance_end');
      await tester.tap(find.text('Mehrere nacheinander aktualisieren'));
      await shot('21_guided');
      await tester.tap(find.byType(FilledButton).last);
      await shot('22_guided_run');
      tester.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
      for (final (route, name) in [
        (Routes.upgrades, '23_upgrades'),
        (Routes.nodeCertificates, '24_certificates'),
        (Routes.templates, '25_templates'),
        (Routes.updateHistory, '26_history'),
      ]) {
        router.go(route);
        await shot(name);
      }
      tester.view.physicalSize = const Size(320, 640) * tester.view.devicePixelRatio;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      router.go(Routes.maintenance);
      await shot('27_small_large_text');

      await unmountApp(tester);
      debugDisableShadows = true;
    });

    testWidgets('access $mode', (tester) async {
      debugDisableShadows = false;
      final repo = FaultyRepository()..rootShell = false;
      final container = await pumpApp(
        tester,
        connector: FaultyConnector(
          repo,
          client: ProxmoxClient(
            endpoint: testServer.endpoint,
            httpClient: MockClient((_) async => http.Response('{"data":{"version":"9.1.2","release":"9.1"}}', 200)),
          ),
        ),
        prefs: {
          'settings': '{"theme":"$mode","lang":"de","refresh":0}',
          'servers': ServerProfile.encodeList(const [testServer]),
          'servers.active': 'one',
          'ssh.hosts': SshHost.encodeList(const [
            SshHost(id: 'a', name: 'pve root', host: 'pve.example.invalid', username: 'root'),
            SshHost(id: 'b', name: 'nas', host: 'nas.example.invalid', username: 'root'),
          ]),
        },
        overrides: [
          maintenanceBackendProvider.overrideWith(
            (ref) => AccessBackend(
              DemoMaintenanceBackend(ref.watch(repositoryProvider) as FaultyRepository),
              repo,
              (_) => null,
            ),
          ),
        ],
      );
      await container.read(boundSecretsProvider).write(testServer.secretKey, testServer.credentialBinding, 'example');
      await container.read(sessionProvider.notifier).reconnect();
      await settle(tester);
      Future<void> shot(String name) async {
        await settle(tester);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/${mode}_$name.png'));
      }

      container.read(routerProvider).go(Routes.maintenance);
      await shot('30_no_access');
      container.read(routerProvider).go(Routes.instanceUpdates(105));
      await shot('31_container_no_access');
      await tester.tap(find.text('Nach Updates suchen'));
      await shot('32_access');
      await systemBack(tester);
      repo.rootShell = true;
      repo.extraTasks.add(runningTask('vzdump', id: '101'));
      container.read(routerProvider).go(Routes.node('pve'));
      await settle(tester);
      await tester.scrollUntilVisible(find.text('Knoten neu starten'), 300, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text('Knoten neu starten'));
      await settle(tester);
      await tester.tap(find.text('Knoten neu starten'));
      await shot('33_restart');
      await systemBack(tester);
      await unmountApp(tester);
      debugDisableShadows = true;
    });
  }

  for (final (theme, lang) in [('dark', 'de'), ('light', 'en')]) {
    testWidgets('VPN $theme', (tester) async {
      debugDisableShadows = false;
      final phone = FakeVpn()..goMobile();
      final import = sampleConfig(endpoint: 'abc123.myfritz.net:51820');
      final vpn = sampleProfile(import);
      final container = await pumpApp(
        tester,
        prefs: vpnPrefs(lang: lang, theme: theme, profiles: [vpn]),
        connector: vpnConnector(phone),
        overrides: vpnOverrides(phone),
      );
      await storeSecrets(container, vpn: (vpn, import));
      container.read(sessionProvider.notifier).reconnect().ignore();
      Future<void> shot(String name) async {
        await settle(tester);
        await settle(tester);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/vpn_${name}_$theme.png'));
      }

      final router = container.read(routerProvider);
      await settle(tester);
      await shot('dashboard');
      router.go(Routes.vpn);
      await shot('list');
      await tester.tap(find.byType(AddButton));
      await shot('add');
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      router.go(Routes.vpnProfile('vpn1'));
      await shot('profile');
      final nav = Navigator.of(tester.element(find.byType(VpnProfilePage)));
      for (final (name, page) in [
        (
          'import',
          VpnImportPage(
            import: sampleConfig(allowed: '0.0.0.0/0', endpoint: 'abc123.myfritz.net:51820'),
          ),
        ),
        ('editor', VpnEditorPage(profile: vpn)),
      ]) {
        nav.push(MaterialPageRoute<void>(builder: (_) => page)).ignore();
        await shot(name);
        nav.pop();
        await settle(tester);
      }
      phone.startOther();
      router.go(Routes.dashboard);
      for (var i = 0; i < 4; i++) {
        await settle(tester);
      }
      await shot('blocked');
      await unmountApp(tester);
      debugDisableShadows = true;
    });
  }
}
