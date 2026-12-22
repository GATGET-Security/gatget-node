import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'wg_config.dart';

/// A file that was picked for import, as the configurations inside it.
final class WgImportFile {
  const WgImportFile(this.name, this.text);

  /// Name without directory and extension: a suggestion for the profile.
  final String name;
  final String text;

  @override
  String toString() => 'WgImportFile(<redacted>)';
}

enum WgArchiveError { damaged, unsupported, tooLarge, empty }

final class WgArchiveException implements Exception {
  const WgArchiveException(this.error);
  final WgArchiveError error;

  @override
  String toString() => 'WgArchiveException(${error.name})';
}

/// Limits for imports. A configuration is a few hundred bytes long.
abstract final class WgImportLimits {
  static const file = 1024 * 1024;
  static const config = 64 * 1024;
  static const configs = 50;
  static const entries = 1000;
}

/// Reads the configurations of a picked file: a single `.conf`, or a ZIP
/// archive as other WireGuard apps export it.
///
/// Everything happens in memory. Names of archive entries are only used as
/// suggestions, nothing is written to disk, and sizes are checked while
/// unpacking instead of trusting the archive.
List<WgImportFile> readImportFile(String name, Uint8List bytes) {
  if (bytes.length > WgImportLimits.file) throw const WgArchiveException(WgArchiveError.tooLarge);
  if (bytes.length >= 4 && bytes[0] == 0x50 && bytes[1] == 0x4b && bytes[2] <= 5) return _readZip(bytes);
  return [WgImportFile(_baseName(name), _text(bytes))];
}

String _text(List<int> bytes) {
  if (bytes.length > WgImportLimits.config) throw const WgConfigException(WgError.tooLarge);
  try {
    return utf8.decode(bytes);
  } on FormatException {
    throw const WgConfigException(WgError.notAConfig);
  }
}

String _baseName(String path) {
  final file = path.split(RegExp(r'[/\\]')).last;
  final dot = file.lastIndexOf('.');
  final base = dot > 0 ? file.substring(0, dot) : file;
  // No control characters, and nothing that reverses the text around it.
  final clean = base.replaceAll(RegExp('[\u0000-\u001f\u007f\u200b-\u200f\u202a-\u202e\u2060-\u2069]'), '').trim();
  return clean.length > 40 ? clean.substring(0, 40) : clean;
}

List<WgImportFile> _readZip(Uint8List bytes) {
  Never damaged() => throw const WgArchiveException(WgArchiveError.damaged);
  Never unsupported() => throw const WgArchiveException(WgArchiveError.unsupported);
  final data = ByteData.sublistView(bytes);
  int u16(int at) => at + 2 <= bytes.length ? data.getUint16(at, Endian.little) : damaged();
  int u32(int at) => at + 4 <= bytes.length ? data.getUint32(at, Endian.little) : damaged();

  // End of the central directory: the last 22 bytes plus a comment.
  var end = bytes.length - 22;
  final lowest = end - 0xffff < 0 ? 0 : end - 0xffff;
  while (end >= lowest && u32(end) != 0x06054b50) {
    end--;
  }
  if (end < lowest) damaged();
  final count = u16(end + 10);
  var at = u32(end + 16);
  if (count == 0xffff || at == 0xffffffff) unsupported();
  if (count > WgImportLimits.entries) throw const WgArchiveException(WgArchiveError.tooLarge);

  final result = <WgImportFile>[];
  for (var i = 0; i < count; i++) {
    if (u32(at) != 0x02014b50) damaged();
    final flags = u16(at + 8), method = u16(at + 10), crc = u32(at + 16);
    final packed = u32(at + 20), size = u32(at + 24);
    final nameLength = u16(at + 28), extra = u16(at + 30), comment = u16(at + 32);
    final local = u32(at + 42);
    final nameAt = at + 46;
    if (nameAt + nameLength > bytes.length) damaged();
    final name = utf8.decode(bytes.sublist(nameAt, nameAt + nameLength), allowMalformed: true);
    at = nameAt + nameLength + extra + comment;
    if (!name.toLowerCase().endsWith('.conf') || name.startsWith('__MACOSX/')) continue;
    // Encrypted entries; ZIP64 sizes.
    if (flags & 0x41 != 0 || packed == 0xffffffff || size == 0xffffffff) unsupported();
    if (size > WgImportLimits.config || result.length >= WgImportLimits.configs) {
      throw const WgArchiveException(WgArchiveError.tooLarge);
    }
    if (u32(local) != 0x04034b50) damaged();
    final start = local + 30 + u16(local + 26) + u16(local + 28);
    if (start + packed > bytes.length) damaged();
    final raw = Uint8List.sublistView(bytes, start, start + packed);
    final content = switch (method) {
      0 => raw,
      8 => _inflate(raw, size),
      _ => unsupported(),
    };
    if (content.length != size || _crc32(content) != crc) damaged();
    result.add(WgImportFile(_baseName(name), _text(content)));
  }
  if (result.isEmpty) throw const WgArchiveException(WgArchiveError.empty);
  return result;
}

/// Unpacks at most [size] bytes, however large the content claims to be.
Uint8List _inflate(Uint8List packed, int size) {
  final out = BytesBuilder(copy: false);
  try {
    final filter = RawZLibFilter.inflateFilter(raw: true);
    for (var i = 0; i < packed.length; i += 1024) {
      filter.process(packed, i, i + 1024 < packed.length ? i + 1024 : packed.length);
      while (true) {
        final chunk = filter.processed(flush: false);
        if (chunk == null) break;
        out.add(chunk);
        if (out.length > size) throw const WgArchiveException(WgArchiveError.damaged);
      }
    }
    while (true) {
      final chunk = filter.processed(end: true);
      if (chunk == null) break;
      out.add(chunk);
      if (out.length > size) throw const WgArchiveException(WgArchiveError.damaged);
    }
  } on FormatException {
    throw const WgArchiveException(WgArchiveError.damaged);
  }
  return out.takeBytes();
}

int _crc32(List<int> data) {
  var crc = 0xffffffff;
  for (final b in data) {
    crc ^= b;
    for (var k = 0; k < 8; k++) {
      crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xedb88320 : crc >> 1;
    }
  }
  return crc ^ 0xffffffff;
}
