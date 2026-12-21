import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/data/diagnostics/sanitizer.dart';

void main() {
  group('sanitize', () {
    test('masks IPv4 addresses, with port and prefix', () {
      expect(sanitize('connect 192.0.2.10:8006 failed'), 'connect <ip> failed');
      expect(sanitize('net 198.51.100.0/24'), 'net <ip>');
    });

    test('masks IPv6 addresses but keeps times', () {
      expect(sanitize('addr 2001:db8::1 down'), 'addr <ip> down');
      expect(sanitize('fe80::1/64'), '<ip>');
      expect(sanitize('2001:db8:0:0:0:0:0:1'), '<ip>');
      expect(sanitize('at 12:30:45 ok'), 'at 12:30:45 ok');
    });

    test('masks host names but keeps source file names', () {
      expect(
        sanitize('SocketException: Failed host lookup: pve.example.invalid'),
        'SocketException: Failed host lookup: <host>',
      );
      expect(sanitize('at features/terminal/terminal_page.dart:120'), 'at features/terminal/terminal_page.dart:120');
    });

    test('masks URLs, emails, user ids and API token ids', () {
      expect(sanitize('GET https://pve.example.invalid:8006/api2/json/nodes'), 'GET <url>');
      expect(sanitize('mail admin@example.invalid'), 'mail <email>');
      expect(sanitize('login root@pam failed'), 'login <user> failed');
      expect(sanitize('token automation@pve!ci denied'), 'token <user> denied');
    });

    test('redacts secrets, tickets and task ids', () {
      final token = 'PVEAPIToken=root@pam!ci=aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee';
      expect(sanitize('Authorization: $token'), isNot(contains('aaaaaaaa')));
      expect(sanitize('password=hunter2 next'), 'password=<redacted> next');
      expect(sanitize('{"ticket":"PVE:root@pam:65A1B2C3::abcdef"}'), isNot(contains('65A1B2C3')));
      expect(sanitize('cookie PVEAuthCookie=PVE:x:y'), isNot(contains('PVE:x')));
      expect(sanitize('task UPID:node1:000A1B2C:0123:65A1B2C3:vzdump:100:root@pam: done'), 'task <upid> done');
    });

    test('masks fingerprints, MAC addresses, UUIDs and random strings', () {
      expect(sanitize('pin ${List.filled(32, 'ab').join(':')}'), 'pin <fingerprint>');
      expect(sanitize('SHA256:AbCdEf0123456789+/xyz='), '<fingerprint>');
      expect(sanitize('hwaddr bc:24:11:00:00:01'), 'hwaddr <mac>');
      expect(sanitize('id 123e4567-e89b-12d3-a456-426614174000'), 'id <uuid>');
      expect(sanitize('key aGVsbG8gd29ybGQgdGhpcyBpcyAx'), 'key <secret>');
      expect(sanitize('digest 0123456789abcdef0123'), 'digest <hex>');
    });

    test('masks names the app knows, as whole words only', () {
      final out = sanitize('fileserver: lost; FileServer back; Fileservers ok', knownNames: ['fileserver', 'ab']);
      expect(out, '<name>: lost; <name> back; Fileservers ok');
      expect(sanitize('PVEAPIToken=x', knownNames: ['pve']), isNot(contains('<name>')));
      expect(sanitize('lookup pve.example.invalid', knownNames: ['pve', 'host']), 'lookup <host>');
    });

    test('keeps one line and limits the length', () {
      expect(sanitize('a\nb\r\nc\td'), 'a b c d');
      final long = sanitize('word ' * 200);
      expect(long.length, maxSanitizedLength + 1);
      expect(long, endsWith('…'));
    });

    test('keeps ordinary diagnostic text', () {
      const text = 'lxc console #2: connection lost, waiting to reconnect (WebSocketException 1006)';
      expect(sanitize(text), text);
      expect(sanitize('Android 14 (SDK 34)'), 'Android 14 (SDK 34)');
      expect(sanitize('version 0.2.1 build 512345'), 'version 0.2.1 build 512345');
    });
  });
}
