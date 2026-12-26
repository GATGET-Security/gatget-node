// Runs the app's own code – sign-in, repository, consoles, maintenance and
// restarts – against a real, DISPOSABLE Proxmox VE made by disposable_pve.sh.
// It creates, overwrites, deletes and restarts things there.
//
// Never point this at another server: it refuses anything but the machine
// disposable_pve.sh described in $GN_PVE_DIR/env, on 127.0.0.1.
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/app/container_files.dart';
import 'package:gatget_node/app/data_providers.dart';
import 'package:gatget_node/app/docker_providers.dart';
import 'package:gatget_node/app/file_home.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/restart_providers.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/core/docker/docker.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/core/vnc/vnc.dart';
import 'package:gatget_node/data/backups/backup_overview.dart';
import 'package:gatget_node/data/connection/server_connector.dart';
import 'package:gatget_node/data/files/container_command.dart';
import 'package:gatget_node/data/files/file_connection.dart';
import 'package:gatget_node/data/live/console_exec.dart';
import 'package:gatget_node/data/live/live_repository.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';
import 'package:gatget_node/data/storage/stores.dart';

import 'vm_files_probe.dart';

const _node = 'pve';
final _nodeTarget = MaintenanceTarget.node(_node);

late final String _dir;
late final Map<String, String> _env;
late final int _port;
late final String _password;
late final String _pin;

/// Major version of the server, 8 or 9.
late final int _pve;

/// What a person would see on the machine itself.
Future<String> _onNode(String command) async {
  final r = await Process.run('ssh', [
    ...['-i', '$_dir/key', '-p', _env['GN_PVE_SSH_PORT']!, '-o', 'BatchMode=yes', '-o', 'LogLevel=ERROR'],
    ...['-o', 'UserKnownHostsFile=$_dir/known_hosts', '-o', 'ConnectTimeout=5', 'root@127.0.0.1', command],
  ]);
  return '${r.stdout}'.trim();
}

/// The app without its screens: real connector, stores in memory.
final class _App {
  _App()
    : c = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore({'settings': '{"refresh":0}'})),
          secretStoreProvider.overrideWithValue(MemorySecretStore()),
          restartTimingProvider.overrideWithValue(
            const RestartTiming(
              poll: Duration(seconds: 2),
              hangsAfter: Duration(seconds: 20),
              settle: Duration(seconds: 2),
            ),
          ),
        ],
      ) {
    c
      ..listen(sessionProvider, (_, _) {})
      ..listen(overviewProvider, (_, _) {});
  }

  final ProviderContainer c;
  ProxmoxRepository get repo => c.read(repositoryProvider);
  MaintenanceController get maintenance => c.read(maintenanceProvider.notifier);

  Future<void> signIn(ServerProfile profile, String secret) async {
    await c.read(serversProvider.notifier).save(profile, secret: secret);
    await until('signed in', () => c.read(sessionProvider) is SessionConnected, seconds: 30);
  }

  SystemReport? report(MaintenanceTarget target) => c.read(maintenanceViewProvider).reports[target.key];
  Future<Guest> guest(int vmid) async => (await repo.overview()).guestById(vmid)!;

  Future<void> ok(Future<String?> started, {int minutes = 5}) async {
    final upid = await started;
    if (upid == null) return;
    final status = await waitForTask(repo, _node, upid, timeout: Duration(minutes: minutes));
    if (status.outcome != TaskOutcome.ok) {
      printOnFailure((await repo.taskLog(_node, upid)).map((l) => l.text).join('\n'));
    }
    expect(status.outcome, TaskOutcome.ok, reason: '${status.type} ${status.exitStatus}');
  }
}

Future<void> until(String what, FutureOr<bool> Function() check, {int seconds = 120}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (!await check()) {
    if (DateTime.now().isAfter(end)) fail('timeout: $what');
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
}

_App _app() {
  final app = _App();
  addTearDown(app.c.dispose);
  return app;
}

ServerProfile _token(String name) => ServerProfile(
  id: 't-$name',
  name: name,
  host: '127.0.0.1',
  port: _port,
  tokenId: 'app@pve!$name',
  pinnedFingerprint: _pin,
);

ServerProfile get _root => ServerProfile(
  id: 'root',
  name: 'root',
  host: '127.0.0.1',
  port: _port,
  authMethod: AuthMethod.password,
  username: 'root',
  savePassword: true,
  pinnedFingerprint: _pin,
);

Future<_App> _withToken(String name) async {
  final app = _app();
  await app.signIn(_token(name), _env['GN_PVE_TOKEN_${name.toUpperCase()}']!);
  return app;
}

Future<_App> _asRoot() async {
  final app = _app();
  await app.signIn(_root, _password);
  return app;
}

final class _Prompter implements SshPrompter {
  int keys = 0;
  @override
  Future<bool> confirmHostKey(SshHost host, SshHostKey key) async {
    keys++;
    return true;
  }

  @override
  Future<String?> askPassword(FileHost host) async => null;
  @override
  Future<String?> askPassphrase(SshHost host) async => null;
}

String _totp(List<int> secret) {
  final counter = ByteData(8)..setUint64(0, DateTime.now().millisecondsSinceEpoch ~/ 30000);
  final h = crypto.Hmac(crypto.sha1, secret).convert(counter.buffer.asUint8List()).bytes;
  final o = h.last & 15;
  final v = ((h[o] & 127) << 24 | h[o + 1] << 16 | h[o + 2] << 8 | h[o + 3]) % 1000000;
  return '$v'.padLeft(6, '0');
}

/// Follows an update to its end; every look-up may find the connection gone.
Future<JobStatus> _follow(_App app, MaintenanceTarget target, String job, {int minutes = 15}) async {
  final end = DateTime.now().add(Duration(minutes: minutes));
  while (true) {
    await Future<void>.delayed(const Duration(seconds: 2));
    try {
      final s = await app.maintenance.refreshJob(target, job);
      if (s.result.isFinal || DateTime.now().isAfter(end)) {
        printOnFailure(s.log.join('\n'));
        return s;
      }
    } on Exception catch (e) {
      if (DateTime.now().isAfter(end)) rethrow;
      printOnFailure('$e');
    }
  }
}

void main() {
  final dir = Platform.environment['GN_PVE_DIR'];
  if (dir == null) {
    test('skipped', () {}, skip: 'started by .github/workflows/proxmox.yml');
    return;
  }

  setUpAll(() async {
    _dir = dir;
    _env = {
      for (final l in File('$dir/env').readAsLinesSync())
        if (l.contains('=')) l.substring(0, l.indexOf('=')): l.substring(l.indexOf('=') + 1),
    };
    _port = int.parse(_env['GN_PVE_PORT']!);
    _password = File('$dir/password').readAsStringSync();
    // First use: the app shows this fingerprint, the owner compares it with
    // the one of the web interface.
    final seen = await const LiveServerConnector().probeCertificate(ProxmoxEndpoint(host: '127.0.0.1', port: _port));
    final real = await _onNode('openssl x509 -in /etc/pve/local/pve-ssl.pem -noout -fingerprint -sha256');
    expect(real.split('=').last.replaceAll(':', '').toLowerCase(), seen.sha256.replaceAll(':', '').toLowerCase());
    expect(seen.systemTrusted, isFalse);
    _pin = seen.sha256;
    _pve = int.parse(RegExp(r'pve-manager/(\d+)').firstMatch(await _onNode('pveversion'))![1]!);
  });

  group('connection', () {
    test('an unknown or changed certificate gets no credentials', () async {
      for (final pin in [null, 'ab' * 32]) {
        final app = _app();
        final profile = ServerProfile(
          id: 'x',
          name: 'x',
          host: '127.0.0.1',
          port: _port,
          tokenId: 'app@pve!full',
          pinnedFingerprint: pin,
        );
        await app.c.read(serversProvider.notifier).save(profile, secret: _env['GN_PVE_TOKEN_FULL']!);
        await until('refused', () => app.c.read(sessionProvider) is SessionFailed, seconds: 30);
        expect((app.c.read(sessionProvider) as SessionFailed).error, isA<ProxmoxCertificateException>());
      }
    });

    test('a wrong secret is an authentication error', () async {
      final app = _app();
      await app.c.read(serversProvider.notifier).save(_token('full'), secret: '00000000-0000-0000-0000-000000000000');
      await until('refused', () => app.c.read(sessionProvider) is SessionFailed, seconds: 30);
      expect((app.c.read(sessionProvider) as SessionFailed).error, isA<ProxmoxAuthException>());
    });

    test('a read-only token sees everything and changes nothing', () async {
      final app = await _withToken('read');
      final o = await app.repo.overview();
      expect(o.nodes.single.name, _node);
      expect(o.guests.map((g) => g.vmid), containsAll([100, 101, 200]));
      final before = await app.guest(100);
      for (final write in <Future<Object?> Function()>[
        () => app.repo.powerAction(before.ref, PowerAction.stop),
        () => app.repo.createSnapshot(before.ref, 'nope'),
        () => app.repo.deleteGuest(before.ref),
        () => app.repo.nodePower(_node, NodePowerAction.reboot),
        () => app.repo.updateConfig(before.ref, {'cores': '1'}),
        () => app.repo.createBackup(before.ref, storage: 'local'),
      ]) {
        await expectLater(write(), throwsA(isA<ProxmoxPermissionException>()));
      }
      expect((await app.guest(100)).isRunning, isTrue);
      expect((await app.repo.snapshots(before.ref)).where((s) => !s.isCurrent), isEmpty);
    });

    test('every read of the app understands the real answers', () async {
      final app = await _withToken('full');
      final r = app.repo;
      // A nested machine on a busy runner can stall; reading twice is harmless.
      Future<T> read<T>(String what, Future<T> Function() ask) async {
        final watch = Stopwatch()..start();
        try {
          return await ask();
        } on ProxmoxConnectionException catch (e) {
          // ignore: avoid_print
          print('again after ${watch.elapsed.inSeconds} s: $what ($e)');
          return ask();
        } finally {
          // ignore: avoid_print
          if (watch.elapsed > const Duration(seconds: 5)) print('$what took ${watch.elapsed.inSeconds} s');
        }
      }

      final ct = await app.guest(100), vm = await app.guest(200);
      await read('nodeStatus', () => r.nodeStatus(_node));
      await read('nodeRrd', () => r.nodeRrd(_node, RrdTimeframe.hour));
      expect((await read('nodeNetwork', () => r.nodeNetwork(_node))).map((i) => i.iface), contains('vmbr0'));
      // Before version 9 only for those who may change the node.
      if (_pve >= 9) {
        await read('aptUpdates', () => r.aptUpdates(_node));
      } else {
        await expectLater(r.aptUpdates(_node), throwsA(isA<ProxmoxPermissionException>()));
      }
      expect((await read('aptRepositories', () => r.aptRepositories(_node))).toString(), isNotEmpty);
      expect((await read('nodePackages', () => r.nodePackages(_node))).toString(), isNotEmpty);
      expect(await read('hasSubscription', () => r.hasSubscription(_node)), isFalse);
      expect(await read('nodeCertificates', () => r.nodeCertificates(_node)), isNotEmpty);
      for (final g in [ct, vm]) {
        await read('guestDetails', () => r.guestDetails(g));
        await read('guestRrd', () => r.guestRrd(g.ref, RrdTimeframe.hour));
        await read('guestTasks', () => r.guestTasks(g.ref));
        await read('editableConfig', () => r.editableConfig(g.ref));
      }
      expect(
        (await read(
          'guestInterfaces',
          () => r.guestInterfaces(ct.ref),
        )).any((i) => i.ipv4.any((a) => a.startsWith('10.0.2.100'))),
        isTrue,
      );
      final storage = await read('storageOverview', () => r.storageOverview(_node));
      expect(storage.storages.map((s) => s.storage), containsAll(['local', 'thin']));
      // A virtual drive has no values. Proxmox VE 9 answers without any, 8 with
      // this error; the app says the same in both cases.
      for (final d in storage.disks) {
        try {
          await r.diskSmart(_node, d.devPath);
        } on ProxmoxApiException catch (e) {
          expect(e.message, startsWith('Error getting S.M.A.R.T. data: Exit code'));
        }
      }
      expect(
        (await read('storagesFor', () => r.storagesFor(_node, 'rootdir'))).map((s) => s.storage),
        contains('thin'),
      );
      expect(await read('storageContent', () => r.storageContent(_node, 'local', 'vztmpl')), isNotEmpty);
      expect((await read('bridges', () => r.bridges(_node))).map((b) => b.iface), contains('vmbr0'));
      expect(await read('applianceTemplates', () => r.applianceTemplates(_node)), isNotEmpty);
      expect(await read('nextVmid', () => r.nextVmid()), greaterThan(99));
      expect(await read('isVmidFree', () => r.isVmidFree(100)), isFalse);
      expect(await read('isVmidFree', () => r.isVmidFree(150)), isTrue);
      expect((await read('permissions', () => r.permissions('/vms/100'))).privileges, contains('VM.PowerMgmt'));
      await read('recentTasks', () => r.recentTasks());
      await read('nodeTasks', () => r.nodeTasks(_node));
      await read('backupOverview', () => r.backupOverview());
    }, timeout: const Timeout(Duration(minutes: 5)));
  });

  group('management', () {
    late _App app;
    setUp(() async => app = await _withToken('full'));

    Future<String> template() async => (await app.repo.storageContent(_node, 'local', 'vztmpl')).first.volid;

    test('container: create, configure, snapshot, roll back, clone, back up, restore, prune, delete', () async {
      final r = app.repo;
      // Proxmox lists a new guest as "CT112" until its status service looks again.
      Future<void> named(int id, String name) => until('$id is called $name', () async {
        return (await r.overview()).guestById(id)?.name == name;
      }, seconds: 60);
      await app.ok(
        r.createContainer(
          LxcCreateSpec(
            node: _node,
            vmid: 110,
            hostname: 'made-by-app',
            template: await template(),
            storage: 'thin',
            diskGiB: 2,
            cores: 1,
            memoryMiB: 256,
            swapMiB: 0,
            net: const NetSpec(bridge: 'vmbr0', ipv4: Ipv4Mode.static, ipv4Cidr: '10.0.2.110/24', gateway4: '10.0.2.2'),
            password: 'only-for-this-run',
            start: true,
          ),
        ),
      );
      final g = await app.guest(110);
      await until('running', () async => (await app.guest(110)).isRunning, seconds: 30);
      expect(await _onNode('pct config 110'), contains('unprivileged: 1'));

      // Configuration: the digest protects against changes in between.
      final config = await r.editableConfig(g.ref);
      await r.updateConfig(g.ref, {'memory': '300'}, digest: config.digest);
      expect(await _onNode('pct config 110'), contains('memory: 300'));
      await expectLater(
        r.updateConfig(g.ref, {'memory': '400'}, digest: config.digest),
        throwsA(isA<ProxmoxException>()),
      );
      expect(await _onNode('pct config 110'), contains('memory: 300'));
      await app.ok(r.resizeDisk(g.ref, 'rootfs', '+1G'));
      expect(await _onNode('pct config 110'), contains('size=3G'));

      // Snapshots.
      await _onNode('pct exec 110 -- sh -c "echo before >/root/marker"');
      await app.ok(r.createSnapshot(g.ref, 'first', description: 'Umlaute äöü & 100 %'));
      final snapshot = (await r.snapshots(g.ref)).firstWhere((s) => s.name == 'first');
      expect(snapshot.description, 'Umlaute äöü & 100 %');
      await _onNode('pct exec 110 -- sh -c "echo after >/root/marker"');
      await app.ok(r.powerAction(g.ref, PowerAction.shutdown));
      await app.ok(r.rollbackSnapshot(g.ref, 'first'));
      await app.ok(r.powerAction(g.ref, PowerAction.start));
      expect(await _onNode('pct exec 110 -- cat /root/marker'), 'before');
      await app.ok(r.deleteSnapshot(g.ref, 'first'));
      expect((await r.snapshots(g.ref)).where((s) => !s.isCurrent), isEmpty);

      // Clone of the stopped container.
      await app.ok(r.powerAction(g.ref, PowerAction.stop));
      await app.ok(r.cloneGuest(g.ref, const CloneSpec(newId: 111, name: 'copy')));
      await named(111, 'copy');

      // Backup, protection, restore next to and over an existing guest.
      await app.ok(r.createBackup(g.ref, storage: 'local'));
      var backup = (await r.guestBackups(g.ref)).single;
      expect(backup.vmid, 110);
      await r.setBackupProtected(backup, protected: true);
      backup = (await r.guestBackups(g.ref)).single;
      expect(backup.protected, isTrue);
      await expectLater(app.ok(r.deleteBackup(backup)), throwsA(anything));
      expect(await r.guestBackups(g.ref), hasLength(1));
      await r.setBackupProtected(backup, protected: false);
      await app.ok(
        r.restoreBackup(
          RestoreSpec(
            node: _node,
            type: GuestType.lxc,
            archive: backup.volid,
            vmid: 112,
            storage: 'thin',
            unique: true,
          ),
        ),
      );
      await named(112, 'made-by-app');
      // An occupied id without the word to replace it.
      await expectLater(
        app.ok(
          r.restoreBackup(
            RestoreSpec(node: _node, type: GuestType.lxc, archive: backup.volid, vmid: 111, storage: 'thin'),
          ),
        ),
        throwsA(anything),
      );
      await named(111, 'copy');
      // Over the guest it came from: back to the state of the backup.
      await app.ok(r.updateConfig(g.ref, {'hostname': 'changed'}).then((_) => null));
      expect(await _onNode('pct config 110'), contains('hostname: changed'));
      RestoreSpec over(int id) => RestoreSpec(
        node: _node,
        type: GuestType.lxc,
        archive: backup.volid,
        vmid: id,
        storage: 'thin',
        overwrite: true,
      );
      await app.ok(r.restoreBackup(over(110)));
      await named(110, 'made-by-app');
      // Proxmox VE 9 itself refuses to put it over another guest.
      final another = await waitForTask(r, _node, await r.restoreBackup(over(111)));
      expect(another.outcome, _pve >= 9 ? TaskOutcome.failed : TaskOutcome.ok);
      await named(111, _pve >= 9 ? 'copy' : 'made-by-app');

      // Prune does what the preview said.
      await app.ok(r.createBackup(g.ref, storage: 'local'));
      const request = PruneRequest(
        node: _node,
        storage: 'local',
        policy: RetentionPolicy(last: 1),
        vmid: 110,
        type: 'lxc',
      );
      final preview = await r.pruneSimulation(request);
      expect(preview.map((p) => p.mark), unorderedEquals([PruneMark.keep, PruneMark.remove]));
      await app.ok(r.prune(request));
      final left = await r.guestBackups(g.ref);
      expect(left.map((b) => b.volid), [preview.firstWhere((p) => p.mark == PruneMark.keep).volid]);
      await app.ok(r.deleteBackup(left.single));
      expect(await r.guestBackups(g.ref), isEmpty);

      for (final id in [110, 111, 112]) {
        await app.ok(r.deleteGuest((await app.guest(id)).ref));
      }
      final rest = (await r.overview()).guests.map((g) => g.vmid);
      expect(rest, isNot(anyElement(isIn([110, 111, 112]))));
      expect(rest, containsAll([100, 101, 200]));
    }, timeout: const Timeout(Duration(minutes: 12)));

    test('virtual machine: create, start, stop, snapshot, delete; a running one is not deleted', () async {
      final r = app.repo;
      await app.ok(
        r.createVm(
          const VmCreateSpec(
            node: _node,
            vmid: 210,
            name: 'vm-by-app',
            osType: VmOsType.linux,
            cores: 1,
            memoryMiB: 128,
            storage: 'thin',
            diskGiB: 1,
            net: NetSpec(bridge: 'vmbr0'),
          ),
        ),
      );
      final g = await app.guest(210);
      // Without nested virtualisation QEMU has to emulate.
      if (!File('/dev/kvm').existsSync() || (await _onNode('test -e /dev/kvm && echo yes')) != 'yes') {
        await _onNode('qm set 210 --kvm 0 --cpu max');
      }
      await app.ok(r.powerAction(g.ref, PowerAction.start));
      await until('running', () async => (await app.guest(210)).isRunning, seconds: 30);
      await expectLater(app.ok(r.deleteGuest(g.ref)), throwsA(anything));
      expect((await app.guest(210)).isRunning, isTrue);
      await app.ok(r.createSnapshot(g.ref, 'live', includeRam: true));
      expect((await r.snapshots(g.ref)).firstWhere((s) => s.name == 'live').includesRam, isTrue);
      await app.ok(r.powerAction(g.ref, PowerAction.stop));
      await app.ok(r.deleteGuest(g.ref));
      expect((await r.overview()).guestById(210), isNull);
    }, timeout: const Timeout(Duration(minutes: 5)));

    test('backup jobs: create, change, switch off, run, last result', () async {
      // Jobs need Sys.Modify on /, which the suggested token does not have.
      await expectLater(
        app.repo.createBackupJob(const BackupJobSpec(schedule: '03:00', storage: 'local')),
        throwsA(isA<ProxmoxPermissionException>()),
      );
      final root = await _asRoot();
      final r = root.repo;
      await r.createBackupJob(
        const BackupJobSpec(
          schedule: 'sat 03:00',
          storage: 'local',
          selection: BackupSelection.include,
          vmids: [100],
          comment: 'Täglich',
          retention: RetentionPolicy(last: 2),
        ),
      );
      var job = (await r.backupOverview()).jobs.single;
      expect(job.comment, 'Täglich');
      await r.setBackupJobEnabled(job.id, enabled: false);
      job = (await r.backupOverview()).jobs.single;
      expect(job.enabled, isFalse);
      final run = await r.runBackupJob(job.id, [_node]);
      expect(run.failed, isEmpty);
      await root.ok(Future.value(run.started[_node]));
      expect(await r.guestBackups((await root.guest(100)).ref), hasLength(1));
      await _onNode('pvesh delete /cluster/backup/${job.id}');
    }, timeout: const Timeout(Duration(minutes: 6)));
  });

  group('consoles', () {
    test('a token opens the console of a container, but no shell of the node', () async {
      final app = await _withToken('full');
      final session = await app.repo.openTerminal(GuestConsoleTarget(await app.guest(100)));
      final text = StringBuffer();
      session.output.listen(text.write);
      await until('confirmed', () => session.confirmed, seconds: 20);
      session
        ..resize(100, 30)
        ..write('\r');
      await until('login prompt', () => '$text'.contains('login:'), seconds: 20);
      await session.close();
      expect(app.repo.hasRootShell, isFalse);
      await expectLater(
        app.repo.openTerminal(const NodeShellTarget(_node)),
        throwsA(isA<ProxmoxPermissionException>()),
      );
    });

    test('the screen of a VM, with its keyboard', () async {
      final app = await _withToken('full');
      final vm = await app.guest(200);
      final screen = await app.repo.vmConsole(vm.ref)!;
      await screen.nextFrame(changes: false);
      expect(screen.screen.width, greaterThanOrEqualTo(640));
      // Something is shown, and typing changes it.
      bool drawn() => screen.screen.pixels.any((b) => b != 0 && b != 255);
      final before = screen.revision;
      for (var i = 0; i < 20 && !(drawn() && screen.revision > before); i++) {
        for (final down in [true, false]) {
          screen.key(scancode: VncKey.enter.scancode, keysym: VncKey.enter.keysym, down: down);
        }
        await screen.nextFrame().timeout(const Duration(seconds: 2), onTimeout: () {});
      }
      expect(drawn(), isTrue);
      expect(screen.revision, greaterThan(before));
      await screen.close();
    });

    test('root@pam gets the shell of the node through the original termproxy', () async {
      final app = await _asRoot();
      expect(app.repo.hasRootShell, isTrue);
      final watch = Stopwatch()..start();
      final exec = await ConsoleExec.open(await app.repo.openRootShell(_node));
      // ignore: avoid_print
      print('handshake: ${watch.elapsedMilliseconds} ms');
      final r = await exec.run(
        '/bin/sh -s',
        input: "printf 'üñ € %s\\n' '\$HOME'; id -u; hostname; echo oops >&2; exit 7\n",
      );
      expect((r.stdout, r.stderr, r.exitCode), ('üñ € \$HOME\n0\npve\n', 'oops\n', 7));
      final big = '${'x' * 70}\n' * 10000;
      expect((await exec.run('cat', input: big)).stdout == big, isTrue);
      await exec.close();
    });

    test('extra root sign-in next to a token, with a second factor', () async {
      final secret = List.generate(20, (i) => i * 7 + 3);
      const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
      final bits = secret.map((b) => b.toRadixString(2).padLeft(8, '0')).join();
      final base32 = [for (var i = 0; i < bits.length; i += 5) alphabet[int.parse(bits.substring(i, i + 5), radix: 2)]]
          .join();
      await _onNode(
        'pvesh create /access/tfa/root@pam --type totp --description e2e '
        '--totp "otpauth://totp/e2e?secret=$base32&digits=6&period=30&algorithm=SHA1" --value ${_totp(secret)}',
      );
      try {
        final app = await _withToken('full');
        expect(app.repo.hasRootShell, isFalse);
        await expectLater(app.repo.signInRoot('wrong'), throwsA(isA<ProxmoxAuthException>()));
        final session = app.c.read(rootSessionProvider.notifier);
        final challenge = await session.signIn(_password, serverId: app.c.read(activeServerProvider)?.id);
        expect(challenge?.totp, isTrue);
        expect(app.repo.hasRootShell, isFalse);
        await expectLater(app.repo.completeRootTfa(challenge!, '000000'), throwsA(isA<ProxmoxAuthException>()));
        // A code is accepted once; the one from the set-up is used up.
        await Future<void>.delayed(Duration(milliseconds: 30500 - DateTime.now().millisecondsSinceEpoch % 30000));
        final again = await app.repo.signInRoot(_password);
        await session.completeTfa(again!, _totp(secret), serverId: app.c.read(activeServerProvider)?.id);
        expect(app.repo.hasRootShell, isTrue);
        final exec = await ConsoleExec.open(await app.repo.openRootShell(_node));
        expect((await exec.run('id -u', input: '')).stdout, '0\n');
        await exec.close();
      } finally {
        await _onNode('pveum user tfa delete root@pam');
        expect(await _onNode('pvesh get /access/tfa/root@pam --output-format json'), '[]');
      }
    }, timeout: const Timeout(Duration(minutes: 3)));
  });

  group('maintenance', () {
    test('without a root shell nothing is guessed', () async {
      final app = await _withToken('full');
      final ct = MaintenanceTarget.guest(await app.guest(100));
      expect(await app.maintenance.check(ct), isNull);
      expect(app.c.read(maintenanceViewProvider).failures[ct.key]?.problem, AccessProblem.nodeNotLinked);
      final report = await app.maintenance.check(_nodeTarget);
      if (_pve >= 9) {
        expect(report!.viaApi, isTrue);
        expect(report.planDigest, isNull);
      } else {
        expect(report, isNull);
        expect(app.c.read(maintenanceViewProvider).failures[_nodeTarget.key]?.problem, AccessProblem.nodeNotLinked);
      }
    });

    test('node: check, changelog and one update through the root session', () async {
      final app = await _asRoot();
      final report = await app.maintenance.check(_nodeTarget);
      expect(app.c.read(maintenanceViewProvider).failures, isEmpty);
      expect(report!.viaApi, isFalse);
      // ignore: avoid_print
      print('node: ${report.updates.map((u) => u.name).join(' ')}');
      expect(report.updates.map((u) => u.name), contains('pve-docs'));
      final before = await _onNode("dpkg-query -W -f '\${Version}' pve-docs");
      final job = await app.maintenance.startUpdate(_nodeTarget, report, serverId: 'root');
      final status = await _follow(app, _nodeTarget, job.id);
      expect(status.result, JobResult.succeeded);
      expect(await _onNode("dpkg-query -W -f '\${Version}' pve-docs"), isNot(before));
      await until('checked again', () => app.report(_nodeTarget)!.checkedAt.isAfter(report.checkedAt));
      expect(app.report(_nodeTarget)!.updates.map((u) => u.name), isNot(contains('pve-docs')));
    }, timeout: const Timeout(Duration(minutes: 15)));

    test('container: updates go on without the phone and are found again', () async {
      final app = await _asRoot();
      final ct = MaintenanceTarget.guest(await app.guest(100));
      final report = await app.maintenance.check(ct);
      expect(app.c.read(maintenanceViewProvider).failures, isEmpty);
      // ignore: avoid_print
      print('container: ${report!.updates.length} updates, reboot ${report.reboot}');
      expect(report.updates, isNotEmpty);
      // The other container is another system, whatever the app is told.
      final other = MaintenanceTarget.guest(await app.guest(101));
      await expectLater(
        app.maintenance.startUpdate(other, report, serverId: 'root'),
        throwsA(isA<UpdateNotStarted>().having((e) => e.reason, 'reason', NotStartedReason.wrongSystem)),
      );
      final job = await app.maintenance.startUpdate(ct, report, serverId: 'root');
      app.repo.resetConnections();
      app.c.invalidate(maintenanceBackendProvider);
      final status = await _follow(app, ct, job.id);
      expect(status.result, JobResult.succeeded);
      await until('checked again', () => app.report(ct)!.checkedAt.isAfter(report.checkedAt));
      expect(app.report(ct)!.updates, isEmpty);
      expect(await _onNode('pct exec 100 -- apt-get -s dist-upgrade | grep -c ^Inst'), '0');
    }, timeout: const Timeout(Duration(minutes: 20)));

    test('SSH: proof of the node, pct exec, changed host key', () async {
      final app = await _withToken('full');
      final hosts = app.c.read(sshHostsProvider.notifier);
      const host = SshHost(
        id: 'n',
        name: 'node',
        host: '127.0.0.1',
        port: 10022,
        username: 'root',
        auth: SshAuthMethod.key,
      );
      await hosts.save(host, privateKey: File('$_dir/key').readAsStringSync());
      final prompter = _Prompter();
      await app.maintenance.link(_nodeTarget, host, prompter: prompter);
      expect(prompter.keys, 1);
      final ct = MaintenanceTarget.guest(await app.guest(100));
      expect((await app.maintenance.check(ct, refresh: false))?.os.id, 'debian');
      // The node is not the container it runs.
      final vm = MaintenanceTarget.guest(await app.guest(200));
      await expectLater(
        app.maintenance.link(vm, hosts.byId('n')!),
        throwsA(isA<MaintenanceException>().having((e) => e.problem, 'problem', AccessProblem.wrongMachine)),
      );
      await hosts.pin('n', const SshHostKey(type: 'ssh-ed25519', fingerprint: 'SHA256:another'));
      app.c.invalidate(maintenanceBackendProvider);
      expect(await app.maintenance.check(ct, refresh: false), isNull);
      expect(prompter.keys, 1);
    }, timeout: const Timeout(Duration(minutes: 4)));

    test('Docker in a container: look, act, update, go back', () async {
      // What Proxmox needs for Docker in a container; made by a person, not
      // by the app. The AppArmor line is for runc in an unprivileged one.
      printOnFailure(
        await _onNode(r"""
pct shutdown 100 --timeout 60 --forceStop 1
pct set 100 --features nesting=1,keyctl=1 --memory 1024
printf 'lxc.apparmor.profile: unconfined\nlxc.mount.entry: /dev/null sys/module/apparmor/parameters/enabled none bind 0 0\n' \
  >>/etc/pve/lxc/100.conf
pct start 100; sleep 8
pct exec 100 -- sh -c 'export DEBIAN_FRONTEND=noninteractive; apt-get -q update; apt-get -qy install docker.io curl' 2>&1 | tail -n 3
pct exec 100 -- sh -c 'docker pull -q busybox:1.36; docker tag busybox:1.36 busybox:1.37; docker rmi busybox:1.36
  docker run -d --name web -v web-data:/data -e SECRET=never-shown --restart unless-stopped busybox:1.37 sh -c "trap exit TERM; echo started; while :; do sleep 1; done"' 2>&1
"""),
      );
      final app = await _asRoot();
      app.c
        ..listen(maintenanceViewProvider, (_, _) {})
        ..listen(dockerProvider, (_, _) {});
      final ct = MaintenanceTarget.guest(await app.guest(100));
      final docker = app.c.read(dockerProvider.notifier);
      Future<DockerInventory> look({bool updates = false}) async {
        await docker.load(ct, updates: updates);
        final view = app.c.read(dockerViewProvider(ct.key));
        expect(view.error, isNull);
        return view.inventory!;
      }

      DockerContainer web(DockerInventory i) => i.containers.firstWhere((c) => c.name == 'web');

      var i = await look(updates: true);
      // ignore: avoid_print
      print('Docker ${i.version}, ${i.driver}, Compose ${i.composeVersion}');
      final before = web(i);
      expect(before.isRunning, isTrue);
      expect(before.check?.state, ImageState.update, reason: '${before.check?.problem}');
      expect((await app.maintenance.check(ct, refresh: false))!.docker, isTrue);
      final backend = app.c.read(dockerBackendProvider);
      expect((await backend.logs(ct, before.id)).join(), contains('started'));
      expect((await backend.stats(ct))[before.id]!.memory, greaterThan(0));

      final r = await docker.act(ct, DockerUnit.container(before.id), DockerAction.restart, serverId: 'root');
      expect(r.outcome, DockerActionOutcome.ok, reason: r.output.join('\n'));
      await _onNode('pct exec 100 -- docker exec web sh -c "echo mine >/data/file"');

      Future<JobStatus> change({bool restore = false}) async {
        final unit = DockerUnit.container(web(await look()).id);
        final plan = await backend.plan(ct, unit, restore: restore);
        expect(plan.blocks, isEmpty);
        final job = await app.maintenance.startDocker(ct, unit, plan, name: 'web', serverId: 'root', restore: restore);
        // Goes on without the phone.
        app.repo.resetConnections();
        return _follow(app, ct, job.id);
      }

      expect((await change()).result, JobResult.succeeded);
      i = await look();
      final after = web(i);
      expect(after.isRunning, isTrue);
      expect(after.imageId, isNot(before.imageId));
      expect(i.keptOf(after)!.id, before.id);
      expect(await _onNode('pct exec 100 -- docker exec web cat /data/file'), 'mine');
      expect(await _onNode("pct exec 100 -- docker exec web sh -c 'echo \$SECRET'"), 'never-shown');

      expect((await change(restore: true)).result, JobResult.succeeded);
      expect(web(await look()).imageId, before.imageId);
      expect(await _onNode('pct exec 100 -- docker exec web cat /data/file'), 'mine');
      expect(await _onNode('pct exec 100 -- docker volume ls -q'), 'web-data');
      expect(await _onNode('pct exec 100 -- grep -rl never-shown /var/lib/gatget-node'), isEmpty);
    }, timeout: const Timeout(Duration(minutes: 20)));

    test('VM through the guest agent: check, update, restart', () async {
      final app = await _asRoot();
      final g = await app.guest(200);
      final vm = MaintenanceTarget.guest(g);
      await until('guest agent', () async {
        try {
          return (await app.repo.agentOsInfo(g.ref)).toString().isNotEmpty;
        } on ProxmoxException {
          return false;
        }
      }, seconds: 600);
      await until('first start done', () async {
        final s = await app.maintenance.check(vm);
        return s != null && s.busyWith == null;
      }, seconds: 400);
      final report = (await app.maintenance.check(vm, refresh: false))!;
      // ignore: avoid_print
      print('VM: ${report.updates.length} updates');
      if (report.updates.isNotEmpty) {
        final job = await app.maintenance.startUpdate(vm, report, serverId: 'root');
        expect((await _follow(app, vm, job.id)).result, JobResult.succeeded);
      }
      await _restart(app, vm);
    }, timeout: const Timeout(Duration(minutes: 40)));
  });

  group('files of containers through the node', () {
    // 110 as the wizard makes them, 111 with the rights of the node's root.
    // Neither runs an SSH service.
    const guests = {110: 'unprivileged', 111: 'privileged'};
    late _App app;
    late ProviderSubscription<Object?> known;
    final prompter = _Prompter();

    SshHost nodeHost(String user) =>
        SshHost(id: user, name: user, host: '127.0.0.1', port: 10022, username: user, auth: SshAuthMethod.key);

    /// As the app does it after a tap on the container.
    Future<SshHost> place(int vmid) async {
      final guest = await app.guest(vmid);
      final marks = containerMarks(await app.repo.editableConfig(MaintenanceTarget.guest(guest).guestRef!));
      final files = app.c.read(containerFilesProvider('t-full').notifier);
      final used = await files.use(MaintenanceTarget.guest(guest), marks);
      return app.c.read(containerHostsProvider).byId(used.id)!;
    }

    Future<FileConnection> connect(SshHost host) async {
      final c = await app.c.read(sshConnectorProvider).openFiles(host, prompter: prompter);
      addTearDown(c.close);
      return c;
    }

    /// What a person sees who looks into the container from the node.
    Future<String> inside(int vmid, String command) =>
        _onNode("pct exec $vmid -- /bin/bash -c '${command.replaceAll("'", r"'\''")}' </dev/null");
    Future<String> running(int vmid) => _onNode(
      'pgrep -af "[g]atget-node: files of container $vmid"; pgrep -af "[p]ct exec $vmid -- /bin/sh"; '
      'pct exec $vmid -- pgrep -a sftp-server </dev/null',
    );
    Future<void> gone(int vmid) async {
      for (var left = 'something', i = 0; left.isNotEmpty; i++) {
        left = await running(vmid);
        if (i > 20) fail('left of container $vmid:\n$left');
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    }

    Matcher problem(ContainerProblem p) => throwsA(isA<ContainerException>().having((e) => e.problem, 'problem', p));

    setUpAll(() async {
      final made = await _onNode(r"""
set -e
t=local:vztmpl/$(cat /root/template)
mkdir -p /srv/shared; echo host >/srv/shared/host.txt; chmod 777 /srv/shared
echo only-on-the-node >/root/host-secret
for id in 110 111; do
  pct create $id "$t" --hostname files$id --storage thin --rootfs thin:2 --memory 256 --unprivileged $((111 - id)) \
    --features nesting=1 --net0 name=eth0,bridge=vmbr0,ip=10.0.2.$id/24,gw=10.0.2.2 --mp0 /srv/shared,mp=/mnt/shared --start 1
done
sleep 8
for id in 110 111; do pct exec $id -- systemctl disable --now ssh.service ssh.socket || true; done
command -v sudo >/dev/null || apt-get -qy install sudo
useradd -m -s /bin/bash helper
install -d -m 700 -o helper /home/helper/.ssh
install -m 600 -o helper /root/.ssh/authorized_keys /home/helper/.ssh/authorized_keys
echo 'helper ALL=(root) NOPASSWD: ALL' >/etc/sudoers.d/helper
echo made
""");
      expect(made.split('\n').last, 'made', reason: made);
      app = _App();
      await app.signIn(_token('full'), _env['GN_PVE_TOKEN_FULL']!);
      known = app.c.listen(knownSystemsProvider('t-full'), (_, _) {});
      final hosts = app.c.read(sshHostsProvider.notifier);
      for (final user in ['root', 'helper']) {
        await hosts.save(nodeHost(user), privateKey: File('$_dir/key').readAsStringSync());
      }
      await app.maintenance.link(_nodeTarget, hosts.byId('root')!, prompter: prompter);
      await app.c.read(containerFilesProvider('t-full').notifier).setEnabled(enabled: true);
      await until(
        'the containers are listed',
        () async => app.c.read(knownSystemsProvider('t-full')).any((s) => s.target.vmid == 111),
      );
    });
    tearDownAll(() {
      known.close();
      app.c.dispose();
    });

    for (final MapEntry(key: id, value: kind) in guests.entries) {
      test('$kind: reads, writes, copies, deletes and restores inside of it, and nowhere else', () async {
        expect(await inside(id, 'pgrep -x sshd || echo none'), 'none');
        final connection = await connect(await place(id));
        final fs = await connection.open();
        final ops = FileOperations(fs);
        expect(await fs.home(), '/root');
        expect(await fs.resolve('.'), startsWith('/'));

        // It is the container, whatever path is taken.
        final hostname = await fs.read('/etc/hostname').expand((c) => c).toList();
        expect(String.fromCharCodes(hostname).trim(), 'files$id');
        for (final way in ['/root/host-secret', '/../../../root/host-secret', '/proc/1/root/root/host-secret']) {
          await expectLater(fs.stat(way), throwsA(isA<RemoteFsException>()), reason: way);
        }
        await inside(id, 'ln -sfn /../../../../root/host-secret /root/out');
        await expectLater(fs.stat('/root/out'), throwsA(isA<RemoteFsException>()));
        await expectLater(fs.stat('/etc/pve'), throwsA(isA<RemoteFsException>()));

        // Nothing of the SSH session comes in, and the rights are those of
        // the container.
        final server = await inside(
          id,
          r'tr "\0" "\n" </proc/$(pgrep sftp-server)/environ | cut -d= -f1 | sort | xargs',
        );
        expect(server, isNot(contains('SSH')));
        final map = await inside(id, r'cat /proc/$(pgrep sftp-server)/uid_map');
        expect(map.trim().split(RegExp(r'\s+'))[1], id == 110 ? '100000' : '0');
        const limits =
            r'for p in 1 $(pgrep sftp-server); do { cat /proc/$p/attr/current; grep -E "CapBnd|Seccomp:" /proc/$p/status; } | sha256sum; done | uniq | wc -l';
        expect(
          await inside(id, limits),
          '1',
          reason: await inside(id, limits.replaceFirst('| sha256sum', '').replaceFirst('| uniq | wc -l', '')),
        );
        expect(
          await inside(id, r'readlink /proc/1/ns/{mnt,pid,net,user} | sort | sha256sum'),
          await inside(id, r'readlink /proc/$(pgrep sftp-server)/ns/{mnt,pid,net,user} | sort | sha256sum'),
        );

        // Every byte arrives, both ways.
        final random = Random(id);
        final data = Uint8List.fromList(List.generate(5 * 1024 * 1024 + 13, (_) => random.nextInt(256)));
        await ops.writeFile(
          target: '/root/big',
          open: (offset) => Stream.value(data.sublist(offset)),
          size: data.length,
        );
        final sum = '${crypto.sha256.convert(data)}';
        expect(await inside(id, 'sha256sum </root/big'), startsWith(sum));
        expect('${await crypto.sha256.bind(fs.read('/root/big')).first}', sum);
        expect(await inside(id, 'stat -c %u:%g:%a /root/big'), startsWith('0:0:'));

        // Text with its access list and former version.
        await inside(id, 'echo one >/etc/gn.conf; chown 1:2 /etc/gn.conf; chmod 640 /etc/gn.conf');
        await ops.saveText(await ops.openText('/etc/gn.conf'), Uint8List.fromList('two\n'.codeUnits));
        expect(await inside(id, 'stat -c %u:%g:%a /etc/gn.conf; cat /etc/gn.conf'), '1:2:640\ntwo');
        expect(await ops.versions('/etc/gn.conf'), hasLength(1));

        // Owner and permissions, a tree copied, moved, thrown away, restored.
        await inside(id, 'mkdir -p /root/tree/sub; echo x >/root/tree/sub/x; ln -s sub/x /root/tree/l');
        final x = await fs.stat('/root/tree/sub/x');
        await ops.changeOwner(x, 33, 33);
        await ops.changeMode(await fs.stat('/root/tree/sub/x'), 384);
        expect(await inside(id, 'stat -c %u:%g:%a /root/tree/sub/x'), '33:33:600');
        await ops.copy(await ops.scan([await fs.stat('/root/tree')]), '/root/copy', keepAccess: true);
        await ops.move('/root/copy', '/root/moved');
        expect(await inside(id, 'stat -c %u:%a /root/moved/sub/x; readlink /root/moved/l'), '33:600\nsub/x');
        final item = await Trash(ops).put(await fs.stat('/root/moved'));
        expect(await inside(id, 'ls /root'), isNot(contains('moved')));
        await Trash(ops).restore(item);
        await ops.delete(await ops.scan([await fs.stat('/root/moved')], forDeletion: true));
        expect(await inside(id, 'ls /root'), isNot(contains('moved')));

        // The storage of the node that is mounted here is known as such.
        final shared = await ops.concerns('/mnt/shared/host.txt');
        expect(shared.storage?.path, '/mnt/shared');
        await expectLater(
          ops.scan([await fs.stat('/mnt/shared')], forDeletion: true),
          throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', FileFailure.mountPoint)),
        );
        expect(await _onNode('cat /srv/shared/host.txt'), 'host');

        // Two windows on one connection; closing leaves nothing behind.
        final second = await connection.open();
        expect(await second.list('/etc'), isNotEmpty);
        await second.close();
        expect((await fs.stat('/root/big')).size, data.length);
        await connection.close();
        await gone(id);
      }, timeout: const Timeout(Duration(minutes: 4)));

      test('$kind: a cut connection leaves no process and no half file', () async {
        final connection = await connect(await place(id));
        final ops = FileOperations(await connection.open());
        final sent = Completer<void>();
        final writing = ops.writeFile(
          target: '/root/half',
          size: 64 * 1024 * 1024,
          open: (_) async* {
            for (var i = 0; i < 1024; i++) {
              if (i == 40) sent.complete();
              yield Uint8List(65536);
              await Future<void>.delayed(const Duration(milliseconds: 20));
            }
          },
        );
        final failed = expectLater(writing, throwsA(anything));
        await sent.future;
        // As if the phone lost its network: the server of the node goes
        // without a word.
        await _onNode('kill -KILL \$(ps -o ppid= -p \$(pgrep -f "[g]atget-node: files of container $id"))');
        await failed;
        await gone(id);
        expect(await inside(id, 'test -e /root/half && echo there || echo none'), 'none');
        // The next connection works.
        final again = await connect(await place(id));
        expect(await (await again.open()).list('/root'), isNotEmpty);
        await again.close();
        await gone(id);
      }, timeout: const Timeout(Duration(minutes: 3)));
    }

    test('restarted, switched off, without a server, exchanged, gone', () async {
      final host = await place(110);
      var connection = await connect(host);
      var fs = await connection.open();
      await app.ok(app.repo.powerAction(MaintenanceTarget.guest(await app.guest(110)).guestRef!, PowerAction.stop));
      await expectLater(fs.list('/'), throwsA(isA<RemoteFsException>()));
      await expectLater(connection.open(), problem(ContainerProblem.stopped));
      await _onNode('pct start 110; sleep 6');
      fs = await connection.open();
      expect(await fs.list('/root'), isNotEmpty);
      await connection.close();
      await gone(110);

      await inside(110, 'mv /usr/lib/openssh/sftp-server /root/away');
      connection = await connect(host);
      await expectLater(connection.open(), problem(ContainerProblem.noServer));
      await inside(110, 'mv /root/away /usr/lib/openssh/sftp-server');

      // Another container with the same number: its card has another address.
      final net = await _onNode(r"pct config 110 | sed -n 's/^net0: //p'");
      final other = net.replaceFirst(RegExp('hwaddr=[^,]+'), 'hwaddr=BC:24:11:AA:BB:CC');
      await _onNode("pct set 110 --net0 '$other'");
      await expectLater(connection.open(), problem(ContainerProblem.changed));
      await _onNode("pct set 110 --net0 '$net'");
      await (await connection.open()).close();
      await connection.close();

      final nowhere = await connect(host);
      await _onNode('mv /etc/pve/lxc/110.conf /root/110.conf');
      try {
        await expectLater(nowhere.open(), problem(ContainerProblem.notHere));
      } finally {
        await _onNode('mv /root/110.conf /etc/pve/lxc/110.conf');
      }
      await nowhere.close();
      await gone(110);
    }, timeout: const Timeout(Duration(minutes: 4)));

    test('a user with sudo: the same bytes', () async {
      await app.maintenance.link(
        _nodeTarget,
        app.c.read(sshHostsProvider.notifier).byId('helper')!,
        prompter: prompter,
      );
      final host = await place(110);
      expect(host.container!.nodeHost.username, 'helper');
      final connection = await connect(host);
      final fs = await connection.open();
      final all = Uint8List.fromList([for (var i = 0; i < 1024 * 1024; i++) i & 255]);
      await FileOperations(fs)
          .writeFile(target: '/root/all-bytes', open: (offset) => Stream.value(all.sublist(offset)), size: all.length);
      expect(await inside(110, 'sha256sum </root/all-bytes'), startsWith('${crypto.sha256.convert(all)}'));
      expect('${await crypto.sha256.bind(fs.read('/root/all-bytes')).first}', '${crypto.sha256.convert(all)}');
      await connection.close();
      await gone(110);
      await app.maintenance.link(_nodeTarget, app.c.read(sshHostsProvider.notifier).byId('root')!, prompter: prompter);
    }, timeout: const Timeout(Duration(minutes: 3)));

    // Only on request (PVE_PROBE=1): takes a quarter of an hour and belongs to
    // docs/research/vm-files.md, not to the app.
    test(
      'files of a VM through the guest agent: measured, not part of the app',
      () async {
        final app = await _withToken('full');
        final vm = await app.guest(200);
        final repo = app.repo as LiveProxmoxRepository;
        // ignore: avoid_print
        await probeVmFiles(repo.client, vm.ref, (line) => print('PROBE $line'));
      },
      skip: Platform.environment['PVE_PROBE'] != '1',
      timeout: const Timeout(Duration(minutes: 20)),
    );

    test('what a look inside says about SSH', () async {
      final backend = app.c.read(maintenanceBackendProvider);
      final off = await backend.sshServer(MaintenanceTarget.guest(await app.guest(110)), prompter: prompter);
      expect((off.program, off.running, off.enabled), (SshProgram.openssh, false, false));
      final vm = await backend.sshServer(MaintenanceTarget.guest(await app.guest(200)), prompter: prompter);
      expect((vm.program, vm.running, vm.sftp), (SshProgram.openssh, true, true));
      expect(vm.ports, {22});
    }, timeout: const Timeout(Duration(minutes: 3)));
  });

  group('restarts', () {
    test('container: restarted once and proven by its uptime', () async {
      final app = await _asRoot();
      await _restart(app, MaintenanceTarget.guest(await app.guest(100)));
    }, timeout: const Timeout(Duration(minutes: 5)));

    test('a container that does not shut down: withdrawn, then forced on request', () async {
      final app = await _asRoot();
      final ct = MaintenanceTarget.guest(await app.guest(101));
      final control = app.c.read(restartProvider.notifier);
      RestartProgress? now() => app.c.read(restartProvider)[ct.key];
      var started = await _onNode('pct exec 101 -- stat -c %Y /proc/1');
      Future<void> ask() async {
        final p = await control.preflight(ct);
        expect(p.blocked, isFalse, reason: '${p.lock} ${p.waiting?.upid}');
        expect(control.restart(ct, p, serverId: 'root'), isTrue);
        await until('the app offers the choice', () => now()?.hangs ?? false, seconds: 90);
      }

      await ask();
      expect((await app.guest(101)).isRunning, isTrue);
      await control.withdraw(ct);
      await until('withdrawn', () => now()?.phase == RestartPhase.withdrawn, seconds: 60);
      expect((await app.guest(101)).isRunning, isTrue);
      expect(await _onNode('pct exec 101 -- stat -c %Y /proc/1'), started, reason: 'nothing was forced');

      Future<void> force() async {
        await ask();
        await control.force(ct);
        await until('restarted', () => !(now()?.phase.isActive ?? true), seconds: 180);
      }

      await force();
      // Proxmox itself waits only 10 seconds for a container it has switched
      // off, then leaves it off. The nested machine is sometimes slower. The
      // app has to report exactly that, and once the container runs again,
      // the same has to succeed.
      if (now()?.phase == RestartPhase.failed && '${now()?.message}'.contains('container did not stop')) {
        // ignore: avoid_print
        print('Proxmox gave up waiting for the container; once more');
        await until('switched off', () async => !(await app.guest(101)).isRunning, seconds: 120);
        await _onNode('pct start 101');
        await until('it hangs again', () async {
          return (await _onNode('pct exec 101 -- systemctl is-active hangs || true')).trim() == 'active';
        }, seconds: 120);
        await until('seen as running', () async => (await app.guest(101)).isRunning, seconds: 60);
        started = await _onNode('pct exec 101 -- stat -c %Y /proc/1');
        await force();
      }
      expect(now()?.phase, RestartPhase.done, reason: '${now()?.error} ${now()?.message}');
      expect(await _onNode('pct exec 101 -- stat -c %Y /proc/1'), isNot(started));
    }, timeout: const Timeout(Duration(minutes: 8)));

    test('node: goes away, comes back, proven by its uptime', () async {
      final app = await _asRoot();
      await _onNode('pct set 100 --onboot 1');
      final p = await app.c.read(restartProvider.notifier).preflight(_nodeTarget);
      expect(p.running.map((g) => g.vmid), containsAll([100, 101]));
      expect(p.startUnknown, isEmpty);
      expect(p.staysOff.map((g) => g.vmid), contains(101));
      expect(p.staysOff.map((g) => g.vmid), isNot(contains(100)));
      // Would take its 15 minutes to shut down.
      await _onNode('pct stop 101');
      final before = await _onNode('cat /proc/sys/kernel/random/boot_id');
      await _restart(app, _nodeTarget, seconds: 600);
      expect(await _onNode('cat /proc/sys/kernel/random/boot_id'), isNot(before));
      await until('container 100 is back', () async {
        try {
          return (await app.guest(100)).isRunning;
        } on ProxmoxException {
          return false;
        }
      }, seconds: 180);
      expect((await app.guest(101)).isRunning, isFalse);
    }, timeout: const Timeout(Duration(minutes: 15)));
  });
}

Future<void> _restart(_App app, MaintenanceTarget target, {int seconds = 300}) async {
  final control = app.c.read(restartProvider.notifier);
  final p = await control.preflight(target);
  expect(p.blocked, isFalse, reason: '${p.access} ${p.busyWith} ${p.lock}');
  expect(control.restart(target, p, serverId: 'root'), isTrue);
  // A second tap sends nothing.
  expect(control.restart(target, p, serverId: 'root'), isFalse);
  final seen = <RestartPhase>{};
  await until('restarted', () {
    final phase = app.c.read(restartProvider)[target.key]!.phase;
    if (seen.add(phase)) {
      // ignore: avoid_print
      print('${target.key}: ${phase.name}');
    }
    return !phase.isActive;
  }, seconds: seconds);
  final end = app.c.read(restartProvider)[target.key]!;
  expect(end.phase, RestartPhase.done, reason: '${end.error} ${end.message}');
}
