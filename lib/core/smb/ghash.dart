import 'dart:typed_data';

/// The checksum of GCM (NIST SP 800-38D) with a table for every place of a
/// byte: sixteen looks per block and no shifting. The 64 KiB per key are
/// made once per session.
final class Ghash {
  Ghash(Uint8List h) : _table = _build(h);

  final Uint64List _table;

  static Uint64List _build(Uint8List h) {
    // H · x^n for every bit of a block, from the first one on.
    final data = ByteData.sublistView(h);
    var high = data.getUint64(0), low = data.getUint64(8);
    final flip = ByteData(8);
    int turned(int v) {
      flip.setUint64(0, v);
      return flip.getUint64(0, Endian.little);
    }

    final table = Uint64List(16 * 256 * 2);
    for (var place = 0; place < 16; place++) {
      final base = place * 512;
      for (var bit = 0x80; bit > 0; bit >>= 1) {
        table[base + 2 * bit] = turned(high);
        table[base + 2 * bit + 1] = turned(low);
        final carry = low & 1;
        low = low >>> 1 | high << 63;
        high = high >>> 1 ^ (carry == 0 ? 0 : 0xe1 << 56);
      }
      for (var bit = 2; bit < 256; bit <<= 1) {
        for (var rest = 1; rest < bit; rest++) {
          table[base + 2 * (bit + rest)] = table[base + 2 * bit] ^ table[base + 2 * rest];
          table[base + 2 * (bit + rest) + 1] = table[base + 2 * bit + 1] ^ table[base + 2 * rest + 1];
        }
      }
    }
    return table;
  }

  /// Takes [start] to [end] into [state]; what is missing to a whole block
  /// at the end counts as zeros.
  void add(Uint64List state, Uint8List bytes, int start, int end) {
    final t = _table;
    final data = ByteData.sublistView(bytes);
    var x = state[0], y = state[1];
    final whole = start + (end - start & ~15);
    for (var at = start; at < end; at += 16) {
      if (at < whole) {
        x ^= data.getUint64(at, Endian.little);
        y ^= data.getUint64(at + 8, Endian.little);
      } else {
        final rest = Uint8List(16)..setRange(0, end - at, bytes, at);
        final last = ByteData.sublistView(rest);
        x ^= last.getUint64(0, Endian.little);
        y ^= last.getUint64(8, Endian.little);
      }
      final a = (x & 0xff) << 1, b = (x >>> 7 & 0x1fe) + 512, c = (x >>> 15 & 0x1fe) + 1024;
      final d = (x >>> 23 & 0x1fe) + 1536, e = (x >>> 31 & 0x1fe) + 2048, f = (x >>> 39 & 0x1fe) + 2560;
      final g = (x >>> 47 & 0x1fe) + 3072, h = (x >>> 55 & 0x1fe) + 3584;
      final i = ((y & 0xff) << 1) + 4096, j = (y >>> 7 & 0x1fe) + 4608, k = (y >>> 15 & 0x1fe) + 5120;
      final l = (y >>> 23 & 0x1fe) + 5632, m = (y >>> 31 & 0x1fe) + 6144, n = (y >>> 39 & 0x1fe) + 6656;
      final o = (y >>> 47 & 0x1fe) + 7168, p = (y >>> 55 & 0x1fe) + 7680;
      x = t[a] ^ t[b] ^ t[c] ^ t[d] ^ t[e] ^ t[f] ^ t[g] ^ t[h] ^ t[i] ^ t[j] ^ t[k] ^ t[l] ^ t[m] ^ t[n] ^ t[o] ^ t[p];
      y =
          t[a + 1] ^
          t[b + 1] ^
          t[c + 1] ^
          t[d + 1] ^
          t[e + 1] ^
          t[f + 1] ^
          t[g + 1] ^
          t[h + 1] ^
          t[i + 1] ^
          t[j + 1] ^
          t[k + 1] ^
          t[l + 1] ^
          t[m + 1] ^
          t[n + 1] ^
          t[o + 1] ^
          t[p + 1];
    }
    state[0] = x;
    state[1] = y;
  }
}
