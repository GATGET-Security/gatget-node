import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/demo/demo_maintenance.dart';
import 'package:gatget_node/data/demo/demo_repository.dart';
import 'package:gatget_node/data/maintenance/backend.dart';
import 'package:gatget_node/data/maintenance/records.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';
import 'package:gatget_node/features/terminal/terminal_sessions.dart';
import 'package:gatget_node/ui/widgets/cards.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';
import 'backup_flows_test.dart' show settle;

/// The demo backend with faults a test can switch on.
base class FaultyBackend implements MaintenanceBackend {
  FaultyBackend(this.inner);
  final DemoMaintenanceBackend inner;

  int starts = 0;
  int checks = 0;
  int statusCalls = 0;
  int readinessCalls = 0;

  /// The request may have arrived, its answer got lost.
  bool loseStartAnswer = false;

  /// Whether there is a root shell on the node.
  bool reachable = true;
  Object? checkError;
  SystemReport Function(SystemReport)? editReport;
  ProxmoxChecklist? proxmoxChecklist;

  @override
  Future<SystemReport> check(MaintenanceTarget target, {required bool refresh, SshPrompter? prompter}) async {
    checks++;
    if (checkError != null) throw checkError!;
    final r = await inner.check(target, refresh: refresh, prompter: prompter);
    return editReport?.call(r) ?? r;
  }

  @override
  Future<StartResult> start(
    MaintenanceTarget target, {
    required String jobId,
    required String ident,
    required String planDigest,
    SshPrompter? prompter,
  }) async {
    starts++;
    if (loseStartAnswer) {
      inner.offline = true;
      return const StartResult(StartOutcome.unknown);
    }
    return inner.start(target, jobId: jobId, ident: ident, planDigest: planDigest, prompter: prompter);
  }

  @override
  Future<JobStatus> status(MaintenanceTarget target, String jobId, {SshPrompter? prompter}) {
    statusCalls++;
    return inner.status(target, jobId, prompter: prompter);
  }

  @override
  Future<ReadinessFacts> readiness(MaintenanceTarget target, {SshPrompter? prompter}) {
    readinessCalls++;
    return inner.readiness(target, prompter: prompter);
  }

  @override
  Future<List<String>> changelog(MaintenanceTarget target, PackageUpdate update) => inner.changelog(target, update);

  @override
  Future<ProxmoxChecklist> checklist(MaintenanceTarget target, {SshPrompter? prompter}) async =>
      proxmoxChecklist ?? await inner.checklist(target, prompter: prompter);

  @override
  Future<void> verifyHost(MaintenanceTarget target, SshHost host, {SshPrompter? prompter}) =>
      inner.verifyHost(target, host, prompter: prompter);

  @override
  bool canReachNode(String node) => reachable;

  @override
  Future<BootState> bootState(MaintenanceTarget target, {SshPrompter? prompter}) =>
      inner.bootState(target, prompter: prompter);

  @override
  Future<RestartOutcome> restart(MaintenanceTarget target, BootState state, {SshPrompter? prompter}) =>
      inner.restart(target, state, prompter: prompter);

  @override
  void dropConnections(MaintenanceTarget target) {}

  @override
  void resetConnections() {}

  @override
  void dispose() {}
}

const _second = ServerProfile(id: 'two', name: 'Second', host: 'two.example.invalid', tokenId: 'root@pam!gatget');

/// Mocked HTTP only, for the sign-in to the second server.
ProxmoxClient _client() => ProxmoxClient(
  endpoint: _second.endpoint,
  httpClient: MockClient((_) async => http.Response('{"data":{"version":"9.1.2","release":"9.1"}}', 200)),
);

/// Demo app at [route]. The demo runs on the real clock, so waiting for a
/// job means waiting for [jobDuration].
Future<({ProviderContainer app, FaultyBackend backend, DemoProxmoxRepository repo})> open(
  WidgetTester tester,
  String route, {
  Duration jobDuration = Duration.zero,
}) async {
  late FaultyBackend backend;
  final app = await pumpApp(
    tester,
    connector: FakeConnector(client: _client()),
    prefs: {'settings': '{"lang":"en","refresh":0}'},
    overrides: [
      maintenanceBackendProvider.overrideWith(
        (ref) => backend = FaultyBackend(
          DemoMaintenanceBackend(ref.watch(repositoryProvider) as DemoProxmoxRepository, jobDuration: jobDuration),
        ),
      ),
    ],
  );
  await app.read(serversProvider.notifier).addDemo();
  await settle(tester);
  app.read(routerProvider).go(route);
  await settle(tester);
  app.read(maintenanceBackendProvider);
  return (app: app, backend: backend, repo: app.read(repositoryProvider) as DemoProxmoxRepository);
}

/// Scrolls the page – or the sheet above it – not a scrollable inside it.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 25 && finder.evaluate().isEmpty; i++) {
    final outer = find.byType(BottomSheet).evaluate().isNotEmpty ? find.byType(BottomSheet) : find.byType(PageList);
    await tester.drag(
      find.descendant(of: outer.last, matching: find.byType(Scrollable)).first,
      const Offset(0, -300),
      warnIfMissed: false,
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  if (finder.evaluate().isNotEmpty) await tester.ensureVisible(finder.first);
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> tapText(WidgetTester tester, String text, {int steps = 12}) async {
  await scrollTo(tester, find.text(text));
  await tester.tap(find.text(text).last);
  await settle(tester, steps: steps);
}

String screenText(TerminalTab tab) => tab.terminal.buffer.getText();

void main() {
  group('overview', () {
    testWidgets('dashboard entry leads to the overview and from there to a system', (tester) async {
      final t = await open(tester, Routes.dashboard);
      await tapText(tester, 'Updates & maintenance');
      expect(find.textContaining('3 systems with updates'), findsOneWidget);
      expect(find.text('Not checked'), findsNWidgets(3));
      expect(find.text('Up to date'), findsOneWidget);
      // Opening pages asks no system.
      expect(t.backend.checks, 0);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Security'));
      await settle(tester, steps: 3);
      expect(find.text('Pi-hole'), findsNothing);
      await tapText(tester, 'Fileserver');
      expect(find.text('Updates · Fileserver'), findsOneWidget);
      expect(find.text('8 updates available'), findsOneWidget);
      await systemBack(tester);
      await settle(tester);
      expect(find.text('Updates & maintenance'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('"check all" leaves stopped guests alone', (tester) async {
      final t = await open(tester, Routes.maintenance);
      await tapText(tester, 'Check 7 systems', steps: 30);
      expect(t.backend.checks, 7);
      expect(find.textContaining('8 of 8'), findsNothing);
      expect(find.textContaining('7 of 8 systems checked'), findsOneWidget);
      expect(find.text('Stopped'), findsOneWidget);
      final o = await t.repo.overview();
      expect(o.guests.firstWhere((g) => g.vmid == 201).isRunning, isFalse);
      await unmountApp(tester);
    });

    testWidgets('finds newer container templates', (tester) async {
      await open(tester, Routes.maintenance);
      await tapText(tester, 'Look for newer templates');
      expect(find.text('Alpine Linux 3.22'), findsOneWidget);
      expect(find.text('Version 20251016 available'), findsOneWidget);
      expect(find.text('Debian 13 (standard)'), findsNothing);
      await unmountApp(tester);
    });
  });

  group('installing', () {
    testWidgets('shows system and consequences, then the result and what is left to do', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(100));
      await tapText(tester, 'Install updates …');
      expect(find.text('Install 8 updates?'), findsOneWidget);
      expect(find.text('LXC 100 · pve · Homeserver'), findsOneWidget);
      expect(find.text('Configuration files you changed stay as they are.'), findsOneWidget);
      expect(find.textContaining('Last backup:'), findsOneWidget);
      expect(t.backend.starts, 0);

      await tapText(tester, 'Install now', steps: 20);
      expect(t.backend.starts, 1);
      expect(find.text('Updates installed'), findsOneWidget);
      expect(find.text('Restart needed'), findsOneWidget);
      expect(find.text('1 configuration file kept'), findsOneWidget);
      // Restarting stays the user's decision.
      expect((await t.repo.overview()).guests.firstWhere((g) => g.vmid == 100).isRunning, isTrue);

      await systemBack(tester);
      await settle(tester);
      expect(find.text('8 updates available'), findsNothing);
      await scrollTo(tester, find.text('Update history'));
      expect(find.text('Updates installed'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('two quick taps start one installation', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(100));
      await tapText(tester, 'Install updates …');
      final button = find.text('Install now');
      await tester.tap(button);
      await tester.tap(button, warnIfMissed: false);
      await settle(tester, steps: 20);
      expect(t.backend.starts, 1);
      expect(t.app.read(maintenanceViewProvider).jobs, hasLength(1));
      await unmountApp(tester);
    });

    testWidgets('a lost connection is neither success nor failure', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(100), jobDuration: const Duration(minutes: 5));
      await tapText(tester, 'Install updates …');
      await tapText(tester, 'Install now');
      expect(find.text('Updates are being installed'), findsOneWidget);

      t.backend.inner.offline = true;
      await settle(tester, steps: 30);
      expect(find.text('No connection to the system'), findsOneWidget);
      expect(find.text('Updates are being installed'), findsOneWidget);
      expect(find.text('Installation failed'), findsNothing);

      expect(find.text('Try again'), findsOneWidget);
      t.backend.inner.offline = false;
      await settle(tester, steps: 60);
      expect(find.text('No connection to the system'), findsNothing);

      // Leaving the page keeps the job; it is found again, not restarted.
      await systemBack(tester);
      await settle(tester);
      expect(find.text('Install updates …'), findsNothing);
      await tester.drag(find.byType(PageList).last, const Offset(0, 600));
      await settle(tester, steps: 4);
      await tapText(tester, 'Updates are being installed');
      expect(find.text('Output'), findsOneWidget);
      expect(t.backend.starts, 1);
      await unmountApp(tester);
    });

    testWidgets('the overview notices when an update has ended', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(100), jobDuration: const Duration(minutes: 5));
      await tapText(tester, 'Install updates …');
      await tapText(tester, 'Install now');
      t.app.read(routerProvider).go(Routes.maintenance);
      await settle(tester);
      expect(find.text('Installing'), findsOneWidget);
      t.backend.inner.jobDuration = Duration.zero;
      await tester.pump(openJobsInterval);
      await settle(tester);
      expect(find.text('Installing'), findsNothing);
      expect(find.textContaining('Restart needed'), findsWidgets);
      expect(find.text('Restart now'), findsOneWidget);
      // Nothing open any more: no further requests.
      final calls = t.backend.statusCalls;
      await tester.pump(const Duration(minutes: 5));
      expect(t.backend.statusCalls, calls);
      await unmountApp(tester);
    });

    testWidgets('an unknown outcome is said so and never sent again', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(100));
      t.backend.loseStartAnswer = true;
      await tapText(tester, 'Install updates …');
      await tapText(tester, 'Install now');
      expect(find.text('Outcome not known yet'), findsOneWidget);
      expect(find.text('No connection to the system'), findsOneWidget);
      await systemBack(tester);
      await settle(tester);
      expect(find.text('Install updates …'), findsNothing);
      expect(t.backend.starts, 1);
      await unmountApp(tester);
    });

    testWidgets('a job nobody can tell anything about can be given up', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(100));
      t.backend.inner.offline = true;
      await t.app
          .read(maintenanceRecordsProvider(t.app.read(activeServerProvider)!.id).notifier)
          .change(
            (r) => r.putJob(
              UpdateJob(
                id: '00000000000000aa',
                targetKey: 'guest/100',
                targetName: 'pihole',
                startedAt: DateTime.now().subtract(const Duration(hours: 3)),
                ident: 'f' * 64,
                packages: 3,
              ),
            ),
          );
      await settle(tester);
      await tapText(tester, 'Outcome not known yet');
      await scrollTo(tester, find.text('Stop looking'));
      await tapText(tester, 'Stop looking');
      expect(find.text('Stop looking for the outcome?'), findsOneWidget);
      await tester.tap(find.text('Stop looking').last);
      await settle(tester);
      expect(find.text('Outcome could not be determined'), findsOneWidget);
      expect(t.backend.starts, 0);
      await unmountApp(tester);
    });

    testWidgets('systems with dnf are updated in the console', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(100));
      t.backend.editReport = (r) => SystemReport(
        checkedAt: r.checkedAt,
        ident: r.ident,
        os: const OsRelease(id: 'fedora', version: '45', name: 'Fedora Linux 45'),
        packageManager: PackageManager.dnf,
        updates: r.updates,
      );
      await tapText(tester, 'Check for updates');
      expect(find.text('Install updates …'), findsNothing);
      await scrollTo(tester, find.text('Install in the console'));
      expect(find.text('dnf upgrade --refresh'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('a failed package is named and its repair is typed, not run', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(105));
      await tapText(tester, 'Check for updates');
      await tapText(tester, 'Install updates …');
      await tapText(tester, 'Install now', steps: 20);
      expect(find.text('Installation failed'), findsOneWidget);
      expect(find.textContaining('dpkg: error processing package nginx'), findsOneWidget);

      await scrollTo(tester, find.text('Packages not completely installed'));
      await tapText(tester, 'Packages not completely installed', steps: 16);
      final tab = t.app.read(terminalSessionsProvider).active!;
      expect(tab.target.key, 'guest:105');
      expect(find.textContaining('1/2'), findsOneWidget);
      final before = '\n'.allMatches(screenText(tab).trimRight()).length;
      await tester.tap(find.text('Insert'));
      await settle(tester, steps: 4);
      expect(screenText(tab), contains('dpkg --configure -a'));
      expect('\n'.allMatches(screenText(tab).trimRight()).length, before);
      await tester.tap(find.byTooltip('Next step'));
      await settle(tester, steps: 2);
      expect(find.text('apt-get install --fix-broken'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('a busy package manager is waited for, never forced', (tester) async {
      await open(tester, Routes.instanceUpdates(106));
      await tapText(tester, 'Check for updates');
      expect(find.textContaining('unattended-upgr'), findsOneWidget);
      await scrollTo(tester, find.text('Check for updates'));
      await tapText(tester, 'Check for updates');
      expect(find.textContaining('unattended-upgr'), findsNothing);
      await unmountApp(tester);
    });

    testWidgets('without enough space nothing can be started', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(100));
      t.backend.editReport = (r) => SystemReport(
        checkedAt: r.checkedAt,
        ident: r.ident,
        os: r.os,
        packageManager: r.packageManager,
        updates: r.updates,
        planDigest: r.planDigest,
        downloadSize: r.downloadSize,
        diskDelta: r.diskDelta,
        space: const [FreeSpace('/', 8 << 30, 20 << 20)],
      );
      await tapText(tester, 'Check for updates');
      await scrollTo(tester, find.text('Not enough free disk space for these updates.'));
      await tester.drag(find.byType(Scrollable).last, const Offset(0, 1200));
      await settle(tester, steps: 3);
      await tapText(tester, 'Install updates …');
      await scrollTo(tester, find.text('Install now'));
      await tester.tap(find.text('Install now'));
      await settle(tester);
      expect(t.backend.starts, 0);
      await unmountApp(tester);
    });

    testWidgets('a server switch while confirming starts nothing', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(100));
      await tapText(tester, 'Install updates …');
      final first = t.backend;
      await t.app
          .read(serversProvider.notifier)
          .save(
            const ServerProfile(id: 'two', name: 'Second', host: 'two.invalid', tokenId: 'a@pam!b'),
            secret: 'x',
          );
      await settle(tester);
      if (find.text('Install now').evaluate().isNotEmpty) {
        await tester.tap(find.text('Install now'), warnIfMissed: false);
        await settle(tester);
      }
      expect(first.starts, 0);
      expect(t.app.read(maintenanceRecordsProvider(ServerProfile.demo.id)).jobs, isEmpty);
      expect(t.app.read(maintenanceRecordsProvider('two')).jobs, isEmpty);
      await unmountApp(tester);
    });

    testWidgets('a failed backup stops before the installation', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(100));
      t.repo.failBackups = true;
      await tapText(tester, 'Install updates …');
      await tapText(tester, 'Back up first');
      await tapText(tester, 'Start backup', steps: 30);
      expect(find.text('Install now'), findsNothing);
      expect(t.backend.starts, 0);
      await unmountApp(tester);
    });

    testWidgets('after a finished backup the confirmation comes back', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(100));
      await tapText(tester, 'Install updates …');
      await tapText(tester, 'Back up first');
      await tapText(tester, 'Start backup', steps: 30);
      expect(find.text('Install now'), findsOneWidget);
      expect(t.backend.starts, 0);
      await unmountApp(tester);
    });
  });

  group('systems that cannot be updated', () {
    testWidgets('a stopped container is not started', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(201));
      expect(find.textContaining('does not start it on its own'), findsOneWidget);
      await tester.tap(find.text('Check for updates'));
      await settle(tester);
      expect(t.backend.checks, 0);
      await unmountApp(tester);
    });

    testWidgets('an appliance without packages explains itself', (tester) async {
      await open(tester, Routes.instanceUpdates(200));
      await tapText(tester, 'Check for updates');
      expect(find.text('Home Assistant OS 16.3: no direct updates'), findsOneWidget);
      expect(find.text('Install updates …'), findsNothing);
      await unmountApp(tester);
    });

    testWidgets('missing agent rights are named', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(200));
      t.backend.checkError = const MaintenanceException(AccessProblem.agentForbidden);
      await tapText(tester, 'Check for updates');
      expect(find.text('Permission for the guest agent missing'), findsOneWidget);
      expect(find.textContaining('VM.GuestAgent.Unrestricted'), findsOneWidget);
      expect(find.text('Set up access'), findsOneWidget);
      await unmountApp(tester);
    });
  });

  group('several in a row', () {
    testWidgets('each one is confirmed and a failure stops the sequence', (tester) async {
      final t = await open(tester, Routes.maintenance);
      for (final id in [105]) {
        await t.app
            .read(maintenanceProvider.notifier)
            .check(
              MaintenanceTarget.guest((await t.repo.overview()).guests.firstWhere((g) => g.vmid == id)),
              refresh: false,
            );
      }
      await settle(tester, steps: 3);
      await tapText(tester, 'Update several in a row');
      // Guests first, the node last.
      final names = tester
          .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
          .map((w) => (w.title! as Text).data);
      expect(names.last, 'pve');
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Fileserver'));
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Jellyfin'));
      await settle(tester, steps: 3);
      await tapText(tester, 'Start with 2 systems');
      expect(t.backend.starts, 0);
      await tapText(tester, 'Check and update Jellyfin-App');
      expect(find.text('LXC 105 · pve · Homeserver'), findsOneWidget);
      await tapText(tester, 'Install now', steps: 20);
      expect(find.text('Installation failed'), findsWidgets);
      expect(t.backend.starts, 1);
      await tapText(tester, 'Continue anyway');
      await tapText(tester, 'Skip');
      expect(find.text('All systems done'), findsOneWidget);
      expect(find.text('Skipped'), findsOneWidget);
      expect(t.backend.starts, 1);
      await unmountApp(tester);
    });
  });

  group('release upgrade', () {
    testWidgets('is blocked while regular updates are pending', (tester) async {
      await open(tester, Routes.instanceUpdates(103));
      await tapText(tester, 'Upgrade to Ubuntu 24.04');
      expect(find.text('4 regular updates pending'), findsOneWidget);
      expect(find.text('1 third-party source'), findsOneWidget);
      await scrollTo(tester, find.text('Start guided upgrade'));
      expect(
        tester
            .widget<FilledButton>(
              find.ancestor(
                of: find.text('Start guided upgrade'),
                matching: find.byWidgetPredicate((w) => w is FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );
      await unmountApp(tester);
    });

    testWidgets('leads from the checks through the console to the final check', (tester) async {
      final t = await open(tester, Routes.instanceUpdates(100));
      await tapText(tester, 'Install updates …');
      await tapText(tester, 'Install now', steps: 20);
      final guest = (await t.repo.overview()).guests.firstWhere((g) => g.vmid == 100);
      await t.repo.powerAction(guest.ref, PowerAction.reboot);
      await settle(tester, steps: 6);
      await systemBack(tester);
      await settle(tester);

      await tapText(tester, 'Upgrade to Debian 13');
      final calls = t.backend.readinessCalls;
      expect(calls, 1);
      await tapText(tester, 'Start guided upgrade');
      expect(find.text('Upgrade Fileserver to Debian 13?'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '100');
      await settle(tester, steps: 2);
      await tester.tap(find.text('Start guided upgrade').last);
      await settle(tester);
      expect(find.text('Upgrade steps'), findsOneWidget);
      await tapText(tester, 'Open console', steps: 16);

      final tab = t.app.read(terminalSessionsProvider).active!;
      expect(tab.target.key, 'guest:100');
      for (var i = 0; ; i++) {
        await tester.tap(find.text('Insert'));
        await settle(tester, steps: 2);
        tab.terminal.textInput('\r');
        await settle(tester, steps: 6);
        final next = find.byTooltip('Next step');
        final button = tester.widget<IconButton>(find.ancestor(of: next, matching: find.byType(IconButton)).first);
        if (button.onPressed == null) break;
        await tester.tap(next);
        await settle(tester, steps: 2);
        expect(i, lessThan(10));
      }
      expect(screenText(tab), contains('Debian GNU/Linux 13'));

      await tester.tap(find.text('Instances').last);
      await settle(tester);
      await tapText(tester, 'Check the result');
      expect(find.textContaining('Now running Debian GNU/Linux 13'), findsOneWidget);
      await unmountApp(tester);
    });
  });

  group('node', () {
    testWidgets('package sources and a certificate nobody renews are pointed out', (tester) async {
      await open(tester, Routes.nodeUpdates('pve'));
      await scrollTo(tester, find.text('Package sources'));
      expect(find.text('3 active sources'), findsOneWidget);
      await scrollTo(tester, find.text('Web interface certificate'));
      expect(find.textContaining('This is your own certificate'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('the official checklist is shown by severity and nothing is started', (tester) async {
      final t = await open(tester, Routes.nodeUpdates('pve'));
      t.backend.proxmoxChecklist = const ProxmoxChecklist(
        ident: 'x',
        tool: 'pve8to9',
        pveVersion: 'pve-manager/8.4.14/abc (running kernel: 6.8.12-9-pve)',
        finished: true,
        lines: [
          ChecklistLine(ChecklistLevel.pass, 'proxmox-ve package has version >= 8.4-0'),
          ChecklistLine(ChecklistLevel.warn, 'systemd-boot meta-package installed'),
          ChecklistLine(ChecklistLevel.fail, 'Resolved node IP is not configured'),
        ],
      );
      await tapText(tester, 'Next Proxmox version');
      expect(find.text('Proxmox VE 8.4.14'), findsOneWidget);
      expect(find.text('Result of pve8to9'), findsOneWidget);
      final fail = tester.getTopLeft(find.text('Resolved node IP is not configured')).dy;
      expect(fail, lessThan(tester.getTopLeft(find.text('systemd-boot meta-package installed')).dy));
      await scrollTo(tester, find.text('Official guide'));
      expect(find.textContaining('deliberately does not run this upgrade'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      expect(t.backend.starts, 0);
      await unmountApp(tester);
    });

    testWidgets('a checklist that broke off proves nothing', (tester) async {
      final t = await open(tester, Routes.nodeUpdates('pve'));
      t.backend.proxmoxChecklist = const ProxmoxChecklist(
        ident: 'x',
        tool: 'pve8to9',
        pveVersion: 'pve-manager/8.4.14/abc',
        finished: false,
      );
      await tapText(tester, 'Next Proxmox version');
      expect(find.textContaining('did not run to its end'), findsOneWidget);
      await unmountApp(tester);
    });
  });
}
