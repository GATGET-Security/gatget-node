import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'aes.dart';
import 'ghash.dart';

/// Encrypts whole messages in place and tells whether they were changed.
abstract interface class SmbCipher {
  int get nonceLength;

  /// Encrypts [data] from [start] to its end and returns the tag of 16 bytes.
  Uint8List seal(Uint8List nonce, Uint8List header, Uint8List data, int start);

  /// Decrypts the same way. The tag is for the caller to compare: until it
  /// is right, nothing in [data] may be looked at.
  Uint8List open(Uint8List nonce, Uint8List header, Uint8List data, int start);
}

/// AES-GCM (NIST SP 800-38D) with a nonce of 12 bytes. Both halves work on
/// pieces that fit into the cache of the processor.
final class AesGcm implements SmbCipher {
  AesGcm(Uint8List key) : _aes = Aes(key) {
    final h = Uint8List(16);
    _aes.block(ByteData.sublistView(h), 0);
    _hash = Ghash(h);
  }

  final Aes _aes;
  late final Ghash _hash;

  static const _piece = 8192;

  @override
  int get nonceLength => 12;

  @override
  Uint8List seal(Uint8List nonce, Uint8List header, Uint8List data, int start) =>
      _run(nonce, header, data, start, encrypt: true);

  @override
  Uint8List open(Uint8List nonce, Uint8List header, Uint8List data, int start) =>
      _run(nonce, header, data, start, encrypt: false);

  /// The tag of [data] alone, which stays as it is (GMAC).
  Uint8List mac(Uint8List nonce, Uint8List data) => _run(nonce, data, Uint8List(0), 0, encrypt: true);

  Uint8List _run(Uint8List nonce, Uint8List header, Uint8List data, int start, {required bool encrypt}) {
    if (nonce.length != 12) throw ArgumentError('nonce');
    final first = Uint8List(16)..setAll(0, nonce);
    final counter = ByteData.sublistView(first);
    final state = Uint64List(2);
    _hash.add(state, header, 0, header.length);
    var number = 2;
    for (var at = start; at < data.length; at += _piece) {
      final end = at + _piece < data.length ? at + _piece : data.length;
      if (!encrypt) _hash.add(state, data, at, end);
      number = _aes.ctr(counter, number, data, at, end);
      if (encrypt) _hash.add(state, data, at, end);
    }
    final sizes = Uint8List(16);
    ByteData.sublistView(sizes)
      ..setUint64(0, header.length * 8)
      ..setUint64(8, (data.length - start) * 8);
    _hash.add(state, sizes, 0, 16);
    final tag = Uint8List(16);
    ByteData.sublistView(tag)
      ..setUint64(0, state[0], Endian.little)
      ..setUint64(8, state[1], Endian.little);
    _aes.ctr(counter, 1, tag, 0, 16);
    return tag;
  }
}

/// AES-CCM (RFC 3610) with a nonce of 11 bytes and a tag of 16.
final class AesCcm implements SmbCipher {
  AesCcm(Uint8List key) : _aes = Aes(key);

  final Aes _aes;
  static const _piece = 8192;

  @override
  int get nonceLength => 11;

  @override
  Uint8List seal(Uint8List nonce, Uint8List header, Uint8List data, int start) =>
      _run(nonce, header, data, start, encrypt: true);

  @override
  Uint8List open(Uint8List nonce, Uint8List header, Uint8List data, int start) =>
      _run(nonce, header, data, start, encrypt: false);

  Uint8List _run(Uint8List nonce, Uint8List header, Uint8List data, int start, {required bool encrypt}) {
    // Four bytes are left for the length and the counter; the header needs
    // no longer way to write its own length.
    if (nonce.length != 11 || header.length >= 0xff00) throw ArgumentError('nonce');
    final size = data.length - start;
    final begin = Uint8List(16)
      ..[0] = (header.isEmpty ? 0 : 0x40) | 7 << 3 | 3
      ..setAll(1, nonce);
    ByteData.sublistView(begin).setUint32(12, size);
    final state = Uint32List(4);
    _aes.mac(state, ByteData.sublistView(begin), 0, 16);
    if (header.isNotEmpty) {
      final padded = Uint8List(header.length + 2 + 15 & ~15)
        ..[0] = header.length >> 8
        ..[1] = header.length & 0xff
        ..setAll(2, header);
      _aes.mac(state, ByteData.sublistView(padded), 0, padded.length);
    }
    void hash(int at, int end) {
      final whole = at + (end - at & ~15);
      _aes.mac(state, ByteData.sublistView(data), at, whole);
      if (whole == end) return;
      final rest = Uint8List(16)..setRange(0, end - whole, data, whole);
      _aes.mac(state, ByteData.sublistView(rest), 0, 16);
    }

    final first = Uint8List(16)
      ..[0] = 3
      ..setAll(1, nonce);
    final counter = ByteData.sublistView(first);
    var number = 1;
    for (var at = start; at < data.length; at += _piece) {
      final end = at + _piece < data.length ? at + _piece : data.length;
      if (encrypt) hash(at, end);
      number = _aes.ctr(counter, number, data, at, end);
      if (!encrypt) hash(at, end);
    }
    final tag = Uint8List(16);
    final words = ByteData.sublistView(tag);
    for (var i = 0; i < 4; i++) {
      words.setUint32(4 * i, state[i], Endian.little);
    }
    _aes.ctr(counter, 0, tag, 0, 16);
    return tag;
  }
}

/// AES-CMAC (RFC 4493).
final class AesCmac {
  AesCmac(Uint8List key) : _aes = Aes(key) {
    final l = Uint8List(16);
    _aes.block(ByteData.sublistView(l), 0);
    _k1 = _double(l);
    _k2 = _double(_k1);
  }

  final Aes _aes;
  late final Uint8List _k1;
  late final Uint8List _k2;

  static Uint8List _double(Uint8List v) {
    final out = Uint8List(16);
    for (var i = 0; i < 16; i++) {
      out[i] = v[i] << 1 | (i < 15 ? v[i + 1] >> 7 : 0);
    }
    if (v[0] & 0x80 != 0) out[15] ^= 0x87;
    return out;
  }

  Uint8List mac(Uint8List data) {
    final state = Uint32List(4);
    final before = data.isEmpty ? 0 : (data.length - 1) & ~15;
    _aes.mac(state, ByteData.sublistView(data), 0, before);
    final last = Uint8List(16)..setRange(0, data.length - before, data, before);
    final whole = data.length - before == 16;
    if (!whole) last[data.length - before] = 0x80;
    final k = whole ? _k1 : _k2;
    for (var i = 0; i < 16; i++) {
      last[i] ^= k[i];
    }
    _aes.mac(state, ByteData.sublistView(last), 0, 16);
    final out = Uint8List(16);
    final words = ByteData.sublistView(out);
    for (var i = 0; i < 4; i++) {
      words.setUint32(4 * i, state[i], Endian.little);
    }
    return out;
  }
}

/// Makes the keys of a session (NIST SP 800-108, counter mode with
/// HMAC-SHA256). [label] and [context] end with a zero byte where the
/// protocol wants one.
Uint8List deriveKey(Uint8List secret, List<int> label, List<int> context, {int length = 16}) {
  final bits = length * 8;
  final input = <int>[0, 0, 0, 1, ...label, 0, ...context, 0, 0, bits >> 8, bits & 0xff];
  return Uint8List.fromList(Hmac(sha256, secret).convert(input).bytes.sublist(0, length));
}
