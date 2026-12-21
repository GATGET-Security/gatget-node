// Runs the live backend against a real SSH server in a DISPOSABLE local
// container – it installs updates there. See README.md in this folder.
//
//   GN_E2E_KEY=/path/to/key GN_E2E_CERT=<sha-256 of the test certificate> \
//     flutter test tool/maintenance/ssh_e2e_test.dart
//
// Only ever connects to 127.0.0.1. Not part of the CI tests.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/maintenance/live_backend.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';

/// Only knows the certificate of the simulated node.
class _Repository implements ProxmoxRepository {
  _Repository(this.fingerprint);
  final String fingerprint;

  @override
  Future<List<NodeCertificate>> nodeCertificates(String node) async => [
    NodeCertificate(fileName: 'pve-ssl.pem', fingerprint: fingerprint),
  ];

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

class _TrustOnce implements SshPrompter {
  @override
  Future<bool> confirmHostKey(SshHost host, SshHostKey key) async => true;

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

void main() {
  final env = Platform.environment;
  final key = File(env['GN_E2E_KEY'] ?? '');
  final certificate = (env['GN_E2E_CERT'] ?? '').replaceAll(':', '').toLowerCase();
  if (!key.existsSync()) {
    test('skipped', () {}, skip: 'set GN_E2E_KEY, see tool/maintenance/README.md');
    return;
  }

  LiveMaintenanceBackend backend(String user, {String? cert, Duration idle = const Duration(seconds: 45)}) {
    final host = SshHost(id: user, name: user, host: '127.0.0.1', port: 2222, username: user, auth: SshAuthMethod.key);
    final b = LiveMaintenanceBackend(
      repository: _Repository(cert ?? certificate),
      idleTimeout: idle,
      openSsh: (h, _) => SshExecConnection.connect(
        host: h,
        credentials: SshCredentials(privateKey: key.readAsStringSync()),
        prompter: _TrustOnce(),
        onPin: (_) async {},
      ),
      hostFor: (_) => host,
    );
    addTearDown(b.dispose);
    return b;
  }

  final node = MaintenanceTarget.node('pve');
  MaintenanceTarget ct(int vmid) => MaintenanceTarget.guest(
    Guest.fromResource({'type': 'lxc', 'vmid': vmid, 'node': 'pve', 'name': 'ct', 'status': 'running'}),
  );
  Matcher problem(AccessProblem p) => throwsA(isA<MaintenanceException>().having((e) => e.problem, 'problem', p));

  test('rights and identity are checked first', () async {
    await expectLater(backend('plain').check(node, refresh: false), problem(AccessProblem.notRoot));
    await expectLater(
      backend('root', cert: 'ab' * 32).check(node, refresh: false),
      problem(AccessProblem.wrongMachine),
    );
    await expectLater(
      backend('root').check(MaintenanceTarget.node('pve2'), refresh: false),
      problem(AccessProblem.wrongMachine),
    );
    final viaSudo = await backend('maint').check(node, refresh: false);
    expect(viaSudo.isRoot, isTrue);
    final asRoot = await backend('root').check(node, refresh: false);
    expect(asRoot.ident, viaSudo.ident);
    expect(asRoot.planDigest, viaSudo.planDigest);
  });

  test('container problems are told apart', () async {
    final b = backend('root');
    await expectLater(b.check(ct(101), refresh: false), problem(AccessProblem.guestStopped));
    await expectLater(b.check(ct(102), refresh: false), problem(AccessProblem.guestMissing));
    expect((await b.check(ct(100), refresh: false)).os.id, 'ubuntu');
  });

  test('an installation survives the lost connection and is found again', () async {
    final first = backend('maint');
    final target = ct(100);
    final report = await first.check(target, refresh: true);
    printOnFailure('${report.updateCount} updates, ${report.securityCount} security, ${report.problems}');
    expect(report.updates, isNotEmpty);
    final id = newJobId();
    Future<StartResult> start(LiveMaintenanceBackend b, String jobId) =>
        b.start(target, jobId: jobId, ident: report.ident, planDigest: report.planDigest!);

    expect((await start(first, newJobId().replaceRange(0, 1, 'f'))).outcome, StartOutcome.started);
    // The phone loses its connection right after the start.
    first.dispose();

    final second = backend('root');
    final jobs = (await second.check(target, refresh: false)).jobs;
    final running = jobs.last;
    final again = await start(second, id);
    expect(again.outcome, StartOutcome.active);
    expect(again.activeJobId, running);

    JobStatus status;
    final phases = <JobPhase>{};
    final deadline = DateTime.now().add(const Duration(minutes: 5));
    do {
      await Future<void>.delayed(const Duration(milliseconds: 700));
      status = await second.status(target, running);
      phases.add(status.phase);
    } while (!status.result.isFinal && DateTime.now().isBefore(deadline));
    printOnFailure(status.log.join('\n'));
    expect(status.result, JobResult.succeeded);
    expect(phases, contains(JobPhase.installing));
    expect((await second.check(target, refresh: false)).updates, isEmpty);
    // The old plan is worthless now.
    final late = newJobId();
    await start(second, late);
    await Future<void>.delayed(const Duration(seconds: 6));
    expect((await second.status(target, late)).result.nothingInstalled, isTrue);
  }, timeout: const Timeout(Duration(minutes: 7)));

  test('idle connections close and reopen on demand', () async {
    final b = backend('root', idle: const Duration(milliseconds: 200));
    await b.check(ct(100), refresh: false);
    await Future<void>.delayed(const Duration(seconds: 1));
    await b.check(ct(100), refresh: false);
  });
}
