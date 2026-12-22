import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/vpn/vpn.dart';

/// Keys are made for each run; none is ever written down.
final own = WgKeys.generatePrivate();
final peerKey = WgKeys.publicOf(WgKeys.generatePrivate())!;
final psk = WgKeys.generatePreshared();

/// What a FRITZ!Box offers for download.
String fritz({String allowed = '192.168.178.0/24,0.0.0.0/0', String address = '192.168.178.202/24'}) =>
    '''
[Interface]
PrivateKey = $own
Address = $address
DNS = 192.168.178.1
DNS = fritz.box

[Peer]
PublicKey = $peerKey
PresharedKey = $psk
AllowedIPs = $allowed
Endpoint = abc123.myfritz.example:51820
PersistentKeepalive = 25
''';

Matcher fails(WgError e) => throwsA(isA<WgConfigException>().having((x) => x.error, 'error', e));

void main() {
  group('keys', () {
    test('derive the public key of RFC 7748', () {
      List<int> hex(String s) => [for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16)];
      final private = hex(
        '77076d0a7318a57d3c16c17251b26645'
        'df4c2f87ebc0992ab177fba51db92c2a',
      );
      final public = hex(
        '8520f0098930a754748b7ddcb43ef75a'
        '0dbf3a0d26381af4eba4a98eaa9b4e6a',
      );
      expect(WgKeys.publicOf(base64.encode(private)), base64.encode(public));
    });

    test('are 32 bytes in canonical Base64, and never all zero', () {
      expect(WgKeys.isValid(own), isTrue);
      expect(WgKeys.isValid('$own '), isFalse);
      expect(WgKeys.isValid(own.substring(1)), isFalse);
      expect(WgKeys.isValid(base64.encode(List.filled(32, 0))), isFalse);
      expect(WgKeys.isValid(base64.encode(List.filled(33, 1))), isFalse);
      expect(WgKeys.publicOf('nonsense'), isNull);
    });
  });

  group('networks', () {
    test('match exactly their addresses', () {
      final n = IpNetwork.tryParse('10.20.30.200/25')!.network;
      expect('$n', '10.20.30.128/25');
      expect(n.contains(InternetAddress('10.20.30.129')), isTrue);
      expect(n.contains(InternetAddress('10.20.30.127')), isFalse);
      expect(n.contains(InternetAddress('::ffff:10.20.30.129')), isFalse);
      expect(IpNetwork.tryParse('fd00:1:2:3::9/64')!.network.contains(InternetAddress('fd00:1:2:3:4::1')), isTrue);
    });

    test('refuse everything else', () {
      for (final s in [
        '',
        '10.0.0',
        '10.0.0.1/33',
        '10.0.0.1/',
        '10.0.0.1/-1',
        '::1/129',
        'fe80::1%wlan0',
        'home/24',
      ]) {
        expect(IpNetwork.tryParse(s), isNull, reason: s);
      }
    });

    test('know private and local names', () {
      for (final s in ['192.168.1.2', '10.9.8.7', '172.31.0.1', 'fd12::1', 'pve', 'pve.fritz.box', 'nas.home.arpa']) {
        expect(looksLocal(s), isTrue, reason: s);
      }
      for (final s in ['172.32.0.1', '203.0.113.5', '2001:db8::1', 'pve.example.org']) {
        expect(looksLocal(s), isFalse, reason: s);
      }
    });
  });

  group('reading', () {
    test('a FRITZ!Box configuration', () {
      final r = parseWgConfig(fritz().replaceAll('\n', '\r\n'));
      expect('${r.config.addresses.single}', '192.168.178.202/24');
      expect(r.config.dns.single.address, '192.168.178.1');
      expect(r.config.searchDomains, ['fritz.box']);
      final peer = r.config.peers.single;
      expect('${peer.endpoint}', 'abc123.myfritz.example:51820');
      expect(peer.keepalive, 25);
      expect(peer.hasPresharedKey, isTrue);
      expect(r.secrets.preshared, {peerKey: psk});
      expect(r.config.routesInternet, isTrue);
    });

    test('leaves out commands and the lists of other apps, and says so', () {
      final r = parseWgConfig(
        fritz().replaceFirst('[Peer]', 'PostUp = rm -rf /\nTable = off\nExcludedApplications = a.b\n[Peer]'),
      );
      expect(r.ignored, ['PostUp', 'Table', 'ExcludedApplications']);
      expect(r.config.toWgQuick(r.secrets), isNot(contains('rm -rf')));
    });

    test('names the problem and the line, never the value', () {
      void check(String text, WgError error) {
        try {
          parseWgConfig(text);
          fail('accepted: ${error.name}');
        } on WgConfigException catch (e) {
          expect(e.error, error);
          expect('$e', isNot(contains(own)));
          expect('$e', isNot(contains(psk)));
        }
      }

      check('', WgError.notAConfig);
      check('hello world', WgError.notAConfig);
      check('<html>', WgError.notAConfig);
      check('[Something]\na=b', WgError.notAConfig);
      check(fritz().replaceFirst(own, 'secret-but-wrong'), WgError.privateKey);
      check(fritz().replaceFirst('PrivateKey = $own\n', ''), WgError.privateKey);
      check(fritz().replaceFirst('PublicKey = $peerKey\n', ''), WgError.publicKey);
      check(fritz().replaceFirst(peerKey, WgKeys.publicOf(own)!), WgError.ownKeyAsPeer);
      check(fritz().replaceFirst(psk, 'x'), WgError.presharedKey);
      check(fritz().replaceFirst('51820', '99999'), WgError.endpoint);
      check(fritz().replaceFirst('abc123.myfritz.example', '300.1.2.3'), WgError.endpoint);
      check(fritz().replaceFirst('= 25', '= often'), WgError.keepalive);
      check(fritz(allowed: '192.168.178.0/99'), WgError.allowedIps);
      check(fritz(allowed: ''), WgError.noPeer);
      check(fritz(address: '127.0.0.1/8'), WgError.address);
      check(fritz().replaceFirst('[Peer]', 'MTU = 99\n[Peer]'), WgError.mtu);
      check(fritz().replaceFirst('[Peer]', 'Nonsense = 1\n[Peer]'), WgError.syntax);
      check('${fritz()}\n${fritz().substring(fritz().indexOf('[Peer]'))}', WgError.duplicatePeer);
      check('a' * 70000, WgError.tooLarge);
    });

    test('clears host bits, which Android would refuse', () {
      final r = parseWgConfig(fritz(allowed: '192.168.178.17/24, fd00::5/64'));
      expect(r.config.allowedIps.map((n) => '$n'), ['192.168.178.0/24', 'fd00::/64']);
    });

    test('survives storage without its keys', () {
      final r = parseWgConfig(fritz());
      final json = jsonEncode(r.config.toJson());
      expect(json, isNot(contains(own)));
      expect(json, isNot(contains(psk)));
      final again = WgConfig.fromJson(jsonDecode(json) as Map<String, dynamic>)..validate(r.secrets);
      expect(again.toWgQuick(r.secrets), r.config.toWgQuick(r.secrets));
      expect(parseWgConfig(again.toWgQuick(r.secrets)).config.toJson(), r.config.toJson());
    });

    test('keeps keys out of descriptions', () {
      final r = parseWgConfig(fritz());
      expect('$r ${r.secrets}', isNot(contains(own)));
    });
  });

  group('only the home network', () {
    List<String> home(String text, {List<String> servers = const []}) => [
      for (final n in parseWgConfig(text).config.homeOnly(servers: servers.map(InternetAddress.new))!.allowedIps) '$n',
    ];

    test('drops the way to the internet', () {
      expect(home(fritz()), ['192.168.178.0/24']);
      expect(home(fritz(allowed: '192.168.178.0/24, 0.0.0.0/1, 128.0.0.0/1, ::/0')), ['192.168.178.0/24']);
    });

    test('takes the network from the address of the device', () {
      expect(home(fritz(allowed: '0.0.0.0/0')), ['192.168.178.0/24']);
    });

    test('takes it from the servers, and keeps a private DNS server', () {
      expect(
        home(
          fritz(allowed: '0.0.0.0/0, ::/0', address: '10.8.0.2/32'),
          servers: ['192.168.1.10', '192.168.1.11'],
        ),
        ['192.168.1.0/24', '192.168.178.1/32'],
      );
    });

    test('says so when there is no hint', () {
      final config = parseWgConfig(fritz(allowed: '0.0.0.0/0', address: '10.8.0.2/32')).config;
      expect(config.homeOnly(), isNull);
      expect(config.homeOnly(servers: [InternetAddress('203.0.113.9')]), isNull);
    });

    test('leaves other configurations alone', () {
      final config = parseWgConfig(fritz(allowed: '10.0.0.0/8')).config;
      expect(config.homeOnly(), same(config));
      expect(config.strayDns.single.address, '192.168.178.1');
    });
  });
}
