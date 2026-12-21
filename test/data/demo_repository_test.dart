import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/demo/demo_repository.dart';
import 'package:gatget_node/data/repository.dart';

void main() {
  late DemoProxmoxRepository repo;

  setUp(() {
    repo = DemoProxmoxRepository(latency: Duration.zero, taskDuration: const Duration(milliseconds: 20));
  });
  tearDown(() => repo.dispose());

  test('overview describes a realistic single-node homelab', () async {
    final o = await repo.overview();
    expect(o.isCluster, isFalse);
    expect(o.nodes.single.name, 'pve');
    expect(o.cpuCores, 16);
    expect(o.runningCount, 6);
    expect(o.stoppedCount, 1);
    expect(o.guestById(9000)!.template, isTrue);
    expect(o.storageFraction, inInclusiveRange(0.5, 0.7));
  });

  test('stopping a guest runs a task and changes its state', () async {
    final fileserver = (await repo.overview()).guestById(100)!;
    expect(fileserver.isRunning, isTrue);

    final upid = await repo.powerAction(fileserver.ref, PowerAction.shutdown);
    final status = await waitForTask(repo, 'pve', upid, interval: const Duration(milliseconds: 10));
    expect(status.outcome, TaskOutcome.ok);
    expect((await repo.overview()).guestById(100)!.state, GuestState.stopped);

    final tasks = await repo.recentTasks();
    expect(tasks.first.upid, upid);
  });

  test('a backup adds a new archive', () async {
    final pihole = (await repo.overview()).guestById(101)!;
    final before = await repo.guestBackups(pihole.ref);
    final upid = await repo.createBackup(pihole.ref, storage: 'nas-backup');
    await waitForTask(repo, 'pve', upid, interval: const Duration(milliseconds: 10));
    final after = await repo.guestBackups(pihole.ref);
    expect(after.length, before.length + 1);
  });

  test('storage overview contains pool and disks; backups come cluster-wide', () async {
    final s = await repo.storageOverview('pve');
    expect(s.zfsPools.single.name, 'rpool');
    expect(s.disks, isNotEmpty);
    final b = await repo.backupOverview();
    expect(b.jobs, isNotEmpty);
    expect(b.latestPerGuest, isNotEmpty);
  });

  test('demo shell answers commands', () async {
    final session = await repo.openTerminal(const NodeShellTarget('pve'));
    final out = StringBuffer();
    final sub = session.output.listen(out.write);
    session.write('hostname\r');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(out.toString(), contains('pve'));
    session.write('exit\r');
    await session.done.timeout(const Duration(seconds: 1));
    await sub.cancel();
  });

  test('demo has no web UI', () {
    expect(repo.isDemo, isTrue);
    expect(repo.webUiUri(), isNull);
  });
}
