import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/live/live_repository.dart';
import 'package:gatget_node/data/maintenance/live_backend.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../core/maintenance/fixtures.dart';
import '../../helpers/fake_terminal.dart';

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
    agentSecondLook: Duration.zero,
  );
  addTearDown(backend.dispose);
  return (backend, requests, execs);
}

/// Repository whose sign-in may open root shells.
final class RootRepository implements ProxmoxRepository {
  RootRepository({required this.machine, this.shell = true});
  final SshExecResult Function(String command, String input) machine;
  bool shell;
  bool root = true;

  /// The sign-in ran out since it was last used.
  bool expired = false;
  final commands = <String>[];
  int consoles = 0;

  @override
  bool get hasRootShell => root;

  @override
  Future<TerminalSession> openRootShell(String node) async {
    if (expired) {
      root = false;
      throw const ProxmoxAuthException('expired');
    }
    consoles++;
    return FakeTerminal(
      greeting: shell ? 'root@$node:~# ' : 'login: ',
      onRequest: (t, command, input) {
        commands.add(command);
        final r = machine(command, input);
        t.answer(r.stdout, code: r.exitCode ?? 0);
      },
    );
  }

  @override
  Future<List<NodeCertificate>> nodeCertificates(String node) async => [
    NodeCertificate(fileName: 'pve-ssl.pem', fingerprint: cert),
  ];

  @override
  Future<List<AptUpdate>> aptUpdates(String node) async => const [
    AptUpdate(package: 'pve-manager', oldVersion: '9.1.2', version: '9.1.3'),
  ];

  @override
  Future<NodePackages> nodePackages(String node) async => throw const ProxmoxPermissionException('no');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

LiveMaintenanceBackend rootBackend(
  RootRepository repo, {
  Map<String, SshHost> links = const {},
  SshExecOpener? openSsh,
}) {
  final backend = LiveMaintenanceBackend(
    repository: repo,
    openSsh: openSsh ?? (_, _) => fail('no SSH here'),
    hostFor: (key) => links[key],
    agentPollInterval: Duration.zero,
    agentSecondLook: Duration.zero,
  );
  addTearDown(backend.dispose);
  return backend;
}

/// `pct exec` passes its environment on to the container, so it gets a fixed
/// one instead of what root's profile on the node exports.
const plain =
    '/usr/bin/env -i PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin '
    'HOME=/root USER=root LOGNAME=root SHELL=/bin/sh TERM=dumb ';

/// As root, a container that does not answer is given up a little earlier.
String limit(int seconds) => '/usr/bin/timeout -k 5 $seconds ';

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
    expect(execs.single.commands, ['/bin/sh -s', '$plain${limit(110)}/usr/sbin/pct exec 105 -- /bin/sh -s']);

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
    // Whether the node will start that kernel is only visible on the node.
    expect(report.reboot, RebootNeed.kernelListed);
    expect(report.os.version, '9.1.2');
    expect(requests.every((r) => r.method == 'GET'), isTrue);
    expect(execs, isEmpty);
  });

  test('Proxmox VE 8 hides the list from readers: the access is missing, not "an error"', () async {
    final (backend, _, _) = await setup(
      ssh: machine,
      api: (r) => r.url.path.endsWith('/apt/update')
          ? http.Response('{"data":null}', 403, reasonPhrase: 'Permission check failed (/nodes/pve, Sys.Modify)')
          : json(null),
    );
    await expectLater(backend.check(node, refresh: false), problem(AccessProblem.nodeNotLinked));
  });

  test('sudo is used only if it needs no password, and no password is ever sent', () async {
    final inputs = <String>[];
    SshExecResult user(String command, String input) {
      inputs.add(input);
      if (command.contains('/usr/bin/sudo -n ')) {
        return SshExecResult(stdout: isIdentity(input) ? identity() : aptCheck(), exitCode: 0);
      }
      return SshExecResult(stdout: identity(uid: '1000'));
    }

    final (backend, _, execs) = await setup(ssh: user, links: linked);
    await backend.check(ct, refresh: false);
    expect(execs.single.commands, [
      '/bin/sh -s',
      '/usr/bin/sudo -n /bin/sh -s',
      '$plain/usr/bin/sudo -n /usr/sbin/pct exec 105 -- /bin/sh -s',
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

    group('an agent that is just too busy', () {
      const silent = 'QEMU guest agent is not running';
      const late = "VM 200 qga command 'guest-exec' failed - got timeout";

      /// Fails [times] times, then answers. Returns how often it was asked.
      Future<int> asked(
        Future<Object?> Function(LiveMaintenanceBackend b) query, {
        required int times,
        String message = silent,
        bool fails = false,
      }) async {
        var left = times;
        var execs = 0;
        final (backend, _, _) = await setup(
          ssh: machine,
          api: (r) {
            if (r.method != 'POST') return agentApi(r, output: aptCheck());
            execs++;
            return left-- > 0 ? agentApi(r, error: message, status: 500) : agentApi(r);
          },
        );
        await (fails ? expectLater(query(backend), problem(AccessProblem.agentNotRunning)) : query(backend));
        return execs;
      }

      test('is asked once more when the query only reads', () async {
        expect(await asked((b) => b.check(vm, refresh: false), times: 1), 2);
        expect(await asked((b) => b.status(vm, jobId), times: 1), 2);
      });

      test('but not a third time', () async {
        expect(await asked((b) => b.check(vm, refresh: false), times: 9, fails: true), 2);
      });

      test('a command that may be running is not sent again', () async {
        expect(await asked((b) => b.check(vm, refresh: false), times: 1, message: late, fails: true), 1);
      });

      test('nothing that changes the system is sent again', () async {
        expect(await asked((b) => b.check(vm, refresh: true), times: 1, fails: true), 1);
        expect(
          await asked((b) => b.start(vm, jobId: jobId, ident: digestA, planDigest: digestB), times: 1, fails: true),
          1,
        );
        final (backend, _, _) = await setup(
          ssh: machine,
          api: (r) => agentApi(r, error: silent, status: 500),
        );
        final run = await backend.runner(vm, null);
        await expectLater(run('anything'), problem(AccessProblem.agentNotRunning));
      });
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

    test('files: the machine is asked each time, over a new connection if the former one is dead', () async {
      var mac = 'bc:24:11:00:00:c8';
      var dead = false;
      var asked = 0;
      final (backend, _, execs) = await setup(
        ssh: (_, _) {
          asked++;
          if (dead) {
            dead = false;
            throw const SshException(SshFailure.connection);
          }
          return SshExecResult(stdout: identity(mac: mac));
        },
      );
      await backend.verifyHost(ct, host);
      final once = asked;
      await backend.verifyHost(ct, host);
      expect(asked, once * 2);
      expect(execs, hasLength(1));
      dead = true;
      await backend.verifyHost(ct, host);
      expect(execs, hasLength(2));
      mac = 'bc:24:11:ff:ff:ff';
      await expectLater(backend.verifyHost(ct, host), problem(AccessProblem.wrongMachine));
    });

    test('files: a host without a known key gets a new connection each time', () async {
      final (backend, _, execs) = await setup(ssh: machine);
      const unknown = SshHost(id: 'x', name: 'x', host: 'x.invalid', username: 'root');
      await backend.verifyHost(ct, unknown);
      await backend.verifyHost(ct, unknown);
      expect(execs, hasLength(2));
    });

    test('files: a container proves itself by its MAC address, or is said to be unproven', () async {
      final (backend, _, _) = await setup(ssh: machine);
      await backend.verifyHost(ct, host);
      final (other, _, _) = await setup(
        ssh: (_, _) => SshExecResult(stdout: identity(mac: 'bc:24:11:ff:ff:ff')),
      );
      await expectLater(
        other.verifyHost(ct, host),
        throwsA(isA<MaintenanceException>().having((e) => e is UnprovenMachineException, 'unproven', isFalse)),
      );
      final (bsd, _, _) = await setup(
        ssh: (_, _) => SshExecResult(stdout: identity().replaceAll('|bc:24:11:00:00:c8\n', '')),
        links: {vm.key: host},
      );
      await expectLater(bsd.verifyHost(ct, host), throwsA(isA<UnprovenMachineException>()));
      await expectLater(bsd.check(vm, refresh: false), problem(AccessProblem.wrongMachine));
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

  group('root session of Proxmox instead of SSH', () {
    test('checks node and containers through one proven console', () async {
      final repo = RootRepository(machine: machine);
      final backend = rootBackend(repo);
      expect(backend.canReachNode('pve'), isTrue);
      final reports = await Future.wait([backend.check(node, refresh: false), backend.check(ct, refresh: false)]);
      expect(reports.map((r) => r.viaApi), [false, false]);
      expect(reports.map((r) => r.planDigest), everyElement(isNotNull));
      expect(repo.consoles, 1, reason: 'every console is an entry in the task log');
      expect(repo.commands, contains('$plain${limit(110)}/usr/sbin/pct exec 105 -- /bin/sh -s'));
    });

    test('an installation is sent once; a lost answer is unknown', () async {
      final starts = <String>[];
      final repo = RootRepository(
        machine: (command, input) {
          if (isIdentity(input)) return SshExecResult(stdout: identity(), exitCode: 0);
          starts.add(input);
          return const SshExecResult(stdout: '@proto=1', exitCode: 0);
        },
      );
      final r = await rootBackend(repo).start(node, jobId: jobId, ident: digestA, planDigest: digestB);
      expect(r.outcome, StartOutcome.unknown);
      expect(starts, hasLength(1));
      expect(starts.single, contains("IDENT='$digestA'"));
    });

    test('the console of another machine is not used', () async {
      final repo = RootRepository(
        machine: (_, input) => SshExecResult(
          stdout: isIdentity(input) ? identity(certificate: 'ef' * 32) : fail('nothing may run here'),
          exitCode: 0,
        ),
      );
      await expectLater(rootBackend(repo).check(node, refresh: false), problem(AccessProblem.wrongMachine));
    });

    test('without a usable shell the node stays readable through the API', () async {
      final repo = RootRepository(machine: machine, shell: false);
      final backend = rootBackend(repo);
      final report = await backend.check(node, refresh: false);
      expect(report.viaApi, isTrue);
      expect(report.updateCount, 1);
      expect(report.reboot, RebootNeed.unknown);
      expect(repo.commands, isEmpty);
      expect(backend.canReachNode('pve'), isFalse, reason: 'not tried again and again');
      await expectLater(backend.check(ct, refresh: false), problem(AccessProblem.nodeNotLinked));
    });

    test('an extra sign-in that ran out asks for access again', () async {
      final repo = RootRepository(machine: machine)..expired = true;
      final backend = rootBackend(repo);
      await expectLater(backend.check(ct, refresh: false), problem(AccessProblem.nodeNotLinked));
      expect(backend.canReachNode('pve'), isFalse);
      expect((await backend.check(node, refresh: false)).viaApi, isTrue);
    });

    test('an assigned SSH host goes first', () async {
      final repo = RootRepository(machine: machine);
      final ssh = FakeExec(machine);
      final backend = rootBackend(repo, links: linked, openSsh: (_, _) async => ssh);
      await backend.check(node, refresh: false);
      expect(repo.consoles, 0);
      expect(ssh.commands, isNotEmpty);
    });
  });

  group('restart', () {
    const boot = '2b29d4ab-9b54-4df6-9087-b0d96b9a6a86-49288';
    const nas = SshHost(id: 'nas', name: 'nas', host: 'nas.invalid', username: 'root');
    final target = MaintenanceTarget.ssh(nas);
    final state = BootState(ident: digestA, boot: boot);

    test('only SSH hosts are restarted by script, once', () async {
      final sent = <String>[];
      final (backend, _, execs) = await setup(
        links: {target.key: nas},
        ssh: (_, input) {
          if (isIdentity(input)) return SshExecResult(stdout: identity(), exitCode: 0);
          sent.add(input);
          return const SshExecResult(stdout: '@proto=1\n@restart=ok\n@@end\n', exitCode: 0);
        },
      );
      expect(await backend.restart(target, state), RestartOutcome.accepted);
      expect(sent.single, contains("BOOT='$boot'"));
      for (final t in [node, ct, vm]) {
        await expectLater(backend.restart(t, state), throwsArgumentError);
      }
      backend.dropConnections(target);
      expect(execs.single.closed, isTrue);
    });

    test('without an answer the outcome is unknown', () async {
      final (backend, _, _) = await setup(
        links: {target.key: nas},
        ssh: (_, input) => isIdentity(input)
            ? SshExecResult(stdout: identity(), exitCode: 0)
            : throw const SshException(SshFailure.connection),
      );
      expect(await backend.restart(target, state), RestartOutcome.unknown);
    });
  });
}
