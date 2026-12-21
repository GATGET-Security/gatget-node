import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/live/live_repository.dart';
import 'package:gatget_node/data/maintenance/live_backend.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../core/maintenance/fixtures.dart';

const host = SshHost(id: 'h1', name: 'Node', host: 'pve.invalid', username: 'root', hostKeyFingerprint: 'SHA256:x');
final node = MaintenanceTarget.node('pve');
final ct = MaintenanceTarget.guest(
  Guest.fromResource(const {'type': 'lxc', 'vmid': 105, 'node': 'pve', 'name': 'web', 'status': 'running'}),
);
final vm = MaintenanceTarget.guest(
  Guest.fromResource(const {'type': 'qemu', 'vmid': 200, 'node': 'pve', 'name': 'vm', 'status': 'running'}),
);
final cert = 'ab' * 32;

/// A custom certificate, for example a wildcard used on every node.
final sharedCert = '12' * 32;
const jobId = '0123456789abcdef';

String identity({String uid = '0', String? certificate, String mac = 'bc:24:11:00:00:c8', String hostname = 'pve'}) =>
    '@proto=1\n@uid=$uid\n@host=$hostname\n@ident=$digestA\n@@certs\n|${certificate ?? cert}\n@@macs\n|$mac\n@@end\n';

/// Answers commands like a machine would; records what was run.
final class FakeExec implements SshExec {
  FakeExec(this.handler);
  final FutureOr<SshExecResult> Function(String command, String input) handler;
  final commands = <String>[];
  bool closed = false;

  @override
  Future<SshExecResult> run(String command, {required String input, Duration timeout = Duration.zero}) async {
    commands.add(command);
    return handler(command, input);
  }

  @override
  bool get isClosed => closed;

  @override
  Future<void> close() async => closed = true;
}

bool isIdentity(String script) => script.contains('sec certs');

typedef Api = http.Response Function(http.Request request);

http.Response json(Object? data, {int status = 200, String? message}) => http.Response(
  jsonEncode({'data': data, 'message': ?message}),
  status,
  headers: const {'content-type': 'application/json;charset=UTF-8'},
);

/// API of a node whose certificate is [cert] and VM with a known MAC.
http.Response defaultApi(http.Request r) {
  final path = r.url.path;
  if (path.endsWith('/certificates/info')) {
    return json([
      {'filename': 'pve-root-ca.pem', 'fingerprint': 'cd' * 32},
      {'filename': 'pve-ssl.pem', 'fingerprint': cert},
      {'filename': 'pveproxy-ssl.pem', 'fingerprint': sharedCert},
    ]);
  }
  if (path.endsWith('/config')) return json({'net0': 'virtio=BC:24:11:00:00:C8,bridge=vmbr0'});
  if (path.endsWith('/pending')) return json(<Object>[]);
  return json(null);
}

Future<(LiveMaintenanceBackend, List<http.Request>, List<FakeExec>)> setup({
  required FutureOr<SshExecResult> Function(String command, String input) ssh,
  Api api = defaultApi,
  Map<String, SshHost> links = const {},
}) async {
  final requests = <http.Request>[];
  final client = ProxmoxClient(
    endpoint: const ProxmoxEndpoint(host: 'pve.invalid'),
    httpClient: MockClient((r) async {
      if (r.url.path == '/api2/json/version') return json({'version': '9.1.2'});
      requests.add(r);
      return api(r);
    }),
  );
  await client.login(const ApiTokenCredentials(tokenId: 'test@pve!ci', secret: 'not-a-real-secret'));
  final execs = <FakeExec>[];
  final backend = LiveMaintenanceBackend(
    repository: LiveProxmoxRepository(client: client, httpClientFactory: () => throw UnimplementedError()),
    openSsh: (h, _) async {
      final e = FakeExec(ssh);
      execs.add(e);
      return e;
    },
    hostFor: (key) => links[key],
    agentPollInterval: Duration.zero,
  );
  addTearDown(backend.dispose);
  return (backend, requests, execs);
}

Matcher problem(AccessProblem p) => throwsA(isA<MaintenanceException>().having((e) => e.problem, 'problem', p));

void main() {
  final linked = {node.key: host};

  SshExecResult machine(String command, String input) =>
      SshExecResult(stdout: isIdentity(input) ? identity() : aptCheck(), exitCode: 0);

  test('a container is checked through pct exec on its proven node', () async {
    final (backend, requests, execs) = await setup(ssh: machine, links: linked);
    final report = await backend.check(ct, refresh: false);
    expect(report.updateCount, 3);
    expect(requests.map((r) => r.url.path), ['/api2/json/nodes/pve/certificates/info']);
    expect(execs.single.commands, ['/bin/sh -s', '/usr/sbin/pct exec 105 -- /bin/sh -s']);

    // Same connection, no second proof.
    await backend.check(node, refresh: false);
    expect(execs, hasLength(1));
    expect(execs.single.commands.last, '/bin/sh -s');
    expect(requests, hasLength(1));
  });

  test('another machine is refused before anything runs in the guest', () async {
    final (backend, _, execs) = await setup(
      ssh: (_, _) => SshExecResult(stdout: identity(certificate: 'ef' * 32)),
      links: linked,
    );
    await expectLater(backend.check(ct, refresh: true), problem(AccessProblem.wrongMachine));
    await expectLater(
      backend.start(ct, jobId: jobId, ident: digestA, planDigest: digestB),
      problem(AccessProblem.wrongMachine),
    );
    expect(execs.single.commands, everyElement('/bin/sh -s'));
  });

  test('a node that only shares the cluster CA is not accepted', () async {
    final (backend, _, _) = await setup(
      ssh: (_, _) => SshExecResult(stdout: identity(certificate: 'cd' * 32)),
      links: linked,
    );
    await expectLater(backend.check(node, refresh: false), problem(AccessProblem.wrongMachine));
  });

  test('a certificate shared by several nodes proves nothing', () async {
    final (backend, _, execs) = await setup(
      ssh: (_, _) => SshExecResult(stdout: identity(certificate: sharedCert)),
      links: linked,
    );
    await expectLater(backend.check(ct, refresh: false), problem(AccessProblem.wrongMachine));
    expect(execs.single.commands, ['/bin/sh -s']);
  });

  test('the machine must also have the name of the node', () async {
    final (backend, _, _) = await setup(
      ssh: (_, _) => SshExecResult(stdout: identity(hostname: 'pve2')),
      links: linked,
    );
    await expectLater(backend.check(node, refresh: false), problem(AccessProblem.wrongMachine));
  });

  test('without a linked host a container is not reachable, the node read-only', () async {
    final (backend, requests, execs) = await setup(
      ssh: machine,
      api: (r) => switch (r.url.path) {
        final p when p.endsWith('/apt/update') => json([
          {'Package': 'pve-manager', 'OldVersion': '9.1.2', 'Version': '9.1.3', 'Origin': 'Proxmox', 'Title': 't'},
        ]),
        final p when p.endsWith('/apt/versions') => json([
          {'Package': 'pve-manager', 'OldVersion': '9.1.2'},
          {'Package': 'proxmox-ve', 'RunningKernel': '6.14.11-4-pve'},
          {'Package': 'proxmox-kernel-6.14.11-5-pve-signed', 'CurrentState': 'Installed'},
          {'Package': 'proxmox-kernel-6.17.1-1-pve-signed', 'CurrentState': 'NotInstalled'},
        ]),
        _ => json(null),
      },
    );
    await expectLater(backend.check(ct, refresh: false), problem(AccessProblem.nodeNotLinked));
    final report = await backend.check(node, refresh: false);
    expect(report.updateCount, 1);
    expect(report.viaApi, isTrue);
    expect(report.planDigest, isNull, reason: 'nothing can be installed through the API');
    expect(report.securityKnown, isFalse);
    expect(report.reboot, RebootNeed.newerKernel);
    expect(report.os.version, '9.1.2');
    expect(requests.every((r) => r.method == 'GET'), isTrue);
    expect(execs, isEmpty);
  });

  test('sudo is used only if it needs no password, and no password is ever sent', () async {
    final inputs = <String>[];
    SshExecResult user(String command, String input) {
      inputs.add(input);
      if (command.startsWith('/usr/bin/sudo -n ')) {
        return SshExecResult(stdout: isIdentity(input) ? identity() : aptCheck(), exitCode: 0);
      }
      return SshExecResult(stdout: identity(uid: '1000'));
    }

    final (backend, _, execs) = await setup(ssh: user, links: linked);
    await backend.check(ct, refresh: false);
    expect(execs.single.commands, [
      '/bin/sh -s',
      '/usr/bin/sudo -n /bin/sh -s',
      '/usr/bin/sudo -n /usr/sbin/pct exec 105 -- /bin/sh -s',
    ]);
    expect(inputs.join(), isNot(contains('password')));

    final (denied, _, _) = await setup(
      ssh: (c, _) => c.contains('sudo')
          ? const SshExecResult(stdout: '', stderr: 'sudo: a password is required', exitCode: 1)
          : SshExecResult(stdout: identity(uid: '1000')),
      links: linked,
    );
    await expectLater(denied.check(ct, refresh: false), problem(AccessProblem.notRoot));
  });

  test('pct errors are explained', () async {
    for (final (stderr, code, expected) in [
      ("container '105' not running!", 255, AccessProblem.guestStopped),
      ("Configuration file 'nodes/pve/lxc/105.conf' does not exist", 2, AccessProblem.guestMissing),
      ('lxc-attach: 105: Failed to exec "/bin/sh"', 127, AccessProblem.noShell),
    ]) {
      final (backend, _, _) = await setup(
        ssh: (c, _) => c.contains('pct')
            ? SshExecResult(stdout: '', stderr: stderr, exitCode: code)
            : SshExecResult(stdout: identity()),
        links: linked,
      );
      await expectLater(backend.check(ct, refresh: false), problem(expected), reason: stderr);
    }
  });

  group('start', () {
    Future<StartResult> start(FutureOr<SshExecResult> Function() answer) async {
      final (backend, _, _) = await setup(
        ssh: (c, _) => c.contains('pct') ? answer() : SshExecResult(stdout: identity()),
        links: linked,
      );
      return backend.start(ct, jobId: jobId, ident: digestA, planDigest: digestB);
    }

    test('a broken connection after sending is "unknown"', () async {
      expect((await start(() => throw const SshException(SshFailure.connection))).outcome, StartOutcome.unknown);
      expect((await start(() => throw const SshException(SshFailure.timeout))).outcome, StartOutcome.unknown);
      expect((await start(() => const SshExecResult(stdout: '@proto=1\n@start=ok'))).outcome, StartOutcome.unknown);
    });

    test('answers are passed on, with the job that already runs', () async {
      expect(
        (await start(() => const SshExecResult(stdout: '@proto=1\n@start=ok\n@@end'))).outcome,
        StartOutcome.started,
      );
      final active = await start(
        () => const SshExecResult(stdout: '@proto=1\n@start=active\n@active=fedcba9876543210\n@@end'),
      );
      expect(active.outcome, StartOutcome.active);
      expect(active.activeJobId, 'fedcba9876543210');
    });

    test('a stopped container is a definite answer', () async {
      await expectLater(
        start(() => const SshExecResult(stdout: '', stderr: "container '105' not running!", exitCode: 255)),
        problem(AccessProblem.guestStopped),
      );
    });
  });

  group('VM', () {
    http.Response agentApi(http.Request r, {String output = '', String? error, int status = 500}) {
      if (r.url.path.endsWith('/agent/exec')) {
        return error == null ? json({'pid': 4711}) : json(null, status: status, message: error);
      }
      if (r.url.path.endsWith('/agent/exec-status')) {
        return json({'exited': 1, 'exitcode': 0, 'out-data': output});
      }
      return defaultApi(r);
    }

    test('without SSH the guest agent runs the script from stdin', () async {
      final (backend, requests, execs) = await setup(
        ssh: machine,
        api: (r) => agentApi(r, output: aptCheck()),
      );
      expect((await backend.check(vm, refresh: false)).updateCount, 3);
      expect(execs, isEmpty);
      final exec = requests.first;
      expect(exec.method, 'POST');
      final fields = Uri(query: exec.body).queryParametersAll;
      expect(fields['command'], ['/bin/sh', '-s']);
      expect(fields['input-data']!.single, startsWith('gn_main() {'));
      expect(requests.last.url.queryParameters, {'pid': '4711'});
    });

    test('agent problems are told apart', () async {
      for (final (message, status, expected) in [
        ('No QEMU guest agent configured', 500, AccessProblem.agentDisabled),
        ('QEMU guest agent is not running', 500, AccessProblem.agentNotRunning),
        ('Agent error: Command guest-exec has been disabled', 500, AccessProblem.agentExecDisabled),
        ('VM 200 not running', 500, AccessProblem.guestStopped),
        ('Permission check failed (/vms/200, VM.GuestAgent.Unrestricted)', 403, AccessProblem.agentForbidden),
        ('Agent error: Failed to execute child process', 500, AccessProblem.noShell),
        ("VM 200 qga command 'guest-exec' failed - got timeout", 500, AccessProblem.agentNotRunning),
      ]) {
        final (backend, _, _) = await setup(
          ssh: machine,
          api: (r) => agentApi(r, error: message, status: status),
        );
        await expectLater(backend.check(vm, refresh: false), problem(expected), reason: message);
      }
    });

    test('a start the agent did not answer in time is "unknown", a refusal is not', () async {
      Future<StartResult> start(String message, int status) async {
        final (backend, _, _) = await setup(
          ssh: machine,
          api: (r) => agentApi(r, error: message, status: status),
        );
        return backend.start(vm, jobId: jobId, ident: digestA, planDigest: digestB);
      }

      final late = await start("VM 200 qga command 'guest-exec' failed - got timeout", 500);
      expect(late.outcome, StartOutcome.unknown);
      expect((await start('Connection timed out', 596)).outcome, StartOutcome.unknown);
      await expectLater(start('QEMU guest agent is not running', 500), problem(AccessProblem.agentNotRunning));
      await expectLater(
        start('Permission check failed (/vms/200, VM.GuestAgent.Unrestricted)', 403),
        problem(AccessProblem.agentForbidden),
      );
    });

    test('an SSH host must own one of the MAC addresses of the VM', () async {
      final (backend, _, execs) = await setup(ssh: machine, links: {vm.key: host});
      await backend.check(vm, refresh: false);
      expect(execs.single.commands, ['/bin/sh -s', '/bin/sh -s']);

      final (other, _, _) = await setup(
        ssh: (_, _) => SshExecResult(stdout: identity(mac: 'bc:24:11:ff:ff:ff')),
        links: {vm.key: host},
      );
      await expectLater(other.check(vm, refresh: false), problem(AccessProblem.wrongMachine));
    });
  });

  test('a truncated check is an error', () async {
    final (backend, _, _) = await setup(
      ssh: (c, i) => SshExecResult(stdout: c.contains('pct') ? aptCheck(end: false) : identity()),
      links: linked,
    );
    await expectLater(backend.check(ct, refresh: false), throwsFormatException);
  });

  test('after disposing (server switch) nothing is sent any more', () async {
    final (backend, _, execs) = await setup(ssh: machine, links: linked);
    backend.dispose();
    await expectLater(
      backend.start(ct, jobId: jobId, ident: digestA, planDigest: digestB),
      throwsA(isA<ProxmoxConnectionException>()),
    );
    expect(execs, isEmpty);
  });
}
