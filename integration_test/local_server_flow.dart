import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/storage/stores.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

/// Two self-signed certificates for `127.0.0.1` with their keys (PEM, one
/// after the other, base64), made for this run by tool/emulator/run.sh.
const _pki = String.fromEnvironment('GN_TEST_PKI');

/// Just enough of the Proxmox API to sign in. Real TLS, real sockets.
final class _Server {
  _Server(this._http, this.port) {
    _http.listen((r) async {
      requests.add('${r.uri.path} ${r.headers.value('authorization')}');
      final data = switch (r.uri.path) {
        '/api2/json/version' => {'version': '9.1.2', 'release': '9.1'},
        '/api2/json/access/permissions' => {
          '/': {'Sys.Audit': 1, 'VM.Audit': 1},
        },
        _ => <Object>[],
      };
      r.response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({'data': data}));
      await r.response.close();
    }, onError: (Object _) {});
  }

  static Future<_Server> start(int certificate, {int port = 0}) async {
    final pem = utf8.decode(base64.decode(_pki)).split('#').elementAt(certificate);
    final bytes = utf8.encode(pem);
    final context = SecurityContext(withTrustedRoots: false)
      ..useCertificateChainBytes(bytes)
      ..usePrivateKeyBytes(bytes);
    final http = await HttpServer.bindSecure(InternetAddress.loopbackIPv4, port, context, shared: true);
    return _Server(http, http.port);
  }

  final HttpServer _http;
  final int port;
  final requests = <String>[];

  Future<void> stop() => _http.close(force: true);
}

/// The first contact with a self-signed server, on the platform itself:
/// certificate review, key store, and a certificate that changes later.
void localServerFlow(Boot boot) {
  if (_pki.isEmpty) return;

  flow('own server: certificate, key store, changed certificate', boot, demo: false, (r) async {
    const secret = '00000000-1111-2222-3333-444444444444';
    final l = r.l;
    var server = await _Server.start(0);
    await r.press(l.welcomeProxmox);
    await r.type(l.addressLabel, '127.0.0.1:${server.port}');
    await r.type(l.tokenIdLabel, 'app@pve!phone');
    await r.type(l.tokenSecretLabel, secret);
    await r.press(l.connect);
    await r.until('review', () => find.text(l.certReviewTitle).evaluate().isNotEmpty);
    expect(server.requests, isEmpty, reason: 'nothing is sent before the certificate is trusted');
    await r.press(l.certTrust);
    await r.until('connected', () => find.byType(NavigationBar).evaluate().isNotEmpty);
    expect(server.requests, everyElement(endsWith('PVEAPIToken=app@pve!phone=$secret')));

    // The secret is in the key store of the device and nowhere else.
    final ServerProfile profile = r.app.read(activeServerProvider)!;
    expect(profile.pinnedFingerprint, isNotNull);
    expect(await const SecureSecretStore().read(profile.secretKey), contains(secret));
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    expect(prefs.getKeys(), isNotEmpty);
    for (final key in prefs.getKeys()) {
      expect('${prefs.get(key)}', isNot(contains(secret)), reason: key);
    }

    // Another certificate at the same address gets nothing.
    await server.stop();
    server = await _Server.start(1, port: server.port);
    await r.app.read(sessionProvider.notifier).reconnect();
    await r.until('refused', () => find.text(l.certReviewAction).evaluate().isNotEmpty);
    expect(server.requests, isEmpty);
    await r.press(l.certReviewAction);
    await r.until('warning', () => find.text(l.certChangedTitle).evaluate().isNotEmpty);
    await r.back();
    expect(r.app.read(activeServerProvider)!.pinnedFingerprint, profile.pinnedFingerprint);
    expect(server.requests, isEmpty);
    await server.stop();
  });
}
