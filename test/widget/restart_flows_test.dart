import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/restart_providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/demo/demo_maintenance.dart';
import 'package:gatget_node/data/demo/demo_repository.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/features/terminal/ssh_host_page.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/access_backend.dart';
import '../helpers/faulty_repository.dart';
import '../helpers/test_app.dart';
import 'backup_flows_test.dart' show settle;
import 'maintenance_flows_test.dart' show scrollTo, tapText;

typedef Opened = ({ProviderContainer app, FaultyRepository repo, FaultyBackend backend});

/// Demo homelab behind the demo server, or – with [real] – behind a server
/// that counts as a real one.
Future<Opened> open(
  WidgetTester tester,
  String route, {
  bool real = false,
  List<SshHost> ssh = const [],
  bool reachable = true,
  List<Override> overrides = const [],
}) async {
  final repo = FaultyRepository(taskDuration: const Duration(milliseconds: 100))..rootShell = reachable;
  late FaultyBackend backend;
  final app = await pumpApp(
    tester,
    connector: FaultyConnector(
      repo,
      client: ProxmoxClient(
        endpoint: testServer.endpoint,
        httpClient: MockClient((_) async => http.Response('{"data":{"version":"9.1.2","release":"9.1"}}', 200)),
      ),
    ),
    prefs: {
      'settings': '{"lang":"en","refresh":0}',
      if (real) 'servers': ServerProfile.encodeList(const [testServer]),
      if (real) 'servers.active': 'one',
      'ssh.hosts': SshHost.encodeList(ssh),
    },
    overrides: [
      maintenanceBackendProvider.overrideWith(
        (ref) => backend = AccessBackend(
          DemoMaintenanceBackend(ref.watch(repositoryProvider) as DemoProxmoxRepository, jobDuration: Duration.zero),
          repo,
          (key) => linkedHost(ref, 'one', key),
        ),
      ),
      ...overrides,
    ],
  );
  if (real) {
    await app.read(boundSecretsProvider).write(testServer.secretKey, testServer.credentialBinding, 'example');
    await app.read(sessionProvider.notifier).reconnect();
  } else {
    await app.read(serversProvider.notifier).addDemo();
  }
  await settle(tester);
  app.read(routerProvider).go(route);
  await settle(tester);
  app.read(maintenanceBackendProvider);
  return (app: app, repo: repo, backend: backend);
}

Finder button(String label) =>
    find.ancestor(of: find.text(label).last, matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));

bool enabled(WidgetTester tester, String label) =>
    tester.widget<ButtonStyleButton>(button(label).first).onPressed != null;

void main() {
  group('restart', () {
    testWidgets('node: offered below the search, lists what it affects, proves the result', (tester) async {
      final t = await open(tester, Routes.nodeUpdates('pve'));
      t.repo.systems['node/pve']!.rebootFlag = true;
      await tapText(tester, 'Check for updates');
      await scrollTo(tester, find.text('Restart now'));
      final need = find.textContaining(RegExp('Restart (needed|recommended)'));
      expect(need, findsWidgets);
      expect(
        tester.getTopLeft(find.text('Restart now')).dy,
        greaterThan(tester.getTopLeft(find.text('Check for updates')).dy),
      );
      await tapText(tester, 'Restart now');
      expect(find.text('Restart pve?'), findsOneWidget);
      for (final g in (await t.repo.overview()).guests.where((g) => g.isRunning)) {
        expect(find.textContaining('${g.name} (${g.vmid})'), findsWidgets);
      }
      expect(find.textContaining('loses its connection'), findsOneWidget);
      await scrollTo(tester, find.byType(TextField));
      expect(enabled(tester, 'Restart now'), isFalse);
      await tester.enterText(find.byType(TextField).last, 'pve');
      await tester.pump();
      await tapText(tester, 'Restart now', steps: 2);
      expect(t.repo.nodeRequests, 1);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      await tester.pump(const Duration(seconds: 5));
      await settle(tester, steps: 20);
      expect(find.text('Restarted'), findsOneWidget);
      await tapText(tester, 'Close');
      await tester.pump(const Duration(seconds: 6));
      await settle(tester);
      expect(need, findsNothing);
      expect(find.text('Restart now'), findsNothing);
      expect(t.repo.nodeRequests, 1);
      await unmountApp(tester);
    });

    testWidgets('cancelling sends nothing', (tester) async {
      final t = await open(tester, Routes.node('pve'));
      await tapText(tester, 'Reboot node');
      expect(find.text('Restart pve?'), findsOneWidget);
      await tapText(tester, 'Cancel');
      expect(find.text('Restart pve?'), findsNothing);
      await tapText(tester, 'Reboot node');
      await systemBack(tester);
      await settle(tester);
      expect(t.repo.nodeRequests, 0);
      await unmountApp(tester);
    });

    testWidgets('a running backup has to be accepted explicitly', (tester) async {
      final t = await open(tester, Routes.node('pve'));
      t.repo.extraTasks.add(runningTask('vzdump', id: '101'));
      await tapText(tester, 'Reboot node');
      expect(find.textContaining('Running right now:'), findsOneWidget);
      await scrollTo(tester, find.byType(TextField));
      await tester.enterText(find.byType(TextField).last, 'pve');
      await tester.pump();
      expect(enabled(tester, 'Restart now'), isFalse);
      await tapText(tester, 'Restart anyway and interrupt this');
      expect(enabled(tester, 'Restart now'), isTrue);
      await unmountApp(tester);
    });

    testWidgets('container that does not shut down: nothing is forced without a decision of its own', (tester) async {
      final t = await open(
        tester,
        Routes.instance(100),
        overrides: [
          restartTimingProvider.overrideWithValue(const RestartTiming(hangsAfter: Duration(milliseconds: 200))),
        ],
      );
      t.repo.hangs = true;
      await tester.tap(find.text('Reboot').first, warnIfMissed: false);
      await settle(tester);
      expect(find.textContaining('Nothing is forced'), findsOneWidget);
      await tapText(tester, 'Restart now');
      expect(find.text('The container does not shut down'), findsNothing);
      // Limits go by the clock of the device, not of the test.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(find.text('The container does not shut down'), findsWidgets);
      expect(t.repo.forced, 0);

      await tapText(tester, 'Switch off and restart …');
      expect(t.repo.forced, 0, reason: 'first the consequences');
      expect(find.textContaining('pulling the plug'), findsOneWidget);
      await tapText(tester, 'Back');
      await tapText(tester, 'Cancel the restart', steps: 30);
      expect(find.text('Restart cancelled'), findsWidgets);
      expect(t.repo.stoppedTasks, 1);
      expect(t.repo.forced, 0);
      await unmountApp(tester);
    });

    testWidgets('missing rights are explained', (tester) async {
      final t = await open(tester, Routes.maintenance);
      t.repo.granted = const PermissionSet({'VM.Audit'});
      t.app.read(routerProvider).go(Routes.instance(100));
      await settle(tester);
      await tester.tap(find.text('Reboot').first, warnIfMissed: false);
      await settle(tester);
      expect(find.textContaining('VM.PowerMgmt'), findsOneWidget);
      expect(find.textContaining('/vms/100'), findsOneWidget);
      expect(find.text('Restart now'), findsNothing);
      expect(t.repo.guestRequests, 0);
      await unmountApp(tester);
    });

    testWidgets('container: from the result of an update, with one request for two taps', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(100));
      await tapText(tester, 'Install updates …');
      await tapText(tester, 'Install now', steps: 20);
      await tapText(tester, 'Restart now');
      expect(find.byType(TextField), findsNothing, reason: 'one confirmation is enough for a guest');
      final confirm = find.text('Restart now').last;
      await tester.tap(confirm);
      await tester.tap(confirm, warnIfMissed: false);
      await tester.pump();
      expect(t.repo.guestRequests, 1);
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(find.text('Restarted'), findsNothing, reason: 'an uptime of zero proves nothing');
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1200)));
      await tester.pump(const Duration(seconds: 5));
      await settle(tester, steps: 20);
      expect(find.text('Restarted'), findsOneWidget);
      expect(t.repo.guestRequests, 1);
      await unmountApp(tester);
    });
  });

  group('access', () {
    final right = SshHost(id: 'r', name: 'Mein Host', host: 'pve.example.invalid', username: 'root');
    final wrong = SshHost(id: 'w', name: 'wrong', host: '192.0.2.77', username: 'root');

    testWidgets('is asked for when installing, not before; the root password is not kept', (tester) async {
      final t = await open(tester, Routes.nodeUpdates('pve'), real: true, reachable: false);
      t.backend.editReport = (r) => t.repo.hasRootShell ? r : _apiOnly(r);
      expect(find.textContaining('SSH'), findsNothing);
      await tapText(tester, 'Check for updates');
      expect(find.text('Security updates: not known'), findsOneWidget);
      expect(find.textContaining('SSH'), findsNothing);

      await tapText(tester, 'Install updates …');
      expect(find.text('Access to pve'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'nope');
      await tester.pump();
      await tapText(tester, 'Sign in');
      expect(find.text('Access to pve'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);

      t.repo.askSecondFactor = true;
      await tester.enterText(find.byType(TextField), 'example');
      await tester.pump();
      await tapText(tester, 'Sign in');
      await tester.enterText(find.byType(TextField).last, '123456');
      await tester.pump();
      await tester.tap(find.byWidgetPredicate((w) => w is FilledButton).last);
      await settle(tester, steps: 20);
      // Straight on to what the user wanted.
      expect(find.textContaining('Install 4 updates?'), findsOneWidget);
      expect(t.backend.starts, 0);
      final kv = t.app.read(keyValueStoreProvider);
      for (final key in ['servers', 'ssh.hosts', 'maintenance.one', 'maintenance.ssh']) {
        expect(kv.getString(key) ?? '', isNot(contains('nope')));
      }
      expect(t.app.read(sshHostsProvider), isEmpty);
      await unmountApp(tester);
    });

    testWidgets('a matching SSH host is suggested, a wrong machine is refused', (tester) async {
      final t = await open(tester, Routes.maintenance, real: true, reachable: false, ssh: [wrong, right]);
      final containers = (await t.repo.overview()).guests.where((g) => g.type == GuestType.lxc && g.isRunning).length;
      expect(find.text('Once, for $containers containers'), findsOneWidget);
      await tapText(tester, 'Set up access to pve');
      expect(find.textContaining('seems to be this system'), findsOneWidget);
      final other = find.descendant(of: find.byType(BottomSheet), matching: find.text('wrong'));
      expect(other, findsNothing);
      await tapText(tester, '1 other SSH host');
      await tester.ensureVisible(other);
      await tester.tap(other);
      await settle(tester);
      expect(find.text('This is a different machine'), findsOneWidget);
      expect(t.app.read(maintenanceViewProvider).links, isEmpty);
      await tapText(tester, 'Close');
      // Back to the choice.
      final mine = find.descendant(of: find.byType(BottomSheet), matching: find.text('Mein Host'));
      await tester.ensureVisible(mine);
      await tester.tap(mine);
      await settle(tester);
      expect(t.app.read(maintenanceViewProvider).links, {'node/pve': 'r'});
      expect(find.text('Set up access to pve'), findsNothing);
      await unmountApp(tester);
    });

    testWidgets('a root console without a shell is explained instead of asking again', (tester) async {
      final t = await open(tester, Routes.maintenance, real: true, ssh: [right]);
      (t.backend as AccessBackend).noShell = true;
      t.app.read(routerProvider).go(Routes.instanceUpdates(105));
      await settle(tester);
      await tapText(tester, 'Check for updates');
      expect(find.textContaining('gave no usable shell'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Mein Host'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('a new SSH connection is prefilled, and no account is saved twice', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(105), real: true, reachable: false, ssh: [right]);
      expect(find.textContaining('The first time, the app asks for access'), findsOneWidget);
      await tapText(tester, 'Check for updates');
      await tapText(tester, 'New SSH connection');
      expect(find.byType(SshHostPage), findsOneWidget);
      String field(int i) => tester.widget<TextField>(find.byType(TextField).at(i)).controller!.text;
      expect([field(0), field(1), field(2), field(3)], ['pve.example.invalid', 'root', '22', 'pve']);
      await tapText(tester, 'Save', steps: 20);
      expect(find.byType(SshHostPage), findsNothing);
      expect(t.app.read(sshHostsProvider), hasLength(1), reason: 'the existing one is used');
      expect(t.app.read(maintenanceViewProvider).links, {'node/pve': 'r'});
      // Back on the page, and the check the user asked for ran.
      expect(find.text('Updates · Jellyfin-App'), findsOneWidget);
      expect(t.backend.checks, 1);
      await unmountApp(tester);
    });
  });
}

SystemReport _apiOnly(SystemReport r) => SystemReport(
  checkedAt: r.checkedAt,
  ident: '',
  os: r.os,
  packageManager: r.packageManager,
  updates: [for (final u in r.updates) PackageUpdate(name: u.name, from: u.from, to: u.to)],
  viaApi: true,
);
