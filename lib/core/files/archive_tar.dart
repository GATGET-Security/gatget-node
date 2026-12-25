import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'archive.dart';
import 'file_operations.dart';
import 'remote_path.dart';

/// Unpacks a gzip or deflate stream, piece by piece: a few bytes may become
/// a lot, and only as much is made as is taken.
Stream<Uint8List> inflate(Stream<Uint8List> source, {bool raw = false}) async* {
  final filter = RawZLibFilter.inflateFilter(raw: raw);
  try {
    await for (final chunk in source) {
      filter.process(chunk, 0, chunk.length);
      for (var out = filter.processed(flush: false); out != null; out = filter.processed(flush: false)) {
        if (out.isNotEmpty) yield out is Uint8List ? out : Uint8List.fromList(out);
      }
    }
    for (var out = filter.processed(end: true); out != null; out = filter.processed(end: true)) {
      if (out.isNotEmpty) yield out is Uint8List ? out : Uint8List.fromList(out);
    }
  } on FormatException catch (e) {
    throw ArchiveException(ArchiveFault.damaged, e.message);
  }
}

Stream<Uint8List> deflate(Stream<Uint8List> source, {required bool gzip}) async* {
  final filter = RawZLibFilter.deflateFilter(gzip: gzip, raw: !gzip);
  Iterable<Uint8List> made({bool end = false}) sync* {
    for (
      var out = filter.processed(flush: false, end: end);
      out != null;
      out = filter.processed(flush: false, end: end)
    ) {
      if (out.isNotEmpty) yield out is Uint8List ? out : Uint8List.fromList(out);
    }
  }

  var isEmpty = true;
  await for (final chunk in source) {
    isEmpty = false;
    filter.process(chunk, 0, chunk.length);
    yield* Stream.fromIterable(made());
  }
  // The filter has to be given something, if only nothing: without it, it
  // takes what happens to be in the memory as the length of its input, and an
  // empty file ends in an error now and then.
  if (isEmpty) filter.process(Uint8List(0), 0, 0);
  yield* Stream.fromIterable(made(end: true));
}

Stream<Uint8List> gzip(Stream<Uint8List> source) => deflate(source, gzip: true);

/// Reads tar archives: the original format with the extensions of POSIX
/// (pax) and GNU for long names and large files.
final class TarReader {
  TarReader(this._reader, {required this.packed});
  final ArchiveReader _reader;
  final bool packed;

  static const _block = 512;
  static const _jump = 4 * 1024 * 1024;

  /// Empty blocks fill up a tape, some megabytes at most.
  static const _maxPadding = 64 * 1024 * 1024;

  /// Names and attributes never need more.
  static const _maxExtension = 1024 * 1024;

  Stream<ArchiveItem> items(CancelToken? cancel) async* {
    var bytes = ByteReader(packed ? inflate(_reader.read(0)) : _reader.read(0));
    var at = 0;
    try {
      final common = <String, String>{};
      var own = <String, String>{};
      String? longName, longLink;
      while (true) {
        cancel?.check();
        final header = await bytes.takeOrEnd(_block);
        at += _block;
        // An archive ends with empty blocks; without them something is missing.
        if (header == null) throw const ArchiveException(ArchiveFault.incomplete);
        if (header.every((b) => b == 0)) {
          // Only at the very end gzip tells whether everything was right.
          if (packed) await bytes.finish(_maxPadding, cancel);
          return;
        }
        if (!_isIntact(header)) throw const ArchiveException(ArchiveFault.damaged);
        var size = _number(header, 124, 12);
        final kind = String.fromCharCode(header[156]);
        if (const {'x', 'g', 'L', 'K'}.contains(kind)) {
          if (size > _maxExtension) throw const ArchiveException(ArchiveFault.hostile);
          final content = await bytes.take(size);
          await bytes.skip(-size % _block);
          at += size + -size % _block;
          switch (kind) {
            case 'x':
              own = _pax(content);
            case 'g':
              common.addAll(_pax(content));
            case 'L':
              longName = _text(content, 0, content.length);
            case 'K':
              longLink = _text(content, 0, content.length);
          }
          continue;
        }
        final attributes = {...common, ...own};
        if (attributes['size'] case final s?) size = int.tryParse(s) ?? size;
        if (size < 0) throw const ArchiveException(ArchiveFault.damaged);
        final prefix = header[257] == 0x75 && header[263] == 0x30 ? _text(header, 345, 155) : '';
        final short = _text(header, 0, 100);
        final raw = attributes['path'] ?? longName ?? (prefix.isEmpty ? short : '$prefix/$short');
        final target = attributes['linkpath'] ?? longLink ?? _text(header, 157, 100);
        final type = switch (kind) {
          '0' || '\u0000' || '7' => raw.endsWith('/') ? ArchiveKind.directory : ArchiveKind.file,
          '1' => ArchiveKind.hardLink,
          '2' => ArchiveKind.link,
          '5' => ArchiveKind.directory,
          _ => ArchiveKind.special,
        };
        final sparse = kind == 'S' || attributes.keys.any((k) => k.startsWith('GNU.sparse.'));
        // Only these have content, whatever the size says.
        final stored = kind == '1' || kind == '2' || kind == '5' ? 0 : size;
        final path = ArchiveEntry.safePath(raw);
        final seconds = double.tryParse(attributes['mtime'] ?? '')?.floor() ?? _number(header, 136, 12);
        final entry = ArchiveEntry(
          path: path ?? ArchiveEntry.shortened(raw),
          kind: type,
          size: type == ArchiveKind.file ? size : 0,
          mode: _number(header, 100, 8) & 0x1ff,
          modified: seconds <= 0 || seconds > 0xffffffff
              ? null
              : DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true),
          target: switch (type) {
            ArchiveKind.link => target.length > ArchiveEntry.maxPath ? null : target,
            ArchiveKind.hardLink => ArchiveEntry.safePath(target),
            _ => null,
          },
          problem: path == null
              ? ArchiveProblem.unsafePath
              : sparse
              ? ArchiveProblem.unsupported
              : null,
        );
        own = {};
        longName = longLink = null;
        var left = stored;
        yield (
          entry: entry,
          open: () async* {
            await for (final c in bytes.chunks(left)) {
              left -= c.length;
              yield c;
            }
          },
        );
        at += stored + -stored % _block;
        if (!packed && left > _jump) {
          // Nobody wanted it: no need to have it sent.
          await bytes.cancel();
          if (at > _reader.file.size) throw const ArchiveException(ArchiveFault.incomplete);
          bytes = ByteReader(_reader.read(at));
        } else {
          await bytes.skip(left + -stored % _block);
        }
      }
    } finally {
      await bytes.cancel();
    }
  }

  static bool _isIntact(Uint8List header) {
    var sum = 0;
    for (var i = 0; i < _block; i++) {
      sum += i >= 148 && i < 156 ? 0x20 : header[i];
    }
    return sum == _number(header, 148, 8);
  }

  static int _number(Uint8List b, int at, int length) {
    if (b[at] & 0x80 != 0) {
      // GNU: binary, for what does not fit into the digits.
      if (b[at] != 0x80) throw const ArchiveException(ArchiveFault.damaged);
      var n = 0;
      for (var i = at + 1; i < at + length; i++) {
        if (n >= 1 << 54) throw const ArchiveException(ArchiveFault.damaged);
        n = n << 8 | b[i];
      }
      return n;
    }
    final digits = String.fromCharCodes(b, at, at + length).replaceAll('\u0000', ' ').trim();
    if (digits.isEmpty) return 0;
    return int.tryParse(digits.split(' ').first, radix: 8) ?? (throw const ArchiveException(ArchiveFault.damaged));
  }

  static String _text(Uint8List b, int at, int length) {
    var end = at;
    while (end < at + length && b[end] != 0) {
      end++;
    }
    return archiveText(Uint8List.sublistView(b, at, end));
  }

  /// `<length> <key>=<value>\n`, where the length counts itself.
  /// Only what is needed is kept, as some apply to all that follow.
  static Map<String, String> _pax(Uint8List content) {
    final out = <String, String>{};
    var at = 0;
    while (at < content.length && content[at] != 0) {
      final space = content.indexOf(0x20, at);
      final length = space < 0 ? null : int.tryParse(String.fromCharCodes(content, at, space));
      if (length == null || length < 5 || at + length > content.length || space >= at + length) {
        throw const ArchiveException(ArchiveFault.damaged);
      }
      final line = archiveText(Uint8List.sublistView(content, space + 1, at + length - 1));
      final equals = line.indexOf('=');
      final key = equals > 0 ? line.substring(0, equals) : '';
      if (const {'path', 'linkpath', 'size', 'mtime'}.contains(key)) out[key] = line.substring(equals + 1);
      if (key.startsWith('GNU.sparse.')) out['GNU.sparse.'] = '';
      at += length;
    }
    return out;
  }
}

/// Writes tar archives any `tar` can read.
final class TarWriter {
  static const _block = 512;

  Stream<Uint8List> write(Stream<ArchiveItem> items) async* {
    await for (final (:entry, :open) in items) {
      final directory = entry.kind == ArchiveKind.directory;
      final path = directory ? '${entry.path}/' : entry.path;
      final target = entry.target ?? '';
      final kind = switch (entry.kind) {
        ArchiveKind.directory => '5',
        ArchiveKind.link => '2',
        _ => '0',
      };
      final more = {
        if (utf8.encode(path).length > 100) 'path': path,
        if (utf8.encode(target).length > 100) 'linkpath': target,
        if (entry.size > 0x1ffffffff) 'size': '${entry.size}',
      };
      if (more.isNotEmpty) {
        final content = _pax(more);
        yield _header('PaxHeader/${RemotePath.name(entry.path)}', 'x', content.length, entry);
        yield content;
        yield Uint8List(-content.length % _block);
      }
      yield _header(path, kind, entry.size, entry, target);
      if (entry.kind == ArchiveKind.file) {
        yield* open();
        yield Uint8List(-entry.size % _block);
      }
    }
    yield Uint8List(2 * _block);
  }

  static Uint8List _header(String path, String kind, int size, ArchiveEntry e, [String target = '']) {
    final h = Uint8List(_block);
    void text(int at, int length, String s) {
      final bytes = utf8.encode(s);
      h.setRange(at, at + (bytes.length < length ? bytes.length : length), bytes);
    }

    void number(int at, int length, int n) => text(at, length, n.toRadixString(8).padLeft(length - 1, '0'));
    text(0, 100, path);
    number(100, 8, (e.mode ?? (kind == '5' ? 0x1ed : 0x1a4)) & 0x1ff);
    number(108, 8, 0);
    number(116, 8, 0);
    number(124, 12, size > 0x1ffffffff ? 0 : size);
    final seconds = (e.modified?.millisecondsSinceEpoch ?? 0) ~/ 1000;
    number(136, 12, seconds < 0 ? 0 : seconds);
    text(148, 8, '        ');
    text(156, 1, kind);
    text(157, 100, target);
    text(257, 6, 'ustar');
    text(263, 2, '00');
    final sum = h.fold(0, (a, b) => a + b);
    text(148, 8, '${sum.toRadixString(8).padLeft(6, '0')}\u0000 ');
    return h;
  }

  static Uint8List _pax(Map<String, String> values) {
    final out = BytesBuilder();
    values.forEach((key, value) {
      final rest = utf8.encode(' $key=$value\n');
      var length = rest.length;
      while (length != rest.length + '$length'.length) {
        length = rest.length + '$length'.length;
      }
      out
        ..add(utf8.encode('$length'))
        ..add(rest);
    });
    return out.takeBytes();
  }
}
