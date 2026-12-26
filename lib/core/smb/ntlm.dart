import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/api.dart' show KeyParameter;
import 'package:pointycastle/digests/md4.dart';
import 'package:pointycastle/stream/rc4_engine.dart';

import 'bytes.dart';
import 'smb_exception.dart';

/// Signs in with NTLMv2 (MS-NLMP). The password never leaves the device, but
/// whoever plays the server can try out passwords against what it gets here:
/// that is how NTLM is. NTLMv1 and LM are not spoken at all.
final class Ntlm {
  Ntlm({
    required String user,
    required String domain,
    required String password,
    required this.target,
    Random? random,
    DateTime Function()? clock,
  }) : _user = user,
       _domain = domain,
       _secret = ownerKey(user, domain, password),
       _random = random ?? Random.secure(),
       _clock = clock ?? DateTime.now;

  final String _user;
  final String _domain;

  /// The service this is meant for, `cifs/host`. A server may check that a
  /// sign-in was not passed on from another one.
  final String target;
  final Uint8List _secret;
  final Random _random;
  final DateTime Function() _clock;

  static const _unicode = 0x1, _askTarget = 0x4, _sign = 0x10, _ntlm = 0x200, _alwaysSign = 0x8000;
  static const _extended = 0x80000, _targetInfo = 0x800000, _version = 0x2000000;
  static const _strong = 0x20000000, _exchange = 0x40000000, _weak = 0x80000000;
  static const _offered =
      _unicode |
      _askTarget |
      _sign |
      _ntlm |
      _alwaysSign |
      _extended |
      _targetInfo |
      _version |
      _strong |
      _exchange |
      _weak;
  static const _required = _unicode | _extended | _targetInfo | _strong;

  static final _signature = Uint8List.fromList(ascii.encode('NTLMSSP\u0000'));

  /// The version is only informative, but gives the MIC its fixed place.
  static const _versionBytes = [10, 0, 0, 0, 0, 0, 0, 15];

  /// Known after [answer].
  late final Uint8List sessionKey;
  late final bool _exchanged;

  static Uint8List _hmac(Uint8List key, List<int> data) => Uint8List.fromList(Hmac(md5, key).convert(data).bytes);
  static Uint8List _rc4(Uint8List key, Uint8List data) => (RC4Engine()..init(true, KeyParameter(key))).process(data);

  /// NTOWFv2: what the password is for this user.
  static Uint8List ownerKey(String user, String domain, String password) =>
      _hmac(MD4Digest().process(encodeUtf16(password)), encodeUtf16(_upper(user) + domain));

  /// Letter by letter, as Windows does it: an ß does not become two.
  static String _upper(String text) {
    final out = StringBuffer();
    for (final r in text.runes) {
      final one = String.fromCharCode(r);
      final upper = one.toUpperCase();
      out.write(upper.runes.length == 1 ? upper : one);
    }
    return out.toString();
  }

  late final Uint8List hello =
      (ByteWriter()
            ..add(_signature)
            ..u32(1)
            ..u32(_offered)
            ..zeros(16)
            ..add(_versionBytes))
          .take();

  /// The message that proves the password, for the [challenge] of the server.
  Uint8List answer(Uint8List challenge) {
    final r = ByteReader(challenge);
    if (!sameSecret(r.slice(0, 8), _signature) || r.u32(8) != 2) throw const SmbException.protocol('NTLM challenge');
    final flags = r.u32(20) & _offered;
    if (flags & _required != _required) {
      throw const SmbException(SmbFailure.authUnsupported, detail: 'the server cannot do NTLMv2');
    }
    final (:pairs, :time) = _describe(r.slice(r.u32(44), r.u16(40)));
    final temp =
        (ByteWriter()
              ..add([1, 1, 0, 0, 0, 0, 0, 0])
              ..add(time ?? _now())
              ..add(_bytes(8))
              ..zeros(4)
              ..add(pairs)
              ..zeros(4))
            .take();
    final proven = _hmac(_secret, [...r.slice(24, 8), ...temp]);
    final base = _hmac(_secret, proven);
    _exchanged = flags & _exchange != 0;
    sessionKey = _exchanged ? _bytes(16) : base;

    final parts = [
      // No LMv2: every server that knows NTLMv2 looks at the other one.
      Uint8List(24),
      Uint8List.fromList([...proven, ...temp]),
      encodeUtf16(_domain),
      encodeUtf16(_user),
      Uint8List(0),
      _exchanged ? _rc4(base, sessionKey) : Uint8List(0),
    ];
    final w = ByteWriter()
      ..add(_signature)
      ..u32(3);
    var at = 88;
    for (final p in parts) {
      if (p.length > 0xffff) throw const SmbException.protocol('NTLM answer too long');
      w
        ..u16(p.length)
        ..u16(p.length)
        ..u32(at);
      at += p.length;
    }
    w
      ..u32(flags)
      ..add(_versionBytes)
      ..zeros(16);
    parts.forEach(w.add);
    final message = w.take();
    // Nobody on the way may have changed what the two agreed on.
    return message..setAll(72, _hmac(sessionKey, [...hello, ...challenge, ...message]));
  }

  /// What the server says about itself comes back signed, together with what
  /// this side adds.
  ({Uint8List pairs, Uint8List? time}) _describe(Uint8List info) {
    final r = ByteReader(info);
    final w = ByteWriter();
    Uint8List? time;
    var flags = 0;
    for (var at = 0; ;) {
      final id = r.u16(at), size = r.u16(at + 2);
      final value = r.slice(at + 4, size);
      at += 4 + size;
      if (id == 0) break;
      if (id == 6) flags = ByteReader(value).u32(0);
      if (id == 7 && size == 8) time = value;
      // Those are ours to say.
      if (id == 6 || id == 9 || id == 10) continue;
      w
        ..u16(id)
        ..u16(size)
        ..add(value);
    }
    final service = encodeUtf16(target);
    w
      // "There is a MIC".
      ..u16(6)
      ..u16(4)
      ..u32(flags | 2)
      // Not inside of TLS.
      ..u16(10)
      ..u16(16)
      ..zeros(16)
      ..u16(9)
      ..u16(service.length)
      ..add(service)
      ..zeros(4);
    return (pairs: w.take(), time: time);
  }

  Uint8List _bytes(int n) => Uint8List.fromList(List.generate(n, (_) => _random.nextInt(256)));

  Uint8List _now() {
    final out = Uint8List(8);
    final ticks = (_clock().toUtc().microsecondsSinceEpoch + 11644473600 * 1000000) * 10;
    ByteData.sublistView(out).setInt64(0, ticks, Endian.little);
    return out;
  }

  /// Signs the first message of this side after signing in.
  Uint8List sign(Uint8List message) {
    Uint8List key(String use) => Uint8List.fromList(
      md5.convert([
        ...sessionKey,
        ...ascii.encode('session key to client-to-server $use key magic constant\u0000'),
      ]).bytes,
    );
    final sum = Uint8List.sublistView(_hmac(key('signing'), [0, 0, 0, 0, ...message]), 0, 8);
    return Uint8List.fromList([1, 0, 0, 0, ...(_exchanged ? _rc4(key('sealing'), sum) : sum), 0, 0, 0, 0]);
  }
}
