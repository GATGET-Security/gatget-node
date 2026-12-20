import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';

void main() {
  group('ProxmoxEndpoint.parse', () {
    test('accepts what users type', () {
      expect(ProxmoxEndpoint.parse('192.168.178.10'), const ProxmoxEndpoint(host: '192.168.178.10'));
      expect(ProxmoxEndpoint.parse(' pve.local:8443 '), const ProxmoxEndpoint(host: 'pve.local', port: 8443));
      expect(
        ProxmoxEndpoint.parse('https://pve.example.org/#v1:0:18:4'),
        const ProxmoxEndpoint(host: 'pve.example.org'),
      );
      expect(ProxmoxEndpoint.parse('HTTPS://PVE.example.org:8006/'), const ProxmoxEndpoint(host: 'pve.example.org'));
      expect(ProxmoxEndpoint.parse('[fd00::10]:8006').host, 'fd00::10');
    });

    test('rejects insecure or invalid input', () {
      expect(() => ProxmoxEndpoint.parse(''), throwsA(isA<EndpointFormatException>()));
      expect(
        () => ProxmoxEndpoint.parse('http://pve.local'),
        throwsA(isA<EndpointFormatException>().having((e) => e.error, 'error', EndpointFormatError.insecureScheme)),
      );
      expect(() => ProxmoxEndpoint.parse('ftp://pve'), throwsA(isA<EndpointFormatException>()));
      expect(() => ProxmoxEndpoint.parse('user:pw@pve'), throwsA(isA<EndpointFormatException>()));
      expect(ProxmoxEndpoint.tryParse('pve:99999'), isNull);
    });

    test('builds API and websocket URLs', () {
      const e = ProxmoxEndpoint(host: 'pve.local');
      expect(e.api('/nodes').toString(), 'https://pve.local:8006/api2/json/nodes');
      expect(
        e.api('cluster/resources', {'type': 'vm'}).toString(),
        'https://pve.local:8006/api2/json/cluster/resources?type=vm',
      );
      expect(e.display, 'pve.local');
      expect(const ProxmoxEndpoint(host: 'fd00::1', port: 443).display, '[fd00::1]:443');
    });
  });

  group('fingerprints', () {
    test('format and normalize', () {
      expect(formatFingerprint([0, 15, 255]), '00:0F:FF');
      expect(normalizeFingerprint('ab cd-EF:01'), 'AB:CD:EF:01');
      expect(sha256Fingerprint(utf8.encode('abc')), startsWith('BA:78:16:BF:8F:01:CF:EA'));
    });
  });

  group('credentials', () {
    test('user id joining and token validation', () {
      expect(PasswordCredentials.joinUserId('root', 'pam'), 'root@pam');
      expect(PasswordCredentials.joinUserId('admin@pve', 'pam'), 'admin@pve');
      expect(PasswordCredentials.joinUserId('root', ''), 'root@pam');
      expect(ApiTokenCredentials.isValidTokenId('root@pam!gatget'), isTrue);
      expect(ApiTokenCredentials.isValidTokenId('root@pam'), isFalse);
      expect(ApiTokenCredentials.isValidTokenId('root!x'), isFalse);
      expect(const ApiTokenCredentials(tokenId: 'mon@pve!app', secret: 's').userId, 'mon@pve');
    });
  });

  group('termproxy framing', () {
    test('input, resize and login frames', () {
      expect(utf8.decode(TermProxyProtocol.input('ls\n')), '0:3:ls\n');
      expect(TermProxyProtocol.input('é'), [...utf8.encode('0:2:'), 0xC3, 0xA9]);
      expect(TermProxyProtocol.resize(80, 24), '1:80:24:');
      expect(TermProxyProtocol.login('root@pam', 'PVEVNC:x'), 'root@pam:PVEVNC:x\n');
    });
  });
}
