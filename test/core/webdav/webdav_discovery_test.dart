@TestOn('vm')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/webdav/webdav.dart';
import 'package:gatget_node/data/files/share_finder.dart';
import 'package:gatget_node/data/files/file_host.dart';

/// Servers on 127.0.0.1 with certificates made for the run.
late final Directory _dir;
SecurityContext get _trust => SecurityContext(withTrustedRoots: false)..setTrustedCertificates('${_dir.path}/ca.pem');

Future<void> _openssl(List<String> args) async {
  final r = await Process.run('openssl', args, workingDirectory: _dir.path);
  if (r.exitCode != 0) fail('openssl: ${r.stderr}');
}

Future<void> _certificate(String name, String names) async {
  File('${_dir.path}/$name.cnf').writeAsStringSync('subjectAltName=$names\nbasicConstraints=CA:FALSE\n');
  await _openssl([
    ...['req', '-newkey', 'rsa:2048', '-nodes', '-keyout', '$name.key', '-out', '$name.csr', '-subj', '/CN=web'],
  ]);
  await _openssl([
    ...['x509', '-req', '-in', '$name.csr', '-CA', 'ca.pem', '-CAkey', 'ca.key', '-CAcreateserial'],
    ...['-out', '$name.pem', '-days', '2', '-extfile', '$name.cnf'],
  ]);
}

const _status =
    '{"installed":true,"maintenance":false,"needsDbUpgrade":false,"version":"31.0.2.1",'
    '"versionstring":"31.0.2","productname":"Nextcloud"}';

void main() {
  late List<String> asked;
  setUpAll(() async {
    _dir = await Directory.systemTemp.createTemp('gatget-scout-');
    await _openssl([
      ...['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-keyout', 'ca.key', '-out', 'ca.pem', '-days', '2'],
      ...['-subj', '/CN=Throwaway Test CA'],
    ]);
    await _certificate('one', 'DNS:www.home.example,DNS:cloud.home.example,IP:192.0.2.1');
    await _certificate('all', 'DNS:*.home.example');
    await _certificate('own', 'IP:127.0.0.1');
  });
  tearDownAll(() => _dir.delete(recursive: true));
  setUp(() => asked = []);

  /// A reverse proxy: [cloud] is the only name with a cloud behind it.
  Future<int> proxy(String certificate, {String? cloud, String path = '', bool dav = false}) async {
    final server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      SecurityContext(withTrustedRoots: false)
        ..useCertificateChain('${_dir.path}/$certificate.pem')
        ..usePrivateKey('${_dir.path}/$certificate.key'),
    );
    addTearDown(() => server.close(force: true));
    server.listen((r) async {
      asked.add('${r.method} ${r.headers.host}${r.uri.path}');
      expect(r.headers.value('authorization'), isNull);
      if (r.headers.host == cloud && r.uri.path == '$path/status.php') {
        r.response.write(_status);
      } else if (dav && r.method == 'OPTIONS') {
        r.response.headers.set('dav', '1, 2');
      } else {
        // Many things ask for a password. That makes them no cloud.
        r.response
          ..statusCode = 401
          ..headers.set('www-authenticate', 'Basic realm="x"');
      }
      await r.response.close();
    }, onError: (Object _) {});
    return server.port;
  }

  Future<WebDavFind?> look(int port, {SecurityContext? trust, String system = 'proxy'}) =>
      WebDavScout(trustedContext: trust ?? _trust).look('127.0.0.1', port, system: system);

  test('behind a reverse proxy, by a name in its certificate, without looking that name up', () async {
    final port = await proxy('one', cloud: 'cloud.home.example');
    final found = await look(port);
    expect((found!.confirmed, found.nextcloud, found.product), (true, true, 'Nextcloud 31.0.2'));
    expect('${found.address}', 'https://cloud.home.example:$port');
    expect(asked, ['GET cloud.home.example/status.php']);
  });

  test('with a certificate for a whole domain, and in a folder', () async {
    final port = await proxy('all', cloud: 'nextcloud.home.example', path: '/nextcloud');
    expect('${(await look(port))!.address}', 'https://nextcloud.home.example:$port/nextcloud');
  });

  test('WebDAV has to say so: a demand for a password is not enough', () async {
    expect(await look(await proxy('own')), isNull);
    final found = await look(await proxy('own', dav: true));
    expect((found!.confirmed, found.nextcloud, found.address.host), (true, false, '127.0.0.1'));
  });

  test('a certificate nobody vouches for: nothing is sent, nothing confirmed', () async {
    final nobody = SecurityContext(withTrustedRoots: false);
    final port = await proxy('own', cloud: '127.0.0.1');
    final maybe = await look(port, trust: nobody, system: 'nextcloud');
    expect((maybe!.confirmed, '${maybe.address}'), (false, 'https://127.0.0.1:$port'));
    expect(await look(port, trust: nobody, system: 'router'), isNull);
    final named = await look(
      await proxy('one', cloud: 'cloud.home.example'),
      trust: nobody,
      system: 'router',
    );
    expect((named!.confirmed, named.address.host), (false, 'cloud.home.example'));
    expect(asked, isEmpty);
  });

  test('something without TLS, or nothing at all', () async {
    final plain = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => plain.close(force: true));
    expect(await look(plain.port, system: 'nextcloud'), isNull);
    final gone = plain.port;
    await plain.close(force: true);
    expect(await look(gone, system: 'nextcloud'), isNull);
  });

  test('broken certificates give no names, and never an error', () {
    final id = [0x06, 0x03, 0x55, 0x1d, 0x11];
    for (final rest in <List<int>>[
      [],
      [0x04],
      [0x04, 0x84, 0xff, 0xff, 0xff, 0xff],
      [0x04, 0x80],
      [0x04, 0x02, 0x30, 0x7f],
      [0x04, 0x04, 0x30, 0x02, 0x82, 0x7f],
      [0x01, 0x01, 0xff],
    ]) {
      expect(WebDavScout.alternativeNames(Uint8List.fromList([1, 2, ...id, ...rest])), isEmpty);
    }
  });

  group('which addresses are asked', () {
    test('only private ones, and not many', () {
      expect(
        LiveShareFinder.worthAsking([
          ...['8.8.8.8', 'pve.example', '127.0.0.1', '169.254.1.1', 'fe80::1', '::1', '0.0.0.0', '255.255.255.255'],
          ...['192.168.1.5', '10.0.0.5', 'fd00::5', '172.16.0.5'],
        ]),
        ['192.168.1.5', '10.0.0.5', 'fd00::5'],
      );
    });

    test('only if Proxmox itself is at a private one', () async {
      const finder = LiveShareFinder();
      expect(await finder.isNear('192.168.1.2'), isTrue);
      expect(await finder.isNear('100.64.0.2'), isTrue);
      expect(await finder.isNear('203.0.113.2'), isFalse);
      expect(await finder.isNear('nobody.invalid'), isFalse);
    });

    test('what is suggested can be typed as well', () {
      const six = FoundShare(system: 'nas', kind: FileHostKind.smb, host: 'fd00::5', port: 445);
      expect((six.address, six.name), ('[fd00::5]', 'nas'));
      const cloud = FoundShare(system: 'proxy', kind: FileHostKind.webdav, host: 'c.example', port: 8443, path: '/nc');
      expect((cloud.address, cloud.name), ('https://c.example:8443/nc', 'c.example'));
    });
  });
}
