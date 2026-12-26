import 'dart:typed_data';

/// AES for whole messages: only the direction that encrypts, which is all
/// that CTR, GCM, CCM and CMAC need.
///
/// The engines of `pointycastle` work block by block through several calls
/// and reach a few megabytes per second. This one keeps the state in local
/// variables for the length of a message. It uses tables, so its timing
/// depends on the key as far as somebody on the same processor can measure
/// it, like the one of `pointycastle`.
final class Aes {
  Aes(Uint8List key) : _keys = _expand(key);

  final Uint32List _keys;

  static final _sbox = _makeSbox();
  static final _tables = _makeTables();

  static Uint8List _makeSbox() {
    final box = Uint8List(256);
    var p = 1, q = 1;
    do {
      p = p ^ (p << 1) & 0xff ^ (p & 0x80 != 0 ? 0x1b : 0);
      q ^= q << 1;
      q ^= q << 2;
      q ^= q << 4;
      q &= 0xff;
      if (q & 0x80 != 0) q ^= 0x09;
      int rotated(int n) => (q << n | q >> (8 - n)) & 0xff;
      box[p] = q ^ rotated(1) ^ rotated(2) ^ rotated(3) ^ rotated(4) ^ 0x63;
    } while (p != 1);
    box[0] = 0x63;
    return box;
  }

  /// SubBytes, ShiftRows and MixColumns in one look, for words that were
  /// read with the lowest byte first.
  static List<Uint32List> _makeTables() {
    final out = List.generate(4, (_) => Uint32List(256));
    for (var i = 0; i < 256; i++) {
      final s = _sbox[i];
      final s2 = (s << 1 ^ (s & 0x80 != 0 ? 0x11b : 0)) & 0xff;
      final w = s2 | s << 8 | s << 16 | (s2 ^ s) << 24;
      for (var t = 0; t < 4; t++) {
        final turn = 8 * t;
        out[t][i] = turn == 0 ? w : (w << turn | w >> (32 - turn)) & 0xffffffff;
      }
    }
    return out;
  }

  static int _substitute(int w) =>
      _sbox[w & 0xff] | _sbox[w >> 8 & 0xff] << 8 | _sbox[w >> 16 & 0xff] << 16 | _sbox[w >> 24] << 24;

  static Uint32List _expand(Uint8List key) {
    final n = key.length ~/ 4;
    if (key.length != 16 && key.length != 32) throw ArgumentError('AES key length');
    final data = ByteData.sublistView(key);
    final out = Uint32List(4 * (n + 7));
    var constant = 1;
    for (var i = 0; i < out.length; i++) {
      if (i < n) {
        out[i] = data.getUint32(4 * i, Endian.little);
        continue;
      }
      var w = out[i - 1];
      if (i % n == 0) {
        w = _substitute((w >> 8 | w << 24) & 0xffffffff) ^ constant;
        constant = constant << 1 ^ (constant & 0x80 != 0 ? 0x11b : 0);
      } else if (n == 8 && i % n == 4) {
        w = _substitute(w);
      }
      out[i] = out[i - n] ^ w;
    }
    return out;
  }

  /// Encrypts the block at [at] in place.
  void block(ByteData data, int at) {
    final state = Uint32List(4);
    mac(state, data, at, at + 16);
    for (var i = 0; i < 4; i++) {
      data.setUint32(at + 4 * i, state[i], Endian.little);
    }
  }

  /// CBC-MAC: takes whole blocks from [start] to [end] into [state].
  void mac(Uint32List state, ByteData data, int start, int end) {
    final keys = _keys, sbox = _sbox;
    final [t0, t1, t2, t3] = _tables;
    final last = keys.length - 4;
    var s0 = state[0], s1 = state[1], s2 = state[2], s3 = state[3];
    for (var at = start; at < end; at += 16) {
      s0 ^= data.getUint32(at, Endian.little) ^ keys[0];
      s1 ^= data.getUint32(at + 4, Endian.little) ^ keys[1];
      s2 ^= data.getUint32(at + 8, Endian.little) ^ keys[2];
      s3 ^= data.getUint32(at + 12, Endian.little) ^ keys[3];
      for (var k = 4; k < last; k += 4) {
        final a = t0[s0 & 0xff] ^ t1[s1 >> 8 & 0xff] ^ t2[s2 >> 16 & 0xff] ^ t3[s3 >> 24] ^ keys[k];
        final b = t0[s1 & 0xff] ^ t1[s2 >> 8 & 0xff] ^ t2[s3 >> 16 & 0xff] ^ t3[s0 >> 24] ^ keys[k + 1];
        final c = t0[s2 & 0xff] ^ t1[s3 >> 8 & 0xff] ^ t2[s0 >> 16 & 0xff] ^ t3[s1 >> 24] ^ keys[k + 2];
        s3 = t0[s3 & 0xff] ^ t1[s0 >> 8 & 0xff] ^ t2[s1 >> 16 & 0xff] ^ t3[s2 >> 24] ^ keys[k + 3];
        s0 = a;
        s1 = b;
        s2 = c;
      }
      final a = sbox[s0 & 0xff] | sbox[s1 >> 8 & 0xff] << 8 | sbox[s2 >> 16 & 0xff] << 16 | sbox[s3 >> 24] << 24;
      final b = sbox[s1 & 0xff] | sbox[s2 >> 8 & 0xff] << 8 | sbox[s3 >> 16 & 0xff] << 16 | sbox[s0 >> 24] << 24;
      final c = sbox[s2 & 0xff] | sbox[s3 >> 8 & 0xff] << 8 | sbox[s0 >> 16 & 0xff] << 16 | sbox[s1 >> 24] << 24;
      final d = sbox[s3 & 0xff] | sbox[s0 >> 8 & 0xff] << 8 | sbox[s1 >> 16 & 0xff] << 16 | sbox[s2 >> 24] << 24;
      s0 = a ^ keys[last];
      s1 = b ^ keys[last + 1];
      s2 = c ^ keys[last + 2];
      s3 = d ^ keys[last + 3];
    }
    state[0] = s0;
    state[1] = s1;
    state[2] = s2;
    state[3] = s3;
  }

  /// CTR in place from [start] to [end]. [counter] is the first counter
  /// block; its last four bytes count, the highest first. Returns the number
  /// for the next block.
  int ctr(ByteData counter, int number, Uint8List bytes, int start, int end) {
    final data = ByteData.sublistView(bytes);
    final keys = _keys, sbox = _sbox;
    final [t0, t1, t2, t3] = _tables;
    final last = keys.length - 4;
    final i0 = counter.getUint32(0, Endian.little) ^ keys[0];
    final i1 = counter.getUint32(4, Endian.little) ^ keys[1];
    final i2 = counter.getUint32(8, Endian.little) ^ keys[2];
    final k3 = keys[3];
    for (var at = start; at < end; at += 16) {
      var s0 = i0, s1 = i1, s2 = i2;
      var s3 = (number >> 24 & 0xff | number >> 8 & 0xff00 | (number & 0xff00) << 8 | (number & 0xff) << 24) ^ k3;
      number++;
      for (var k = 4; k < last; k += 4) {
        final a = t0[s0 & 0xff] ^ t1[s1 >> 8 & 0xff] ^ t2[s2 >> 16 & 0xff] ^ t3[s3 >> 24] ^ keys[k];
        final b = t0[s1 & 0xff] ^ t1[s2 >> 8 & 0xff] ^ t2[s3 >> 16 & 0xff] ^ t3[s0 >> 24] ^ keys[k + 1];
        final c = t0[s2 & 0xff] ^ t1[s3 >> 8 & 0xff] ^ t2[s0 >> 16 & 0xff] ^ t3[s1 >> 24] ^ keys[k + 2];
        s3 = t0[s3 & 0xff] ^ t1[s0 >> 8 & 0xff] ^ t2[s1 >> 16 & 0xff] ^ t3[s2 >> 24] ^ keys[k + 3];
        s0 = a;
        s1 = b;
        s2 = c;
      }
      final a =
          (sbox[s0 & 0xff] | sbox[s1 >> 8 & 0xff] << 8 | sbox[s2 >> 16 & 0xff] << 16 | sbox[s3 >> 24] << 24) ^
          keys[last];
      final b =
          (sbox[s1 & 0xff] | sbox[s2 >> 8 & 0xff] << 8 | sbox[s3 >> 16 & 0xff] << 16 | sbox[s0 >> 24] << 24) ^
          keys[last + 1];
      final c =
          (sbox[s2 & 0xff] | sbox[s3 >> 8 & 0xff] << 8 | sbox[s0 >> 16 & 0xff] << 16 | sbox[s1 >> 24] << 24) ^
          keys[last + 2];
      final d =
          (sbox[s3 & 0xff] | sbox[s0 >> 8 & 0xff] << 8 | sbox[s1 >> 16 & 0xff] << 16 | sbox[s2 >> 24] << 24) ^
          keys[last + 3];
      if (at + 16 <= end) {
        data.setUint32(at, data.getUint32(at, Endian.little) ^ a, Endian.little);
        data.setUint32(at + 4, data.getUint32(at + 4, Endian.little) ^ b, Endian.little);
        data.setUint32(at + 8, data.getUint32(at + 8, Endian.little) ^ c, Endian.little);
        data.setUint32(at + 12, data.getUint32(at + 12, Endian.little) ^ d, Endian.little);
      } else {
        final words = [a, b, c, d];
        for (var i = 0; at + i < end; i++) {
          bytes[at + i] ^= words[i >> 2] >> (8 * (i & 3)) & 0xff;
        }
      }
    }
    return number;
  }
}
