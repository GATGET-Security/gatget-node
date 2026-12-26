import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/smb/bytes.dart';
import 'package:gatget_node/core/smb/ntlm.dart';
import 'package:gatget_node/core/smb/smb_exception.dart';
import 'package:gatget_node/core/smb/socket_transport.dart';
import 'package:gatget_node/core/smb/spnego.dart';

Uint8List _hex(String s) {
  final h = s.replaceAll(RegExp(r'\s'), '');
  return Uint8List.fromList([for (var i = 0; i < h.length; i += 2) int.parse(h.substring(i, i + 2), radix: 16)]);
}

String _text(List<int> b) => [for (final v in b) v.toRadixString(16).padLeft(2, '0')].join();

/// Always the same number.
final class _Fixed implements Random {
  const _Fixed(this.value);
  final int value;
  @override
  int nextInt(int max) => value;
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0;
}

Uint8List _hmac(List<int> key, List<int> data) => Uint8List.fromList(Hmac(md5, key).convert(data).bytes);

/// A challenge of the server Server\Domain (MS-NLMP 4.2.4).
Uint8List _challenge({int flags = 0xe28a8233, Uint8List? info, List<(int, List<int>)> more = const []}) {
  final pairs = ByteWriter();
  void pair(int id, List<int> v) => pairs
    ..u16(id)
    ..u16(v.length)
    ..add(v);
  pair(2, encodeUtf16('Domain'));
  pair(1, encodeUtf16('Server'));
  for (final (id, v) in more) {
    pair(id, v);
  }
  pairs.zeros(4);
  final described = info ?? pairs.take();
  return (ByteWriter()
        ..add(_hex('4e544c4d53535000 02000000'))
        ..zeros(8)
        ..u32(flags)
        ..add(_hex('0123456789abcdef'))
        ..zeros(8)
        ..u16(described.length)
        ..u16(described.length)
        ..u32(56)
        ..zeros(8)
        ..add(described))
      .take();
}

void main() {
  Ntlm ntlm({String user = 'User', String domain = 'Domain', String password = 'Password'}) => Ntlm(
    user: user,
    domain: domain,
    password: password,
    target: 'cifs/server',
    random: const _Fixed(0xaa),
    clock: () => DateTime.utc(1601),
  );

  test('the key of a user: MS-NLMP 4.2.4.1.1', () {
    expect(_text(Ntlm.ownerKey('User', 'Domain', 'Password')), '0c868a403bfd7a93a3001ef22ef02e3f');
    expect(Ntlm.ownerKey('USER', 'Domain', 'Password'), Ntlm.ownerKey('user', 'Domain', 'Password'));
    expect(Ntlm.ownerKey('User', 'DOMAIN', 'Password'), isNot(Ntlm.ownerKey('User', 'Domain', 'Password')));
    // Windows knows no capital ß in one letter: it stays.
    expect(Ntlm.ownerKey('groß', '', 'x'), Ntlm.ownerKey('GROß', '', 'x'));
    expect(Ntlm.ownerKey('groß', '', 'x'), isNot(Ntlm.ownerKey('GROSS', '', 'x')));
  });

  test('the answer to a challenge, as the specification counts it', () {
    final n = ntlm();
    final challenge = _challenge();
    final message = n.answer(challenge);
    final r = ByteReader(message);
    Uint8List field(int at) => r.slice(r.u32(at + 4), r.u16(at));
    final (lm, nt, domain, user, key) = (field(12), field(20), field(28), field(36), field(52));
    expect(lm, everyElement(0));
    expect((decodeUtf16(domain), decodeUtf16(user)), ('Domain', 'User'));

    // As the server does it, with the key of the user from 4.2.4.1.1.
    final owner = _hex('0c868a403bfd7a93a3001ef22ef02e3f');
    final proof = Uint8List.sublistView(nt, 0, 16), temp = Uint8List.sublistView(nt, 16);
    expect(proof, _hmac(owner, [..._hex('0123456789abcdef'), ...temp]));
    expect(_text(temp.sublist(0, 24)), '0101000000000000${'00' * 8}${'aa' * 8}');
    // Which version of the protocol, so that nobody can take it out.
    final parts = <int, Uint8List>{};
    final p = ByteReader(temp);
    for (var at = 28; p.u16(at) != 0; at += 4 + p.u16(at + 2)) {
      parts[p.u16(at)] = p.slice(at + 4, p.u16(at + 2));
    }
    expect(parts.keys, [2, 1, 6, 10, 9]);
    expect((parts[6]![0], decodeUtf16(parts[9]!)), (2, 'cifs/server'));
    expect(parts[10], everyElement(0));

    expect(n.sessionKey, List.filled(16, 0xaa));
    expect(key, hasLength(16));
    final mic = message.sublist(72, 88);
    message.fillRange(72, 88, 0);
    expect(mic, _hmac(n.sessionKey, [...n.hello, ...challenge, ...message]));
  });

  test('the session key is only known to who knows the password', () {
    // The base key of the specification (4.2.4.2.2) encrypts the random one.
    final n = ntlm();
    final r = ByteReader(n.answer(_challenge()));
    final nt = r.slice(r.u32(24), r.u16(20));
    final base = _hmac(_hex('0c868a403bfd7a93a3001ef22ef02e3f'), nt.sublist(0, 16));
    // RC4 by hand.
    final s = List.generate(256, (i) => i);
    void swap(int i, int j) {
      final kept = s[i];
      s[i] = s[j];
      s[j] = kept;
    }

    for (var i = 0, j = 0; i < 256; i++) {
      j = (j + s[i] + base[i % 16]) & 255;
      swap(i, j);
    }
    final secret = r.slice(r.u32(56), r.u16(52));
    final out = <int>[];
    for (var i = 1, j = 0; i <= 16; i++) {
      j = (j + s[i]) & 255;
      swap(i, j);
      out.add(secret[i - 1] ^ s[(s[i] + s[j]) & 255]);
    }
    expect(out, n.sessionKey);
  });

  test('the clock of the server is used, if it says one', () {
    final time = [1, 2, 3, 4, 5, 6, 7, 8];
    final r = ByteReader(
      ntlm().answer(
        _challenge(
          more: [
            (7, time),
            (6, [4, 0, 0, 0]),
            (9, [1, 2]),
          ],
        ),
      ),
    );
    final nt = r.slice(r.u32(24), r.u16(20));
    expect(nt.sublist(24, 32), time);
    // Its marks are kept, and what is ours to say is not taken from it.
    expect(_text(nt), contains('0600040006000000'));
    expect(_text(nt), isNot(contains('090002000102')));
  });

  test('nothing older than NTLMv2, and no nonsense', () {
    Matcher fails(SmbFailure kind) => throwsA(isA<SmbException>().having((e) => e.kind, 'kind', kind));
    for (final without in [0x80000, 0x800000, 0x20000000, 0x1]) {
      expect(() => ntlm().answer(_challenge(flags: 0xe28a8233 & ~without)), fails(SmbFailure.authUnsupported));
    }
    final good = _challenge();
    for (var n = 0; n < good.length; n++) {
      expect(() => ntlm().answer(Uint8List.sublistView(good, 0, n)), fails(SmbFailure.protocol), reason: '$n');
    }
    // A list without an end.
    expect(() => ntlm().answer(_challenge(info: _hex('0200ffff41'))), fails(SmbFailure.protocol));
  });

  test('the envelope', () {
    final inner = Uint8List.fromList([...'NTLMSSP\u0000'.codeUnits, ...List.filled(300, 1)]);
    expect(_text(Spnego.offers), '300c060a2b06010401823702020a');
    expect(Spnego.offersNtlm(Spnego.first(inner)), isTrue);
    expect(Spnego.token(Spnego.second(inner, Uint8List(16))), inner);
    expect(Spnego.token(inner), inner);
    expect(Spnego.offersNtlm(Uint8List(0)), isTrue);
    // Only Kerberos (1.2.840.113554.1.2.2).
    final kerberos = _hex('601b 06062b0601050502 a011 300f a00d 300b 06092a864886f712010202');
    expect(Spnego.offersNtlm(kerberos), isFalse);
    final whole = Spnego.second(inner, Uint8List(16));
    for (var n = 0; n < whole.length; n++) {
      expect(() => Spnego.token(Uint8List.sublistView(whole, 0, n)), throwsA(isA<SmbException>()), reason: '$n');
    }
  });

  test('names with a domain', () {
    expect(SocketTransport.splitUser(r'DOM\me', ''), (user: 'me', domain: 'DOM'));
    expect(SocketTransport.splitUser('me@dom.example', ''), (user: 'me@dom.example', domain: ''));
    expect(SocketTransport.splitUser('me', 'DOM'), (user: 'me', domain: 'DOM'));
  });
}
