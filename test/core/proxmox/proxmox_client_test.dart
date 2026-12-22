import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response jsonResponse(Object? data, {int status = 200, String? reason}) => http.Response(
  jsonEncode({'data': data}),
  status,
  reasonPhrase: reason,
  headers: {'content-type': 'application/json;charset=UTF-8'},
);

void main() {
  const endpoint = ProxmoxEndpoint(host: 'pve.test');

  group('API token auth', () {
    test('sends PVEAPIToken header and no CSRF token', () async {
      final seen = <http.Request>[];
      final client = ProxmoxClient(
        endpoint: endpoint,
        httpClient: MockClient((req) async {
          seen.add(req);
          if (req.url.path == '/api2/json/version') {
            return jsonResponse({'version': '9.1.2', 'release': '9.1'});
          }
          return jsonResponse('UPID:pve:00001:00002:6765A1F0:vzstart:100:root@pam!gatget:');
        }),
      );

      await client.login(
        const ApiTokenCredentials(tokenId: 'root@pam!gatget', secret: '11111111-2222-3333-4444-555555555555'),
      );
      final upid = await client.powerAction(
        const GuestRef(node: 'pve', type: GuestType.lxc, vmid: 100),
        PowerAction.start,
      );

      expect(upid, startsWith('UPID:pve'));
      expect(seen, hasLength(2));
      for (final r in seen) {
        expect(r.headers['Authorization'], 'PVEAPIToken=root@pam!gatget=11111111-2222-3333-4444-555555555555');
        expect(r.headers.containsKey('CSRFPreventionToken'), isFalse);
        expect(r.headers.containsKey('Cookie'), isFalse);
      }
      expect(seen.last.method, 'POST');
      expect(seen.last.url.path, '/api2/json/nodes/pve/lxc/100/status/start');
      expect(seen.last.body, isEmpty);

      // Proxmox switches a container off when it is not down in time, and
      // nobody agreed to that: the time never runs out in practice. A VM
      // that does not react is left running anyway.
      await client.powerAction(const GuestRef(node: 'pve', type: GuestType.lxc, vmid: 100), PowerAction.reboot);
      expect(seen.last.body, 'timeout=2000000');
      await client.powerAction(const GuestRef(node: 'pve', type: GuestType.qemu, vmid: 200), PowerAction.reboot);
      expect(seen.last.body, isEmpty);
      await client.powerAction(const GuestRef(node: 'pve', type: GuestType.lxc, vmid: 100), PowerAction.shutdown);
      expect(seen.last.body, isEmpty, reason: 'no forceStop');

      // Only this one switches off, and only containers have it.
      await client.forceContainerReboot(const GuestRef(node: 'pve', type: GuestType.lxc, vmid: 100));
      expect(seen.last.url.path, endsWith('/lxc/100/status/reboot'));
      expect(seen.last.body, 'timeout=5');
      final sent = seen.length;
      await expectLater(
        client.forceContainerReboot(const GuestRef(node: 'pve', type: GuestType.qemu, vmid: 200)),
        throwsArgumentError,
      );
      expect(seen, hasLength(sent));

      await client.stopTask('pve', 'UPID:pve:1:2:3:vzreboot:100:root@pam:');
      expect(seen.last.method, 'DELETE');
      expect(seen.last.url.path, contains('/nodes/pve/tasks/UPID'));
    });

    test('failed token verification clears credentials', () async {
      final client = ProxmoxClient(
        endpoint: endpoint,
        httpClient: MockClient((_) async => jsonResponse(null, status: 401, reason: 'invalid token value!')),
      );
      await expectLater(
        client.login(const ApiTokenCredentials(tokenId: 'a@pam!b', secret: 'x')),
        throwsA(isA<ProxmoxAuthException>()),
      );
      expect(client.isAuthenticated, isFalse);
    });
  });

  group('ticket auth', () {
    test('logs in, sends cookie, adds CSRF only to writes', () async {
      final seen = <http.Request>[];
      final client = ProxmoxClient(
        endpoint: endpoint,
        httpClient: MockClient((req) async {
          seen.add(req);
          if (req.url.path == '/api2/json/access/ticket') {
            expect(req.bodyFields['username'], 'root@pam');
            expect(req.bodyFields['password'], 's3cret');
            return jsonResponse({
              'username': 'root@pam',
              'ticket': 'PVE:root@pam:6765A1F0::sig==',
              'CSRFPreventionToken': '6765A1F0:csrf',
            });
          }
          if (req.method == 'GET') return jsonResponse([]);
          return jsonResponse('UPID:pve:1:2:6765A1F0:qmstart:200:root@pam:');
        }),
      );

      final outcome = await client.login(const PasswordCredentials(username: 'root', realm: 'pam', password: 's3cret'));
      expect(outcome, isA<LoginSucceeded>());

      await client.clusterTasks();
      await client.powerAction(const GuestRef(node: 'pve', type: GuestType.qemu, vmid: 200), PowerAction.start);

      final get = seen[1];
      final post = seen[2];
      expect(get.headers['Cookie'], contains('PVEAuthCookie='));
      expect(get.headers.containsKey('CSRFPreventionToken'), isFalse);
      expect(post.headers['CSRFPreventionToken'], '6765A1F0:csrf');
    });

    test('TFA challenge is detected and completed with totp:<code>', () async {
      final client = ProxmoxClient(
        endpoint: endpoint,
        httpClient: MockClient((req) async {
          final f = req.bodyFields;
          if (!f.containsKey('tfa-challenge')) {
            return jsonResponse({
              'username': 'admin@pve',
              'ticket': 'PVE:!tfa!%7B%22totp%22%3Atrue%2C%22recovery%22%3A%22available%22%7D:6765A1F0::sig',
              'CSRFPreventionToken': 'x',
              'NeedTFA': 1,
            });
          }
          expect(f['password'], 'totp:123456');
          expect(f['tfa-challenge'], startsWith('PVE:!tfa!'));
          return jsonResponse({
            'username': 'admin@pve',
            'ticket': 'PVE:admin@pve:6765A1F0::full',
            'CSRFPreventionToken': 'csrf',
          });
        }),
      );

      final outcome = await client.login(
        const PasswordCredentials(username: 'admin@pve', realm: 'pam', password: 'pw'),
      );
      expect(outcome, isA<LoginNeedsTfa>());
      final challenge = (outcome as LoginNeedsTfa).challenge;
      expect(challenge.totp, isTrue);
      expect(challenge.recovery, isTrue);
      expect(client.isAuthenticated, isFalse);

      await client.completeTfa(challenge, ' 123456 ');
      expect(client.isAuthenticated, isTrue);
      expect(client.userId, 'admin@pve');
    });

    test('renews ticket after an hour using the ticket as password', () async {
      var now = DateTime(2026, 12, 20, 10);
      var renewals = 0;
      final client = ProxmoxClient(
        endpoint: endpoint,
        clock: () => now,
        httpClient: MockClient((req) async {
          if (req.url.path == '/api2/json/access/ticket') {
            if (req.bodyFields['password'] == 'PVE:root@pam:1::first') renewals++;
            final n = req.bodyFields['password'] == 'pw' ? 'first' : 'second';
            return jsonResponse({'username': 'root@pam', 'ticket': 'PVE:root@pam:1::$n', 'CSRFPreventionToken': 'c'});
          }
          return jsonResponse({'version': '9.1'});
        }),
      );
      await client.login(const PasswordCredentials(username: 'root', realm: 'pam', password: 'pw'));
      await client.version();
      expect(renewals, 0);

      now = now.add(const Duration(minutes: 61));
      await client.version();
      expect(renewals, 1);
      expect(client.ticket!.ticket, 'PVE:root@pam:1::second');
    });

    test('expired ticket raises auth error without network call', () async {
      var now = DateTime(2026, 12, 20, 10);
      var calls = 0;
      final client = ProxmoxClient(
        endpoint: endpoint,
        clock: () => now,
        httpClient: MockClient((_) async {
          calls++;
          return jsonResponse({});
        }),
      );
      client.restoreTicket(ProxmoxTicket(userId: 'root@pam', ticket: 't', csrfToken: 'c', issuedAt: now));
      now = now.add(const Duration(hours: 3));
      await expectLater(client.version(), throwsA(isA<ProxmoxAuthException>()));
      expect(calls, 0);
    });
  });

  group('error mapping', () {
    ProxmoxClient clientWith(http.Response Function(http.Request) handler) {
      final c = ProxmoxClient(endpoint: endpoint, httpClient: MockClient((req) async => handler(req)));
      c.restoreTicket(ProxmoxTicket(userId: 'root@pam', ticket: 't', csrfToken: 'c', issuedAt: DateTime.now()));
      return c;
    }

    test('403 becomes permission error', () {
      final c = clientWith((_) => jsonResponse(null, status: 403, reason: 'Permission check failed'));
      expect(c.version(), throwsA(isA<ProxmoxPermissionException>()));
    });

    test('500 carries reason phrase and field errors', () async {
      final c = clientWith(
        (_) => http.Response(
          jsonEncode({
            'data': null,
            'errors': {'vmid': 'invalid format'},
          }),
          400,
          reasonPhrase: 'Parameter verification failed.',
        ),
      );
      try {
        await c.version();
        fail('expected exception');
      } on ProxmoxApiException catch (e) {
        expect(e.statusCode, 400);
        expect(e.message, 'Parameter verification failed.');
        expect(e.fieldErrors['vmid'], 'invalid format');
      }
    });

    test('socket errors become connection errors', () {
      final c = clientWith((_) => throw const SocketException('Connection refused'));
      expect(c.version(), throwsA(isA<ProxmoxConnectionException>()));
    });

    test('handshake errors become certificate errors with presented cert', () async {
      final observer = CertificateObserver()
        ..lastRejected = CertificateInfo(
          sha256: 'AA:BB',
          subject: '/CN=pve.test',
          issuer: '/CN=Proxmox Virtual Environment',
          validFrom: DateTime(2025),
          validUntil: DateTime(2035),
        );
      final c = ProxmoxClient(
        endpoint: endpoint,
        pinnedFingerprint: 'cc:dd',
        certificateObserver: observer,
        httpClient: MockClient((_) => throw const HandshakeException('CERTIFICATE_VERIFY_FAILED')),
      );
      c.restoreTicket(ProxmoxTicket(userId: 'u', ticket: 't', csrfToken: 'c', issuedAt: DateTime.now()));
      try {
        await c.version();
        fail('expected exception');
      } on ProxmoxCertificateException catch (e) {
        expect(e.presented!.sha256, 'AA:BB');
        expect(e.pinnedFingerprint, 'CC:DD');
        expect(e.isMismatch, isTrue);
      }
    });

    test('unauthenticated calls fail fast', () {
      final c = ProxmoxClient(endpoint: endpoint, httpClient: MockClient((_) async => jsonResponse({})));
      expect(c.version(), throwsA(isA<ProxmoxAuthException>()));
    });
  });

  group('typed endpoints', () {
    test('guest interfaces fall back to empty list without agent', () async {
      final c = ProxmoxClient(
        endpoint: endpoint,
        httpClient: MockClient((_) async => jsonResponse(null, status: 500, reason: 'QEMU guest agent is not running')),
      );
      c.restoreTicket(ProxmoxTicket(userId: 'u', ticket: 't', csrfToken: 'c', issuedAt: DateTime.now()));
      final result = await c.guestInterfaces(const GuestRef(node: 'pve', type: GuestType.qemu, vmid: 200));
      expect(result, isEmpty);
    });

    test('termproxy socket URI carries port and url-encoded ticket', () {
      final c = ProxmoxClient(endpoint: endpoint, httpClient: MockClient((_) async => jsonResponse({})));
      final uri = c.termProxySocketUri(
        'pve',
        const TermProxyTicket(port: 5900, ticket: 'PVEVNC:abc+/=', user: 'root@pam'),
        guest: const GuestRef(node: 'pve', type: GuestType.lxc, vmid: 100),
      );
      expect(uri.scheme, 'wss');
      expect(uri.path, '/api2/json/nodes/pve/lxc/100/vncwebsocket');
      expect(uri.queryParameters['port'], '5900');
      expect(uri.queryParameters['vncticket'], 'PVEVNC:abc+/=');
      expect(uri.toString(), contains('PVEVNC%3Aabc%2B%2F%3D'));
    });
  });
}
