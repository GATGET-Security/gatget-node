@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/core/proxmox/tls.dart';
import 'package:gatget_node/core/webdav/webdav.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/data/files/share_exception.dart';
import 'package:gatget_node/data/files/webdav_fs.dart';

/// A server on 127.0.0.1 that answers what no real one answers on demand. Its
/// certificate is made for the run and thrown away.
late final Directory _dir;
late final String _fingerprint;
SecurityContext get _trust => SecurityContext(withTrustedRoots: false)..setTrustedCertificates('${_dir.path}/ca.pem');

Future<void> _openssl(List<String> args) async {
  final r = await Process.run('openssl', args, workingDirectory: _dir.path);
  if (r.exitCode != 0) fail('openssl: ${r.stderr}');
}

typedef _Answer = FutureOr<void> Function(HttpRequest);

final class _Server {
  _Server(this._server);
  final HttpServer _server;
  final asked = <String>[];
  final signedIn = <String?>[];
  int get port => _server.port;

  static Future<_Server> answering(_Answer answer) async {
    final context = SecurityContext(withTrustedRoots: false)
      ..useCertificateChain('${_dir.path}/leaf.pem')
      ..usePrivateKey('${_dir.path}/leaf.key');
    final s = _Server(await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, context));
    s._server.listen((r) async {
      s.asked.add('${r.method} ${r.uri}');
      s.signedIn.add(r.headers.value('authorization'));
      try {
        await answer(r);
        await r.response.close();
      } on Object {
        // Detached, or the other end has gone.
      }
    }, onError: (_) {});
    addTearDown(() => s._server.close(force: true));
    return s;
  }

  WebDavAddress get address => WebDavAddress(host: 'localhost', port: port, path: '/dav');

  WebDavClient client({String? pin, bool trusted = true}) {
    final c = WebDavClient(
      address: address,
      username: 'alice',
      password: 'secret',
      pinnedFingerprint: pin,
      trustedContext: trusted ? _trust : SecurityContext(withTrustedRoots: false),
      patience: _short,
    );
    addTearDown(c.close);
    return c;
  }

  Future<RemoteFs> fs({bool nextcloud = false}) async {
    final path = nextcloud ? '/remote.php/dav/files/alice' : '/dav';
    final c = await WebDavConnection.connect(
      ShareHost(
        id: 'x',
        kind: FileHostKind.webdav,
        name: 'x',
        host: 'localhost',
        port: port,
        username: 'alice',
        path: path,
        nextcloud: nextcloud,
      ),
      'secret',
      trustedContext: _trust,
      patience: _short,
    );
    addTearDown(c.close);
    return c.open();
  }
}

const _short = WebDavPatience(
  connect: Duration(seconds: 5),
  silence: Duration(milliseconds: 700),
  finish: Duration(milliseconds: 1500),
);

Matcher _throws(WebDavFailure kind) => throwsA(isA<WebDavException>().having((e) => e.kind, 'kind', kind));
Matcher _fails(FileFailure kind) => throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', kind));

void _multi(HttpRequest r, List<String> responses) {
  r.response
    ..statusCode = 207
    ..write('<?xml version="1.0"?><d:multistatus xmlns:d="DAV:">${responses.join()}</d:multistatus>');
}

String _entry(String href, {bool directory = false, int size = 0, String etag = '"1"'}) =>
    '<d:response><d:href>$href</d:href><d:propstat><d:prop>'
    '<d:resourcetype>${directory ? '<d:collection/>' : ''}</d:resourcetype>'
    '${directory ? '' : '<d:getcontentlength>$size</d:getcontentlength><d:getetag>$etag</d:getetag>'}'
    '</d:prop><d:status>HTTP/1.1 200 OK</d:status></d:propstat></d:response>';

/// The top directory, and [size] bytes in `/dav/f`.
bool _files(HttpRequest r, {int size = 10, String etag = '"1"'}) {
  if (r.method != 'PROPFIND') return false;
  final f = _entry('/dav/f', size: size, etag: etag);
  if (r.uri.path == '/dav/f') {
    _multi(r, [f]);
  } else if (WebDavAddress.decodePath(r.uri.path).length > 1) {
    r.response.statusCode = 404;
  } else {
    _multi(r, [_entry('/dav/', directory: true), if (r.headers.value('depth') == '1') f]);
  }
  return true;
}

void main() {
  setUpAll(() async {
    _dir = await Directory.systemTemp.createTemp('gatget-dav-');
    File('${_dir.path}/ext.cnf').writeAsStringSync('subjectAltName=DNS:localhost\nbasicConstraints=CA:FALSE\n');
    await _openssl([
      ...['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-keyout', 'ca.key', '-out', 'ca.pem', '-days', '2'],
      ...['-subj', '/CN=Throwaway Test CA'],
    ]);
    await _openssl([
      ...['req', '-newkey', 'rsa:2048', '-nodes', '-keyout', 'leaf.key', '-out', 'leaf.csr', '-subj', '/CN=localhost'],
    ]);
    await _openssl([
      ...['x509', '-req', '-in', 'leaf.csr', '-CA', 'ca.pem', '-CAkey', 'ca.key', '-CAcreateserial'],
      ...['-out', 'leaf.pem', '-days', '2', '-extfile', 'ext.cnf'],
    ]);
    final pem = File('${_dir.path}/leaf.pem').readAsStringSync().split('-----')[2];
    _fingerprint = sha256Fingerprint(base64.decode(pem.replaceAll(RegExp(r'\s'), '')));
  });
  tearDownAll(() => _dir.delete(recursive: true));

  test('a connection that is cut while it is made again is lost, not another kind of server', () async {
    final server = await _Server.answering((r) => r.response.persistentConnection = false);
    var down = false;
    final wire = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(wire.close);
    wire.listen((a) async {
      if (down) return a.destroy();
      final b = await Socket.connect(InternetAddress.loopbackIPv4, server.port);
      unawaited(a.cast<List<int>>().pipe(b).then((_) {}, onError: (_) {}));
      unawaited(b.cast<List<int>>().pipe(a).then((_) {}, onError: (_) {}));
    });
    WebDavClient client() {
      final c = WebDavClient(
        address: WebDavAddress(host: 'localhost', port: wire.port, path: '/dav'),
        username: 'alice',
        password: 'secret',
        trustedContext: _trust,
        patience: _short,
      );
      addTearDown(c.close);
      return c;
    }

    Matcher fails(WebDavFailure kind) => throwsA(isA<WebDavException>().having((e) => e.kind, 'kind', kind));
    final known = client();
    await known.ask('GET', '/dav/f');
    down = true;
    await expectLater(known.ask('GET', '/dav/f'), fails(WebDavFailure.lost));
    // Whether the change was made is unknown, not denied.
    await expectLater(known.ask('DELETE', '/dav/f', changes: true), fails(WebDavFailure.lost));
    await expectLater(client().ask('GET', '/dav/f'), fails(WebDavFailure.notWebDav));
  });

  group('certificate', () {
    test('unknown: nothing is sent, and the certificate can be compared', () async {
      final s = await _Server.answering(_files);
      final e = await s.client(trusted: false).find('/dav').then<Object?>((_) => null, onError: (Object e) => e);
      expect((e! as WebDavException).kind, WebDavFailure.certificate);
      expect((e as WebDavException).certificate!.sha256, _fingerprint);
      expect(s.asked, isEmpty);
    });

    test('confirmed: only this one', () async {
      final s = await _Server.answering(_files);
      expect((await s.client(pin: _fingerprint, trusted: false).find('/dav')).self.isDirectory, isTrue);
      final other = _fingerprint.replaceRange(0, 2, _fingerprint.startsWith('00') ? '01' : '00');
      await expectLater(s.client(pin: other).find('/dav'), _throws(WebDavFailure.certificate));
      expect(s.asked.length, 1);
    });

    test('a port without TLS', () async {
      final plain = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => plain.close(force: true));
      final c = WebDavClient(
        address: WebDavAddress(host: 'localhost', port: plain.port),
        trustedContext: _trust,
        patience: _short,
      );
      addTearDown(c.close);
      await expectLater(c.find('/'), throwsA(isA<WebDavException>()));
    });
  });

  group('the password', () {
    test('goes nowhere else', () async {
      final other = await _Server.answering((r) => _files(r));
      for (final to in [
        'https://localhost:${other.port}/dav/',
        'http://localhost:${other.port}/dav/',
        '//evil.invalid/dav/x',
        'https://user:pw@evil.invalid/x?token=1',
        '/login',
      ]) {
        final s = await _Server.answering((r) {
          r.response
            ..statusCode = 302
            ..headers.set('location', to);
        });
        for (final c in [
          () => s.client().find('/dav/x/'),
          () => s.client().get('/dav/x'),
          () => s.client().change('DELETE', '/dav/x'),
        ]) {
          final e = await c().then<Object?>((_) => null, onError: (Object e) => e) as WebDavException?;
          expect(e!.kind, WebDavFailure.redirected);
          expect(e.location, isNot(anyOf(contains('pw'), contains('token'))));
        }
      }
      expect(other.asked, isEmpty);
    });

    test('a missing slash is added at the same server, whatever it calls itself', () async {
      final s = await _Server.answering((r) {
        if (r.uri.path.endsWith('/')) return _multi(r, [_entry('/dav/x/', directory: true)]);
        r.response
          ..statusCode = 301
          ..headers.set('location', 'http://inside.invalid${r.uri.path}/');
      });
      expect((await s.client().find('/dav/x')).self.isDirectory, isTrue);
      expect(s.asked, ['PROPFIND /dav/x', 'PROPFIND /dav/x/']);
    });

    test('is not tried again once it was refused', () async {
      final s = await _Server.answering(
        (r) => r.response
          ..statusCode = 401
          ..headers.set('www-authenticate', 'Basic realm="x"'),
      );
      final c = s.client();
      for (var i = 0; i < 3; i++) {
        await expectLater(c.find('/dav'), _throws(WebDavFailure.authFailed));
        await expectLater(c.get('/dav/f'), _throws(WebDavFailure.authFailed));
      }
      expect(s.asked.length, 1);
      expect(c.isRefused, isTrue);
    });

    test('is in no message', () async {
      final s = await _Server.answering((r) => r.response.statusCode = 500);
      for (final call in [() => s.client().find('/dav'), () => s.client().change('MKCOL', '/dav/x')]) {
        final e = await call().then<Object?>((_) => null, onError: (Object e) => e);
        expect(
          '$e',
          isNot(anyOf(contains('secret'), contains('alice'), contains(base64.encode(utf8.encode('alice:secret'))))),
        );
      }
      expect('${s.client()}', isNot(contains('secret')));
    });
  });

  test('what a status means', () async {
    var status = 0;
    var headers = <String, String>{};
    var body = '<html>Sign in</html>';
    final s = await _Server.answering((r) {
      r.response.statusCode = status;
      headers.forEach(r.response.headers.set);
      r.response.write(body);
    });
    for (final (code, extra, kind) in <(int, Map<String, String>, WebDavFailure)>[
      (200, {}, WebDavFailure.notWebDav),
      (405, {}, WebDavFailure.notWebDav),
      (401, {'www-authenticate': 'Digest realm="x", qop="auth"'}, WebDavFailure.authUnsupported),
      (403, {}, WebDavFailure.forbidden),
      (404, {}, WebDavFailure.notFound),
      (423, {}, WebDavFailure.locked),
      (429, {}, WebDavFailure.tooManyRequests),
      (503, {'x-nextcloud-maintenance-mode': '1'}, WebDavFailure.maintenance),
      (503, {}, WebDavFailure.server),
      (507, {}, WebDavFailure.quota),
      (207, {}, WebDavFailure.notWebDav),
    ]) {
      (status, headers) = (code, extra);
      await expectLater(s.client().find('/dav'), _throws(kind), reason: '$code $extra');
    }
    (status, body) = (503, '<d:error><s:exception>OCA\\DAV\\Exception\\ServerMaintenanceMode</s:exception></d:error>');
    await expectLater(s.client().find('/dav'), _throws(WebDavFailure.maintenance));
    await expectLater(s.client().get('/dav/f'), _throws(WebDavFailure.maintenance));
    (status, headers) = (412, {});
    await expectLater(s.client().change('MOVE', '/dav/a'), _throws(WebDavFailure.precondition));
  });

  group('a broken connection', () {
    Future<void> cut(HttpRequest r) async => (await r.response.detachSocket(writeHeaders: false)).destroy();

    test('reading is asked for once more, changing never', () async {
      var n = 0;
      final s = await _Server.answering((r) => n++ == 0 ? cut(r) : _files(r));
      expect((await s.client().find('/dav')).self.isDirectory, isTrue);
      final t = await _Server.answering(cut);
      await expectLater(t.client().find('/dav'), _throws(WebDavFailure.lost));
      expect(t.asked.length, 2);
      t.asked.clear();
      await expectLater(t.client().change('DELETE', '/dav/a'), _throws(WebDavFailure.lost));
      expect(t.asked, ['DELETE /dav/a']);
    });

    test('silence ends', () async {
      final s = await _Server.answering((r) => Completer<void>().future);
      final clock = Stopwatch()..start();
      await expectLater(s.client().find('/dav'), _throws(WebDavFailure.timeout));
      expect(clock.elapsed, lessThan(const Duration(seconds: 4)));
    });

    test('an answer without end is not kept', () async {
      var sent = 0;
      final s = await _Server.answering((r) async {
        r.response.statusCode = 207;
        for (; sent < 64 << 20; sent += 1 << 16) {
          r.response.add(Uint8List(1 << 16));
          await r.response.flush();
          await Future<void>.delayed(Duration.zero);
        }
      });
      await expectLater(s.client().find('/dav'), _throws(WebDavFailure.protocol));
    });

    test('nobody there', () async {
      final free = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = free.port;
      await free.close();
      final c = WebDavClient(
        address: WebDavAddress(host: 'localhost', port: port),
        patience: _short,
      );
      await expectLater(c.find('/'), _throws(WebDavFailure.notReachable));
      c.close();
      await expectLater(c.find('/'), _throws(WebDavFailure.lost));
    });
  });

  group('reading a file', () {
    final content = Uint8List.fromList(utf8.encode('0123456789'));
    Future<String> read(RemoteFs fs, {int offset = 0, int? length, RemoteFile? expect}) async =>
        utf8.decode([await for (final c in fs.read('/f', offset: offset, length: length, expect: expect)) ...c]);

    test('a server that ignores the range', () async {
      final s = await _Server.answering((r) {
        if (_files(r)) return;
        r.response.headers.set('etag', '"1"');
        r.response.add(content);
      });
      final fs = await s.fs();
      expect(await read(fs, offset: 4), '456789');
      expect(await read(fs, offset: 4, length: 3), '456');
      expect(await read(fs, length: 2), '01');
    });

    test('a server that answers with another part', () async {
      final s = await _Server.answering((r) {
        if (_files(r)) return;
        r.response
          ..statusCode = 206
          ..headers.set('content-range', 'bytes 0-5/10')
          ..add(content.sublist(0, 6));
      });
      await expectLater(read(await s.fs(), offset: 4), _fails(FileFailure.failed));
    });

    test('the start of a file does not pass for all of it', () async {
      late void Function(HttpRequest r) answer;
      final s = await _Server.answering((r) {
        if (_files(r)) return;
        r.response.headers.set('etag', '"1"');
        answer(r);
      });
      final fs = await s.fs();
      void short(HttpRequest r) => r.response
        ..contentLength = 4
        ..add(content.sublist(0, 4));
      answer = short;
      await expectLater(read(fs), _fails(FileFailure.incomplete));
      await expectLater(FileOperations(fs).openText('/f'), _fails(FileFailure.incomplete));
      for (final (range, kind) in [
        ('bytes 4-6/10', FileFailure.incomplete),
        ('bytes 4-3/10', FileFailure.failed),
        ('bytes 4-6/7', FileFailure.changed),
        ('bytes 4-99999999999999999999999/10', FileFailure.failed),
        ('bytes 4-9/99999999999999999999999', FileFailure.changed),
      ]) {
        answer = (r) => r.response
          ..statusCode = 206
          ..headers.set('content-range', range)
          ..add(content.sublist(4, 7));
        await expectLater(read(fs, offset: 4), _fails(kind), reason: range);
      }
    });

    test('another file, less than announced, or packed', () async {
      var etag = '"2"';
      var packed = false;
      var announced = 10, breaks = false;
      final s = await _Server.answering((r) async {
        if (_files(r)) return;
        r.response.headers.set('etag', etag);
        if (packed) r.response.headers.set('content-encoding', 'gzip');
        if (announced == 10 && !breaks) return r.response.add(content);
        final socket = await r.response.detachSocket(writeHeaders: false);
        socket.write('HTTP/1.1 200 OK\r\nEtag: $etag\r\nContent-Length: $announced\r\n\r\n01234');
        await socket.flush();
        socket.destroy();
      });
      final fs = await s.fs();
      final f = await fs.stat('/f');
      await expectLater(read(fs, expect: f), _fails(FileFailure.changed));
      etag = '"1"';
      expect(await read(fs, expect: f), '0123456789');
      packed = true;
      await expectLater(read(fs), throwsA(isA<RemoteFsException>()));
      packed = false;
      announced = 20;
      await expectLater(read(fs), _fails(FileFailure.changed));
      announced = 10;
      breaks = true;
      await expectLater(read(fs), _fails(FileFailure.lost));
    });
  });

  group('writing a file', () {
    test('a refusal in the middle is said, not only the broken connection', () async {
      final s = await _Server.answering((r) async {
        if (_files(r)) return;
        r.response.statusCode = 507;
      });
      final fs = await s.fs();
      await expectLater(() async {
        final w = await fs.create('/new', size: 20 << 20);
        for (var i = 0; i < 20; i++) {
          await w.add(Uint8List(1 << 20));
        }
        await w.flush();
      }(), throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', FileFailure.noSpace)));
    });

    test('a server that stores less than was sent', () async {
      var stored = false;
      final s = await _Server.answering((r) async {
        if (r.method == 'PUT') {
          await r.drain<void>();
          stored = true;
          r.response.statusCode = 201;
        } else if (r.method == 'DELETE') {
          stored = false;
          r.response.statusCode = 204;
        } else if (r.uri.path == '/dav/new') {
          stored ? _multi(r, [_entry('/dav/new', size: 3)]) : r.response.statusCode = 404;
        } else {
          _files(r);
        }
      });
      final fs = await s.fs();
      final w = await fs.create('/new', size: 5);
      await w.add(Uint8List(5));
      await expectLater(w.flush(), _fails(FileFailure.incomplete));
      expect(stored, isFalse);
    });
  });

  test('a password that is refused later ends the connection', () async {
    var good = true;
    final s = await _Server.answering((r) {
      if (good) {
        _files(r);
        return;
      }
      r.response
        ..statusCode = 401
        ..headers.set('www-authenticate', 'Basic realm="x"');
    });
    final fs = await s.fs();
    good = false;
    await expectLater(fs.list('/'), _fails(FileFailure.lost));
    final n = s.asked.length;
    await expectLater(fs.list('/'), _fails(FileFailure.lost));
    expect(s.asked.length, n);
    await expectLater(s.fs(), throwsA(isA<ShareException>().having((e) => e.kind, 'kind', ShareFailure.signIn)));
  });

  group('Nextcloud', () {
    String status({bool maintenance = false, String name = 'Nextcloud'}) => jsonEncode({
      'installed': true,
      'maintenance': maintenance,
      'needsDbUpgrade': false,
      'version': '31.0.14.1',
      'versionstring': '31.0.14',
      'productname': name,
    });
    WebDavFinder finder() => WebDavFinder(trustedContext: _trust, patience: _short);

    test('is found from any address below it', () async {
      final s = await _Server.answering((r) {
        r.uri.path == '/cloud/status.php' ? r.response.write(status()) : r.response.statusCode = 404;
      });
      for (final (typed, inside) in [
        ('/cloud', <String>[]),
        ('/cloud/index.php/apps/files', <String>[]),
        ('/cloud/apps/files/files', <String>[]),
        ('/cloud/remote.php/dav/files/alice/a%20b/c', ['a b', 'c']),
        ('/cloud/remote.php/webdav/x', ['x']),
      ]) {
        final p = await finder().find('localhost:${s.port}$typed');
        expect((p.nextcloud, p.address.path, p.version), (true, '/cloud', '31.0.14'), reason: typed);
        expect(p.inside, inside);
        expect(p.certificate!.sha256, _fingerprint);
      }
      expect(s.signedIn.toSet(), {null});
    });

    test('says that it is being maintained', () async {
      final s = await _Server.answering((r) => r.response.write(status(maintenance: true)));
      await expectLater(finder().find('localhost:${s.port}'), _throws(WebDavFailure.maintenance));
    });

    test('ownCloud is taken for a plain server', () async {
      final s = await _Server.answering((r) {
        r.uri.path.endsWith('status.php') ? r.response.write(status(name: 'ownCloud')) : _files(r);
      });
      expect((await finder().find('localhost:${s.port}/dav')).nextcloud, isFalse);
    });

    test('signing in through the browser stays on the server that was typed', () async {
      var login = '', endpoint = '', server = '';
      var polls = 0;
      final s = await _Server.answering((r) async {
        final body = await utf8.decodeStream(r);
        if (r.uri.path == '/dav/index.php/login/v2') {
          r.response.write(
            jsonEncode({
              'poll': {'token': 'to&k', 'endpoint': endpoint},
              'login': login,
            }),
          );
        } else if (body == 'token=to%26k' && ++polls > 2) {
          r.response.write(jsonEncode({'server': server, 'loginName': 'alice', 'appPassword': 'app-secret'}));
        } else {
          r.response.statusCode = 404;
        }
      });
      final own = 'https://localhost:${s.port}';
      Future<NextcloudLogin> start() => NextcloudLogin.start(s.address, trustedContext: _trust, patience: _short);
      for (final (l, e, kind) in [
        ('https://evil.invalid/login', '$own/poll', WebDavFailure.redirected),
        ('$own/login', 'https://evil.invalid/poll', WebDavFailure.redirected),
        ('https://localhost:1/login', '$own/poll', WebDavFailure.redirected),
        ('http://localhost:${s.port}/login', '$own/poll', WebDavFailure.notHttps),
        ('$own/login', 'http://localhost:${s.port}/poll', WebDavFailure.notHttps),
        ('https://localhost:${s.port}@evil.invalid/', '$own/poll', WebDavFailure.protocol),
        ('javascript:alert(1)', '$own/poll', WebDavFailure.protocol),
        ('', '$own/poll', WebDavFailure.protocol),
      ]) {
        (login, endpoint) = (l, e);
        await expectLater(start(), _throws(kind), reason: '$l $e');
      }
      (login, endpoint, server) = ('$own/login/flow', '$own/login/v2/poll', own);
      const every = Duration(milliseconds: 20);
      final account = await (await start()).wait(every: every);
      expect((account.loginName, account.appPassword, polls), ('alice', 'app-secret', 3));
      server = 'https://evil.invalid';
      await expectLater((await start()).wait(every: every), _throws(WebDavFailure.redirected));

      polls = -1000;
      final given = await start();
      final waiting = expectLater(given.wait(every: every), _throws(WebDavFailure.cancelled));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      given.cancel();
      await waiting;
      await expectLater(
        (await start()).wait(every: every, limit: const Duration(milliseconds: 80)),
        _throws(WebDavFailure.timeout),
      );
    });
  });

  test('parts stay while Nextcloud may be putting them together, and go otherwise', () async {
    var breaks = true;
    final s = await _Server.answering((r) async {
      await r.drain<void>();
      final upload = r.uri.path.startsWith('/remote.php/dav/uploads/');
      if (r.method == 'MOVE') {
        if (!breaks) {
          r.response.statusCode = 412;
          return;
        }
        (await r.response.detachSocket(writeHeaders: false)).destroy();
      } else if (r.method == 'PROPFIND') {
        if (upload) return _multi(r, [_entry(r.uri.path, directory: true)]);
        if (r.uri.path.endsWith('/f')) return _multi(r, [_entry(r.uri.path, size: 3)]);
        if (r.uri.path.endsWith('/new')) {
          r.response.statusCode = 404;
          return;
        }
        _multi(r, [_entry('/remote.php/dav/files/alice/', directory: true)]);
      } else {
        r.response.statusCode = r.method == 'DELETE' ? 204 : 201;
      }
    });
    final fs = await s.fs(nextcloud: true) as WholeFileFs;
    final was = await fs.stat('/f');
    Future<void> replace() => fs.replaceContent('/f', () => Stream.value(Uint8List(3)), 3, was: was);
    bool deletes(String a) => a.startsWith('DELETE ');
    await expectLater(replace(), _fails(FileFailure.lost));
    expect(s.asked.where((a) => a.startsWith('MOVE ')).length, 1);
    await fs.create('/new');
    expect(s.asked.where(deletes), isEmpty);
    breaks = false;
    await expectLater(replace(), _fails(FileFailure.changed));
    expect(s.asked.where(deletes).single, startsWith('DELETE /remote.php/dav/uploads/alice/gatget-'));
    // Never into the file itself.
    expect(s.asked.where((a) => a.startsWith('PUT ') && !a.contains('/uploads/')), isEmpty);
  });

  test('a diagnosis ends at the first step that fails', () async {
    Future<List<(WebDavStep, WebDavFailure?)>> run(_Server s, {bool trusted = true}) async => [
      await for (final c in diagnoseWebDav(
        address: s.address,
        username: 'alice',
        password: 'secret',
        trustedContext: trusted ? _trust : SecurityContext(withTrustedRoots: false),
        patience: _short,
      ))
        (c.step, c.failure?.kind),
    ];
    final good = await _Server.answering(_files);
    expect(await run(good), [for (final s in WebDavStep.values) (s, null)]);
    expect((await run(good, trusted: false)).last, (WebDavStep.certificate, WebDavFailure.certificate));
    final web = await _Server.answering((r) => r.response.write('<html></html>'));
    expect((await run(web)).last, (WebDavStep.webDav, WebDavFailure.notWebDav));
    final closed = await _Server.answering(
      (r) => r.response
        ..statusCode = 401
        ..headers.set('www-authenticate', 'Basic realm="x"'),
    );
    expect((await run(closed)).last, (WebDavStep.signIn, WebDavFailure.authFailed));
    expect(closed.signedIn.nonNulls.length, 1);
  });
}
