import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/data_providers.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/maintenance_summary.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/restart_providers.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/maintenance/backend.dart';
import 'package:gatget_node/data/maintenance/records.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';
import 'package:gatget_node/data/storage/stores.dart';

import '../helpers/faulty_repository.dart';

final node = MaintenanceTarget.node('pve');
final sshHost = MaintenanceTarget.ssh(
  const SshHost(id: 'h', name: 'nas', host: 'nas.example.invalid', username: 'root'),
);
final ident = 'a' * 64;

SystemReport report({RebootNeed reboot = RebootNeed.flagged, DateTime? at}) => SystemReport(
  checkedAt: at ?? DateTime.now(),
  ident: ident,
  os: const OsRelease(id: 'debian', version: '13'),
  packageManager: PackageManager.apt,
  reboot: reboot,
);

final class FakeBackend implements MaintenanceBackend {
  int restarts = 0;
  int boots = 0;
  RestartOutcome outcome = RestartOutcome.accepted;
  FutureOr<BootState> Function(int call)? onBoot;
  FutureOr<BootState> Function(int call, SshPrompter? prompter)? onBootWith;
  final checks = <String>[];

  @override
  bool canReachNode(String node) => true;

  @override
  Future<BootState> bootState(MaintenanceTarget target, {SshPrompter? prompter}) async =>
      await (onBootWith != null ? onBootWith!(boots++, prompter) : onBoot?.call(boots++)) ??
      BootState(ident: ident, boot: '0-1');

  @override
  Future<RestartOutcome> restart(MaintenanceTarget target, BootState state, {SshPrompter? prompter}) async {
    restarts++;
    return outcome;
  }

  @override
  Future<SystemReport> check(MaintenanceTarget target, {required bool refresh, SshPrompter? prompter}) async {
    checks.add('${target.key} $refresh');
    return report(reboot: RebootNeed.none);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

final class _Prompter implements SshPrompter {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FaultyRepository repo;
  late FakeBackend backend;
  late ProviderContainer c;
  late MaintenanceTarget ct;

  setUp(() async {
    repo = FaultyRepository();
    backend = FakeBackend();
    c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore({'settings': '{"refresh":0}'})),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        serverConnectorProvider.overrideWithValue(FaultyConnector(repo)),
        maintenanceBackendProvider.overrideWithValue(backend),
        restartTimingProvider.overrideWithValue(
          const RestartTiming(
            poll: Duration(milliseconds: 10),
            slowPoll: Duration(milliseconds: 10),
            overdueAfter: Duration(milliseconds: 600),
            giveUpAfter: Duration(milliseconds: 250),
            hangsAfter: Duration(milliseconds: 80),
            stopWatchingAfter: Duration(milliseconds: 3000),
            offAfter: Duration(milliseconds: 100),
            settle: Duration(milliseconds: 5),
          ),
        ),
      ],
    );
    addTearDown(repo.dispose);
    addTearDown(c.dispose);
    await c.read(serversProvider.notifier).addDemo();
    c.listen(overviewProvider, (_, _) {});
    final o = await c.read(overviewProvider.future);
    ct = MaintenanceTarget.guest(o.value.guestById(100)!);
  });

  RestartController controller() => c.read(restartProvider.notifier);
  RestartProgress? progress(MaintenanceTarget t) => c.read(restartProvider)[t.key];
  String server() => c.read(activeServerProvider)!.id;

  Future<List<RestartPhase>> follow(MaintenanceTarget t) async {
    final seen = <RestartPhase>[?progress(t)?.phase];
    final sub = c.listen(restartProvider, (_, s) {
      final p = s[t.key]?.phase;
      if (p != null && p != seen.lastOrNull) seen.add(p);
    });
    for (var i = 0; i < 900 && (progress(t)?.phase.isActive ?? false); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    sub.close();
    return seen;
  }

  test('a node: affected guests are listed, the way back is proven, the need is renewed', () async {
    await c
        .read(maintenanceRecordsProvider(server()).notifier)
        .change((r) => r.copyWith(reports: {node.key: report()}));
    final p = await controller().preflight(node);
    final running = (await repo.overview()).guests.where((g) => g.isRunning).map((g) => g.vmid);
    expect(p.running.map((g) => g.vmid), running);
    expect(p.running, isNotEmpty);
    expect(p.access, Access.granted);
    expect(p.blocked, isFalse);
    expect(p.losesConnection, isTrue);

    expect(controller().restart(node, p, serverId: server()), isTrue);
    // A second tap while the first is on its way sends nothing.
    expect(controller().restart(node, p, serverId: server()), isFalse);
    expect(await follow(node), containsAllInOrder([RestartPhase.offline, RestartPhase.done]));
    expect(repo.nodeRequests, 1);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(backend.checks, ['node/pve false'], reason: 'renewed without refreshing the package lists');
    expect(c.read(maintenanceViewProvider).reports[node.key]!.reboot, RebootNeed.none);
  });

  test('a container and a VM restart through Proxmox and are proven by their uptime', () async {
    final o = await repo.overview();
    final vm = MaintenanceTarget.guest(o.guests.firstWhere((g) => g.type == GuestType.qemu && g.isRunning));
    for (final t in [ct, vm]) {
      final p = await controller().preflight(t);
      expect(p.running, isEmpty);
      expect(controller().restart(t, p, serverId: server()), isTrue);
      expect((await follow(t)).last, RestartPhase.done);
    }
    expect(repo.guestRequests, 2);
    expect(repo.nodeRequests, 0);
  });

  test('a guest that does not shut down is a failure; nothing is forced', () async {
    repo.rebootFails = 'VM quit/powerdown failed - got timeout';
    controller().restart(ct, await controller().preflight(ct), serverId: server());
    await follow(ct);
    expect(progress(ct)!.phase, RestartPhase.failed);
    expect(progress(ct)!.message, contains('got timeout'));
    expect(repo.guestRequests, 1);
  });

  test('guests that stay off after a restart of the node, and those nobody knows about', () async {
    final guest = (await repo.overview()).guestById(103)!;
    await repo.updateConfig(guest.ref, {'onboot': '0'});
    repo.unreadable.add(105);
    final p = await c.read(restartProvider.notifier).preflight(node);
    expect(p.staysOff.map((g) => g.vmid), [103]);
    expect(p.startUnknown.map((g) => g.vmid), [105]);
    repo.unreadable.clear();
    final again = await c.read(restartProvider.notifier).preflight(node);
    expect(again.startUnknown, isEmpty);
    // Knowing less than what was confirmed asks again.
    expect(p.isWorseThan(again), isTrue);
    expect(again.isWorseThan(p), isFalse);
  });

  group('a container that does not shut down', () {
    Future<void> hang() async {
      repo.hangs = true;
      final p = await controller().preflight(ct);
      expect(controller().restart(ct, p, serverId: server()), isTrue);
      for (var i = 0; i < 200 && !(progress(ct)?.hangs ?? false); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(progress(ct)!.hangs, isTrue);
    }

    test('is never switched off by itself, however long it takes', () async {
      await hang();
      // Longer than any limit after which something else is concluded.
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      expect(progress(ct)!.hangs, isTrue);
      expect(repo.guestRequests, 1);
      expect(repo.forced, 0);
      expect(repo.stoppedTasks, 0);
      expect(controller().affects(ct), isTrue, reason: 'no update and no second restart in the meantime');
    });

    test('the request can be taken back; the container keeps running', () async {
      await hang();
      await controller().withdraw(ct);
      expect(progress(ct)!.phase, RestartPhase.withdrawn);
      expect(repo.stoppedTasks, 1);
      expect(repo.forced, 0);
      expect(c.read(pendingActionsProvider), isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(progress(ct)!.phase, RestartPhase.withdrawn, reason: 'the ended task is no failure');
    });

    test('is switched off on request, once, and the restart is proven', () async {
      await hang();
      await Future.wait([controller().force(ct), controller().force(ct)]);
      expect(repo.stoppedTasks, 1);
      expect(repo.forced, 1);
      expect((await follow(ct)).last, RestartPhase.done);
      expect(repo.forced, 1);
      expect(repo.guestRequests, 1);
    });

    test('nothing is forced if the waiting task cannot be ended', () async {
      await hang();
      repo.stopDenied = true;
      await expectLater(controller().force(ct), throwsA(isA<ProxmoxPermissionException>()));
      expect(repo.forced, 0);
      expect(progress(ct)!.hangs, isTrue);
    });

    test('went off in the meantime: not forced, and said so', () async {
      await hang();
      repo.guestOff = true;
      await controller().force(ct);
      expect(repo.forced, 0);
      expect(progress(ct)!.phase, RestartPhase.stayedOff);
    });

    test('forcing needs a container that hangs', () async {
      await controller().force(ct);
      expect(controller().restart(ct, await controller().preflight(ct), serverId: server()), isTrue);
      await controller().force(ct);
      await follow(ct);
      expect(repo.forced, 0);
      expect(repo.stoppedTasks, 0);
    });

    test('a waiting restart is found again after the app was closed', () async {
      repo.hangs = true;
      await repo.powerAction(ct.guestRef!, PowerAction.reboot);
      final p = await controller().preflight(ct);
      expect(p.waiting, isNotNull);
      expect(p.blocked, isTrue, reason: 'a second request could only fail');
      expect(controller().restart(ct, p, serverId: server()), isFalse);
      controller().follow(ct, p, serverId: server());
      for (var i = 0; i < 200 && !progress(ct)!.hangs; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(progress(ct)!.hangs, isTrue);
      expect(repo.guestRequests, 1);
      await controller().withdraw(ct);
      expect(progress(ct)!.phase, RestartPhase.withdrawn);
    });
  });

  test('a lost answer is neither success nor failure, and never sent again', () async {
    repo.loseAnswer = true;
    controller().restart(node, await controller().preflight(node), serverId: server());
    await follow(node);
    expect(progress(node)!.phase, RestartPhase.done, reason: 'it had arrived');

    repo.arrives = false;
    controller().restart(node, await controller().preflight(node), serverId: server());
    await follow(node);
    expect(progress(node)!.phase, RestartPhase.notRestarted);
    expect(repo.nodeRequests, 2);
  });

  test('missing rights, locks, running updates and package managers prevent it', () async {
    repo.granted = const PermissionSet({'Sys.Audit'});
    var p = await controller().preflight(node);
    expect(p.access, Access.denied);
    expect(controller().restart(node, p, serverId: server()), isFalse);

    repo.granted = PermissionSet.all;
    backend.onBoot = (_) => BootState(ident: ident, boot: '0-1', busyWith: 'dpkg');
    p = await controller().preflight(node);
    expect(p.busyWith, 'dpkg');
    expect(p.blocked, isTrue);

    backend.onBoot = null;
    // An update inside a container is cut off by a restart of its node.
    await c
        .read(maintenanceRecordsProvider(server()).notifier)
        .change(
          (r) => r.putJob(
            UpdateJob(id: '0123456789abcdef', targetKey: ct.key, targetName: 'web', startedAt: DateTime.now()),
          ),
        );
    p = await controller().preflight(node);
    expect(p.updating, ['web']);
    expect(controller().restart(node, p, serverId: server()), isFalse);
    expect(repo.nodeRequests, 0);
  });

  test('an update that starts after the check still prevents the restart', () async {
    final p = await controller().preflight(ct);
    await c
        .read(maintenanceRecordsProvider(server()).notifier)
        .change(
          (r) => r.putJob(
            UpdateJob(id: '0123456789abcdef', targetKey: ct.key, targetName: 'web', startedAt: DateTime.now()),
          ),
        );
    expect(controller().restart(ct, p, serverId: server()), isFalse);
    expect(repo.guestRequests, 0);
  });

  test('backups and migrations need consent, consoles do not, hidden tasks are not "none"', () async {
    repo.extraTasks.addAll([
      runningTask('vzdump', id: '101'),
      runningTask('vncshell'),
      runningTask('vzdump', node: 'b'),
    ]);
    var p = await controller().preflight(node);
    expect(p.tasks.map((t) => t.type), ['vzdump']);
    expect(p.needsConsent, isTrue);
    expect(p.tasksComplete, isTrue);
    // Another guest's backup does not concern this one.
    expect((await controller().preflight(ct)).tasks, isEmpty);

    repo.hideTasks = true;
    p = await controller().preflight(node);
    expect(p.tasksComplete, isFalse);
    repo
      ..hideTasks = false
      ..granted = const PermissionSet({'Sys.PowerMgmt'});
    expect((await controller().preflight(node)).tasksComplete, isFalse, reason: 'only the own tasks are visible');
  });

  test('another server, or a node restart under way, stops a guest restart and an update', () async {
    final p = await controller().preflight(ct);
    expect(controller().restart(ct, p, serverId: 'other'), isFalse);
    controller().restart(node, await controller().preflight(node), serverId: server());
    expect(controller().affects(ct), isTrue);
    expect(controller().restart(ct, p, serverId: server()), isFalse);
    await expectLater(
      c
          .read(maintenanceProvider.notifier)
          .startUpdate(
            ct,
            SystemReport(
              checkedAt: DateTime.now(),
              ident: ident,
              os: const OsRelease(id: 'debian', version: '13'),
              packageManager: PackageManager.apt,
              planDigest: 'b' * 64,
            ),
            serverId: server(),
          ),
      throwsA(isA<UpdateNotStarted>()),
    );
    expect(repo.guestRequests, 0);
    await follow(node);
  });

  test('a guest that is off is not "restarted", whatever the overview says', () async {
    final p = await controller().preflight(ct);
    repo.guestOff = true;
    controller().restart(ct, p, serverId: server());
    expect(await follow(ct), isNot(contains(RestartPhase.done)));
    expect(progress(ct)!.phase, RestartPhase.stayedOff);
  });

  test('one failed look does not turn "not arrived" into "away"', () async {
    repo
      ..loseAnswer = true
      ..arrives = false;
    final p = await controller().preflight(node);
    repo.failingLooks = 2;
    controller().restart(node, p, serverId: server());
    expect(await follow(node), containsAllInOrder([RestartPhase.offline, RestartPhase.stopping]));
    expect(progress(node)!.phase, RestartPhase.notRestarted);
  });

  test('nothing is concluded while the app is in the background', () async {
    repo.loseAnswer = true;
    final p = await controller().preflight(node);
    final foreground = c.read(appForegroundProvider)..value = false;
    controller().restart(node, p, serverId: server());
    await Future<void>.delayed(const Duration(milliseconds: 1000));
    expect(progress(node)!.phase, RestartPhase.stopping, reason: 'nobody looked');
    foreground.value = true;
    await follow(node);
    expect(progress(node)!.phase, RestartPhase.done);
  });

  test('a gateway error is not a refusal, a refusal is', () async {
    repo
      ..loseAnswer = true
      ..lost = const ProxmoxApiException('timeout', statusCode: 596);
    controller().restart(node, await controller().preflight(node), serverId: server());
    await follow(node);
    expect(progress(node)!.phase, RestartPhase.done);

    repo
      ..arrives = false
      ..lost = const ProxmoxApiException('no', statusCode: 500);
    controller().restart(node, await controller().preflight(node), serverId: server());
    await follow(node);
    expect(progress(node)!.phase, RestartPhase.failed);
  });

  test('an old check is not enough, and what is new is noticed', () async {
    final seen = await controller().preflight(node);
    expect(seen.isOutdated, isFalse);
    final old = RestartPreflight(access: Access.granted, checkedAt: DateTime.now().subtract(const Duration(hours: 1)));
    expect(controller().restart(node, old, serverId: server()), isFalse);
    expect((await controller().preflight(node)).isWorseThan(seen), isFalse);
    repo.extraTasks.add(runningTask('vzdump', id: '101'));
    expect((await controller().preflight(node)).isWorseThan(seen), isTrue);
    expect(repo.nodeRequests, 0);

    // An update inside a guest that started after the check.
    await c
        .read(maintenanceRecordsProvider(server()).notifier)
        .change(
          (r) => r.putJob(
            UpdateJob(id: '0123456789abcdef', targetKey: ct.key, targetName: 'web', startedAt: DateTime.now()),
          ),
        );
    expect(controller().restart(node, seen, serverId: server()), isFalse);
  });

  group('SSH hosts', () {
    test('a program that asks not to shut down cannot be overruled there', () async {
      backend.onBoot = (_) => BootState(ident: ident, boot: '0-1', blockedBy: 'backup');
      final p = await controller().preflight(sshHost);
      expect(p.needsConsent, isFalse);
      expect(p.blocked, isTrue);
    });

    test('without a stored password each tap asks once', () async {
      final prompter = _Prompter();
      var reachable = false;
      var asked = 0;
      backend.onBootWith = (i, prompter) {
        if (i == 0) return BootState(ident: ident, boot: '0-1');
        if (prompter == null) throw const MaintenanceException(AccessProblem.signInNeeded);
        asked++;
        if (!reachable) throw const SshException(SshFailure.connection);
        return BootState(ident: ident, boot: '0-2');
      };
      controller().restart(sshHost, await controller().preflight(sshHost), serverId: server());
      await follow(sshHost);
      expect(progress(sshHost)!.phase, RestartPhase.signInNeeded);
      await controller().look(sshHost, prompter: prompter);
      expect(progress(sshHost)!.phase, RestartPhase.signInNeeded);
      expect(progress(sshHost)!.error, isA<SshException>());
      expect(asked, 1);
      reachable = true;
      await controller().look(sshHost, prompter: prompter);
      expect(progress(sshHost)!.phase, RestartPhase.done);
      expect(asked, 2);
    });

    test('are proven by their boot id', () async {
      backend.onBoot = (i) => i > 2
          ? BootState(ident: ident, boot: '0-2')
          : i == 0
          ? BootState(ident: ident, boot: '0-1')
          : throw const SshException(SshFailure.connection);
      controller().restart(sshHost, await controller().preflight(sshHost), serverId: server());
      expect(await follow(sshHost), containsAllInOrder([RestartPhase.offline, RestartPhase.done]));
      expect(backend.restarts, 1);
    });

    test('another machine at the address proves nothing', () async {
      backend
        ..outcome = RestartOutcome.unknown
        ..onBoot = (i) => BootState(ident: i == 0 ? ident : 'b' * 64, boot: '0-$i');
      controller().restart(sshHost, await controller().preflight(sshHost), serverId: server());
      await follow(sshHost);
      expect(progress(sshHost)!.phase, RestartPhase.notRestarted);
      expect(backend.restarts, 1);
    });

    test('a refusal and a missing password are said so', () async {
      backend.outcome = RestartOutcome.busy;
      controller().restart(sshHost, await controller().preflight(sshHost), serverId: server());
      await follow(sshHost);
      expect(progress(sshHost)!.phase, RestartPhase.failed);
      expect(progress(sshHost)!.error, isA<RestartRefused>());

      controller().dismiss(sshHost.key);
      expect(progress(sshHost), isNull);
      backend
        ..outcome = RestartOutcome.accepted
        ..boots = 0
        ..onBoot = (i) => i == 0
            ? BootState(ident: ident, boot: '0-1')
            : i == 1
            ? throw const MaintenanceException(AccessProblem.signInNeeded)
            : BootState(ident: ident, boot: '0-2');
      controller().restart(sshHost, await controller().preflight(sshHost), serverId: server());
      await follow(sshHost);
      expect(progress(sshHost)!.phase, RestartPhase.signInNeeded);
      await controller().look(sshHost);
      expect(progress(sshHost)!.phase, RestartPhase.done);
      expect(backend.restarts, 2);
    });
  });

  test('a cluster without majority is recognised', () {
    ClusterOverview cluster(List<bool> online) => ClusterOverview(
      nodes: [for (final (i, o) in online.indexed) NodeSummary(name: 'n$i', online: o)],
      guests: const [],
      storages: const [],
    );
    expect(losesQuorum(cluster([true])), isFalse);
    expect(losesQuorum(cluster([true, true])), isTrue);
    expect(losesQuorum(cluster([true, true, true])), isFalse);
    expect(losesQuorum(cluster([true, true, false])), isTrue);
  });

  test('a restart outside the app makes an old "restart needed" unknown, not "no"', () async {
    final records = c.read(maintenanceRecordsProvider(server()).notifier);
    final sub = c.listen(systemStateProvider(ct), (_, _) {});
    await records.change((r) => r.copyWith(reports: {ct.key: report()}));
    expect(sub.read().needsRestart, isTrue);
    await records.change((r) => r.copyWith(reports: {ct.key: report(at: DateTime(2020))}));
    expect(sub.read().needsRestart, isFalse);
    expect(sub.read().reboot, RebootNeed.unknown);
  });
}
