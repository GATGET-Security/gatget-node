import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'archive_tar.dart';
import 'archive_zip.dart';
import 'file_operations.dart';
import 'new_tree.dart';
import 'remote_file.dart';
import 'remote_fs.dart';
import 'remote_path.dart';
import 'tree_copy.dart';

/// The archives the app can read and write itself. Nothing runs on the
/// server for it: the content streams through this device.
enum ArchiveFormat {
  zip('.zip'),
  tar('.tar'),
  tarGz('.tar.gz');

  const ArchiveFormat(this.ending);
  final String ending;

  static ArchiveFormat? of(String name) {
    final n = name.toLowerCase();
    if (n.endsWith('.tar.gz') || n.endsWith('.tgz')) return tarGz;
    if (n.endsWith('.tar')) return tar;
    if (n.endsWith('.zip')) return zip;
    return null;
  }

  /// [name] without the ending: the folder it is unpacked into.
  static String folderFor(String name) {
    final n = name.toLowerCase();
    for (final e in const ['.tar.gz', '.tgz', '.tar', '.zip']) {
      if (n.endsWith(e) && n.length > e.length) return name.substring(0, name.length - e.length);
    }
    return '$name.d';
  }
}

enum ArchiveKind { file, directory, link, hardLink, special }

/// Why an entry is not unpacked.
enum ArchiveProblem {
  /// Its path is absolute, leads up, or has characters that deceive.
  unsafePath,

  /// A link that leads out of the archive.
  unsafeLink,

  /// Devices, pipes and the like.
  special,

  /// The same path twice.
  duplicate,

  /// Encrypted, or packed in a way this app does not know.
  unsupported,
}

final class ArchiveEntry {
  const ArchiveEntry({
    required this.path,
    required this.kind,
    this.size = 0,
    this.mode,
    this.modified,
    this.target,
    this.problem,
  });

  /// Without a slash at the beginning or the end.
  final String path;
  final ArchiveKind kind;

  /// Of the content when unpacked.
  final int size;
  final int? mode;
  final DateTime? modified;

  /// Of a link.
  final String? target;
  final ArchiveProblem? problem;

  String get name => path.substring(path.lastIndexOf('/') + 1);

  ArchiveEntry _refused(ArchiveProblem why) => ArchiveEntry(
    path: path,
    kind: kind,
    size: size,
    mode: mode,
    modified: modified,
    target: target,
    problem: problem ?? why,
  );

  /// [raw] as it stands in an archive, or `null` if nothing may be created
  /// from it.
  static String? safePath(String raw) {
    if (raw.startsWith('/') || raw.length > maxPath) return null;
    final parts = <String>[];
    for (final p in raw.split('/')) {
      if (p.isEmpty || p == '.') continue;
      if (!RemotePath.isValidName(p)) return null;
      parts.add(p);
    }
    return parts.length > _maxDepth ? null : parts.join('/');
  }

  /// No Linux opens longer ones.
  static const maxPath = 4096;
  static const _maxDepth = 128;

  /// [raw] to be shown: whoever made it may have made it endless.
  static String shortened(String raw) => raw.length > 256 ? '${raw.substring(0, 256)}…' : raw;
}

/// An entry, and its content if it has any. That must be read (or not) before
/// the next entry is asked for.
typedef ArchiveItem = ({ArchiveEntry entry, Stream<Uint8List> Function() open});

/// What an archive holds.
final class ArchiveListing {
  final entries = <ArchiveEntry>[];
  int files = 0;
  int directories = 0;

  /// When unpacked.
  int bytes = 0;
  int refused = 0;
}

/// Not an archive, damaged, or of a kind this app does not know.
final class ArchiveException implements Exception {
  const ArchiveException(this.problem, [this.detail]);
  final ArchiveFault problem;
  final String? detail;
  @override
  String toString() => 'ArchiveException(${problem.name}${detail == null ? '' : ', $detail'})';
}

enum ArchiveFault {
  /// Not what its name says, or damaged.
  damaged,

  /// It ends too early.
  incomplete,

  /// Entries overlap, or unpack to more than they say. Made to do harm.
  hostile,
}

/// Reads an archive on a server from its beginning to its end.
final class ArchiveReader {
  ArchiveReader(this.fs, this.file, this.format);
  final RemoteFs fs;

  /// The archive as it is now; it must not change meanwhile.
  final RemoteFile file;
  final ArchiveFormat format;

  /// Bytes of the archive that were read.
  int position = 0;

  Stream<ArchiveItem> items({CancelToken? cancel}) => _checked(switch (format) {
    ArchiveFormat.zip => ZipReader(this).items(cancel),
    ArchiveFormat.tar => TarReader(this, packed: false).items(cancel),
    ArchiveFormat.tarGz => TarReader(this, packed: true).items(cancel),
  });

  Stream<Uint8List> read(int offset, [int? length]) async* {
    final rest = file.size - offset;
    await for (final chunk in fs.read(file.path, offset: offset, length: length ?? rest, expect: file)) {
      position += chunk.length;
      yield chunk;
    }
  }

  /// Marks what must not be unpacked. The same for all formats.
  Stream<ArchiveItem> _checked(Stream<ArchiveItem> items) async* {
    final files = <String>{};
    final directories = <String>{''};
    final links = <String, String>{};
    // A few bytes can stand for a lot of names.
    var names = 0;
    void count(int length) {
      if ((names += length) > _maxNames) throw const ArchiveException(ArchiveFault.hostile);
    }

    await for (final item in items) {
      var e = item.entry;
      count(e.path.length + (e.target?.length ?? 0));
      if (e.problem != null) {
        yield item;
        continue;
      }
      // Another name of a link is that link once more.
      if (e.kind == ArchiveKind.hardLink) {
        if (links[e.target] case final to?) {
          e = ArchiveEntry(path: e.path, kind: ArchiveKind.link, mode: e.mode, modified: e.modified, target: to);
        }
      }
      // The directory everything is in needs no entry of its own.
      if (e.path.isEmpty && e.kind == ArchiveKind.directory) continue;
      ArchiveProblem? why;
      if (e.path.isEmpty) {
        why = ArchiveProblem.unsafePath;
      } else if (e.kind == ArchiveKind.special) {
        why = ArchiveProblem.special;
      } else if (e.kind == ArchiveKind.link && !TreeCopy.staysInside(e.path, e.target ?? '')) {
        why = ArchiveProblem.unsafeLink;
      } else if (e.kind == ArchiveKind.hardLink && !files.contains(e.target)) {
        why = ArchiveProblem.unsafeLink;
      }
      final above = [for (var i = e.path.indexOf('/'); i > 0; i = e.path.indexOf('/', i + 1)) e.path.substring(0, i)];
      final isDirectory = e.kind == ArchiveKind.directory;
      if (files.contains(e.path) || !isDirectory && directories.contains(e.path) || above.any(files.contains)) {
        why ??= ArchiveProblem.duplicate;
      }
      if (why != null) {
        yield (entry: e._refused(why), open: item.open);
        continue;
      }
      for (final d in above) {
        if (directories.add(d)) count(d.length);
      }
      (isDirectory ? directories : files).add(e.path);
      if (e.kind == ArchiveKind.link) links[e.path] = e.target!;
      // Also those that are only part of a path have to be made.
      if (files.length + directories.length > FileOperations.maxEntries) {
        throw RemoteFsException(FileFailure.tooMany, file.path);
      }
      yield (entry: e, open: item.open);
    }
  }

  static const _maxNames = 16 * 1024 * 1024;

  /// Everything in it, without unpacking anything on the server.
  Future<ArchiveListing> list({CancelToken? cancel, void Function(int read)? onProgress}) async {
    final out = ArchiveListing();
    await for (final (:entry, open: _) in items(cancel: cancel)) {
      out.entries.add(entry);
      if (out.entries.length > FileOperations.maxEntries) throw RemoteFsException(FileFailure.tooMany, file.path);
      if (entry.problem != null) {
        out.refused++;
      } else if (entry.kind == ArchiveKind.directory) {
        out.directories++;
      } else {
        out.files++;
        out.bytes += entry.size;
      }
      onProgress?.call(position);
    }
    return out;
  }
}

/// Unpacks an archive into a new directory. Like [TreeCopy] it can be
/// continued after [FileFailure.lost], and the directory gets its name when
/// everything is in it.
final class ArchiveExtraction {
  ArchiveExtraction(this.file, this.format, this.to, {this.keepAccess = false});
  final RemoteFile file;
  final ArchiveFormat format;
  final String to;

  /// With the permissions from the archive, except that others may never
  /// write. Else only the user may open the files.
  final bool keepAccess;

  int refused = 0;
  int bytes = 0;

  NewTree? _tree;
  HiddenFiles? get hidden => _tree?.hidden;

  /// Entries that are done.
  int _done = 0;

  /// Room that stays free on the server: a full disk stops its services.
  static int reserve(FileSystemInfo room) => min(256 * 1024 * 1024, room.total ~/ 20);

  Future<void> run(
    FileOperations ops, {
    CancelToken? cancel,
    void Function(HiddenFiles hidden)? onStarted,
    void Function(int read, int written)? onProgress,
  }) async {
    final reader = ArchiveReader(ops.fs, file, format);
    await _checkArchive(ops);
    final tree = _tree ??= NewTree(to);
    final room = await ops.fs.fileSystem(RemotePath.parent(to));
    final limit = room == null || room.total == 0 ? null : bytes + room.free - reserve(room);
    await tree.begin(ops, onStarted: onStarted);

    final links = <ArchiveEntry>[];
    final sizes = <String, int>{};
    var index = 0;
    await for (final (:entry, :open) in reader.items(cancel: cancel)) {
      cancel?.check();
      if (index >= FileOperations.maxEntries) throw RemoteFsException(FileFailure.tooMany, file.path);
      final again = index++ < _done;
      if (entry.problem != null) {
        if (!again) refused++;
        _done = index > _done ? index : _done;
        continue;
      }
      final size = entry.kind == ArchiveKind.hardLink ? sizes[entry.target] ?? 0 : entry.size;
      if (entry.kind == ArchiveKind.file || entry.kind == ArchiveKind.hardLink) sizes[entry.path] = size;
      if (entry.kind == ArchiveKind.link) links.add(entry);
      if (again) continue;
      if (limit != null && bytes + size > limit) throw RemoteFsException(FileFailure.noSpace, to);
      final at = entry.path.lastIndexOf('/');
      if (at > 0) await _above(ops, tree, entry.path.substring(0, at));
      switch (entry.kind) {
        case ArchiveKind.directory:
          if (!tree.hasDirectory(entry.path)) await tree.directory(ops, entry.path);
          tree.describe(entry.path, _like(entry, RemoteFileType.directory));
        case ArchiveKind.file || ArchiveKind.hardLink:
          final before = bytes;
          await tree.file(
            ops,
            entry.path,
            open: entry.kind == ArchiveKind.file ? (_) => open() : (_) => ops.fs.read(tree.pathOf(entry.target!)),
            size: size,
            like: _like(entry, RemoteFileType.file),
            keepAccess: keepAccess,
            resumable: false,
            verify: true,
            onProgress: (n) => onProgress?.call(reader.position, before + n),
            cancel: cancel,
          );
          bytes += size;
        case ArchiveKind.link || ArchiveKind.special:
          // Links last: until then nothing can be written through one.
          break;
      }
      _done = index;
      onProgress?.call(reader.position, bytes);
    }
    for (final l in links) {
      cancel?.check();
      final at = l.path.lastIndexOf('/');
      if (at > 0) await _above(ops, tree, l.path.substring(0, at));
      await tree.link(ops, l.path, l.target!);
    }
    await _checkArchive(ops);
    await tree.finish(ops, keepAccess: keepAccess, cancel: cancel);
  }

  /// It still is the archive the user looked at, also after a break: else
  /// the folder would hold a mixture of two.
  Future<void> _checkArchive(FileOperations ops) async {
    final now = await ops.fs.stat(file.path);
    if (now.size != file.size || now.modified != file.modified) {
      throw RemoteFsException(FileFailure.changed, file.path);
    }
  }

  Future<void> discard(FileOperations ops) async => _tree?.discard(ops);

  Future<void> _above(FileOperations ops, NewTree tree, String directory) async {
    var at = '';
    for (final part in directory.split('/')) {
      at = at.isEmpty ? part : '$at/$part';
      if (!tree.hasDirectory(at)) await tree.directory(ops, at);
    }
  }

  RemoteFile _like(ArchiveEntry e, RemoteFileType type) {
    final directory = type == RemoteFileType.directory;
    // The user has to be able to open what was unpacked.
    final mode = ((e.mode ?? (directory ? 0x1ed : 0x1a4)) & 0x1ed) | (directory ? 0x1c0 : 0x180);
    return RemoteFile(path: e.path, type: type, size: e.size, mode: mode, modified: e.modified);
  }
}

/// Packs files and directories into a new archive on the same server. It is
/// private: nobody can tell who was allowed to read all that is in it.
final class ArchiveCreation {
  ArchiveCreation(this.scan, this.format, this.to);
  final TreeScan scan;
  final ArchiveFormat format;
  final String to;

  /// Special files that were left out.
  int skipped = 0;

  /// Files that changed while they were read.
  int changed = 0;

  /// Bytes of the content that were read.
  int read = 0;

  Future<void> run(
    FileOperations ops, {
    CancelToken? cancel,
    void Function(HiddenFiles hidden)? onStarted,
    void Function(int read, int written)? onProgress,
  }) async {
    skipped = changed = read = 0;
    final items = _items(ops.fs, cancel);
    var written = 0;
    await ops.writeFile(
      target: to,
      open: (_) => _leavingRoom(ops.fs, switch (format) {
        ArchiveFormat.zip => ZipWriter().write(items),
        ArchiveFormat.tar => TarWriter().write(items),
        ArchiveFormat.tarGz => gzip(TarWriter().write(items)),
      }),
      size: null,
      like: RemoteFile(path: to, type: RemoteFileType.file, mode: 0x180),
      verify: true,
      onStarted: onStarted,
      onProgress: (n) => onProgress?.call(read, written = n),
      onVerify: (n) => onProgress?.call(read, written),
      cancel: cancel,
    );
  }

  /// Nobody knows before how large it will be, and it must not fill the disk.
  Stream<Uint8List> _leavingRoom(RemoteFs fs, Stream<Uint8List> archive) async* {
    const step = 32 * 1024 * 1024;
    var until = 0;
    await for (final chunk in archive) {
      if ((until -= chunk.length) < 0) {
        until = step;
        final room = await fs.fileSystem(RemotePath.parent(to));
        if (room != null && room.total > 0 && room.free < step + ArchiveExtraction.reserve(room)) {
          throw RemoteFsException(FileFailure.noSpace, to);
        }
      }
      yield chunk;
    }
  }

  Stream<ArchiveItem> _items(RemoteFs fs, CancelToken? cancel) async* {
    final taken = <String>{};
    final names = {for (final r in scan.roots) r.path: RemotePath.free(r.name, (n) => !taken.add(n))};
    for (final f in scan.entries) {
      cancel?.check();
      final root = scan.roots.firstWhere((r) => RemotePath.isWithin(f.path, r.path));
      final path = '${names[root.path]}${f.path.substring(root.path.length)}';
      ArchiveEntry entry(ArchiveKind kind, {int size = 0, String? target}) => ArchiveEntry(
        path: path,
        kind: kind,
        size: size,
        mode: f.mode == null ? null : f.mode! & 0x1ff,
        modified: f.modified,
        target: target,
      );
      switch (f.type) {
        case RemoteFileType.directory:
          yield (entry: entry(ArchiveKind.directory), open: Stream.empty);
        case RemoteFileType.link:
          yield (entry: entry(ArchiveKind.link, target: await fs.readLink(f.path)), open: Stream.empty);
        case RemoteFileType.special:
          skipped++;
        case RemoteFileType.file:
          yield (entry: entry(ArchiveKind.file, size: f.size), open: () => _content(fs, f, cancel));
      }
    }
  }

  /// Exactly as much as was announced, whatever happens to the file
  /// meanwhile: else everything behind it could not be read any more.
  Stream<Uint8List> _content(RemoteFs fs, RemoteFile f, CancelToken? cancel) async* {
    var left = f.size;
    if (left > 0) {
      await for (final chunk in fs.read(f.path, length: f.size, expect: f)) {
        cancel?.check();
        left -= chunk.length;
        read += chunk.length;
        yield chunk;
      }
    }
    if (left > 0) {
      changed++;
      read += left;
      for (; left > 0; left -= FileOperations.chunkSize) {
        yield Uint8List(left < FileOperations.chunkSize ? left : FileOperations.chunkSize);
      }
      return;
    }
    try {
      final now = await fs.stat(f.path, followLinks: false);
      if (now.size != f.size || now.modified != f.modified) changed++;
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.lost) rethrow;
      changed++;
    }
  }
}

/// Takes a stream of bytes in the pieces a format is made of.
final class ByteReader {
  ByteReader(Stream<Uint8List> source) : _source = StreamIterator(source);
  final StreamIterator<Uint8List> _source;
  Uint8List _chunk = Uint8List(0);
  bool _ended = false;
  int _at = 0;

  Future<bool> _more() async {
    while (_at >= _chunk.length) {
      if (_ended || !await _source.moveNext()) return !(_ended = true);
      _chunk = _source.current;
      _at = 0;
    }
    return true;
  }

  /// Exactly [length] bytes, or `null` at the very end.
  Future<Uint8List?> takeOrEnd(int length) async {
    if (!await _more()) return null;
    return take(length);
  }

  Future<Uint8List> take(int length) async {
    final out = BytesBuilder(copy: false);
    await for (final c in chunks(length)) {
      out.add(c);
    }
    return out.takeBytes();
  }

  Stream<Uint8List> chunks(int length) async* {
    var left = length;
    while (left > 0) {
      if (!await _more()) throw const ArchiveException(ArchiveFault.incomplete);
      final n = _chunk.length - _at < left ? _chunk.length - _at : left;
      final part = Uint8List.sublistView(_chunk, _at, _at + n);
      _at += n;
      left -= n;
      yield part;
    }
  }

  Future<void> skip(int length) async {
    var left = length;
    while (left > 0) {
      if (!await _more()) throw const ArchiveException(ArchiveFault.incomplete);
      final n = _chunk.length - _at < left ? _chunk.length - _at : left;
      _at += n;
      left -= n;
    }
  }

  /// Reads what is left, up to [limit] bytes.
  Future<void> finish(int limit, CancelToken? cancel) async {
    var left = limit;
    while (await _more()) {
      cancel?.check();
      if ((left -= _chunk.length - _at) < 0) throw const ArchiveException(ArchiveFault.hostile);
      _at = _chunk.length;
    }
  }

  Future<void> cancel() async {
    if (!_ended) await _source.cancel();
  }
}

/// Text of an archive: UTF-8, or the characters of old Windows systems.
String archiveText(Uint8List bytes) {
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return String.fromCharCodes([for (final b in bytes) b < 0x80 ? b : _cp437.codeUnitAt(b - 0x80)]);
  }
}

const _cp437 =
    'ÇüéâäàåçêëèïîìÄÅÉæÆôöòûùÿÖÜ¢£¥₧ƒáíóúñÑªº¿⌐¬½¼¡«»░▒▓│┤╡╢╖╕╣║╗╝╜╛┐└┴┬├─┼╞╟╚╔╩╦╠═╬╧╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀'
    'αßΓπΣσµτΦΘΩδ∞φε∩≡±≥≤⌠⌡÷≈°∙·√ⁿ²■\u00a0';
