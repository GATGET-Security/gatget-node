// The sink is closed when the sum is asked for.
// ignore_for_file: close_sinks
import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'file_operations.dart';
import 'remote_fs.dart';
import 'text_file.dart';

/// The SHA-256 of what was sent, to compare it with what arrived.
final class ContentHash {
  ContentHash() {
    _in = sha256.startChunkedConversion(_out);
  }

  final _out = _Result();
  late final Sink<List<int>> _in;
  Uint8List? _sum;

  void add(Uint8List chunk) => _in.add(chunk);

  /// Adds the first [length] bytes, which an interrupted attempt sent: read
  /// again, so that the sum is about all of the file as it is now.
  Future<void> addStart(Stream<Uint8List> Function(int offset) open, int length, CancelToken? cancel) async {
    if (length == 0) return;
    var left = length;
    await for (final chunk in open(0)) {
      cancel?.check();
      final part = chunk.length <= left ? chunk : Uint8List.sublistView(chunk, 0, left);
      add(part);
      left -= part.length;
      if (left == 0) return;
    }
    throw const RemoteFsException(FileFailure.changed);
  }

  Uint8List get sum => _sum ??= () {
    _in.close();
    return Uint8List.fromList(_out.value!.bytes);
  }();

  String get hex => sum.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  bool matches(Uint8List content) => sameBytes(Uint8List.fromList(sha256.convert(content).bytes), sum);

  /// Reads the file [path] back and compares.
  Future<void> check(
    RemoteFs fs,
    String path,
    int length, {
    CancelToken? cancel,
    void Function(int bytes)? onProgress,
  }) async {
    final there = ContentHash();
    var read = 0;
    onProgress?.call(0);
    await for (final chunk in fs.read(path)) {
      cancel?.check();
      there.add(chunk);
      read += chunk.length;
      onProgress?.call(min(read, length));
    }
    if (read != length || !sameBytes(there.sum, sum)) {
      throw RemoteFsException(FileFailure.incomplete, path, different);
    }
  }

  /// Detail of [FileFailure.incomplete] when the content is not the same.
  static const different = 'different content';
}

final class _Result implements Sink<Digest> {
  Digest? value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}
