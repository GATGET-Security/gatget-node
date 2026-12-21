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

  Future<TaskStatus> finish(String upid) => waitForTask(repo, 'pve', upid, interval: const Duration(milliseconds: 5));

  test('create a container from a downloaded template', () async {
    final vmid = await repo.nextVmid();
    expect(await repo.isVmidFree(vmid), isTrue);
    final templates = await repo.storageContent('pve', 'local', 'vztmpl');
    final upid = await repo.createContainer(
      LxcCreateSpec(
        node: 'pve',
        vmid: vmid,
        hostname: 'wiki',
        template: templates.first.volid,
        storage: 'local-zfs',
        diskGiB: 8,
        cores: 2,
        memoryMiB: 1024,
        swapMiB: 512,
        net: const NetSpec(bridge: 'vmbr0'),
        start: true,
      ),
    );
    // Visible but locked while the task runs; not reported as done yet.
    final during = (await repo.overview()).guestById(vmid)!;
    expect(during.lock, 'create');
    expect((await finish(upid)).outcome, TaskOutcome.ok);
    final after = (await repo.overview()).guestById(vmid)!;
    expect(after.lock, isNull);
    expect(after.isRunning, isTrue);
    expect(after.maxdisk, 8 * 1024 * 1024 * 1024);
    await expectLater(
      repo.createContainer(
        LxcCreateSpec(
          node: 'pve',
          vmid: vmid,
          hostname: 'dup',
          template: templates.first.volid,
          storage: 'local-zfs',
          diskGiB: 8,
          cores: 1,
          memoryMiB: 512,
          swapMiB: 0,
          net: const NetSpec(bridge: 'vmbr0'),
        ),
      ),
      throwsA(isA<ProxmoxApiException>()),
    );
  });

  test('create a VM with an ISO, clone it, delete the clone', () async {
    final isos = await repo.storageContent('pve', 'local', 'iso');
    final vmid = await repo.nextVmid();
    await finish(
      await repo.createVm(
        VmCreateSpec(
          node: 'pve',
          vmid: vmid,
          name: 'debian-test',
          osType: VmOsType.linux,
          cores: 2,
          memoryMiB: 2048,
          storage: 'local-zfs',
          diskGiB: 32,
          net: const NetSpec(bridge: 'vmbr0'),
          iso: isos.first.volid,
        ),
      ),
    );
    final vm = (await repo.overview()).guestById(vmid)!;
    expect(vm.state, GuestState.stopped);

    final cloneId = await repo.nextVmid();
    final status = await finish(await repo.cloneGuest(vm.ref, CloneSpec(newId: cloneId, name: 'debian-copy')));
    expect(status.outcome, TaskOutcome.ok);
    final clone = (await repo.overview()).guestById(cloneId)!;
    expect(clone.name, 'debian-copy');

    // Linked clones only from templates.
    await expectLater(
      repo.cloneGuest(vm.ref, CloneSpec(newId: 999, name: 'x', full: false)),
      throwsA(isA<ProxmoxApiException>()),
    );

    expect((await finish(await repo.deleteGuest(clone.ref))).outcome, TaskOutcome.ok);
    expect((await repo.overview()).guestById(cloneId), isNull);
  });

  test('running guests cannot be deleted', () async {
    final running = (await repo.overview()).guestById(100)!;
    await expectLater(repo.deleteGuest(running.ref), throwsA(isA<ProxmoxApiException>()));
  });

  test('config edits: digest conflicts, pending changes, resize', () async {
    final ha = (await repo.overview()).guestById(200)!; // running VM
    final cfg = await repo.editableConfig(ha.ref);
    await repo.updateConfig(ha.ref, {'cores': '4'}, digest: cfg.digest);
    final after = await repo.editableConfig(ha.ref);
    expect(after.resources.cores, 4);
    expect(after.pending, ['cores'], reason: 'VM CPU changes wait for a restart');
    // Old digest is now stale.
    await expectLater(
      repo.updateConfig(ha.ref, {'memory': '8192'}, digest: cfg.digest),
      throwsA(isA<ProxmoxApiException>()),
    );
    // Balloon must not exceed memory.
    await expectLater(
      repo.updateConfig(ha.ref, {'balloon': '99999'}, digest: after.digest),
      throwsA(isA<ProxmoxApiException>()),
    );

    final upid = await repo.resizeDisk(ha.ref, 'scsi0', '+8G');
    await finish(upid!);
    final resized = await repo.editableConfig(ha.ref);
    expect(resized.disks.single.sizeBytes, 40 * 1024 * 1024 * 1024);

    // A reboot applies pending values.
    await finish(await repo.powerAction(ha.ref, PowerAction.reboot));
    expect((await repo.editableConfig(ha.ref)).pending, isEmpty);
    expect((await repo.overview()).guestById(200)!.cpus, 4);
  });

  test('container changes apply immediately', () async {
    final ct = (await repo.overview()).guestById(101)!;
    final cfg = await repo.editableConfig(ct.ref);
    await repo.updateConfig(ct.ref, {'memory': '1024', 'swap': '256'}, digest: cfg.digest);
    final after = await repo.editableConfig(ct.ref);
    expect(after.pending, isEmpty);
    expect(after.resources.memoryMiB, 1024);
    expect((await repo.overview()).guestById(101)!.maxmem, 1024 * 1024 * 1024);
  });

  test('snapshots: create, rollback, delete', () async {
    final ct = (await repo.overview()).guestById(101)!;
    expect((await repo.snapshots(ct.ref)).single.isCurrent, isTrue);
    await finish(await repo.createSnapshot(ct.ref, 'before-test', description: 'x'));
    final list = await repo.snapshots(ct.ref);
    expect(list.map((s) => s.name), ['before-test', 'current']);
    await finish(await repo.rollbackSnapshot(ct.ref, 'before-test'));
    expect((await repo.overview()).guestById(101)!.state, GuestState.stopped);
    await finish(await repo.deleteSnapshot(ct.ref, 'before-test'));
    expect((await repo.snapshots(ct.ref)).single.isCurrent, isTrue);
  });

  test('restore a backup as a new guest and over an existing one', () async {
    final backups = await repo.guestBackups((await repo.overview()).guestById(101)!.ref);
    final archive = backups.first.volid;

    await expectLater(
      repo.restoreBackup(RestoreSpec(node: 'pve', type: GuestType.lxc, archive: archive, vmid: 101)),
      throwsA(isA<ProxmoxApiException>()),
      reason: 'exists and overwrite not confirmed',
    );
    await expectLater(
      repo.restoreBackup(RestoreSpec(node: 'pve', type: GuestType.lxc, archive: archive, vmid: 101, overwrite: true)),
      throwsA(isA<ProxmoxApiException>()),
      reason: 'still running',
    );

    final newId = await repo.nextVmid();
    final status = await finish(
      await repo.restoreBackup(RestoreSpec(node: 'pve', type: GuestType.lxc, archive: archive, vmid: newId)),
    );
    expect(status.outcome, TaskOutcome.ok);
    expect((await repo.overview()).guestById(newId)!.name, 'Pi-hole');
  });

  test('downloads: success adds the file, failures are reported by the task', () async {
    final ok = await finish(
      await repo.downloadUrl(
        const DownloadSpec(
          node: 'pve',
          storage: 'local',
          url: 'https://images.example/alma-10.iso',
          fileName: 'alma-10.iso',
          content: DownloadContent.iso,
        ),
      ),
    );
    expect(ok.outcome, TaskOutcome.ok);
    expect((await repo.storageContent('pve', 'local', 'iso')).map((c) => c.fileName), contains('alma-10.iso'));

    final failed = await finish(
      await repo.downloadUrl(
        const DownloadSpec(
          node: 'pve',
          storage: 'local',
          url: 'https://fail.example/missing.iso',
          fileName: 'missing.iso',
          content: DownloadContent.iso,
        ),
      ),
    );
    expect(failed.outcome, TaskOutcome.failed);
    expect((await repo.storageContent('pve', 'local', 'iso')).map((c) => c.fileName), isNot(contains('missing.iso')));

    final appliance = await finish(
      await repo.downloadAppliance('pve', 'local', 'rockylinux-9-default_20240912_amd64.tar.xz'),
    );
    expect(appliance.outcome, TaskOutcome.ok);
    expect(
      (await repo.storageContent('pve', 'local', 'vztmpl')).map((c) => c.fileName),
      contains('rockylinux-9-default_20240912_amd64.tar.xz'),
    );
  });

  test('demo disks never report a false wear warning', () async {
    final storage = await repo.storageOverview('pve');
    for (final d in storage.disks) {
      expect(d.healthLevel, HealthLevel.good, reason: d.model);
    }
  });
}
