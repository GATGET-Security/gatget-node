import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';

/// The stream ended in the middle of something.
final class VncClosedException implements Exception {
  const VncClosedException();
  @override
  String toString() => 'VncClosedException';
}

/// Reads a byte stream in pieces of known size.
///
/// The stream pauses while more than [_enough] waits, so a fast server
/// cannot fill the memory.
final class ByteReader {
  ByteReader(Stream<List<int>> stream) {
    _subscription = stream.listen(_onData, onError: (Object _) => _onDone(), onDone: _onDone, cancelOnError: true);
  }

  static const _enough = 4 * 1024 * 1024;

  late final StreamSubscription<List<int>> _subscription;
  final _chunks = ListQueue<Uint8List>();
  int _first = 0, _available = 0;
  bool _done = false, _cancelled = false;
  Completer<void>? _waiting;

  void _onData(List<int> data) {
    if (data.isEmpty) return;
    _chunks.add(data is Uint8List ? data : Uint8List.fromList(data));
    _available += data.length;
    if (_available > _enough && !_subscription.isPaused) _subscription.pause();
    _wake();
  }

  void _onDone() {
    _done = true;
    _wake();
  }

  void _wake() {
    final w = _waiting;
    _waiting = null;
    w?.complete();
  }

  /// Exactly [n] bytes. One read at a time.
  Future<Uint8List> read(int n) async {
    final out = Uint8List(n);
    var at = 0;
    while (true) {
      if (_cancelled) throw const VncClosedException();
      // Taken over as it comes: many small pieces must not pile up.
      while (at < n && _chunks.isNotEmpty) {
        final chunk = _chunks.first;
        final take = min(chunk.length - _first, n - at);
        out.setRange(at, at + take, chunk, _first);
        at += take;
        _first += take;
        _available -= take;
        if (_first == chunk.length) {
          _chunks.removeFirst();
          _first = 0;
        }
      }
      if (_available < _enough && _subscription.isPaused && !_done) _subscription.resume();
      if (at == n) return out;
      if (_done) throw const VncClosedException();
      await (_waiting = Completer<void>()).future;
    }
  }

  Future<int> u8() async => (await read(1))[0];
  Future<int> u16() async => ByteData.sublistView(await read(2)).getUint16(0);
  Future<int> u32() async => ByteData.sublistView(await read(4)).getUint32(0);

  Future<void> skip(int n) async {
    for (var left = n; left > 0; left -= 65536) {
      await read(left < 65536 ? left : 65536);
    }
  }

  /// Nothing is read any more, not even what is already here.
  Future<void> cancel() {
    _cancelled = true;
    _onDone();
    return _subscription.cancel();
  }
}
