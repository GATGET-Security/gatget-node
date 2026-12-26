import 'dart:typed_data';

import 'smb_exception.dart';

/// Reads numbers and parts of an answer. Whatever a server claims about
/// lengths and places, nothing outside of what arrived is looked at.
final class ByteReader {
  ByteReader(this.bytes) : _data = ByteData.sublistView(bytes);

  final Uint8List bytes;
  final ByteData _data;

  int get length => bytes.length;

  void _check(int at, int size) {
    if (at < 0 || size < 0 || size > bytes.length || at > bytes.length - size) {
      throw const SmbException.protocol('answer too short');
    }
  }

  int u8(int at) {
    _check(at, 1);
    return bytes[at];
  }

  int u16(int at) {
    _check(at, 2);
    return _data.getUint16(at, Endian.little);
  }

  int u32(int at) {
    _check(at, 4);
    return _data.getUint32(at, Endian.little);
  }

  /// All 64 bits: numbers above 2^63 are negative.
  int u64(int at) {
    _check(at, 8);
    return _data.getInt64(at, Endian.little);
  }

  /// A size or a position, which cannot be negative.
  int size64(int at) {
    final v = u64(at);
    if (v < 0) throw const SmbException.protocol('size out of range');
    return v;
  }

  Uint8List slice(int at, int size) {
    _check(at, size);
    return Uint8List.sublistView(bytes, at, at + size);
  }

  String text(int at, int size) => decodeUtf16(slice(at, size));
}

/// Puts a request together.
final class ByteWriter {
  final _out = BytesBuilder();

  int get length => _out.length;

  void u8(int v) => _out.addByte(v & 0xff);

  void u16(int v) {
    u8(v);
    u8(v >> 8);
  }

  void u32(int v) {
    u16(v);
    u16(v >> 16);
  }

  void u64(int v) {
    u32(v);
    u32(v >> 32);
  }

  void add(List<int> bytes) => _out.add(bytes);
  void zeros(int n) => _out.add(Uint8List(n));

  void align(int to) {
    if (length % to != 0) zeros(to - length % to);
  }

  Uint8List take() => _out.takeBytes();
}

Uint8List encodeUtf16(String text) {
  final out = Uint8List(2 * text.length);
  final data = ByteData.sublistView(out);
  for (var i = 0; i < text.length; i++) {
    data.setUint16(2 * i, text.codeUnitAt(i), Endian.little);
  }
  return out;
}

/// Windows allows halves of a character in names. No text can hold them, so
/// they become U+FFFD: the name is known to be unreadable then, instead of
/// looking right and leading to nothing.
String decodeUtf16(Uint8List bytes) {
  if (bytes.length.isOdd) throw const SmbException.protocol('odd length of a text');
  final data = ByteData.sublistView(bytes);
  final units = Uint16List(bytes.length ~/ 2);
  for (var i = 0; i < units.length; i++) {
    units[i] = data.getUint16(2 * i, Endian.little);
  }
  bool isHigh(int i) => i >= 0 && i < units.length && units[i] & 0xfc00 == 0xd800;
  bool isLow(int i) => i >= 0 && i < units.length && units[i] & 0xfc00 == 0xdc00;
  for (var i = 0; i < units.length; i++) {
    if (isHigh(i)) {
      if (isLow(i + 1)) {
        i++;
      } else {
        units[i] = 0xfffd;
      }
    } else if (isLow(i)) {
      units[i] = 0xfffd;
    }
  }
  return String.fromCharCodes(units);
}

/// Takes the same time wherever the difference is.
bool sameSecret(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  var difference = 0;
  for (var i = 0; i < a.length; i++) {
    difference |= a[i] ^ b[i];
  }
  return difference == 0;
}
