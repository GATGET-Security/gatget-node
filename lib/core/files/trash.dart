import 'dart:convert';
import 'dart:typed_data';

import 'file_operations.dart';
import 'mounts.dart';
import 'remote_file.dart';
import 'remote_fs.dart';
import 'remote_path.dart';

/// Something in the trash.
final class TrashItem {
  const TrashItem({required this.file, required this.info, this.original, this.deleted});

  /// Where it is now.
  final RemoteFile file;

  /// The note about it.
  final String info;

  /// Where it was; `null` if the note cannot be read.
  final String? original;

  /// In the time of the phone that deleted it.
  final DateTime? deleted;

  String get name => RemotePath.name(original ?? file.path);
}

/// Why something cannot go into the trash, only be deleted for good.
enum NoTrash {
  /// Nothing can be put aside on that file system: others could read it
  /// there, or it does not know private directories.
  notPrivate,

  /// The trash would be on another disk. Moving there means copying.
  otherDisk,
}

final class TrashException implements Exception {
  const TrashException(this.why);
  final NoTrash why;
  @override
  String toString() => 'TrashException(${why.name})';
}

/// The trash of the signed-in user, in the way the desktops of Linux have
/// agreed on (freedesktop.org, Trash specification 1.0): `files` has what
/// was deleted, `info` says where it was.
///
/// Something is only ever *moved* into it, within one file system: it stays
/// the same file, with owner, permissions and access list, and no byte is
/// copied. The directory belongs to the user, and nobody else can enter it.
/// What cannot be done that way is refused. Nothing is ever deleted from it
/// on its own.
final class Trash {
  Trash(this.ops, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;
  final FileOperations ops;
  final DateTime Function() _clock;
  RemoteFs get _fs => ops.fs;

  static const _private = 0x1c0;

  Future<String> _home() async => RemotePath.join(await _fs.home(), '.local/share/Trash');

  /// Moves [file] into the trash and returns where it is.
  Future<TrashItem> put(RemoteFile file) async {
    if (file.hasUnreadableName) throw RemoteFsException(FileFailure.unsupported, file.path);
    await ops.checkRemovable(file.path);
    final real = RemotePath.join(await _fs.resolve(RemotePath.parent(file.path)), file.name);
    final mounts = await Mount.read(_fs);
    if (mounts != null) {
      if (mounts.any((m) => RemotePath.isWithin(m.path, real))) {
        throw RemoteFsException(FileFailure.mountPoint, file.path);
      }
    } else if (file.type == RemoteFileType.directory) {
      await ops.scan([file], forDeletion: true);
    }
    final trash = await _placeFor(real, mounts);
    if (RemotePath.isWithin(real, trash) || RemotePath.isWithin(trash, real)) {
      throw RemoteFsException(FileFailure.protected, file.path);
    }
    final before = await ops.look(file.path);
    if (before == null || !FileOperations.isSame(before, file)) throw RemoteFsException(FileFailure.changed, file.path);
    await _prepare(trash);

    final note = _note(trash, real);
    // The note first: it takes the name, for whoever deletes at the same time.
    for (var n = 1; ; n++) {
      final name = n == 1 ? _short(file.name) : RemotePath.numbered(_short(file.name), n);
      final info = '$trash/info/$name.trashinfo';
      final there = '$trash/files/$name';
      if (await ops.look(there) != null) {
        if (n > 1000) throw RemoteFsException(FileFailure.exists, there);
        continue;
      }
      try {
        await ops.createText(info, Uint8List.fromList(utf8.encode(note)));
      } on RemoteFsException catch (e) {
        if (e.kind != FileFailure.exists || n > 1000) rethrow;
        continue;
      }
      try {
        await _fs.rename(file.path, there);
      } on RemoteFsException catch (e) {
        if (e.kind == FileFailure.lost) rethrow;
        await ops.tolerate(() => _fs.removeFile(info));
        if (e.kind == FileFailure.failed) throw const TrashException(NoTrash.otherDisk);
        rethrow;
      }
      final moved = await _fs.stat(there, followLinks: false);
      if (!FileOperations.isSame(moved, before)) {
        // Its name led somewhere else meanwhile: what was not meant goes back.
        await _fs.rename(there, file.path);
        await ops.tolerate(() => _fs.removeFile(info));
        throw RemoteFsException(FileFailure.changed, file.path);
      }
      return TrashItem(file: moved, info: info, original: real);
    }
  }

  /// The trash on the same file system as [real]: the one of the user, or
  /// one at the top of the disk.
  Future<String> _placeFor(String real, List<Mount>? mounts) async {
    final home = await _home();
    final base = await _fs.resolve(await _fs.home());
    final directory = RemotePath.parent(real);
    final String top;
    if (mounts != null) {
      final here = Mount.of(directory, mounts);
      if (here?.path == Mount.of(base, mounts)?.path) return home;
      // Others own the disk there, and it may not answer at any time.
      if (here!.isNetwork || here.isVirtual) throw const TrashException(NoTrash.notPrivate);
      top = here.path;
    } else {
      final id = (await _fs.fileSystem(directory))?.id;
      if (id == null || id == (await _fs.fileSystem(base))?.id) return home;
      var at = directory;
      while (at != RemotePath.root && (await _fs.fileSystem(RemotePath.parent(at)))?.id == id) {
        at = RemotePath.parent(at);
      }
      top = at;
    }
    // Whoever may write there could exchange the directory, unless only
    // owners may do that (01000).
    final (disk, self) = (await _fs.stat(top), await _self());
    final mode = disk.mode, uid = self.uid;
    if (uid == null || mode == null || disk.uid != 0 && disk.uid != uid || mode & 0x12 != 0 && mode & 0x200 == 0) {
      throw const TrashException(NoTrash.notPrivate);
    }
    return RemotePath.join(top, '.Trash-$uid');
  }

  Future<RemoteFile> _self() async => _fs.stat(await _fs.home());

  /// Creates [trash], or makes sure that it is private.
  Future<void> _prepare(String trash) async {
    final home = await _home();
    if (trash == home) {
      // These are ordinary directories of the user.
      final base = await _fs.home();
      for (final d in ['.local', '.local/share']) {
        final path = RemotePath.join(base, d);
        if (await ops.look(path) == null) await _fs.makeDirectory(path, mode: _private);
      }
    }
    for (final d in [trash, '$trash/files', '$trash/info']) {
      if (await ops.look(d) == null) {
        try {
          await _fs.makeDirectory(d, mode: _private);
        } on RemoteFsException catch (e) {
          if (e.kind == FileFailure.lost || e.kind == FileFailure.exists) rethrow;
          throw const TrashException(NoTrash.notPrivate);
        }
      }
      if (!await _isPrivate(d, inside: d != trash)) throw const TrashException(NoTrash.notPrivate);
    }
  }

  /// Belongs to the user, is no link, and nobody else can enter it. What
  /// lies [inside] of such a directory may have the usual permissions.
  Future<bool> _isPrivate(String path, {bool inside = false}) async {
    final f = await ops.look(path);
    return f != null &&
        f.type == RemoteFileType.directory &&
        f.mode != null &&
        f.uid == (await _self()).uid &&
        (inside || f.mode! & 0x3f == 0);
  }

  /// At the top of a disk the path is written from there, so it still is
  /// right when the disk is mounted somewhere else.
  String _note(String trash, String real) {
    final name = RemotePath.name(trash);
    final top = name.startsWith('.Trash-') ? RemotePath.parent(trash) : null;
    final path = top == null || top == RemotePath.root ? real : real.substring(top.length + 1);
    final t = _clock();
    String two(int n) => n.toString().padLeft(2, '0');
    final when = '${t.year}-${two(t.month)}-${two(t.day)}T${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
    return '[Trash Info]\nPath=${path.split('/').map(Uri.encodeComponent).join('/')}\nDeletionDate=$when\n';
  }

  /// `.trashinfo` has to fit as well.
  static String _short(String name) {
    if (utf8.encode(name).length <= 230) return name;
    final out = StringBuffer();
    var bytes = 0;
    for (final r in name.runes) {
      final c = String.fromCharCode(r);
      if ((bytes += utf8.encode(c).length) > 220) break;
      out.write(c);
    }
    return out.toString();
  }

  /// All trash directories of the user: at home, and on other disks.
  Future<List<String>> places() async {
    final out = <String>[];
    final home = await _home();
    if (await _isPrivate(home)) out.add(home);
    final uid = (await _self()).uid;
    if (uid == null) return out;
    for (final m in await Mount.read(_fs) ?? const <Mount>[]) {
      // Never wakes up a network share or a disk that is mounted on demand.
      if (m.isVirtual || m.isNetwork) continue;
      final path = RemotePath.join(m.path, '.Trash-$uid');
      try {
        if (!out.contains(path) && await _isPrivate(path)) out.add(path);
      } on RemoteFsException catch (e) {
        if (e.kind == FileFailure.lost) rethrow;
      }
    }
    return out;
  }

  /// What lies in the trash, the latest first.
  Future<List<TrashItem>> list() async {
    final out = <TrashItem>[];
    for (final place in await places()) {
      if (await ops.look('$place/files') == null) continue;
      final files = await _fs.list('$place/files');
      for (var i = 0; i < files.length; i += 8) {
        out.addAll(await Future.wait([for (final f in files.skip(i).take(8)) _describe(place, f)]));
      }
    }
    final epoch = DateTime(1970);
    return out..sort((a, b) => (b.deleted ?? epoch).compareTo(a.deleted ?? epoch));
  }

  Future<TrashItem> _describe(String place, RemoteFile f) async {
    final info = '$place/info/${f.name}.trashinfo';
    String? original;
    DateTime? deleted;
    try {
      final note = await ops.look(info);
      if (note?.type == RemoteFileType.file && note!.size < 32 * 1024) {
        final text = utf8.decode((await ops.openText(info, chosen: note)).bytes);
        final path = RegExp(r'^Path=(.+)$', multiLine: true).firstMatch(text)?[1];
        final when = RegExp(r'^DeletionDate=(\S+)$', multiLine: true).firstMatch(text)?[1];
        if (path != null) {
          final plain = Uri.decodeComponent(path);
          final whole = plain.startsWith('/') ? plain : RemotePath.join(RemotePath.parent(place), plain);
          if (RemotePath.normalize(whole) == whole) original = whole;
        }
        deleted = when == null ? null : DateTime.tryParse(when);
      }
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.lost) rethrow;
    } on FormatException {
      // Shown without its place.
    } on ArgumentError {
      // The same.
    }
    return TrashItem(file: f, info: info, original: original, deleted: deleted);
  }

  /// Puts [item] back where it was, or [to] another place. Never over
  /// something else.
  Future<void> restore(TrashItem item, {String? to}) async {
    final target = to ?? item.original;
    if (target == null) throw RemoteFsException(FileFailure.notFound, item.file.path);
    // Only to look: the directory above must be there.
    await _fs.resolve(RemotePath.parent(target));
    await ops.move(item.file.path, target);
    await ops.tolerate(() => _fs.removeFile(item.info));
  }

  /// Counts what [items] hold, to be shown before [purge]. What cannot be
  /// deleted does not hold up the others.
  Future<TrashScan> scan(List<TrashItem> items, {CancelToken? cancel, void Function(int entries)? onProgress}) async {
    final out = TrashScan();
    for (final item in items) {
      cancel?.check();
      try {
        final now = await ops.look(item.file.path);
        // Someone else emptied it.
        if (now == null) continue;
        if (!FileOperations.isSame(now, item.file)) throw RemoteFsException(FileFailure.changed, item.file.path);
        final before = out.entries;
        final found = await ops.scan(
          [now],
          forDeletion: true,
          cancel: cancel,
          onProgress: (n) => onProgress?.call(before + n),
        );
        out.found.add((item, found));
      } on RemoteFsException catch (e) {
        if (e.kind == FileFailure.lost || e.kind == FileFailure.cancelled) rethrow;
        out.left.add((item, e));
      }
    }
    return out;
  }

  /// Deletes for good exactly what [scan] found, which the user has agreed
  /// to. What was added or took its place since stays.
  Future<void> purge(TrashScan scan, {CancelToken? cancel, void Function(int done)? onProgress}) async {
    var done = 0;
    for (final (item, found) in scan.found) {
      cancel?.check();
      final now = await ops.look(item.file.path);
      if (now != null) {
        if (!FileOperations.isSame(now, item.file)) throw RemoteFsException(FileFailure.changed, item.file.path);
        final before = done;
        await ops.delete(found, cancel: cancel, onProgress: (n) => onProgress?.call(before + n));
      }
      done += found.entries.length;
      await ops.tolerate(() => _fs.removeFile(item.info));
    }
  }
}

/// What emptying the trash would delete.
final class TrashScan {
  final found = <(TrashItem, TreeScan)>[];

  /// What stays, and why.
  final left = <(TrashItem, RemoteFsException)>[];

  int get files => found.fold(0, (n, f) => n + f.$2.files);
  int get directories => found.fold(0, (n, f) => n + f.$2.directories);
  int get entries => files + directories;
  int get bytes => found.fold(0, (n, f) => n + f.$2.bytes);
  bool get mountsUnknown => found.any((f) => f.$2.mountsUnknown);
}
