import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'byte_reader.dart';
import 'vnc_auth.dart';
import 'zrle.dart';

/// The server refused the sign-in to the console.
final class VncAuthException implements Exception {
  const VncAuthException();
  @override
  String toString() => 'VncAuthException';
}

/// Screen, keyboard and mouse of a VM over the RFB protocol (RFC 6143), as
/// QEMU speaks it behind Proxmox's `vncwebsocket`.
///
/// The server is trusted with the content of the picture, not with sizes:
/// every length is checked before memory is used for it.
final class RfbClient {
  RfbClient(Stream<List<int>> input, this._send, {required this.password}) : _in = ByteReader(input) {
    done = _run().whenComplete(() {
      _closed = true;
      _frame?.complete();
      _frame = null;
    });
    // Whoever is interested listens to [done] or [ready].
    done.ignore();
    _ready.future.ignore();
  }

  static const _maxSide = 8192, _maxPixels = 5120 * 2160;

  /// Work in pixels: after this much the rest of the app gets its turn, and
  /// more in one update is no picture any more.
  static const _slice = 2 * 1024 * 1024, _maxWork = 16 * _maxPixels;
  static const _raw = 0, _copyRect = 1, _zrle = 16, _desktopSize = -223, _lastRect = -224, _extendedKeys = -258;

  final ByteReader _in;
  final void Function(List<int> bytes) _send;
  final String password;
  final _zrleDecoder = ZrleDecoder();
  final _ready = Completer<void>();
  bool _closed = false, _scancodes = false;
  Completer<void>? _frame;
  int _buttons = 0, _work = 0, _sinceBreak = 0;

  /// Reading what is already here never leaves the microtask queue, so
  /// without breaks a flood would freeze the app.
  Future<void> _spend(int pixels) async {
    if ((_work += pixels) > _maxWork) throw const VncProtocolException('endless update');
    if ((_sinceBreak += pixels) < _slice) return;
    _sinceBreak = 0;
    await Future<void>.delayed(Duration.zero);
  }

  late Framebuffer screen;
  String name = '';

  /// Increases with every change of the picture.
  int revision = 0;

  /// The picture has a size and may be drawn.
  Future<void> get ready => _ready.future;

  /// Ends with the connection; an error says why.
  late final Future<void> done;
  bool get closed => _closed;

  Future<void> _run() async {
    try {
      await _handshake();
      _ready.complete();
      while (true) {
        await _message();
      }
    } on Object catch (e) {
      if (!_ready.isCompleted) _ready.completeError(e);
      if (e is! VncClosedException) rethrow;
    } finally {
      await _in.cancel();
    }
  }

  Future<void> _handshake() async {
    final version = ascii.decode(await _in.read(12), allowInvalid: true);
    final minor = RegExp(r'^RFB 003\.(\d{3})\n$').firstMatch(version)?[1];
    if (minor == null || int.parse(minor) < 8) {
      throw const VncProtocolException('unknown version');
    }
    _send(ascii.encode('RFB 003.008\n'));
    final count = await _in.u8();
    if (count == 0) throw const VncAuthException();
    final types = await _in.read(count);
    if (types.contains(2)) {
      _send([2]);
      _send(vncResponse(await _in.read(16), password));
    } else if (types.contains(1)) {
      _send([1]);
    } else {
      throw const VncProtocolException('unknown sign-in');
    }
    if (await _in.u32() != 0) throw const VncAuthException();
    _send([1]); // Others may watch as well.
    final w = await _in.u16(), h = await _in.u16();
    _resize(w, h);
    await _in.skip(16);
    final length = await _in.u32();
    if (length > 4096) throw const VncProtocolException('name too long');
    name = utf8.decode(await _in.read(length), allowMalformed: true);
    // 32 bits, 24 used, little-endian; red first.
    _send([0, 0, 0, 0, 32, 24, 0, 1, 0, 255, 0, 255, 0, 255, 0, 8, 16, 0, 0, 0]);
    final encodings = [_zrle, _copyRect, _raw, _desktopSize, _lastRect, _extendedKeys];
    final b = ByteData(4 + encodings.length * 4)
      ..setUint8(0, 2)
      ..setUint16(2, encodings.length);
    for (final (i, e) in encodings.indexed) {
      b.setInt32(4 + i * 4, e);
    }
    _send(b.buffer.asUint8List());
  }

  void _resize(int w, int h) {
    if (w == 0 || h == 0 || w > _maxSide || h > _maxSide || w * h > _maxPixels) {
      throw const VncProtocolException('unusable screen size');
    }
    screen = Framebuffer(w, h);
  }

  Future<void> _message() async {
    final type = await _in.u8();
    _work = 0;
    await _spend(1024);
    switch (type) {
      case 0:
        await _in.skip(1);
        await _update(await _in.u16());
        revision++;
        _frame?.complete();
        _frame = null;
      case 1:
        await _in.skip(3);
        await _in.skip(await _in.u16() * 6);
      case 2: // Bell.
        break;
      case 3:
        // The clipboard of the VM is not taken over: nobody asked for it.
        await _in.skip(3);
        final length = await _in.u32();
        if (length > 16 * 1024 * 1024) throw const VncProtocolException('text too long');
        await _in.skip(length);
      default:
        throw const VncProtocolException('unknown message');
    }
  }

  Future<void> _update(int rects) async {
    for (var i = 0; i < rects; i++) {
      final head = ByteData.sublistView(await _in.read(12));
      final x = head.getUint16(0), y = head.getUint16(2), w = head.getUint16(4), h = head.getUint16(6);
      final encoding = head.getInt32(8);
      await _spend(encoding == _extendedKeys || encoding == _lastRect ? 1024 : 1024 + (w + 64) * h);
      switch (encoding) {
        case _lastRect:
          return;
        case _desktopSize:
          _resize(w, h);
        case _extendedKeys:
          _scancodes = true;
        case _raw:
          screen.checkRect(x, y, w, h);
          // Row by row: a large picture needs no second copy at once.
          for (var row = 0; row < h; row++) {
            screen.putRaw(x, y + row, w, 1, await _in.read(w * 4));
          }
        case _copyRect:
          final from = ByteData.sublistView(await _in.read(4));
          final fx = from.getUint16(0), fy = from.getUint16(2);
          screen
            ..checkRect(x, y, w, h)
            ..checkRect(fx, fy, w, h)
            ..copy(fx, fy, x, y, w, h);
        case _zrle:
          screen.checkRect(x, y, w, h);
          final length = await _in.u32();
          if (length > w * h * 4 + 65536) throw const VncProtocolException('too much data');
          _zrleDecoder.decode(screen, x, y, w, h, await _in.read(length));
        default:
          throw const VncProtocolException('unknown encoding');
      }
    }
  }

  /// Asks for the next picture and completes when it is there. With
  /// [changes], the server waits until there is something new.
  Future<void> nextFrame({bool changes = true}) {
    if (_closed) return Future.value();
    final pending = _frame ??= Completer<void>();
    final b = ByteData(10)
      ..setUint8(0, 3)
      ..setUint8(1, changes ? 1 : 0)
      ..setUint16(6, screen.width)
      ..setUint16(8, screen.height);
    _write(b.buffer.asUint8List());
    return pending.future;
  }

  void _write(List<int> bytes) {
    if (!_closed && _ready.isCompleted) _send(bytes);
  }

  /// A key goes down or up. [scancode] is the position on a PC keyboard
  /// (set 1, with 0x80 for the extended keys); the keyboard layout of the VM
  /// decides what it means. [keysym] is for servers that do not know those.
  void key({required int scancode, int keysym = 0, required bool down}) {
    if (_scancodes && scancode != 0) {
      final b = ByteData(12)
        ..setUint8(0, 255)
        ..setUint16(2, down ? 1 : 0)
        ..setUint32(4, keysym)
        ..setUint32(8, scancode);
      return _write(b.buffer.asUint8List());
    }
    if (keysym == 0) return;
    final b = ByteData(8)
      ..setUint8(0, 4)
      ..setUint8(1, down ? 1 : 0)
      ..setUint32(4, keysym);
    _write(b.buffer.asUint8List());
  }

  /// Bit 0: left, 1: middle, 2: right, 3 and 4: wheel up and down.
  void pointer(int x, int y, {int? buttons}) {
    _buttons = buttons ?? _buttons;
    final b = ByteData(6)
      ..setUint8(0, 5)
      ..setUint8(1, _buttons)
      ..setUint16(2, x.clamp(0, screen.width - 1))
      ..setUint16(4, y.clamp(0, screen.height - 1));
    _write(b.buffer.asUint8List());
  }

  Future<void> close() => _in.cancel();
}
