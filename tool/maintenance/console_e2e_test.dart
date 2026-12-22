// Runs the live backend over a Proxmox console against a DISPOSABLE local
// container – it installs updates there. Started by console_e2e.sh.
//
// This file plays pveproxy (TLS, ticket sign-in, `termproxy` call, WebSocket
// bridge) in front of the original `termproxy` binary, which starts
// `/bin/login -f root` exactly like a node does for root@pam.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/live/console_exec.dart';
import 'package:gatget_node/data/live/live_repository.dart';
import 'package:gatget_node/data/maintenance/live_backend.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';

const _password = 'only-for-this-run';

/// The parts of pveproxy the app talks to.
class _Pveproxy {
  _Pveproxy(this.container, this.fingerprint);
  final String container;
  final String fingerprint;
  late final HttpServer _api;
  late final HttpServer _auth;
  final _sockets = <WebSocket>[];
  var _port = 5900 + pid % 90;

  /// Command the console starts, as `get_shell_command` would choose it.
  List<String> shell = const ['/bin/login', '-f', 'root'];
  int consoles = 0;

  int get port => _api.port;

  Future<void> start(String dir) async {
    final tls = SecurityContext()
      ..useCertificateChain('$dir/pem')
      ..usePrivateKey('$dir/key');
    _api = await HttpServer.bindSecure('127.0.0.1', 0, tls);
    _api.listen((r) => unawaited(_handle(r)));
    // termproxy asks the local API daemon whether the ticket is valid.
    _auth = await HttpServer.bind('127.0.0.1', 0);
    _auth.listen((r) async {
      final body = Uri.splitQueryString(await utf8.decodeStream(r));
      r.response.statusCode = body['vncticket'] == 'PVEVNC:t' && body['authid'] == 'root@pam' ? 200 : 401;
      await r.response.close();
    });
  }

  Future<void> _handle(HttpRequest r) async {
    final path = r.uri.path;
    if (path.endsWith('/vncwebsocket')) {
      final tcp = await Socket.connect('127.0.0.1', int.parse(r.uri.queryParameters['port']!));
      final ws = await WebSocketTransformer.upgrade(r, protocolSelector: (_) => 'binary');
      _sockets.add(ws);
      ws.listen((d) => tcp.add(d is String ? utf8.encode(d) : d as List<int>), onDone: tcp.destroy);
      tcp.listen(ws.add, onDone: () => unawaited(ws.close()), onError: (Object _) => unawaited(ws.close()));
      return;
    }
    final body = r.method == 'POST' ? Uri.splitQueryString(await utf8.decodeStream(r)) : const <String, String>{};
    Object? data;
    var status = 200;
    if (path.endsWith('/access/ticket')) {
      if (body['password'] == _password) {
        data = {'username': body['username'], 'ticket': 'PVE:${body['username']}:x', 'CSRFPreventionToken': 'c'};
      } else {
        status = 401;
      }
    } else if (path.endsWith('/termproxy')) {
      consoles++;
      final port = _port++;
      await Process.run('docker', [
        ...['exec', '-d', container, '/usr/bin/termproxy', '$port', '--path', '/nodes/pve', '--perm', 'Sys.Console'],
        ...['--vncticket-endpoint', '--verify-port', '--auth-port', '${_auth.port}', '--', ...shell],
      ]);
      for (var i = 0; i < 50; i++) {
        final listening = await Process.run('sh', ['-c', 'grep -qi ":${port.toRadixString(16)} .* 0A" /proc/net/tcp*']);
        if (listening.exitCode == 0) break;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      data = {'user': 'root@pam', 'ticket': 'PVEVNC:t', 'port': port, 'upid': 'UPID:'};
    } else if (path.endsWith('/certificates/info')) {
      data = [
        {'filename': 'pve-ssl.pem', 'fingerprint': fingerprint},
      ];
    }
    r.response.statusCode = status;
    r.response.headers.contentType = ContentType.json;
    r.response.write(jsonEncode({'data': data}));
    await r.response.close();
  }

  /// The phone loses its network.
  Future<void> cut() async {
    for (final s in _sockets) {
      unawaited(s.close(WebSocketStatus.goingAway));
    }
    _sockets.clear();
  }

  Future<void> stop() async {
    await cut();
    await _api.close(force: true);
    await _auth.close(force: true);
  }
}

void main() {
  final container = Platform.environment['GN_E2E_CONTAINER'];
  final dir = Platform.environment['GN_E2E_DIR'];
  if (container == null || dir == null) {
    test('skipped', () {}, skip: 'started by tool/maintenance/console_e2e.sh');
    return;
  }

  late _Pveproxy server;
  late String fingerprint;

  setUp(() async {
    final pem = File('$dir/pem').readAsStringSync();
    final der = base64.decode(pem.split('\n').where((l) => !l.startsWith('---')).join());
    fingerprint = sha256.convert(der).toString();
    server = _Pveproxy(container, fingerprint);
    await server.start(dir);
  });
  tearDown(() => server.stop());

  Future<LiveProxmoxRepository> signIn() async {
    final factory = PinnedHttpClientFactory(host: '127.0.0.1', pinnedFingerprint: fingerprint);
    final client = ProxmoxClient(
      endpoint: ProxmoxEndpoint(host: '127.0.0.1', port: server.port),
      httpClient: ResettableHttpClient(factory.create),
      pinnedFingerprint: fingerprint,
    );
    await client.login(const PasswordCredentials(username: 'root', realm: 'pam', password: _password));
    return LiveProxmoxRepository(client: client, httpClientFactory: factory.create);
  }

  Future<ConsoleExec> connect() async =>
      ConsoleExec.open(await (await signIn()).openTerminal(const NodeShellTarget('pve')));

  Future<LiveMaintenanceBackend> backend() async {
    final b = LiveMaintenanceBackend(
      repository: await signIn(),
      openSsh: (_, _) => throw StateError('no SSH in this test'),
      hostFor: (_) => null,
    );
    addTearDown(b.dispose);
    return b;
  }

  final node = MaintenanceTarget.node('pve');
  final ct = MaintenanceTarget.guest(
    Guest.fromResource(const {'type': 'lxc', 'vmid': 100, 'node': 'pve', 'name': 'ct', 'status': 'running'}),
  );

  test('commands, input, output, errors and exit codes arrive unchanged', () async {
    final watch = Stopwatch()..start();
    final exec = await connect();
    // ignore: avoid_print
    print('handshake: ${watch.elapsedMilliseconds} ms');
    final r = await exec.run(
      '/bin/sh -s',
      input: r'''
printf 'üñ € %s\n' '$HOME `x` "q"'; id -u; echo oops >&2; exit 7
''',
    );
    expect(r.stdout, 'üñ € \$HOME `x` "q"\n0\n');
    expect(r.stderr, 'oops\n');
    expect(r.exitCode, 7);
    // Larger than any terminal buffer, in both directions.
    final big = 'x' * 70 + '\n';
    final echo = await exec.run('cat', input: big * 4000);
    expect(echo.stdout, big * 4000);
    expect((await exec.run('true', input: '')).stdout, '');
    // Messages of other programs in between are ignored.
    await exec.run(
      '/bin/sh -s',
      input: r'''
t=$(ps -o tty= -p $PPID 2>/dev/null | tr -d ' '); for d in /dev/pts/[0-9]*; do echo 'Broadcast: hello' >"$d"; done
''',
    );
    expect((await exec.run('echo', input: '')).exitCode, 0);
    await exec.close();
    expect(exec.isClosed, isTrue);
  });

  test('a command has neither the terminal nor the word, and may leave work behind', () async {
    final exec = await connect();
    // `pct exec` would hand both to the container.
    final r = await exec.run(
      '/bin/sh -s',
      input: r'''
(: </dev/tty) 2>/dev/null && echo 'terminal open'
env | grep -E '^W=' && echo 'word visible'
ps -o tty= -p $$
for f in /proc/$$/fd/*; do readlink "$f"; done | grep -E '/dev/(pts|tty|ptmx)' && echo 'terminal inherited'
true
''',
    );
    expect(r.stdout.trim(), '?');
    // A detached job holds up nothing, as in containers without systemd.
    final watch = Stopwatch()..start();
    final started = await exec.run('/bin/sh -s', input: 'setsid sleep 20 </dev/null >/dev/null 2>&1 &\necho started\n');
    expect(started.stdout, 'started\n');
    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    await exec.close();
  });

  test('the environment of the host stays on the host', () async {
    final exec = await connect();
    expect((await exec.run('env', input: '')).stdout, contains('GN_BACKUP_PASSWORD'));
    await exec.close();
    await (await backend()).check(ct, refresh: false);
    final seen = (await Process.run('docker', ['exec', container, 'cat', '/tmp/pct.env'])).stdout as String;
    expect(seen, contains('PATH='));
    expect(seen, isNot(contains('GN_BACKUP_PASSWORD')));
  });

  test('unfinished lines of other programs neither damage nor shorten an answer', () async {
    final exec = await connect();
    final text = [for (var i = 0; i < 20000; i++) 'line $i of a long answer'].join('\n');
    final writer = await exec.run(
      '/bin/sh -s',
      input: r'''
setsid sh -c 'i=0; while [ $i -lt 60 ]; do for d in /dev/pts/[0-9]*; do printf "backup 3 %%" >"$d"; done; i=$((i+1)); sleep 0.05; done' </dev/null >/dev/null 2>&1 &
''',
    );
    expect(writer.exitCode, 0);
    var damaged = 0;
    for (var i = 0; i < 4 && !exec.isClosed; i++) {
      try {
        expect(
          (await exec.run('cat', input: text)).stdout == text,
          isTrue,
          reason: 'an answer is complete or an error',
        );
      } on SshException {
        damaged++;
      }
    }
    // ignore: avoid_print
    print('refused as damaged: $damaged');
    await exec.close();
  });

  test('a container without an answer holds up neither the console nor its neighbours', () async {
    final hanging = MaintenanceTarget.guest(
      Guest.fromResource(const {'type': 'lxc', 'vmid': 101, 'node': 'pve', 'name': 'hangs', 'status': 'running'}),
    );
    final b = await backend();
    final status = b.status(hanging, newJobId());
    final failed = expectLater(status, throwsA(isA<SshException>()));
    await Future<void>.delayed(const Duration(seconds: 1));
    final neighbour = b.check(ct, refresh: false);
    await failed;
    expect((await neighbour).packageManager, PackageManager.apt);
    expect(server.consoles, 1);
    // By command line: those already ended have none.
    final left = await Process.run('docker', [
      'exec',
      container,
      'sh',
      '-c',
      r'cat /proc/[0-9]*/cmdline | tr "\0" " "',
    ]);
    expect(left.stdout, contains('sleep infinity'));
    expect(left.stdout, isNot(contains('sleep 1000')));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('nothing is sent when no shell answers', () async {
    // What Proxmox starts for everyone but root@pam.
    server.shell = const ['/bin/login'];
    await expectLater(connect(), throwsA(isA<SshException>()));
    // A program that echoes everything back.
    server.shell = const ['/bin/cat'];
    final session = await (await signIn()).openTerminal(const NodeShellTarget('pve'));
    await expectLater(
      ConsoleExec.open(session, probes: 2, probeInterval: const Duration(milliseconds: 900)),
      throwsA(isA<SshException>()),
    );
  });

  test('other login shells work too', () async {
    for (final shell in const [
      ['/bin/sh', '-i'],
      ['/bin/bash', '--norc', '--noprofile'],
      ['/bin/bash', '--noediting', '-i'],
    ]) {
      server.shell = shell;
      final exec = await connect();
      expect((await exec.run('id -un', input: '')).stdout, 'root\n', reason: '$shell');
      await exec.close();
    }
  });

  test('node and container are checked and updated without SSH', () async {
    final first = await backend();
    final onNode = await first.check(node, refresh: true);
    expect(onNode.viaApi, isFalse);
    expect(onNode.isRoot, isTrue);
    final report = await first.check(ct, refresh: false);
    expect(server.consoles, 1, reason: 'one console serves all requests');
    expect(report.updates, isNotEmpty);
    expect(report.planDigest, isNotNull);

    final id = newJobId();
    final started = await first.start(ct, jobId: id, ident: report.ident, planDigest: report.planDigest!);
    expect(started.outcome, StartOutcome.started);
    // The connection breaks right after the start; the job goes on.
    await server.cut();
    final second = await backend();
    // Whether it still runs or has ended by now: the same request never
    // starts a second installation.
    final again = await second.start(ct, jobId: id, ident: report.ident, planDigest: report.planDigest!);
    expect(again.outcome, anyOf(StartOutcome.duplicate, StartOutcome.active));
    JobStatus status;
    final deadline = DateTime.now().add(const Duration(minutes: 4));
    do {
      await Future<void>.delayed(const Duration(milliseconds: 700));
      status = await second.status(ct, id);
    } while (!status.result.isFinal && DateTime.now().isBefore(deadline));
    printOnFailure(status.log.join('\n'));
    expect(status.result, JobResult.succeeded);
    expect((await second.check(ct, refresh: false)).updates, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
