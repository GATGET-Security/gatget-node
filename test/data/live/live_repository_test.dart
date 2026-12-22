import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/live/live_repository.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Requests that run side by side: when the server goes away, the caller gets
/// one error, and the others do not reach the app as internal errors.
void main() {
  const ct = GuestRef(node: 'pve', vmid: 100, type: GuestType.lxc);
  final reads = <String, Future<Object?> Function(ProxmoxRepository)>{
    'overview': (r) => r.overview(),
    'backups': (r) => r.backupOverview(),
    'storage': (r) => r.storageOverview('pve'),
    'configuration': (r) => r.editableConfig(ct),
  };
  for (final entry in reads.entries) {
    test(entry.key, () async {
      final unhandled = <Object>[];
      Object? caught;
      final done = Completer<void>();
      unawaited(
        runZonedGuarded(() async {
          var calls = 0;
          final client = ProxmoxClient(
            endpoint: const ProxmoxEndpoint(host: 'pve.invalid'),
            httpClient: MockClient((r) async {
              final path = r.url.path;
              if (path.endsWith('/version')) return http.Response('{"data":{"version":"9.1.2"}}', 200);
              if (path.endsWith('/cluster/resources') && r.url.query.contains('type=node')) {
                return http.Response('{"data":[{"node":"pve","status":"online"}]}', 200);
              }
              // The first request is the first to fail, while others still run.
              await Future<void>.delayed(Duration(milliseconds: 5 + 10 * calls++));
              throw http.ClientException('connection reset');
            }),
          );
          await client.login(const ApiTokenCredentials(tokenId: 'test@pve!ci', secret: 'not-a-real-secret'));
          final repo = LiveProxmoxRepository(client: client, httpClientFactory: () => throw UnimplementedError());
          try {
            await entry.value(repo);
          } on ProxmoxException catch (e) {
            caught = e;
          }
          await Future<void>.delayed(const Duration(milliseconds: 150));
          done.complete();
        }, (e, _) => unhandled.add(e)),
      );
      await done.future;
      expect(caught, isA<ProxmoxConnectionException>());
      expect(unhandled, isEmpty);
    });
  }
}
