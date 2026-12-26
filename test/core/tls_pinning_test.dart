@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:http/io_client.dart';

/// Local TLS server on 127.0.0.1 with throwaway certificates generated for
/// this test run only (nothing is committed, nothing leaves the machine).
final class _Pki {
  _Pki(this.dir);
  final Directory dir;

  String get caPem => '${dir.path}/ca.pem';
  String get leafPem => '${dir.path}/leaf.pem';
  String get leafKey => '${dir.path}/leaf.key';

  String get leafFingerprint {
    final pem = File(leafPem).readAsStringSync();
    final body = pem.split('-----')[2].replaceAll(RegExp(r'\s'), '');
    return sha256Fingerprint(base64.decode(body));
  }

  static Future<_Pki?> create() async {
    final dir = await Directory.systemTemp.createTemp('gatget-tls-');
    Future<bool> run(List<String> args) async =>
        (await Process.run('openssl', args, workingDirectory: dir.path)).exitCode == 0;
    try {
      File('${dir.path}/ext.cnf')
          .writeAsStringSync('subjectAltName=DNS:localhost,IP:127.0.0.1\nbasicConstraints=CA:FALSE\n');
      final ok =
          await run([
            'req',
            '-x509',
            '-newkey',
            'rsa:2048',
            '-nodes',
            '-keyout',
            'ca.key',
            '-out',
            'ca.pem',
            '-days',
            '2',
            '-subj',
            '/CN=Throwaway Test CA',
          ]) &&
          await run([
            'req',
            '-newkey',
            'rsa:2048',
            '-nodes',
            '-keyout',
            'leaf.key',
            '-out',
            'leaf.csr',
            '-subj',
            '/CN=localhost',
          ]) &&
          await run([
            'x509',
            '-req',
            '-in',
            'leaf.csr',
            '-CA',
            'ca.pem',
            '-CAkey',
            'ca.key',
            '-CAcreateserial',
            '-out',
            'leaf.pem',
            '-days',
            '2',
            '-extfile',
            'ext.cnf',
          ]);
      if (ok) return _Pki(dir);
    } on ProcessException {
      // openssl missing: the tests below are skipped.
    }
    await dir.delete(recursive: true);
    return null;
  }
}

void main() {
  test('an idle connection is given up before Proxmox closes it after 5 seconds', () {
    final client = PinnedHttpClientFactory(host: 'pve.invalid', pinnedFingerprint: null).create();
    addTearDown(client.close);
    expect(client.idleTimeout, lessThan(const Duration(seconds: 5)));
  });

  _Pki? pki;
  HttpServer? server;
  late Uri base;

  setUpAll(() async {
    pki = await _Pki.create();
    final p = pki;
    if (p == null) return;
    final ctx = SecurityContext()
      ..useCertificateChain(p.leafPem)
      ..usePrivateKey(p.leafKey);
    final s = await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, ctx);
    server = s;
    base = Uri.parse('https://localhost:${s.port}');
    s.listen((req) async {
      if (WebSocketTransformer.isUpgradeRequest(req)) {
        final ws = await WebSocketTransformer.upgrade(req);
        ws.add('OK');
        await ws.close();
        return;
      }
      req.response.write('{"data":{}}');
      await req.response.close();
    });
  });

  tearDownAll(() async {
    await server?.close(force: true);
    await pki?.dir.delete(recursive: true);
  });

  /// A trust store that contains the throwaway CA, standing in for the
  /// platform store with a public CA in it.
  SecurityContext trustingTestCa() => SecurityContext(withTrustedRoots: false)..setTrustedCertificates(pki!.caPem);

  Future<int> get(PinnedHttpClientFactory f) async {
    final client = f.create();
    try {
      final req = await client.getUrl(base);
      final res = await req.close();
      await res.drain<void>();
      return res.statusCode;
    } finally {
      client.close(force: true);
    }
  }

  String? skip() => pki == null ? 'openssl not available' : null;

  test('CA-verified servers still work without a pin', () async {
    if (skip() != null) return markTestSkipped(skip()!);
    final f = PinnedHttpClientFactory(host: 'localhost', pinnedFingerprint: null, trustedContext: trustingTestCa());
    expect(f.usesTrustStore, isTrue);
    expect(await get(f), 200);
  });

  test('an untrusted certificate without a pin is rejected', () async {
    if (skip() != null) return markTestSkipped(skip()!);
    final observer = CertificateObserver();
    final f = PinnedHttpClientFactory(
      host: 'localhost',
      pinnedFingerprint: null,
      observer: observer,
      trustedContext: SecurityContext(withTrustedRoots: false),
    );
    await expectLater(get(f), throwsA(isA<HandshakeException>()));
    expect(observer.lastRejected?.sha256, pki!.leafFingerprint);
  });

  test('the pinned certificate is accepted', () async {
    if (skip() != null) return markTestSkipped(skip()!);
    final f = PinnedHttpClientFactory(host: 'localhost', pinnedFingerprint: pki!.leafFingerprint.toLowerCase());
    expect(f.usesTrustStore, isFalse);
    expect(await get(f), 200);
  });

  test('a CA-valid certificate that differs from the pin is rejected', () async {
    if (skip() != null) return markTestSkipped(skip()!);
    final observer = CertificateObserver();
    final f = PinnedHttpClientFactory(
      host: 'localhost',
      pinnedFingerprint: List.filled(32, 'AB').join(':'),
      observer: observer,
      // Even though this store trusts the issuing CA, a pinned profile must
      // not consult it.
      trustedContext: trustingTestCa(),
    );
    await expectLater(get(f), throwsA(isA<HandshakeException>()));
    expect(observer.lastRejected?.sha256, pki!.leafFingerprint);
  });

  test('the pin only counts for the host it was approved for', () async {
    if (skip() != null) return markTestSkipped(skip()!);
    final f = PinnedHttpClientFactory(host: 'other.example.invalid', pinnedFingerprint: pki!.leafFingerprint);
    await expectLater(get(f), throwsA(isA<HandshakeException>()));
  });

  test('console WebSockets use the same pinning', () async {
    if (skip() != null) return markTestSkipped(skip()!);
    final wsUri = base.replace(scheme: 'wss').toString();
    final good = PinnedHttpClientFactory(host: 'localhost', pinnedFingerprint: pki!.leafFingerprint);
    final ws = await WebSocket.connect(wsUri, customClient: good.create());
    expect(await ws.first, 'OK');
    await ws.close();

    final bad = PinnedHttpClientFactory(
      host: 'localhost',
      pinnedFingerprint: List.filled(32, 'CD').join(':'),
      trustedContext: trustingTestCa(),
    );
    await expectLater(WebSocket.connect(wsUri, customClient: bad.create()), throwsA(isA<HandshakeException>()));
  });

  test('a connection that breaks off is not a certificate problem', () async {
    if (skip() != null) return markTestSkipped(skip()!);
    Future<Object> failure(int port, {String? pin}) async {
      final observer = CertificateObserver();
      final client = ProxmoxClient(
        endpoint: ProxmoxEndpoint(host: 'localhost', port: port),
        pinnedFingerprint: pin,
        certificateObserver: observer,
        httpClient: IOClient(
          PinnedHttpClientFactory(
            host: 'localhost',
            pinnedFingerprint: pin,
            observer: observer,
            trustedContext: SecurityContext(withTrustedRoots: false),
          ).create(),
        ),
      )..restoreTicket(ProxmoxTicket(userId: 'u', ticket: 't', csrfToken: 'c', issuedAt: DateTime.now()));
      try {
        await client.version();
      } on Object catch (e) {
        return e;
      }
      return fail('connected');
    }

    for (final answer in ['', 'HTTP/1.1 400 Bad Request\r\n\r\n']) {
      final broken = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      broken.listen((s) {
        s.write(answer);
        unawaited(s.close().then((_) => s.destroy(), onError: (Object _) {}));
      });
      expect(await failure(broken.port, pin: pki!.leafFingerprint), isA<ProxmoxConnectionException>());
      await broken.close();
    }
    expect(await failure(base.port), isA<ProxmoxCertificateException>());
    expect(await failure(base.port, pin: List.filled(32, 'CD').join(':')), isA<ProxmoxCertificateException>());
  });
}
