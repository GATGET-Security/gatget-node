import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:gatget_node/core/vnc/vnc.dart';
import 'package:gatget_node/core/vnc/vnc_auth.dart';

/// A VM screen that speaks RFB like QEMU, in memory.
final class FakeRfb {
  FakeRfb({this.width = 200, this.height = 100, this.password = 'letmein!', this.extendedKeys = true, this.typed});

  int width, height;
  final String password;
  final bool extendedKeys;

  /// What the client uses, if not the right one.
  final String? typed;
  final _toClient = StreamController<List<int>>();
  final _received = BytesBuilder();
  final _zlib = RawZLibFilter.deflateFilter();
  final _challenge = Uint8List.fromList([for (var i = 0; i < 16; i++) Random().nextInt(256)]);
  int _stage = 0;

  /// (scancode or keysym, down)
  final keys = <(int, bool)>[];

  /// (x, y, buttons)
  final pointers = <(int, int, int)>[];
  int requests = 0;
  bool closed = false;

  late final RfbClient client = _connect();

  RfbClient _connect() {
    _toClient.onCancel = () => closed = true;
    send('RFB 003.008\n'.codeUnits);
    return RfbClient(_toClient.stream, _onBytes, password: typed ?? password);
  }

  /// Behind a WebSocket, for a client elsewhere.
  Future<void> serve(Stream<dynamic> input, void Function(List<int>) output) async {
    _toClient.stream.listen(output);
    send('RFB 003.008\n'.codeUnits);
    await for (final bytes in input) {
      if (bytes is List<int>) _onBytes(bytes);
    }
    closed = true;
  }

  /// In small pieces, as a network delivers them.
  void send(List<int> bytes, {int chunk = 7}) {
    for (var i = 0; i < bytes.length; i += chunk) {
      _toClient.add(bytes.sublist(i, min(i + chunk, bytes.length)));
    }
  }

  void drop() => unawaited(_toClient.close());

  static List<int> u16(int v) => [v >> 8 & 255, v & 255];
  static List<int> u32(int v) => [...u16(v >> 16 & 0xffff), ...u16(v & 0xffff)];

  void _onBytes(List<int> bytes) {
    _received.add(bytes);
    while (_step()) {}
  }

  Uint8List? _take(int n) {
    if (_received.length < n) return null;
    final all = _received.takeBytes();
    _received.add(Uint8List.sublistView(all, n));
    return Uint8List.sublistView(all, 0, n);
  }

  bool _step() {
    switch (_stage) {
      case 0:
        if (_take(12) == null) return false;
        send([1, 2]);
      case 1:
        if (_take(1) == null) return false;
        send(_challenge);
      case 2:
        final answer = _take(16);
        if (answer == null) return false;
        final right = '${vncResponse(_challenge, password)}' == '$answer';
        send(u32(right ? 0 : 1));
      case 3:
        if (_take(1) == null) return false;
        send([...u16(width), ...u16(height), ...List.filled(16, 0), ...u32(2), ...'VM'.codeUnits]);
      default:
        return _message();
    }
    _stage++;
    return true;
  }

  bool _message() {
    if (_received.isEmpty) return false;
    final d = ByteData.sublistView(_received.toBytes());
    final size = switch (d.getUint8(0)) {
      0 => 20,
      2 => d.lengthInBytes < 4 ? 4 : 4 + d.getUint16(2) * 4,
      3 => 10,
      4 => 8,
      5 => 6,
      255 => 12,
      final t => throw StateError('unknown message $t'),
    };
    if (_take(size) == null) return false;
    switch (d.getUint8(0)) {
      case 3:
        requests++;
        // Everything at the first request, afterwards what the test sends.
        if (requests == 1) {
          update([if (extendedKeys) rect(0, 0, 0, 0, -258, const []), solid(0, 0, width, height, 10, 20, 30)]);
        }
      case 4:
        keys.add((d.getUint32(4), d.getUint8(1) == 1));
      case 5:
        pointers.add((d.getUint16(2), d.getUint16(4), d.getUint8(1)));
      case 255:
        keys.add((d.getUint32(8), d.getUint16(2) == 1));
    }
    return true;
  }

  void update(List<List<int>> rects) => send([0, 0, ...u16(rects.length), ...rects.expand((r) => r)], chunk: 1000);

  static List<int> rect(int x, int y, int w, int h, int encoding, List<int> data) => [
    ...u16(x),
    ...u16(y),
    ...u16(w),
    ...u16(h),
    ...u32(encoding & 0xffffffff),
    ...data,
  ];

  List<int> zrle(int x, int y, int w, int h, List<int> tiles) {
    _zlib.process(tiles, 0, tiles.length);
    final out = BytesBuilder();
    for (List<int>? c; (c = _zlib.processed(flush: true)) != null && c!.isNotEmpty;) {
      out.add(c);
    }
    return rect(x, y, w, h, 16, [...u32(out.length), ...out.takeBytes()]);
  }

  List<int> solid(int x, int y, int w, int h, int r, int g, int b) {
    final tiles = ((w + 63) ~/ 64) * ((h + 63) ~/ 64);
    return zrle(x, y, w, h, [
      for (var i = 0; i < tiles; i++) ...[1, r, g, b],
    ]);
  }
}
