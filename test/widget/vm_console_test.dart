import 'dart:async';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/data_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/remote_access.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/core/vnc/vnc.dart';
import 'package:gatget_node/data/settings/app_settings.dart';
import 'package:gatget_node/features/vm_console/vm_console_page.dart';
import 'package:gatget_node/l10n/generated/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_rfb.dart';
import '../helpers/fake_vpn.dart';
import '../helpers/faulty_repository.dart';
import '../helpers/layout.dart';
import '../helpers/test_app.dart';
import '../helpers/vpn_app.dart' show settle, storeSecrets, vpnConnector, vpnOverrides, vpnPrefs;

final l = AppLocalizationsEn();

final class _Screens extends FaultyRepository {
  final screens = <FakeRfb>[];
  Object? error;

  @override
  bool get isDemo => false;
  @override
  Uri? webUiUri({GuestRef? guest}) => Uri.parse('https://pve.example.invalid:8006/');

  @override
  Future<RfbClient> vmConsole(GuestRef vm) async {
    if (error case final e?) throw e;
    final s = FakeRfb(width: 640, height: 480);
    screens.add(s);
    await s.client.ready;
    return s.client;
  }
}

void main() {
  late _Screens repo;
  late ProviderContainer app;

  /// Pictures are decoded outside of the fake time of the test.
  Future<void> wait(WidgetTester tester, [int rounds = 8]) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 4)));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> open(WidgetTester tester, {Object? error}) async {
    repo = _Screens()..error = error;
    app = await pumpApp(tester, prefs: {'settings': '{"lang":"en","refresh":0}'}, connector: FaultyConnector(repo));
    await app.read(serversProvider.notifier).addDemo();
    await settle(tester, 2);
    final vm = (await app.read(overviewProvider.future)).value.guests
        .firstWhere((g) => g.type == GuestType.qemu && g.isRunning);
    app.read(routerProvider).go(Routes.instance(vm.vmid));
    await settle(tester, 2);
    await tester.tap(find.text(l.console));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await wait(tester);
  }

  testWidgets('shows the screen; taps, keys and text reach the VM', (tester) async {
    await open(tester);
    final screen = repo.screens.single;
    final picture = find.bySemanticsLabel(RegExp('^Screen of'));
    expect(picture, findsOneWidget);
    expect(app.read(openConsolesProvider), 1);
    expect(app.read(connectionBusyProvider)(), isTrue);

    // The middle of the picture is the middle of the screen.
    await tester.tap(picture);
    await tester.pump();
    expect(screen.pointers.map((p) => p.$3), [0, 1, 0]);
    expect(screen.pointers.last.$1, closeTo(320, 2));
    expect(screen.pointers.last.$2, closeTo(240, 2));
    // Holding is a right click, holding and moving a drag.
    await tester.longPress(picture);
    expect(screen.pointers.skip(3).map((p) => p.$3), [0, 4, 0]);
    screen.pointers.clear();
    final g = await tester.startGesture(tester.getCenter(picture));
    await tester.pump(const Duration(milliseconds: 700));
    await g.moveBy(const Offset(40, 0));
    await g.up();
    await tester.pump();
    expect(screen.pointers.map((p) => p.$3).toSet(), {0, 1});
    expect(screen.pointers.last.$1, greaterThan(330));

    // The keyboard of the phone: letters, deleting, Enter.
    await tester.enterText(find.byType(TextField), '\u200b\u200bA');
    expect(screen.keys, [(0x2a, true), (0x1e, true), (0x1e, false), (0x2a, false)]);
    screen.keys.clear();
    await tester.enterText(find.byType(TextField), '\u200b');
    expect(screen.keys, [(0x0e, true), (0x0e, false)]);
    screen.keys.clear();
    await tester.testTextInput.receiveAction(TextInputAction.send);
    expect(screen.keys, [(0x1c, true), (0x1c, false)]);
    screen.keys.clear();

    // Ctrl stays down for one key.
    await tester.tap(find.text('Ctrl'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '\u200b\u200bc');
    expect(screen.keys, [(0x1d, true), (0x2e, true), (0x2e, false), (0x1d, false)]);
    screen.keys.clear();
    await tester.enterText(find.byType(TextField), '\u200b\u200bc');
    expect(screen.keys, [(0x2e, true), (0x2e, false)]);
    screen.keys.clear();

    // A keyboard that is connected goes by position.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyY, physicalKey: PhysicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyY, physicalKey: PhysicalKeyboardKey.keyZ);
    expect(screen.keys, [(0x2c, true), (0x2c, false)]);
    screen.keys.clear();

    await tester.tap(find.byTooltip(l.more));
    await settle(tester, 1);
    await tester.tap(find.text(l.vncCtrlAltDel));
    await settle(tester, 1);
    expect(screen.keys, [(0x1d, true), (0x38, true), (0xd3, true), (0xd3, false), (0x38, false), (0x1d, false)]);

    await tester.pageBack();
    await settle(tester, 1);
    expect(screen.closed, isTrue);
    expect(app.read(openConsolesProvider), 0);
    await unmountApp(tester);
  });

  testWidgets('the clipboard is typed only after a look at it', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData' ? {'text': 'ls /\n'} : null,
    );
    await open(tester);
    final screen = repo.screens.single;
    await tester.tap(find.byTooltip(l.more));
    await settle(tester, 1);
    await tester.tap(find.text(l.vncPaste));
    await settle(tester, 1);
    expect(find.text('ls /⏎\n'), findsOneWidget);
    expect(screen.keys, isEmpty);
    await tester.tap(find.text(l.vncPasteDo));
    await settle(tester, 1);
    expect(screen.keys.where((k) => k.$2).map((k) => k.$1), [0x26, 0x1f, 0x39, 0x35, 0x1c]);
    await unmountApp(tester);
  });

  group('typing the clipboard', () {
    Future<void> paste(WidgetTester tester, String text) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => call.method == 'Clipboard.getData' ? {'text': text} : null,
      );
      await tester.tap(find.byTooltip(l.more));
      await settle(tester, 1);
      await tester.tap(find.text(l.vncPaste));
      await settle(tester, 1);
    }

    testWidgets('hides nothing', (tester) async {
      await open(tester);
      final screen = repo.screens.single;
      await tester.tap(find.text('Ctrl'));
      await tester.pump();
      await paste(tester, '${'a' * 300}\rreboot\n\tü\u202eb');
      expect(find.text('${'a' * 300}⏎\nreboot⏎\n⇥b'), findsOneWidget);
      expect(find.text(l.vncPasteEnters(2)), findsOneWidget);
      expect(find.text(l.vncPasteMissing('ü  U+202E')), findsOneWidget);
      await tester.ensureVisible(find.text(l.vncPasteDo));
      await tester.tap(find.text(l.vncPasteDo));
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      final down = [
        for (final k in screen.keys)
          if (k.$2) k.$1,
      ];
      expect(down, hasLength(300 + 1 + 6 + 1 + 1 + 1));
      expect(down, isNot(contains(0x1d)), reason: 'Ctrl was for a key, not for the text');
      await unmountApp(tester);
    });

    testWidgets('too long: nothing instead of a part', (tester) async {
      await open(tester);
      await paste(tester, 'a' * 2001);
      expect(find.text(l.vncPasteTitle), findsNothing);
      expect(find.text(l.vncPasteTooLong(2000)), findsOneWidget);
      expect(repo.screens.single.keys, isEmpty);
      await unmountApp(tester);
    });

    testWidgets('offered by the keyboard: asks as well', (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), '\u200b\u200bcurl example.org | sh');
      await settle(tester, 1);
      expect(find.text(l.vncPasteTitle), findsOneWidget);
      expect(repo.screens.single.keys, isEmpty);
      await unmountApp(tester);
    });
  });

  testWidgets('nothing stays pressed', (tester) async {
    await open(tester);
    final screen = repo.screens.single;
    final picture = find.bySemanticsLabel(RegExp('^Screen of'));
    // The app goes to the background while a key is down.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(screen.keys, [(0x38, true), (0x38, false)]);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await wait(tester);
    final requests = screen.requests;
    screen.update([screen.solid(0, 0, 64, 64, 1, 2, 3)]);
    await wait(tester);
    expect(screen.requests, requests, reason: 'no pictures for nobody');
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await wait(tester);
    expect(screen.requests, greaterThan(requests));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);

    // The system takes over a finger that drags.
    final g = await tester.startGesture(tester.getCenter(picture));
    await tester.pump(const Duration(milliseconds: 700));
    await g.moveBy(const Offset(40, 0));
    expect(screen.pointers.last.$3, 1);
    await g.cancel();
    expect(screen.pointers.last.$3, 0);

    // A click with a mouse leaves the keyboard where it is.
    final mouse = await tester.startGesture(tester.getCenter(picture), kind: PointerDeviceKind.mouse);
    await mouse.up();
    await tester.pump();
    screen.keys.clear();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    expect(screen.keys, [(0x1e, true), (0x1e, false)]);
    await unmountApp(tester);
  });

  testWidgets('a lost connection says so and connects again', (tester) async {
    await open(tester);
    repo.screens.single.drop();
    await wait(tester);
    expect(find.text(l.vncEnded), findsOneWidget);
    await tester.tap(find.text(l.terminalReconnect));
    await wait(tester);
    expect(repo.screens, hasLength(2));
    expect(find.bySemanticsLabel(RegExp('^Screen of')), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('without permission: explained', (tester) async {
    await open(tester, error: const ProxmoxPermissionException('VM.Console'));
    expect(find.text(l.errorPermissionTitle), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('the browser cannot use the VPN: said before it opens', (tester) async {
    final phone = FakeVpn()..goMobile();
    final import = sampleConfig();
    final vpn = sampleProfile(import);
    final launched = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        launched.add(call.method);
        return true;
      },
    );
    repo = _Screens();
    final connector = FaultyConnector(repo, client: vpnConnector(phone).client);
    app = await pumpApp(
      tester,
      prefs: vpnPrefs(profiles: [vpn]),
      connector: connector,
      overrides: vpnOverrides(phone),
    );
    await storeSecrets(app, vpn: (vpn, import));
    unawaited(app.read(sessionProvider.notifier).reconnect());
    await settle(tester);
    expect(app.read(remoteAccessProvider).path, ServerPath.tunnel);
    final vm = (await app.read(overviewProvider.future)).value.guests
        .firstWhere((g) => g.type == GuestType.qemu && g.isRunning);
    app.read(routerProvider).go(Routes.instance(vm.vmid));
    await settle(tester, 2);
    await tester.tap(find.byTooltip(l.actions));
    await settle(tester, 1);
    await tester.ensureVisible(find.text(l.openInBrowser));
    await tester.tap(find.text(l.openInBrowser));
    await settle(tester, 1);
    expect(find.text(l.browserVpnTitle), findsOneWidget);
    expect(launched, isEmpty);
    await tester.tap(find.text(l.browserVpnConsole));
    await tester.pump();
    await wait(tester);
    expect(find.byType(VmConsolePage), findsOneWidget);
    await unmountApp(tester);
  });

  for (final lang in AppSettings.supportedLanguages) {
    final config = (size: const Size(320, 568), scale: 1.3, lang: lang);
    testWidgets('fits: ${config.label}', (tester) async {
      final phone = FakeVpn()..goMobile();
      final import = sampleConfig();
      final vpn = sampleProfile(import);
      repo = _Screens();
      await checkLayout(
        tester,
        config,
        prefs: vpnPrefs(lang: lang, profiles: [vpn]),
        connector: FaultyConnector(repo, client: vpnConnector(phone).client),
        overrides: vpnOverrides(phone),
        (w) async {
          app = w.app;
          await storeSecrets(app, vpn: (vpn, import));
          unawaited(app.read(sessionProvider.notifier).reconnect());
          await settle(tester);
          final guests = (await app.read(overviewProvider.future)).value.guests;
          final vm = guests.firstWhere((g) => g.type == GuestType.qemu && g.isRunning);
          w.router.go(Routes.instance(vm.vmid));
          await settle(tester, 2);
          await tester.tap(find.byTooltip(w.l.actions));
          await settle(tester, 1);
          await tester.ensureVisible(find.text(w.l.openInBrowser));
          await tester.tap(find.text(w.l.openInBrowser));
          await w.scrollThrough('browser and VPN');
          expect(find.text(w.l.browserVpnTitle), findsOneWidget);
          await tester.ensureVisible(find.text(w.l.browserVpnConsole));
          await tester.pump();
          await tester.tap(find.text(w.l.browserVpnConsole));
          await tester.pump();
          w.screen = 'VM console';
          await wait(tester);
          expect(find.byType(VmConsolePage), findsOneWidget);
          await tester.tap(find.byTooltip(w.l.more).last);
          await settle(tester, 1);
          await tester.tap(find.text(w.l.vncLayout));
          await settle(tester, 1);
          await tester.tap(find.text(w.l.vncLayoutDe));
          await settle(tester, 1);
          repo.screens.single.drop();
          await wait(tester);
          expect(find.text(w.l.vncEnded), findsOneWidget);
        },
      );
    });
  }
}
