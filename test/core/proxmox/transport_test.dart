import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:http/http.dart' as http;

void main() {
  test('reset drops the pool; the next request uses a fresh client', () async {
    // In-process loopback server: no external network involved.
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen(
      (r) => r.response
        ..write('ok')
        ..close(),
    );

    var created = 0;
    final transport = ResettableHttpClient(() {
      created++;
      return HttpClient();
    });
    addTearDown(transport.close);
    final url = Uri.parse('http://127.0.0.1:${server.port}/');

    expect(created, 0, reason: 'lazy');
    expect((await transport.get(url)).body, 'ok');
    expect((await transport.get(url)).body, 'ok');
    expect(created, 1);

    transport.reset();
    expect((await transport.get(url)).body, 'ok');
    expect(created, 2);
  });

  test('resetConnections is a no-op for other transports', () {
    final client = ProxmoxClient(
      endpoint: const ProxmoxEndpoint(host: 'pve.example.invalid'),
      httpClient: http.Client(),
    );
    expect(client.resetConnections, returnsNormally);
  });
}
