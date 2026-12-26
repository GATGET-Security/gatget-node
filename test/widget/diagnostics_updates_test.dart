import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/diagnostics.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/updates.dart';
import 'package:gatget_node/data/platform/platform_bridge.dart';
import 'package:gatget_node/data/updates/release.dart';
import 'package:gatget_node/data/updates/update_service.dart';
import 'package:gatget_node/features/settings/diagnostics_page.dart';
import 'package:gatget_node/features/settings/settings_page.dart';
import 'package:gatget_node/features/settings/updates_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../helpers/test_app.dart';
import 'management_flows_test.dart' show settle;

const _ours = 'aa11';
const _theirs = 'bb22';
final _sum = 'c' * 64;

/// GitHub without the network.
final class FakeUpdateService extends UpdateService {
  FakeUpdateService(this.result);

  UpdateCheck result;
  int checks = 0;

  @override
  Future<UpdateCheck> check(SemVer installed) async {
    checks++;
    return result;
  }

  @override
  Future<String> fetchText(ReleaseAsset asset) async => '$_sum  ${asset.name}';

  @override
  Future<String> download(ReleaseAsset asset, File target, {void Function(int, int)? onProgress}) async {
    onProgress?.call(asset.size ~/ 2, asset.size);
    onProgress?.call(asset.size, asset.size);
    return _sum;
  }
}

/// Android's package manager without Android.
final class FakeBridge extends PlatformBridge {
  FakeBridge(this.directory, {this.candidateSigner = _ours});

  final Directory directory;
  String candidateSigner;
  final installs = <String>[];
  String installResult = 'needsPermission';
  String? sharedText;

  @override
  Future<bool> shareText(String text, {required String subject}) async {
    sharedText = text;
    return true;
  }

  @override
  Future<String?> systemInfo() async => 'Android 15 (SDK 35)';

  @override
  Future<PackageFacts?> installedPackage() async =>
      const PackageFacts(packageName: 'dev.gatget.node', versionCode: 100, signers: {_ours});

  @override
  Future<PackageFacts?> inspectApk(String path) async =>
      PackageFacts(packageName: 'dev.gatget.node', versionCode: 200, signers: {candidateSigner});

  @override
  Future<String?> updateDirectory() async => directory.path;

  @override
  Future<String> installApk(String path) async {
    installs.add(path);
    return installResult;
  }
}

GithubRelease _release() => GithubRelease.fromJson({
  'tag_name': 'v9.9.9',
  'html_url': 'https://github.com/$releaseRepository/releases/tag/v9.9.9',
  'assets': [
    {
      'name': 'gatget-node-9.9.9.apk',
      'size': 26 * 1024 * 1024,
      'browser_download_url': 'https://github.com/$releaseRepository/releases/download/v9.9.9/gatget-node-9.9.9.apk',
    },
    {
      'name': 'gatget-node-9.9.9.apk.sha256',
      'size': 90,
      'browser_download_url':
          'https://github.com/$releaseRepository/releases/download/v9.9.9/gatget-node-9.9.9.apk.sha256',
    },
  ],
})!;

final _packageInfo = PackageInfo(
  appName: 'GATGET Node',
  packageName: 'dev.gatget.node',
  version: '0.2.1',
  buildNumber: '100',
);

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('updates'));
  tearDown(() => dir.deleteSync(recursive: true));

  /// Taps a button on the updates page, scrolling it into view first.
  Future<void> tapKey(WidgetTester tester, String key) async {
    final list = find.descendant(of: find.byType(UpdatesPage), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.byKey(Key(key)), 150, scrollable: list);
    await tester.ensureVisible(find.byKey(Key(key)));
    await settle(tester, steps: 2);
    await tester.tap(find.byKey(Key(key)));
    await settle(tester, steps: 2);
  }

  Future<void> openSettingsRow(WidgetTester tester, String title) async {
    await tester.tap(find.byTooltip('Settings').first);
    await settle(tester, steps: 4);
    final list = find.descendant(of: find.byType(SettingsPage), matching: find.byType(Scrollable)).first;
    if (title == 'Diagnostics') {
      await tester.scrollUntilVisible(find.text('About'), 200, scrollable: list);
      await settle(tester, steps: 2);
      await tester.tap(find.text('About'));
      await settle(tester, steps: 4);
    }
    await tester.scrollUntilVisible(find.text(title), 200, scrollable: list);
    await tester.ensureVisible(find.text(title));
    await settle(tester, steps: 2);
    await tester.tap(find.text(title));
    await settle(tester, steps: 4);
  }

  testWidgets('diagnostics: sanitized report to share or copy, clearable', (tester) async {
    final bridge = FakeBridge(dir);
    final container = await pumpApp(
      tester,
      prefs: {},
      size: const Size(360, 740),
      overrides: [
        platformBridgeProvider.overrideWithValue(bridge),
        packageInfoProvider.overrideWith((_) => _packageInfo),
      ],
    );
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    container
        .read(diagnosticsLogProvider)
        .error('test', const SocketException('Failed host lookup: pve.example.invalid', osError: OSError('x', 7)));

    await openSettingsRow(tester, 'Diagnostics');
    expect(find.byType(DiagnosticsPage), findsOneWidget);
    expect(find.textContaining('1 error'), findsOneWidget);
    expect(find.textContaining('connected to demo'), findsOneWidget);

    await tester.tap(find.text('Share report'));
    await settle(tester, steps: 2);
    final report = bridge.sharedText!;
    expect(report, contains('App: 0.2.1 (build 100)'));
    expect(report, contains('System: Android 15 (SDK 35)'));
    expect(report, contains('Servers: 1 (1 demo)'));
    expect(report, contains('SocketException(os=7)'));
    expect(report, isNot(contains('Failed host lookup')));
    expect(report, isNot(contains('pve.example.invalid')));
    expect(report, isNot(contains('demo.gatget.local')));
    expect(report, isNot(contains('Homeserver')));

    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.tap(find.text('Copy report'));
    await settle(tester, steps: 2);
    expect(clipboard, contains('GATGET Node diagnostics'));
    expect(find.text('Report copied to the clipboard'), findsOneWidget);

    await tester.tap(find.text('Clear log'));
    await settle(tester, steps: 2);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settle(tester, steps: 2);
    expect(container.read(diagnosticsLogProvider).events, isEmpty);
    expect(find.text('No entries yet.'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('updates: private repository and up-to-date answers', (tester) async {
    final service = FakeUpdateService(const NoPublicRelease());
    final container = await pumpApp(
      tester,
      prefs: {},
      size: const Size(320, 640),
      overrides: [
        updateServiceProvider.overrideWithValue(service),
        platformBridgeProvider.overrideWithValue(FakeBridge(dir)),
        packageInfoProvider.overrideWith((_) => _packageInfo),
      ],
    );
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    expect(service.checks, 0, reason: 'no automatic check unless the user turns it on');

    await openSettingsRow(tester, 'App updates');
    expect(find.byType(UpdatesPage), findsOneWidget);
    expect(find.text('AA:11'), findsOneWidget, reason: 'installed signing certificate');
    await tapKey(tester, 'update-check');
    expect(find.textContaining('repository is private'), findsOneWidget);

    service.result = UpToDate(_release());
    await tapKey(tester, 'update-check');
    expect(find.text('GATGET Node is up to date.'), findsOneWidget);
    expect(find.textContaining('Last checked'), findsOneWidget);
    expect(service.checks, 2);
    await unmountApp(tester);
  });

  testWidgets('updates: a foreign signature is never offered', (tester) async {
    final bridge = FakeBridge(dir, candidateSigner: _theirs);
    final container = await pumpApp(
      tester,
      prefs: {},
      size: const Size(360, 740),
      overrides: [
        updateServiceProvider.overrideWithValue(FakeUpdateService(UpdateAvailable(_release()))),
        platformBridgeProvider.overrideWithValue(bridge),
        packageInfoProvider.overrideWith((_) => _packageInfo),
      ],
    );
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    await openSettingsRow(tester, 'App updates');
    await tapKey(tester, 'update-check');
    expect(find.text('Version 9.9.9 is available'), findsOneWidget);

    await tapKey(tester, 'update-download');
    expect(container.read(updateControllerProvider).problems, [ApkProblem.signatureMismatch]);
    expect(find.text('This APK is not offered for installation.'), findsOneWidget);
    expect(find.textContaining('different certificate'), findsOneWidget);
    expect(find.byKey(const Key('update-install')), findsNothing);
    expect(bridge.installs, isEmpty);
    await unmountApp(tester);
  });

  testWidgets('updates: a verified APK goes to the system installer', (tester) async {
    final bridge = FakeBridge(dir);
    final container = await pumpApp(
      tester,
      prefs: {'settings': '{"updateCheck":true}'},
      size: const Size(393, 852),
      overrides: [
        updateServiceProvider.overrideWithValue(FakeUpdateService(UpdateAvailable(_release()))),
        platformBridgeProvider.overrideWithValue(bridge),
        packageInfoProvider.overrideWith((_) => _packageInfo),
      ],
    );
    await container.read(serversProvider.notifier).addDemo();
    await settle(tester);
    // The automatic check (turned on) found the release: a badge and a hint.
    expect(container.read(updateControllerProvider).available?.version.toString(), '9.9.9');
    expect(find.byType(Badge), findsWidgets);
    await openSettingsRow(tester, 'App updates');

    await tapKey(tester, 'update-download');
    expect(find.text('All checks passed.'), findsOneWidget);
    await tapKey(tester, 'update-install');
    expect(bridge.installs.single, endsWith('update-9.9.9.apk'));
    expect(find.textContaining('Allow GATGET Node to install apps'), findsOneWidget);
    await unmountApp(tester);
  });
}
