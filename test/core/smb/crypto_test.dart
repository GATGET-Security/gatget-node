import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/smb/aes.dart';
import 'package:gatget_node/core/smb/bytes.dart';
import 'package:gatget_node/core/smb/ciphers.dart';
import 'package:pointycastle/export.dart' show AESEngine, AEADParameters, CCMBlockCipher, GCMBlockCipher, KeyParameter;

Uint8List _hex(String s) {
  final h = s.replaceAll(RegExp(r'\s'), '');
  return Uint8List.fromList([for (var i = 0; i < h.length; i += 2) int.parse(h.substring(i, i + 2), radix: 16)]);
}

String _text(List<int> b) => [for (final v in b) v.toRadixString(16).padLeft(2, '0')].join();

void main() {
  test('AES: FIPS 197, appendix C', () {
    String one(String key) {
      final block = _hex('00112233445566778899aabbccddeeff');
      Aes(_hex(key)).block(ByteData.sublistView(block), 0);
      return _text(block);
    }

    expect(one('000102030405060708090a0b0c0d0e0f'), '69c4e0d86a7b0430d8cdb78070b4c55a');
    expect(one('000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f'), '8ea2b7ca516745bfeafc49904b496089');
    expect(() => Aes(Uint8List(24)), throwsArgumentError);
  });

  test('CMAC: RFC 4493', () {
    final mac = AesCmac(_hex('2b7e151628aed2a6abf7158809cf4f3c'));
    final text = _hex(
      '6bc1bee22e409f96e93d7e117393172aae2d8a571e03ac9c9eb76fac45af8e51'
      '30c81c46a35ce411e5fbc1191a0a52eff69f2445df4f9b17ad2b417be66c3710',
    );
    for (final (length, want) in [
      (0, 'bb1d6929e95937287fa37d129b756746'),
      (16, '070a16b46b4d4144f79bdd9dd04a287c'),
      (40, 'dfa66747de9ae63030ca32611497c827'),
      (64, '51f0bebf7e3b9d92fc49741779363cfe'),
    ]) {
      expect(_text(mac.mac(Uint8List.sublistView(text, 0, length))), want, reason: '$length');
    }
  });

  group('GCM: the test cases of its authors (McGrew, Viega)', () {
    const key = 'feffe9928665731c6d6a8f9467308308', nonce = 'cafebabefacedbaddecaf888';
    const plain =
        'd9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a72'
        '1c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39';
    const header = 'feedfacedeadbeeffeedfacedeadbeefabaddad2';
    for (final (name, k, n, p, a, c, tag) in [
      ('1', '0' * 32, '0' * 24, '', '', '', '58e2fccefa7e3061367f1d57a4e7455a'),
      ('2', '0' * 32, '0' * 24, '0' * 32, '', '0388dace60b6a392f328c2b971b2fe78', 'ab6e47d42cec13bdf53a67b21257bddf'),
      (
        '4',
        key,
        nonce,
        plain,
        header,
        '42831ec2217774244b7221b784d0d49ce3aa212f2c02a4e035c17e2329aca12e'
            '21d514b25466931c7d8f6a5aac84aa051ba30b396a0aac973d58e091',
        '5bc94fbc3221a5db94fae95ae7121a47',
      ),
      (
        '16',
        '$key$key',
        nonce,
        plain,
        header,
        '522dc1f099567d07f47f37a32a84427d643a8cdcbfe5c0c97598a2bd2555d1aa'
            '8cb08e48590dbb3da7b08b1056828838c5f61e6393ba7a0abcc9f662',
        '76fc6ece0f4e1768cddf8853bb2d551b',
      ),
    ]) {
      test(name, () {
        final gcm = AesGcm(_hex(k)), data = _hex(p);
        expect(_text(gcm.seal(_hex(n), _hex(a), data, 0)), tag);
        expect(_text(data), c);
        expect(_text(gcm.open(_hex(n), _hex(a), data, 0)), tag);
        expect(_text(data), p);
      });
    }
  });

  test('both modes agree with pointycastle at every length and place', () {
    final r = Random(1);
    Uint8List some(int n) => Uint8List.fromList(List.generate(n, (_) => r.nextInt(256)));
    for (final bits in [16, 32]) {
      final key = some(bits), header = some(32);
      for (final (own, theirs) in [
        (AesGcm(key) as SmbCipher, () => GCMBlockCipher(AESEngine())),
        (AesCcm(key), () => CCMBlockCipher(AESEngine())),
      ]) {
        for (final n in [0, 1, 15, 16, 17, 31, 33, 100, 8191, 8192, 8193, 20001]) {
          final nonce = some(own.nonceLength), plain = some(n), start = r.nextInt(9);
          final data = Uint8List(start + n)..setAll(start, plain);
          final tag = own.seal(nonce, header, data, start);
          final want = (theirs()..init(true, AEADParameters(KeyParameter(key), 128, nonce, header))).process(plain);
          expect(_text([...data.skip(start), ...tag]), _text(want), reason: '${own.runtimeType} $bits $n');
          expect(data.take(start), everyElement(0));
          expect(_text(own.open(nonce, header, data, start)), _text(tag));
          expect(_text(data.sublist(start)), _text(plain));
        }
      }
    }
  });

  test('a changed bit anywhere gives another tag', () {
    for (final SmbCipher c in [AesGcm(Uint8List(16)), AesCcm(Uint8List(16))]) {
      final nonce = Uint8List(c.nonceLength), header = Uint8List(32), data = Uint8List(100);
      final tag = c.seal(nonce, header, data, 0);
      for (var i = 0; i < 100; i += 7) {
        final changed = Uint8List.fromList(data)..[i] ^= 1;
        expect(sameSecret(c.open(nonce, header, changed, 0), tag), isFalse);
      }
      final other = Uint8List.fromList(header)..[31] = 1;
      expect(sameSecret(c.open(nonce, other, Uint8List.fromList(data), 0), tag), isFalse);
    }
  });

  // From the blog post of Microsoft's SMB team, "SMB 2 and SMB 3 security in
  // Windows 10: the anatomy of signing and cryptographic keys".
  group('keys', () {
    List<int> z(String s) => [...ascii.encode(s), 0];

    test('SMB 3.0', () {
      final key = _hex('7CD451825D0450D235424E44BA6E78CC');
      expect(_text(deriveKey(key, z('SMB2AESCMAC'), z('SmbSign'))).toUpperCase(), '0B7E9C5CAC36C0F6EA9AB275298CEDCE');
    });

    test('SMB 3.1.1', () {
      final key = _hex('270E1BA896585EEB7AF3472D3B4C75A7');
      final hash = _hex(
        '0DD13628CC3ED218EF9DF9772D436D0887AB9814BFAE63A80AA845F36909DB79'
        '28622DDDAD522D9751640A459762C5A9D6BB084CBB3CE6BDADEF5D5BCE3C6C01',
      );
      expect(_text(deriveKey(key, z('SMBSigningKey'), hash)).toUpperCase(), '73FE7A9A77BEF0BDE49C650D8CCB5F76');
    });

    test('256 bits are another key, not a longer one', () {
      final long = deriveKey(Uint8List(16), z('SMBC2SCipherKey'), Uint8List(64), length: 32);
      expect(long, hasLength(32));
      expect(long.sublist(0, 16), isNot(deriveKey(Uint8List(16), z('SMBC2SCipherKey'), Uint8List(64))));
    });
  });
}
