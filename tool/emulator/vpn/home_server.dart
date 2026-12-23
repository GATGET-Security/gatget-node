// A pretend Proxmox VE for the VPN tests: real TLS with a certificate of its
// own, one container, one VM, a terminal and a screen. Started by lab.py.
//
//   dart home_server.dart <name> <address> <dir>
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../../../test/helpers/fake_rfb.dart';

const _token = 'PVEAPIToken=app@pve!phone=00000000-1111-2222-3333-444444444444';

// Android cuts connections when a VPN starts, also in the middle of a
// handshake or a console. That must not end the server.
void main(List<String> args) =>
    runZonedGuarded(() => serve(args), (e, _) => stdout.writeln('dropped: ${e.runtimeType}'));

Future<void> serve(List<String> args) async {
  final [name, address, dir] = args;
  final key = '$dir/$name-tls.key', crt = '$dir/$name-tls.crt';
  final made = await Process.run('openssl', [
    ...['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-days', '30', '-subj', '/CN=$name'],
    ...['-keyout', key, '-out', crt],
  ]);
  if (made.exitCode != 0) throw StateError('openssl: ${made.stderr}');
  final pem = File(crt).readAsStringSync();
  final der = base64.decode(pem.split('\n').where((l) => !l.startsWith('-----')).join());
  File('$dir/$name.pin').writeAsStringSync('${sha256.convert(der)}');
  final log = File('$dir/$name.requests')..writeAsStringSync('');

  final running = {101: true, 200: true};
  Object? answer(HttpRequest r, String path) {
    final post = r.method == 'POST';
    switch (path) {
      case '/version':
        return {'version': '9.1.2', 'release': '9.1'};
      case '/access/permissions':
        return {
          '/': {
            for (final p in ['Sys.Audit', 'VM.Audit', 'VM.PowerMgmt', 'VM.Console', 'Datastore.Audit']) p: 1,
          },
        };
      case '/cluster/resources':
        const gib = 1 << 30;
        return [
          {
            'type': 'node',
            'id': 'node/$name',
            'node': name,
            'status': 'online',
            'cpu': 0.1,
            'maxcpu': 4,
            'mem': gib,
            'maxmem': 8 * gib,
            'uptime': 5000,
          },
          for (final (id, type, guest) in [(101, 'lxc', 'files'), (200, 'qemu', 'desktop')])
            {
              ...{'type': type, 'id': '$type/$id', 'vmid': id, 'name': '$guest-$name', 'node': name, 'template': 0},
              ...{
                'status': running[id]! ? 'running' : 'stopped',
                'maxcpu': 2,
                'cpu': 0.0,
                'mem': gib ~/ 4,
                'maxmem': gib,
                'maxdisk': gib,
                'uptime': 5000,
              },
            },
        ];
      case '/cluster/status':
        return [
          {'type': 'node', 'name': name, 'online': 1, 'local': 1},
        ];
    }
    if (RegExp(r'/tasks/[^/]+/status$').hasMatch(path)) return {'status': 'stopped', 'exitstatus': 'OK', 'type': 'x'};
    if (RegExp(r'/(lxc|qemu)/(\d+)/status/(\w+)$').firstMatch(path) case final m?) {
      final id = int.parse(m[2]!);
      if (!post) return {'vmid': id, 'status': running[id]! ? 'running' : 'stopped', 'uptime': 5000};
      running[id] = m[3] == 'start';
      return 'UPID:$name:00000001:00000001:00000001:${m[3]}:$id:app@pve!phone:';
    }
    if (path.endsWith('/config')) {
      final own = path.contains('/qemu/') ? {'name': 'desktop-$name'} : {'hostname': 'files-$name'};
      return {...own, 'cores': 2, 'memory': 1024, 'digest': 'x'};
    }
    if (post && path.endsWith('proxy')) return {'port': 5900, 'ticket': 'letmein!', 'user': 'app@pve!phone'};
    if (path.endsWith('/status')) return <String, Object>{};
    return <Object>[];
  }

  Future<void> socket(WebSocket ws, bool vm) async {
    if (vm) {
      final screen = FakeRfb(width: 640, height: 400);
      unawaited(screen.serve(ws, ws.add));
      return;
    }
    var signedIn = false;
    ws.listen((data) {
      final text = data is String ? data : utf8.decode(data as List<int>);
      if (!signedIn) {
        signedIn = text == 'app@pve!phone:letmein!\n';
        ws.add(utf8.encode(signedIn ? 'OK' : 'no'));
        if (signedIn) ws.add(utf8.encode('Welcome to $name\r\n# '));
      } else if (RegExp(r'^0:\d+:(.*)$', dotAll: true).firstMatch(text) case final m?) {
        ws.add(utf8.encode('<${m[1]!.trim()}@$name>\r\n# '));
      }
    });
  }

  final tls = SecurityContext(withTrustedRoots: false)
    ..useCertificateChain(crt)
    ..usePrivateKey(key);
  final http = await HttpServer.bindSecure(address, 8006, tls);
  stdout.writeln('$name listens');
  await for (final r in http.handleError((Object e) => stdout.writeln('cut off: ${e.runtimeType}'))) {
    final path = r.uri.path.replaceFirst('/api2/json', '');
    final known = r.headers.value('authorization') == _token;
    // No secret in the log, only whether one came.
    log.writeAsStringSync('${r.method} $path ${known ? 'known' : 'unknown'}\n', mode: FileMode.append);
    try {
      if (!known) {
        r.response.statusCode = HttpStatus.unauthorized;
      } else if (path.endsWith('/vncwebsocket')) {
        final ws = await WebSocketTransformer.upgrade(r, protocolSelector: (p) => p.first);
        unawaited(socket(ws, path.contains('/qemu/')));
        continue;
      } else {
        await r.drain<void>();
        r.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'data': answer(r, path)}));
      }
      await r.response.close();
    } on Object catch (e) {
      stdout.writeln('$path: ${e.runtimeType}');
    }
  }
}
