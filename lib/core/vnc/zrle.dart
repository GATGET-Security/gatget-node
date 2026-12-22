import 'dart:io';
import 'dart:typed_data';

/// The server sent something that is no valid picture.
final class VncProtocolException implements Exception {
  const VncProtocolException(this.what);
  final String what;
  @override
  String toString() => 'VncProtocolException($what)';
}

/// Four bytes per pixel: red, green, blue, opaque.
final class Framebuffer {
  Framebuffer(this.width, this.height) : pixels = Uint8List(width * height * 4) {
    for (var i = 3; i < pixels.length; i += 4) {
      pixels[i] = 255;
    }
  }

  final int width, height;
  final Uint8List pixels;

  void checkRect(int x, int y, int w, int h) {
    if (x + w > width || y + h > height) throw const VncProtocolException('rectangle outside of the screen');
  }

  /// Rows of four-byte pixels; the last byte is unused.
  void putRaw(int x, int y, int w, int h, Uint8List data) {
    for (var row = 0; row < h; row++) {
      final to = ((y + row) * width + x) * 4, from = row * w * 4;
      pixels.setRange(to, to + w * 4, data, from);
      for (var i = to + 3; i < to + w * 4; i += 4) {
        pixels[i] = 255;
      }
    }
  }

  void copy(int fromX, int fromY, int x, int y, int w, int h) {
    // Rows may overlap: start at the side that is not needed any more.
    for (var i = 0; i < h; i++) {
      final row = fromY < y ? h - 1 - i : i;
      final to = ((y + row) * width + x) * 4, from = ((fromY + row) * width + fromX) * 4;
      pixels.setRange(to, to + w * 4, pixels, from);
    }
  }
}

/// Encoding 16 (RFC 6143, 7.7.6): zlib-compressed tiles of 64 × 64 pixels.
/// One compressed stream runs through the whole connection.
final class ZrleDecoder {
  RawZLibFilter _inflate = RawZLibFilter.inflateFilter();

  Uint8List _unpack(Uint8List data, int limit) {
    final out = BytesBuilder(copy: false);
    try {
      _inflate.process(data, 0, data.length);
      while (true) {
        final chunk = _inflate.processed(flush: true);
        if (chunk == null || chunk.isEmpty) break;
        out.add(chunk);
        if (out.length > limit) throw const VncProtocolException('too much data');
      }
    } on FormatException {
      throw const VncProtocolException('damaged data');
    }
    return out.takeBytes();
  }

  void decode(Framebuffer fb, int x, int y, int w, int h, Uint8List data) {
    // Never more than raw pixels, a full palette and one byte per tile.
    final tiles = ((w + 63) ~/ 64) * ((h + 63) ~/ 64);
    final d = _Tiles(_unpack(data, w * h * 4 + tiles * 400), fb);
    for (var ty = 0; ty < h; ty += 64) {
      for (var tx = 0; tx < w; tx += 64) {
        d.tile(x + tx, y + ty, w - tx < 64 ? w - tx : 64, h - ty < 64 ? h - ty : 64);
      }
    }
  }

  void reset() => _inflate = RawZLibFilter.inflateFilter();
}

final class _Tiles {
  _Tiles(this.d, this.fb);
  final Uint8List d;
  final Framebuffer fb;
  int at = 0;
  final _palette = Uint8List(127 * 3);

  Never _damaged() => throw const VncProtocolException('damaged tile');
  int _byte() => at < d.length ? d[at++] : _damaged();

  int _run() {
    var n = 1;
    while (true) {
      final b = _byte();
      n += b;
      if (b != 255) return n;
    }
  }

  void tile(int x, int y, int w, int h) {
    final kind = _byte();
    final px = fb.pixels, stride = fb.width * 4;
    if (kind == 0) {
      if (at + w * h * 3 > d.length) _damaged();
      for (var row = 0; row < h; row++) {
        var to = (y + row) * stride + x * 4;
        for (var i = 0; i < w; i++, to += 4) {
          px[to] = d[at++];
          px[to + 1] = d[at++];
          px[to + 2] = d[at++];
        }
      }
      return;
    }
    if (kind == 128) {
      final total = w * h;
      for (var n = 0; n < total;) {
        if (at + 3 > d.length) _damaged();
        final r = d[at], g = d[at + 1], b = d[at + 2];
        at += 3;
        final run = _run();
        if (n + run > total) _damaged();
        _fill(x, y, w, n, run, r, g, b);
        n += run;
      }
      return;
    }
    final size = kind & 127;
    if (kind == 129 || (kind > 16 && kind < 128)) _damaged();
    if (at + size * 3 > d.length) _damaged();
    _palette.setRange(0, size * 3, d, at);
    at += size * 3;
    void run(int n, int length, int index) {
      if (index >= size) _damaged();
      _fill(x, y, w, n, length, _palette[index * 3], _palette[index * 3 + 1], _palette[index * 3 + 2]);
    }

    if (kind == 1) return run(0, w * h, 0);
    if (kind < 128) {
      final bits = size <= 2 ? 1 : (size <= 4 ? 2 : 4), mask = (1 << bits) - 1;
      for (var row = 0; row < h; row++) {
        var left = 0, byte = 0;
        for (var i = 0; i < w; i++) {
          if (left == 0) {
            byte = _byte();
            left = 8;
          }
          left -= bits;
          run(row * w + i, 1, byte >> left & mask);
        }
      }
      return;
    }
    final total = w * h;
    for (var n = 0; n < total;) {
      final index = _byte();
      final length = index < 128 ? 1 : _run();
      if (n + length > total) _damaged();
      run(n, length, index & 127);
      n += length;
    }
  }

  /// [length] pixels from the [n]th of the tile, row by row.
  void _fill(int x, int y, int w, int n, int length, int r, int g, int b) {
    final px = fb.pixels;
    var column = n % w;
    var to = ((y + n ~/ w) * fb.width + x + column) * 4;
    final next = (fb.width - w) * 4;
    for (var i = 0; i < length; i++) {
      px[to] = r;
      px[to + 1] = g;
      px[to + 2] = b;
      to += 4;
      if (++column == w) {
        column = 0;
        to += next;
      }
    }
  }
}
