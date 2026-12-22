import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/core/proxmox/json.dart' show pathSegment;
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/connection/server_connector.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/features/dashboard/dashboard_page.dart';
import 'package:gatget_node/features/tasks/task_runner.dart';
import 'package:gatget_node/ui/context_ext.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/faulty_repository.dart';
import '../helpers/test_app.dart';
import '../widget/management_flows_test.dart' show settle;

/// Whatever is open or half confirmed when the active server changes must
/// not act on the new server (ADR 0023).
const _a = ServerProfile(id: 'a', name: 'Alpha', host: 'a.example.invalid', tokenId: 'root@pam!x');
const _b = ServerProfile(id: 'b', name: 'Beta', host: 'b.example.invalid', tokenId: 'root@pam!x');

base class _Repo extends FaultyRepository {
  final writes = <String>[];

  @override
  Future<String> powerAction(GuestRef ref, PowerAction action) {
    writes.add('${action.name} ${ref.vmid}');
    return super.powerAction(ref, action);
  }

  @override
  Future<String> deleteGuest(GuestRef ref) {
    writes.add('delete ${ref.vmid}');
    return super.deleteGuest(ref);
  }

  @override
  Future<String> createSnapshot(GuestRef ref, String name, {String? description, bool includeRam = false}) {
    writes.add('snapshot ${ref.vmid}');
    return super.createSnapshot(ref, name, description: description, includeRam: includeRam);
  }
}

final class _Connector implements ServerConnector {
  final repos = <String, _Repo>{};

  @override
  Future<CertificateInfo> probeCertificate(ProxmoxEndpoint endpoint) => throw UnimplementedError();

  @override
  ProxmoxClient createClient(ServerProfile profile) => ProxmoxClient(
    endpoint: profile.endpoint,
    httpClient: MockClient((_) async => http.Response('{"data":{"version":"9.1.2","release":"9.1"}}', 200)),
  );

  @override
  ProxmoxRepository createRepository(ServerProfile profile, ProxmoxClient? client) =>
      repos.putIfAbsent(profile.id, _Repo.new);
}

Future<(ProviderContainer, _Connector)> _open(WidgetTester tester, String route) async {
  final connector = _Connector();
  final app = await pumpApp(
    tester,
    connector: connector,
    prefs: {
      'settings': '{"lang":"en","refresh":0}',
      'servers': ServerProfile.encodeList([_a, _b]),
      'servers.active': 'a',
    },
  );
  for (final p in [_a, _b]) {
    await app.read(secretStoreProvider).write(p.secretKey, 'gnb1:${p.credentialBinding}:secret');
  }
  await app.read(sessionProvider.notifier).reconnect();
  await settle(tester);
  app.read(routerProvider).go(route);
  await settle(tester);
  expect(connector.repos.keys, contains('a'));
  return (app, connector);
}

void main() {
  test('sheets are opened on the root navigator only', () {
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (f.path.endsWith('app_sheet.dart') || !f.path.endsWith('.dart')) continue;
      expect(f.readAsStringSync(), isNot(contains('showModalBottomSheet')), reason: f.path);
    }
  });

  testWidgets('a confirmed forced stop does not reach the server that became active', (tester) async {
    final (app, c) = await _open(tester, Routes.instance(100));
    await tester.tap(find.byTooltip('Actions').first);
    await settle(tester, steps: 4);
    await tester.tap(find.text('Force stop').last);
    await settle(tester, steps: 4);
    expect(find.textContaining('Server: Alpha'), findsOneWidget);

    await app.read(serversProvider.notifier).setActive('b');
    await settle(tester);
    final confirm = find.widgetWithText(FilledButton, 'Force stop');
    if (confirm.evaluate().isNotEmpty) await tester.tap(confirm.last);
    await settle(tester);
    expect(c.repos['a']!.writes, isEmpty);
    expect(c.repos['b']?.writes ?? const [], isEmpty);
    await unmountApp(tester);
  });

  testWidgets('a sheet covers the navigation bar', (tester) async {
    await _open(tester, Routes.instance(100));
    await tester.tap(find.byTooltip('Actions').first);
    await settle(tester, steps: 4);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('pages without an address close with a server switch', (tester) async {
    final (app, c) = await _open(tester, Routes.instance(100));
    final page = tester.element(find.byTooltip('Actions').first);
    unawaited(Navigator.of(page).push(MaterialPageRoute<void>(builder: (_) => const Text('half finished'))));
    await settle(tester);
    expect(find.text('half finished'), findsOneWidget);
    await app.read(serversProvider.notifier).setActive('b');
    await settle(tester);
    expect(find.text('half finished'), findsNothing);
    expect(c.repos['a']!.writes, isEmpty);
    await unmountApp(tester);
  });

  testWidgets('the root password never goes to another server', (tester) async {
    final (app, c) = await _open(tester, Routes.dashboard);
    await app.read(serversProvider.notifier).setActive('b');
    await settle(tester);
    final root = app.read(rootSessionProvider.notifier);
    await expectLater(root.signIn('for-alpha', serverId: 'a'), throwsA(isA<ServerChangedException>()));
    await expectLater(root.signIn('for-alpha', serverId: null), throwsA(isA<ServerChangedException>()));
    await expectLater(
      root.completeTfa(
        const TfaChallenge(userId: 'root@pam', ticket: 't'),
        '123456',
        serverId: 'a',
      ),
      throwsA(isA<ServerChangedException>()),
    );
    expect(c.repos['a']!.passwords, isEmpty);
    expect(c.repos['b']!.passwords, isEmpty);
    await unmountApp(tester);
  });

  testWidgets('a lost answer is unknown, not failed', (tester) async {
    final (_, c) = await _open(tester, Routes.dashboard);
    final context = tester.element(find.byType(DashboardPage));
    final ref = context as WidgetRef;
    for (final (error, unknown) in <(Exception, bool)>[
      (const ProxmoxConnectionException('reset'), true),
      (const ProxmoxApiException('no answer', statusCode: 595), true),
      (const ProxmoxApiException('refused', statusCode: 500), false),
      (const ProxmoxPermissionException('no'), false),
    ]) {
      final done = runTask(
        context,
        ref,
        title: 'Delete web',
        node: 'pve',
        serverId: 'a',
        showProgress: false,
        start: (_) async => throw error,
      );
      await settle(tester, steps: 4);
      final l = context.l10n;
      expect(find.text(unknown ? l.taskUnknown('Delete web') : l.taskFailedTitle('Delete web')), findsOneWidget);
      Navigator.of(context, rootNavigator: true).pop();
      await settle(tester, steps: 4);
      expect(await done, isFalse);
    }
    expect(c.repos['a']!.writes, isEmpty);
    await unmountApp(tester);
  });

  test('a path segment cannot address something else', () {
    for (final bad in ['', '.', '..']) {
      expect(() => pathSegment(bad), throwsArgumentError);
    }
    expect(pathSegment('../100'), '..%2F100');
    expect(pathSegment('before update'), 'before%20update');
  });
}
