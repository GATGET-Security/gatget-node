import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/live/termproxy_session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('a connection that ends early does not reveal the console ticket', () async {
    const ticket = 'PVEVNC:only-an-example';
    final client = ProxmoxClient(
      endpoint: const ProxmoxEndpoint(host: 'pve.example.invalid'),
      httpClient: MockClient((r) async {
        final data = r.url.path.endsWith('/termproxy')
            ? {'port': 5900, 'ticket': ticket, 'user': 'root@pam', 'upid': 'UPID:'}
            : {'version': '9.0', 'release': '9.0'};
        return http.Response(jsonEncode({'data': data}), 200);
      }),
    );
    await client.login(const ApiTokenCredentials(tokenId: 'a@pam!b', secret: 'x'));

    for (final answer in ['', 'HTTP/1.1 200 OK\r\nContent-Length: 0\r\n\r\n', 'nonsense\r\n\r\n']) {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((s) {
        s.write(answer);
        s.listen((_) => s.destroy(), onError: (Object _) {});
      });
      final plain = HttpClient()
        ..connectionFactory = (_, _, _) => Socket.startConnect(InternetAddress.loopbackIPv4, server.port);
      Object? error;
      try {
        await TermProxySession.connect(client: client, httpClient: plain, node: 'pve');
      } on Object catch (e) {
        error = e;
      }
      expect(error, isA<ProxmoxConnectionException>(), reason: answer);
      expect('$error', isNot(contains('only-an-example')));
      expect('$error', isNot(contains('vncticket')));
      plain.close(force: true);
      await server.close();
    }
  });
}
