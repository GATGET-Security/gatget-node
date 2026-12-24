import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'archive.dart';
import 'archive_tar.dart' show deflate, inflate;
import 'file_operations.dart';
import 'remote_fs.dart';

/// CRC-32 as ZIP uses it.
final class Crc32 {
  static final _table = Uint32List.fromList([
    for (var n = 0; n < 256; n++)
      [0, 1, 2, 3, 4, 5, 6, 7].fold(n, (c, _) => c & 1 != 0 ? 0xedb88320 ^ (c >>> 1) : c >>> 1),
  ]);
  int _crc = 0xffffffff;

  void add(Uint8List bytes) {
    var c = _crc;
    final t = _table;
    for (var i = 0; i < bytes.length; i++) {
      c = t[(c ^ bytes[i]) & 0xff] ^ (c >>> 8);
    }
    _crc = c;
  }

  int get value => _crc ^ 0xffffffff;
}

final class _Record {
  _Record(this.entry, this.method, this.crc, this.packed, this.offset);
  final ArchiveEntry entry;
  final int method;
  final int crc;
  final int packed;
  final int offset;
}

/// Reads ZIP archives, including those with large files (ZIP64). The list at
/// the end is what counts; the content is then read in one go.
final class ZipReader {
  ZipReader(this._reader);
  final ArchiveReader _reader;

  static const _maxDirectory = 32 * 1024 * 1024;

  /// Skipping more than this is worth a new request.
  static const _jump = 1024 * 1024;

  Future<Uint8List> _bytes(int offset, int length) async {
    if (offset < 0 || length < 0 || offset + length > _reader.file.size) {
      throw const ArchiveException(ArchiveFault.damaged);
    }
    final out = BytesBuilder(copy: false);
    await for (final c in _reader.read(offset, length)) {
      out.add(c);
    }
    if (out.length != length) throw const ArchiveException(ArchiveFault.incomplete);
    return out.takeBytes();
  }

  Stream<ArchiveItem> items(CancelToken? cancel) async* {
    final (:records, :end) = await _directory();
    records.sort((a, b) => a.offset.compareTo(b.offset));
    ByteReader? bytes;
    var at = 0;
    try {
      for (final (i, r) in records.indexed) {
        cancel?.check();
        // Where it may end at most. Entries that share their content are
        // made to unpack to far more than anyone expects.
        final limit = i + 1 < records.length ? records[i + 1].offset : end;
        final link = r.entry.kind == ArchiveKind.link;
        if (r.entry.kind == ArchiveKind.directory || r.entry.problem != null) {
          yield (entry: r.entry, open: Stream.empty);
          continue;
        }
        var opened = false;
        Stream<Uint8List> content() async* {
          opened = true;
          if (bytes == null || r.offset < at || r.offset - at > _jump) {
            await bytes?.cancel();
            bytes = ByteReader(_reader.read(r.offset, end - r.offset));
            at = r.offset;
          }
          await bytes!.skip(r.offset - at);
          at = r.offset;
          final head = ByteData.sublistView(await bytes!.take(30));
          final more = head.getUint16(26, Endian.little) + head.getUint16(28, Endian.little);
          if (head.getUint32(0, Endian.little) != 0x04034b50) throw const ArchiveException(ArchiveFault.damaged);
          await bytes!.skip(more);
          at += 30 + more;
          if (at + r.packed > limit) throw const ArchiveException(ArchiveFault.hostile);
          final crc = Crc32();
          var size = 0;
          final packed = bytes!.chunks(r.packed).map((c) {
            at += c.length;
            return c;
          });
          await for (final c in r.method == 0 ? packed : inflate(packed, raw: true)) {
            size += c.length;
            if (size > r.entry.size) throw const ArchiveException(ArchiveFault.hostile);
            crc.add(c);
            yield c;
          }
          if (size != r.entry.size) throw const ArchiveException(ArchiveFault.incomplete);
          if (crc.value != r.crc) throw const ArchiveException(ArchiveFault.damaged, 'crc');
        }

        if (link) {
          if (r.entry.size > 4096) throw const ArchiveException(ArchiveFault.hostile);
          final target = BytesBuilder();
          await for (final c in content()) {
            target.add(c);
          }
          yield (
            entry: ArchiveEntry(
              path: r.entry.path,
              kind: ArchiveKind.link,
              mode: r.entry.mode,
              modified: r.entry.modified,
              target: archiveText(target.takeBytes()),
            ),
            open: Stream.empty,
          );
          continue;
        }
        yield (entry: r.entry, open: content);
        // Whoever stops in the middle leaves the rest unread.
        if (opened && at < r.offset + 30 + r.packed) {
          await bytes?.cancel();
          bytes = null;
        }
      }
    } finally {
      await bytes?.cancel();
    }
  }

  Future<({List<_Record> records, int end})> _directory() async {
    final size = _reader.file.size;
    final tailAt = max(0, size - 65557);
    final tail = await _bytes(tailAt, size - tailAt);
    var at = tail.length - 22;
    final d = ByteData.sublistView(tail);
    while (at >= 0 && d.getUint32(at, Endian.little) != 0x06054b50) {
      at--;
    }
    if (at < 0) throw const ArchiveException(ArchiveFault.damaged);
    var count = d.getUint16(at + 10, Endian.little);
    var length = d.getUint32(at + 12, Endian.little);
    var offset = d.getUint32(at + 16, Endian.little);
    if (d.getUint16(at + 4, Endian.little) != 0 && d.getUint16(at + 4, Endian.little) != 0xffff) {
      // One of several parts.
      throw const ArchiveException(ArchiveFault.incomplete);
    }
    var end = tailAt + at;
    if (at >= 20 && d.getUint32(at - 20, Endian.little) == 0x07064b50) {
      final where = _long(d, at - 12);
      final z = ByteData.sublistView(await _bytes(where, 56));
      if (z.getUint32(0, Endian.little) != 0x06064b50) throw const ArchiveException(ArchiveFault.damaged);
      count = _long(z, 32);
      length = _long(z, 40);
      offset = _long(z, 48);
      end = where;
    }
    if (length > _maxDirectory || count > FileOperations.maxEntries) {
      throw RemoteFsException(FileFailure.tooMany, _reader.file.path);
    }
    if (offset + length > end) throw const ArchiveException(ArchiveFault.damaged);
    final directory = await _bytes(offset, length);
    final c = ByteData.sublistView(directory);
    final records = <_Record>[];
    var p = 0;
    while (records.length < count) {
      if (p + 46 > directory.length || c.getUint32(p, Endian.little) != 0x02014b50) {
        throw const ArchiveException(ArchiveFault.damaged);
      }
      final nameLength = c.getUint16(p + 28, Endian.little);
      final extraLength = c.getUint16(p + 30, Endian.little);
      final next = p + 46 + nameLength + extraLength + c.getUint16(p + 32, Endian.little);
      if (next > directory.length) throw const ArchiveException(ArchiveFault.damaged);
      final extra = ByteData.sublistView(directory, p + 46 + nameLength, p + 46 + nameLength + extraLength);
      records.add(_record(c, p, archiveText(Uint8List.sublistView(directory, p + 46, p + 46 + nameLength)), extra));
      if (records.last.offset >= offset) throw const ArchiveException(ArchiveFault.damaged);
      p = next;
    }
    return (records: records, end: offset);
  }

  static int _long(ByteData d, int at) {
    final high = d.getUint32(at + 4, Endian.little);
    if (high > 0x1fffff) throw const ArchiveException(ArchiveFault.damaged);
    return high * 0x100000000 + d.getUint32(at, Endian.little);
  }

  static _Record _record(ByteData c, int p, String raw, ByteData extra) {
    var packed = c.getUint32(p + 20, Endian.little);
    var size = c.getUint32(p + 24, Endian.little);
    var offset = c.getUint32(p + 42, Endian.little);
    var seconds = 0;
    for (var e = 0; e + 4 <= extra.lengthInBytes;) {
      final id = extra.getUint16(e, Endian.little), length = extra.getUint16(e + 2, Endian.little);
      if (e + 4 + length > extra.lengthInBytes) break;
      if (id == 1) {
        var at = e + 4;
        int long() {
          if (at + 8 > e + 4 + length) throw const ArchiveException(ArchiveFault.damaged);
          return _long(extra, (at += 8) - 8);
        }

        if (size == 0xffffffff) size = long();
        if (packed == 0xffffffff) packed = long();
        if (offset == 0xffffffff) offset = long();
      } else if (id == 0x5455 && length >= 5 && extra.getUint8(e + 4) & 1 != 0) {
        seconds = extra.getUint32(e + 5, Endian.little);
      }
      e += 4 + length;
    }
    final flags = c.getUint16(p + 8, Endian.little);
    final method = c.getUint16(p + 10, Endian.little);
    final system = c.getUint8(p + 5);
    final attributes = c.getUint32(p + 38, Endian.little) >>> 16;
    // Unix and macOS keep the kind of the file and its permissions there.
    final unix = (system == 3 || system == 19) && attributes != 0;
    final type = unix ? attributes & 0xf000 : 0;
    // Archives of old Windows programs use the other slash.
    final name = system == 0 ? raw.replaceAll(r'\', '/') : raw;
    final kind = name.endsWith('/') || type == 0x4000
        ? ArchiveKind.directory
        : type == 0xa000
        ? ArchiveKind.link
        : type == 0 || type == 0x8000
        ? ArchiveKind.file
        : ArchiveKind.special;
    final path = ArchiveEntry.safePath(name);
    final time = c.getUint16(p + 12, Endian.little), date = c.getUint16(p + 14, Endian.little);
    return _Record(
      ArchiveEntry(
        path: path ?? ArchiveEntry.shortened(name),
        kind: kind,
        size: kind == ArchiveKind.directory ? 0 : size,
        mode: unix ? attributes & 0x1ff : null,
        modified: seconds > 0
            ? DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true)
            : date == 0
            ? null
            : DateTime(
                1980 + (date >> 9),
                date >> 5 & 15,
                date & 31,
                time >> 11,
                time >> 5 & 63,
                (time & 31) * 2,
              ).toUtc(),
        problem: path == null
            ? ArchiveProblem.unsafePath
            : flags & 1 != 0 || method != 0 && method != 8
            ? ArchiveProblem.unsupported
            : null,
      ),
      method,
      c.getUint32(p + 16, Endian.little),
      packed,
      offset,
    );
  }
}

/// Writes ZIP archives that Windows, macOS and `unzip` can read. Sizes and
/// sums follow each file, as they are only known then.
final class ZipWriter {
  final _directory = BytesBuilder(copy: false);
  int _at = 0;
  int _count = 0;

  /// Content that would not get smaller.
  static final _packed = RegExp(
    r'\.(7z|bz2|gz|jpe?g|lz4|mkv|mp[34]|png|qcow2|rar|t?xz|tgz|webm|webp|zip|zst|deb|rpm)$',
    caseSensitive: false,
  );

  Stream<Uint8List> write(Stream<ArchiveItem> items) async* {
    await for (final (:entry, :open) in items) {
      final directory = entry.kind == ArchiveKind.directory;
      final name = utf8.encode(directory ? '${entry.path}/' : entry.path);
      final offset = _at;
      final store = entry.kind != ArchiveKind.file || _packed.hasMatch(entry.path);
      final large = entry.size >= 0xf0000000;
      final head = ByteData(30);
      final when = _when(entry.modified);
      final time = _time(entry.modified);
      final flags = entry.kind == ArchiveKind.file ? 0x0808 : 0x0800;
      final link = entry.kind == ArchiveKind.link ? utf8.encode(entry.target!) : null;
      final crc = Crc32();
      var size = 0, packed = 0;
      if (link != null) {
        crc.add(link);
        size = packed = link.length;
      }
      head
        ..setUint32(0, 0x04034b50, Endian.little)
        ..setUint16(4, large ? 45 : 20, Endian.little)
        ..setUint16(6, flags, Endian.little)
        ..setUint16(8, store ? 0 : 8, Endian.little)
        ..setUint16(10, when.time, Endian.little)
        ..setUint16(12, when.date, Endian.little)
        ..setUint32(14, link == null ? 0 : crc.value, Endian.little)
        ..setUint32(18, large ? 0xffffffff : size, Endian.little)
        ..setUint32(22, large ? 0xffffffff : size, Endian.little)
        ..setUint16(26, name.length, Endian.little)
        ..setUint16(28, (large ? 20 : 0) + time.length, Endian.little);
      Uint8List sent(Uint8List b) {
        _at += b.length;
        return b;
      }

      yield sent(Uint8List.sublistView(head));
      yield sent(name);
      if (large) {
        yield sent(
          Uint8List.sublistView(
            ByteData(20)
              ..setUint16(0, 1, Endian.little)
              ..setUint16(2, 16, Endian.little),
          ),
        );
      }
      if (time.isNotEmpty) yield sent(time);
      if (link != null) yield sent(link);
      if (entry.kind == ArchiveKind.file) {
        final content = open().map((c) {
          crc.add(c);
          size += c.length;
          return c;
        });
        await for (final c in store ? content : deflate(content, gzip: false)) {
          packed += c.length;
          yield sent(c);
        }
        final after = ByteData(large ? 24 : 16)
          ..setUint32(0, 0x08074b50, Endian.little)
          ..setUint32(4, crc.value, Endian.little);
        if (large) {
          _setLong(after, 8, packed);
          _setLong(after, 16, size);
        } else {
          after
            ..setUint32(8, packed, Endian.little)
            ..setUint32(12, size, Endian.little);
        }
        yield sent(Uint8List.sublistView(after));
      }
      _list(entry, name, flags, store, when, crc.value, packed, size, offset);
    }
    final list = _directory.takeBytes();
    final start = _at;
    yield list;
    final end = start + list.length;
    if (_count >= 0xffff || end >= 0xffffffff) {
      final z = ByteData(76)
        ..setUint32(0, 0x06064b50, Endian.little)
        ..setUint16(12, 45, Endian.little)
        ..setUint16(14, 45, Endian.little)
        ..setUint32(56, 0x07064b50, Endian.little)
        ..setUint32(72, 1, Endian.little);
      _setLong(z, 4, 44);
      _setLong(z, 24, _count);
      _setLong(z, 32, _count);
      _setLong(z, 40, list.length);
      _setLong(z, 48, start);
      _setLong(z, 64, end);
      yield Uint8List.sublistView(z);
    }
    yield Uint8List.sublistView(
      ByteData(22)
        ..setUint32(0, 0x06054b50, Endian.little)
        ..setUint16(8, min(_count, 0xffff), Endian.little)
        ..setUint16(10, min(_count, 0xffff), Endian.little)
        ..setUint32(12, list.length, Endian.little)
        ..setUint32(16, min(start, 0xffffffff), Endian.little),
    );
  }

  void _list(
    ArchiveEntry e,
    Uint8List name,
    int flags,
    bool store,
    ({int date, int time}) when,
    int crc,
    int packed,
    int size,
    int offset,
  ) {
    final time = _time(e.modified);
    final wide = size >= 0xffffffff || packed >= 0xffffffff || offset >= 0xffffffff;
    final kind = switch (e.kind) {
      ArchiveKind.directory => 0x4000,
      ArchiveKind.link => 0xa000,
      _ => 0x8000,
    };
    final mode = e.mode ?? (e.kind == ArchiveKind.directory ? 0x1ed : 0x1a4);
    final head = ByteData(46)
      ..setUint32(0, 0x02014b50, Endian.little)
      ..setUint8(4, 45)
      ..setUint8(5, 3)
      ..setUint16(6, wide ? 45 : 20, Endian.little)
      ..setUint16(8, flags, Endian.little)
      ..setUint16(10, store ? 0 : 8, Endian.little)
      ..setUint16(12, when.time, Endian.little)
      ..setUint16(14, when.date, Endian.little)
      ..setUint32(16, crc, Endian.little)
      ..setUint32(20, wide ? 0xffffffff : packed, Endian.little)
      ..setUint32(24, wide ? 0xffffffff : size, Endian.little)
      ..setUint16(28, name.length, Endian.little)
      ..setUint16(30, (wide ? 28 : 0) + time.length, Endian.little)
      ..setUint32(38, (kind | mode & 0x1ff) << 16 | (e.kind == ArchiveKind.directory ? 0x10 : 0), Endian.little)
      ..setUint32(42, wide ? 0xffffffff : offset, Endian.little);
    _directory
      ..add(Uint8List.sublistView(head))
      ..add(name);
    if (wide) {
      final extra = ByteData(28)
        ..setUint16(0, 1, Endian.little)
        ..setUint16(2, 24, Endian.little);
      _setLong(extra, 4, size);
      _setLong(extra, 12, packed);
      _setLong(extra, 20, offset);
      _directory.add(Uint8List.sublistView(extra));
    }
    _directory.add(time);
    _count++;
  }

  /// The exact time in UTC; the original format only knows every other
  /// second of some local time.
  static Uint8List _time(DateTime? utc) {
    final seconds = (utc?.millisecondsSinceEpoch ?? 0) ~/ 1000;
    if (seconds <= 0 || seconds > 0x7fffffff) return Uint8List(0);
    return Uint8List.sublistView(
      ByteData(9)
        ..setUint16(0, 0x5455, Endian.little)
        ..setUint16(2, 5, Endian.little)
        ..setUint8(4, 1)
        ..setUint32(5, seconds, Endian.little),
    );
  }

  static void _setLong(ByteData d, int at, int n) => d
    ..setUint32(at, n & 0xffffffff, Endian.little)
    ..setUint32(at + 4, n ~/ 0x100000000, Endian.little);

  static ({int date, int time}) _when(DateTime? utc) {
    final t = utc?.toLocal();
    if (t == null || t.year < 1980 || t.year > 2107) return (date: 0x21, time: 0);
    return (date: t.year - 1980 << 9 | t.month << 5 | t.day, time: t.hour << 11 | t.minute << 5 | t.second ~/ 2);
  }
}
