import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'remote_file.dart';
import 'remote_fs.dart';
import 'remote_path.dart';
import 'text_file.dart';

/// Lets the user stop something that takes long.
final class CancelToken {
  final _done = Completer<void>();
  bool get isCancelled => _done.isCompleted;
  Future<void> get whenCancelled => _done.future;

  void cancel() {
    if (!_done.isCompleted) _done.complete();
  }

  void check() {
    if (isCancelled) throw const RemoteFsException(FileFailure.cancelled);
  }
}

/// A text file the user opened: what it was is needed to save it safely.
final class OpenedText {
  const OpenedText({required this.path, required this.realPath, required this.file, required this.bytes});

  /// As the user reached it, maybe through a link.
  final String path;
  final String realPath;

  /// Attributes of the real file.
  final RemoteFile file;
  final Uint8List bytes;
}

/// Everything below some chosen entries, parents before children. Links are
/// entries of their own and never followed.
final class TreeScan {
  TreeScan(this.roots);
  final List<RemoteFile> roots;
  final entries = <RemoteFile>[];
  int files = 0;
  int directories = 0;
  int bytes = 0;

  /// The server does not say where another file system begins.
  bool mountsUnknown = false;

  /// Where each directory really is. Until the deletion, a link may have
  /// taken its place.
  final _real = <String, String>{};

  void add(RemoteFile f) {
    entries.add(f);
    if (f.type == RemoteFileType.directory) {
      directories++;
    } else {
      files++;
    }
    if (f.type == RemoteFileType.file) bytes += f.size;
  }
}

/// What happens where something of the same name exists.
enum OnConflict { overwrite, keepBoth, skip }

/// The rules of the file manager, the same for a real server and the demo
/// (ADR 0029 and 0031):
///
/// * a new file is written under a hidden name and gets its own only when it
///   is complete;
/// * an existing file is never exchanged for another one, because SFTP can
///   neither show nor copy access lists (ACLs) and other attributes. New
///   content is written into it, after new and old content lie complete next
///   to it: with them a broken attempt is finished or undone;
/// * what the app creates from the content of an existing file is private,
///   as nobody can tell who was allowed to read that one;
/// * nothing is overwritten unless the caller says so;
/// * no write is repeated on its own. After [FileFailure.lost] only the
///   server knows whether the last step took effect.
final class FileOperations {
  FileOperations(this.fs, {Random? random, DateTime Function()? clock, this.onHidden, this.remember})
    : _random = random ?? Random.secure(),
      _clock = clock ?? DateTime.now;

  final RemoteFs fs;
  final Random _random;
  final DateTime Function() _clock;

  /// Told about all [HiddenFiles] of this class: `true` before they are
  /// created, `false` when they are gone. After a broken connection the
  /// caller knows what to clean up.
  final void Function(HiddenFiles hidden, {required bool exists})? onHidden;

  /// Awaited before the first byte of an existing file is overwritten, and
  /// before that is undone. If the app ends before the last one, only what
  /// was written down here leads back to what is needed to finish.
  final Future<void> Function(HiddenFiles hidden)? remember;

  /// Larger files are not overwritten: writing takes too long to trust the
  /// connection, and a second copy of both contents is needed.
  static const maxOverwrite = 8 * 1024 * 1024;

  /// Most entries one deletion, copy or download may touch.
  static const maxEntries = 20000;

  // --- Text files -----------------------------------------------------------

  /// Reads a file for the editor. Throws [FileFailure.tooMany] if it is
  /// larger than [TextFile.maxSize]. With [chosen], only if it still is that
  /// file from a list.
  Future<OpenedText> openText(String path, {RemoteFile? chosen}) async {
    final real = chosen == null ? await fs.resolve(path) : path;
    final file = chosen ?? await fs.stat(real);
    if (file.type != RemoteFileType.file) throw RemoteFsException(FileFailure.unsupported, path);
    return OpenedText(path: path, realPath: real, file: file, bytes: await _readSmall(real, file));
  }

  /// The content of [path], if it still is the file [seen]. Whoever may
  /// write to the directory could have put a link to something secret there.
  Future<Uint8List> _readSmall(String path, RemoteFile seen, {int limit = TextFile.maxSize}) async {
    final out = BytesBuilder(copy: false);
    // Not the reported size: files below /proc claim to be empty.
    await for (final chunk in fs.read(path, expect: seen)) {
      out.add(chunk);
      if (out.length > limit) throw RemoteFsException(FileFailure.tooMany, path);
    }
    return out.takeBytes();
  }

  /// The end of a large text file, from the start of a line.
  Future<String> readTail(String path, {int length = 128 * 1024}) async {
    final file = await fs.stat(path);
    if (file.type != RemoteFileType.file) throw RemoteFsException(FileFailure.unsupported, path);
    final offset = max(0, file.size - length);
    final out = BytesBuilder(copy: false);
    await for (final chunk in fs.read(path, offset: offset, length: min(length, file.size - offset))) {
      out.add(chunk);
    }
    final bytes = out.takeBytes();
    if (bytes.contains(0)) throw RemoteFsException(FileFailure.unsupported, path);
    final text = utf8.decode(bytes, allowMalformed: true);
    final line = text.indexOf('\n');
    return offset > 0 && line >= 0 ? text.substring(line + 1) : text;
  }

  /// Saves [content] into the file [opened] and returns it as it is now. It
  /// stays the same file, with everything the system knows about it. The
  /// former version is kept next to it (see [versions]).
  ///
  /// * [FileFailure.changed]: someone else changed or deleted the file.
  ///   With [force] their version becomes the former one.
  /// * [FileFailure.attributes]: nothing can be created in the directory, so
  ///   there is no way back if writing breaks off. Without [backup] it is
  ///   written nevertheless.
  Future<OpenedText> saveText(OpenedText opened, Uint8List content, {bool force = false, bool backup = true}) async {
    final path = opened.realPath;
    final Uint8List current;
    final RemoteFile now;
    try {
      now = await fs.stat(path, followLinks: false);
      if (now.type != RemoteFileType.file) throw RemoteFsException(FileFailure.changed, path);
      current = await _readSmall(path, now);
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.tooMany) throw RemoteFsException(FileFailure.changed, path);
      if (e.kind != FileFailure.notFound) rethrow;
      if (!force) throw RemoteFsException(FileFailure.changed, path, 'deleted');
      return _reopen(opened, content, () => _createLike(path, content, opened.file));
    }
    if (!force && !sameBytes(current, opened.bytes)) {
      // An earlier attempt whose answer was lost.
      if (sameBytes(current, content)) return _reopen(opened, content, () async {});
      throw RemoteFsException(FileFailure.changed, path);
    }

    if (!backup) {
      await _checkRoom(path, content.length);
      return _reopen(opened, content, () => _writeInto(path, content, former: current, was: now));
    }
    // May it be written at all? Before anything is created.
    await (await fs.openForWriting(path)).abort();
    await _staged(path, (hidden) async {
      await _put(hidden, hidden.data, content);
      await _put(hidden, hidden.former, current, owner: now);
      await _overwrite(hidden, content, former: current, was: now);
      await _keepVersion(hidden.former, path);
      await fs.removeFile(hidden.ready);
    });
    return _reopen(opened, content, () async {});
  }

  Future<OpenedText> _reopen(OpenedText was, Uint8List content, Future<void> Function() write) async {
    await write();
    return OpenedText(path: was.path, realPath: was.realPath, file: await fs.stat(was.realPath), bytes: content);
  }

  /// A new file with [content]; fails with [FileFailure.exists].
  Future<void> createText(String path, Uint8List content) async {
    final writer = await fs.create(path);
    try {
      await _send(writer, content);
      await writer.close();
    } on Object {
      await writer.abort();
      rethrow;
    }
  }

  /// In the place of a deleted file. Whether that one had an access list is
  /// not known any more, so only its owner may open the new one.
  Future<void> _createLike(String path, Uint8List content, RemoteFile like) => _staged(path, (hidden) async {
    await _put(hidden, hidden.data, content, owner: like);
    await fs.rename(hidden.data, path);
  });

  // --- Hidden files ---------------------------------------------------------

  /// Runs [action] with a place for new content next to [target], and
  /// removes what is left of it.
  Future<void> _staged(String target, Future<void> Function(HiddenFiles hidden) action) async {
    final hidden = hiddenFor(target);
    try {
      await _prepare(hidden, private: true);
      await action(hidden);
      await _clear(hidden);
    } on Object catch (e) {
      if (!_isLost(e)) await discard(hidden, undo: true);
      if (e is RemoteFsException &&
          e.kind == FileFailure.permission &&
          RemotePath.isWithin(e.path ?? '', hidden.path)) {
        throw RemoteFsException(FileFailure.attributes, RemotePath.parent(target), 'directory');
      }
      rethrow;
    }
    onHidden?.call(hidden, exists: false);
  }

  bool _isLost(Object e) => fs.isClosed || e is RemoteFsException && e.kind == FileFailure.lost;

  static const _onlyOwner = 0x1c0;

  /// A directory only the signed-in user can enter, from its first moment
  /// on: nobody else can read new content early, or put a link in its place.
  ///
  /// Some file systems choose the permissions themselves (/etc/pve): there,
  /// hidden files have to do. Anywhere else a directory that is not private
  /// is not the one that was made, and nothing [private] goes there.
  Future<void> _prepare(HiddenFiles hidden, {required bool private}) async {
    onHidden?.call(hidden, exists: true);
    try {
      await fs.makeDirectory(hidden.path, mode: _onlyOwner);
      final made = await fs.stat(hidden.path, followLinks: false);
      if (made.type == RemoteFileType.directory && (made.mode ?? 0) & 0x1ff == _onlyOwner) {
        hidden
          ..isDirectory = true
          ..uid = made.uid;
        return;
      }
      await fs.removeDirectory(hidden.path);
    } on RemoteFsException catch (e) {
      if (e.kind != FileFailure.failed && e.kind != FileFailure.unsupported) rethrow;
    }
    if (private && await _keepsModes(hidden.path)) {
      throw RemoteFsException(FileFailure.attributes, RemotePath.parent(hidden.path), 'directory');
    }
    hidden.isDirectory = false;
  }

  /// Whether files at [path], where nothing is yet, get the permissions
  /// they are given.
  Future<bool> _keepsModes(String path) async {
    final file = await fs.create(path);
    try {
      final mode = (await file.stat()).mode;
      if (mode == null) return false;
      await _tolerate(() => file.setMode(mode == 0x180 ? 0x100 : 0x180));
      return (await file.stat()).mode != mode;
    } finally {
      await file.abort();
      await fs.removeFile(path);
    }
  }

  /// Creates [path], one of the [hidden] files. If [private], it is empty
  /// until it is certain that nobody else could open it.
  Future<(RemoteWriter, RemoteFile)> _create(HiddenFiles hidden, String path, {bool private = true}) async {
    final writer = await fs.create(path, private: private);
    try {
      final made = await writer.stat();
      if (hidden.isDirectory!) {
        final ours = made.uid == hidden.uid && (!private || await _isInside(hidden, path));
        if (!ours) throw RemoteFsException(FileFailure.changed, hidden.path);
      }
      return (writer, made);
    } on Object {
      await writer.abort();
      rethrow;
    }
  }

  /// Whether [path] was created in the private directory, and not in another
  /// one that had its name for a moment. SFTP cannot ask both at once; so
  /// often in turn, that nobody can swap them in time.
  Future<bool> _isInside(HiddenFiles hidden, String path) async {
    final looks = await Future.wait([
      for (var i = 0; i < 16; i++) ...[_look(hidden.path), _look(path)],
    ]);
    for (final (i, f) in looks.indexed) {
      final right = i.isEven
          ? f?.type == RemoteFileType.directory && (f!.mode ?? 0) & 0x1ff == _onlyOwner
          : f?.type == RemoteFileType.file;
      if (!right || f!.uid != hidden.uid) return false;
    }
    return true;
  }

  Future<RemoteFile?> _look(String path) async {
    try {
      return await fs.stat(path, followLinks: false);
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.notFound) return null;
      rethrow;
    }
  }

  /// After success only the empty directory is left. That it goes is not
  /// part of the success.
  Future<void> _clear(HiddenFiles hidden) async {
    if (hidden.isDirectory!) await _tolerate(() => fs.removeDirectory(hidden.path));
  }

  /// Removes the hidden files of an attempt that ended. A file that was
  /// overwritten only in part becomes whole first: with the new content, or
  /// with [undo] (now or when it was asked for before) the old one.
  Future<void> discard(HiddenFiles hidden, {bool undo = false}) async {
    if (undo) hidden.undo = true;
    try {
      final top = await _look(hidden.path);
      hidden.isDirectory ??= top?.type == RemoteFileType.directory;
      if (hidden.hasBegun && await _look(hidden.ready) != null) await _recover(hidden);
      for (final f in [hidden.former, hidden.ready, hidden.data]) {
        if (await _look(f) != null) await fs.removeFile(f);
      }
      if (hidden.isDirectory! && top != null) await fs.removeDirectory(hidden.path);
    } on RemoteFsException {
      // The caller still knows of it.
      return;
    }
    onHidden?.call(hidden, exists: false);
  }

  /// Whether the content of an interrupted attempt is no longer in its
  /// hidden place. Only the last step takes it away.
  Future<bool> isGone(HiddenFiles hidden) async =>
      await _look(hidden.data) == null && await _look(hidden.ready) == null;

  /// Whether the interrupted attempt [hidden] can go on: what is there must
  /// surely be what this app left. In a directory its name says so.
  Future<bool> _isOurs(HiddenFiles hidden) async {
    final data = await _look(hidden.data) ?? await _look(hidden.ready);
    return data != null && data.type == RemoteFileType.file && data.uid == hidden.uid;
  }

  /// Writes [content] into the new private file [path] of [hidden]. It may
  /// get the owner of [owner], but never its permissions.
  Future<void> _put(HiddenFiles hidden, String path, Uint8List content, {RemoteFile? owner}) async {
    final (writer, made) = await _create(hidden, path);
    try {
      await _send(writer, content);
      if (!sameBytes(await writer.read(content.length + 1), content)) {
        throw RemoteFsException(FileFailure.incomplete, path);
      }
      if (owner?.uid != null && (owner!.uid != made.uid || owner.gid != made.gid)) {
        await _tolerate(() => writer.setOwner(owner.uid!, owner.gid!));
      }
      await writer.close();
    } on Object {
      await writer.abort();
      rethrow;
    }
  }

  Future<void> _send(RemoteWriter writer, Uint8List content) async {
    for (var i = 0; i < content.length; i += chunkSize) {
      await writer.add(Uint8List.sublistView(content, i, min(i + chunkSize, content.length)));
    }
    await writer.flush();
  }

  // --- Overwriting ----------------------------------------------------------

  /// Overwriting must not run out of space halfway. Some file systems need
  /// room even for what replaces something.
  Future<void> _checkRoom(String path, int size) async {
    final room = await fs.fileSystem(RemotePath.parent(path));
    // The files of the kernel need none and have none.
    if (room != null && room.total > 0 && room.free < size + 2 * chunkSize) {
      throw RemoteFsException(FileFailure.noSpace, path);
    }
  }

  /// The existing file [path], if [size] bytes may be written into it.
  Future<RemoteFile> _checkOverwrite(String path, int? size) async {
    final old = await _look(path);
    if (old == null) throw RemoteFsException(FileFailure.notFound, path);
    if (old.type != RemoteFileType.file) throw RemoteFsException(FileFailure.exists, path);
    if (old.size > maxOverwrite || (size ?? 0) > maxOverwrite) throw RemoteFsException(FileFailure.unsafe, path);
    return old;
  }

  /// Writes [content], which is complete in [hidden], into the file it is
  /// for. From the first byte on, the name `ready` says that this has begun.
  Future<RemoteFile> _overwrite(
    HiddenFiles hidden,
    Uint8List content, {
    required Uint8List former,
    required RemoteFile was,
  }) async {
    await _checkRoom(hidden.target, content.length);
    hidden
      ..directory = await fs.resolve(RemotePath.parent(hidden.target))
      ..was = was;
    await fs.rename(hidden.data, hidden.ready);
    try {
      await remember?.call(hidden);
      return await _writeInto(hidden.target, content, former: former, was: was, hidden: hidden);
    } on Object catch (e) {
      // Nothing to recover if the file is as it was.
      if (!_isLost(e) && !hidden._torn) await fs.rename(hidden.ready, hidden.data);
      rethrow;
    }
  }

  /// Writes [content] into the existing file [path], if that really is the
  /// file [was] with the content [former]: its name may lead somewhere else
  /// by now. Any error but a lost connection is undone, except if that
  /// [recovers] an earlier attempt: then the next connection tries again.
  Future<RemoteFile> _writeInto(
    String path,
    Uint8List content, {
    required Uint8List former,
    required RemoteFile was,
    HiddenFiles? hidden,
    HiddenFiles? recovers,
  }) async {
    final original = recovers?.was ?? was;
    final file = await fs.openForWriting(path, readable: true);
    try {
      final open = await file.stat();
      if (open.type != RemoteFileType.file ||
          !isSame(open, was) ||
          !sameBytes(await file.read(former.length + 1), former)) {
        throw RemoteFsException(FileFailure.changed, path);
      }
      if (open.size != former.length) {
        // A switch of the kernel: takes what is written as a whole.
        await _send(file, content);
        await file.close();
        return open;
      }
      hidden?._torn = true;
      try {
        await _send(file, content);
        // Last: until then it is known what is still missing.
        if (content.length < former.length) {
          // Cutting would take away what someone else added meanwhile.
          if ((await file.stat()).size != former.length) throw RemoteFsException(FileFailure.changed, path);
          await file.setSize(content.length);
        }
        if (!sameBytes(await file.read(content.length), content)) {
          throw RemoteFsException(FileFailure.incomplete, path);
        }
      } on RemoteFsException catch (e) {
        if (_isLost(e) || recovers != null) rethrow;
        await file.restart();
        if (hidden != null) {
          hidden.undo = true;
          await remember?.call(hidden);
        }
        await _send(file, former);
        if (content.length > former.length && (await file.stat()).size <= content.length) {
          await file.setSize(former.length);
        }
        await _restoreMode(file, original);
        if (!sameBytes(await file.read(former.length), former)) throw RemoteFsException(FileFailure.incomplete, path);
        await file.close();
        hidden?._torn = false;
        rethrow;
      }
      final now = await _restoreMode(file, original);
      // Network drives and quotas may tell only now that something is missing.
      await file.close();
      hidden?._torn = false;
      return now;
    } on Object {
      await file.abort();
      rethrow;
    }
  }

  /// Writing takes the special permissions of programs away. They come back
  /// if nothing else was changed.
  Future<RemoteFile> _restoreMode(RemoteWriter file, RemoteFile was) async {
    final now = await file.stat();
    final mode = was.mode;
    if (mode == null || now.mode == null || now.mode == mode) return now;
    if (now.uid != was.uid || now.gid != was.gid || now.mode! & 0x1ff != mode & 0x1ff) return now;
    await _tolerate(() => file.setMode(mode));
    return file.stat();
  }

  /// Makes the file [hidden] belongs to whole after an attempt that broke
  /// off while writing. Returns whether it has the new content.
  ///
  /// Only for an attempt that had begun: before that, somebody else could
  /// have learned the names of the [hidden] files. Only the same file is
  /// touched, in exactly the state such an attempt leaves; what
  /// was added at its end since stays there. If someone else changed it,
  /// theirs stays, and what was there before is kept as a former version.
  Future<bool> _recover(HiddenFiles hidden, {bool resuming = false}) async {
    final target = hidden.target;
    final was = hidden.was!;
    await _stays(RemotePath.parent(target), hidden.directory!);
    Future<(RemoteFile, Uint8List)?> read(String path) async {
      final f = await _look(path);
      if (f == null || f.type != RemoteFileType.file || f.size > maxOverwrite) return null;
      return (f, await _readSmall(path, f, limit: maxOverwrite));
    }

    final content = (await read(hidden.ready))?.$2;
    if (content == null) throw RemoteFsException(FileFailure.changed, hidden.path);
    final former = (await read(hidden.former))?.$2;
    final now = await read(target);
    final there = now?.$1.uid == was.uid && now?.$1.gid == was.gid ? now?.$2 : null;
    // Without the old content the attempt was over, or had not begun.
    if (former == null) return there != null && sameBytes(there, content);
    final wanted = hidden.undo ? former : content;
    if (there != null && sameBytes(there, former) && !(resuming && !hidden.undo)) return false;
    var whole = there != null && sameBytes(there, wanted);
    if (there != null && !whole) {
      final untouched = sameBytes(there, former);
      if (untouched || isPartlyWritten(there, content, former, undoing: hidden.undo)) {
        final all = BytesBuilder()..add(wanted);
        final longer = max(content.length, former.length);
        if (there.length > longer) all.add(Uint8List.sublistView(there, longer));
        await _writeInto(target, all.takeBytes(), former: there, was: now!.$1, recovers: hidden);
        whole = true;
      }
    }
    if (whole && hidden.undo) return false;
    if (!resuming) await _keepVersion(hidden.former, target);
    return whole;
  }

  /// Whether [there] is what is left if writing [content] over [former]
  /// stops somewhere, or if [undoing] that does: every part is from one of
  /// them. What was added at the end since does not count.
  static bool isPartlyWritten(Uint8List there, Uint8List content, Uint8List former, {bool undoing = false}) {
    if (there.length < (undoing ? min(content.length, former.length) : former.length)) return false;
    var begun = false;
    var isNew = true;
    for (var i = 0; i < there.length && i < max(content.length, former.length); i++) {
      // Each part is written as a whole, or its beginning is.
      if (i % chunkSize == 0) isNew = true;
      final fromNew = i < content.length && there[i] == content[i];
      // Behind the old end there is nothing yet.
      final fromOld = there[i] == (i < former.length ? former[i] : 0);
      if (!fromNew && !fromOld) return false;
      if (!fromNew) isNew = false;
      if (!fromOld && !isNew && !undoing) return false;
      begun = begun || !fromOld || i >= former.length;
    }
    return begun || undoing;
  }

  /// Works on the open file, not on its name: in a directory of another
  /// user, the name may lead somewhere else by now. Owner first: changing it
  /// clears special permissions. Returns whether the file is now like [like].
  Future<bool> _adopt(RemoteWriter file, RemoteFile like) async {
    var now = await file.stat();
    if (like.uid != null && (now.uid != like.uid || now.gid != like.gid)) {
      await _tolerate(() => file.setOwner(like.uid!, like.gid!));
      now = await file.stat();
    }
    if (now.uid != like.uid || now.gid != like.gid) return false;
    if (like.mode != null && now.mode != like.mode) {
      await _tolerate(() => file.setMode(like.mode!));
      now = await file.stat();
    }
    return now.mode == like.mode;
  }

  /// Whether two looks at a file show the same state of the same file.
  static bool isSame(RemoteFile a, RemoteFile b) =>
      a.size == b.size && a.modified == b.modified && a.mode == b.mode && a.uid == b.uid && a.gid == b.gid;

  // --- Former versions ------------------------------------------------------

  /// Gives the hidden file [from] the name of a former version of [path].
  Future<void> _keepVersion(String from, String path) async {
    final t = _clock().toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp = '${t.year}${two(t.month)}${two(t.day)}-${two(t.hour)}${two(t.minute)}${two(t.second)}';
    final base = RemotePath.join(RemotePath.parent(path), '.${_short(RemotePath.name(path))}.$stamp');
    for (var n = 1; ; n++) {
      try {
        return await fs.rename(from, '$base${n == 1 ? '' : '-$n'}.gatget.bak');
      } on RemoteFsException catch (e) {
        if (e.kind != FileFailure.exists || n >= 20) rethrow;
      }
    }
  }

  /// Former versions that [saveText] kept of [path], the latest first.
  Future<List<RemoteFile>> versions(String path) async {
    final real = await fs.resolve(path);
    final pattern = RegExp(
      '^${RegExp.escape('.${_short(RemotePath.name(real))}.')}'
      r'(\d{8}-\d{6})(?:-(\d+))?\.gatget\.bak$',
    );
    // Two within one second are told apart by a number.
    String order(RemoteFile f) {
      final m = pattern.firstMatch(f.name)!;
      return '${m[1]}${(m[2] ?? '1').padLeft(3, '0')}';
    }

    return (await fs.list(RemotePath.parent(real)))
        .where((f) => f.type == RemoteFileType.file && pattern.hasMatch(f.name))
        .toList()
      ..sort((a, b) => order(b).compareTo(order(a)));
  }

  // --- Transfers --------------------------------------------------------------

  static const chunkSize = 32 * 1024;

  /// Hidden names next to [path] that nothing else uses.
  HiddenFiles hiddenFor(String path) {
    String id(int bytes) => List.generate(bytes, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    return HiddenFiles(
      path: RemotePath.join(RemotePath.parent(path), '.${_short(RemotePath.name(path))}.${id(4)}.gatget.tmp'),
      target: path,
      key: id(16),
    );
  }

  /// Leaves room for what is added to a name.
  static String _short(String name) {
    final out = StringBuffer();
    var bytes = 0;
    for (final r in name.runes) {
      final c = String.fromCharCode(r);
      bytes += utf8.encode(c).length;
      if (bytes > 200) break;
      out.write(c);
    }
    return out.toString();
  }

  /// Writes a stream of unknown origin to [target]: an upload or a copy.
  ///
  /// [open] gives the content from a position on. With [resume], the hidden
  /// file of an interrupted attempt, only the rest is sent. After
  /// [FileFailure.lost] the hidden file stays for that; after everything
  /// else it is removed. [onFinishing] gets the complete file just before it
  /// takes its name, or right after it was overwritten: only that tells later
  /// whether it did.
  ///
  /// With [overwrite] the content goes into the existing file, which keeps
  /// its owner, permissions and access list. A new file that is [like]
  /// another one is private, unless [keepAccess].
  ///
  /// [stay] throws if the directory is no longer the one that was meant.
  Future<void> writeFile({
    required String target,
    required Stream<Uint8List> Function(int offset) open,
    required int? size,
    bool overwrite = false,
    RemoteFile? like,
    bool keepAccess = false,
    HiddenFiles? resume,
    void Function(HiddenFiles hidden)? onStarted,
    void Function(RemoteFile written)? onFinishing,
    Future<void> Function()? stay,
    void Function(int bytes)? onProgress,
    CancelToken? cancel,
  }) async {
    final hidden = resume ?? hiddenFor(target);
    var sent = 0;
    RemoteWriter? writer;
    try {
      cancel?.check();
      if (stay == null) {
        final directory = RemotePath.parent(target);
        final real = await fs.resolve(directory);
        stay = () => _stays(directory, real);
      } else {
        await stay();
      }
      if (overwrite && resume == null) await _checkOverwrite(target, size);
      if (resume == null) {
        final private = overwrite || like != null;
        await _prepare(hidden, private: private);
        await stay();
        // In a directory of its own the permissions may be the usual ones.
        final RemoteFile made;
        (writer, made) = await _create(hidden, hidden.data, private: private);
        hidden.uid = made.uid;
        onStarted?.call(hidden);
      } else {
        if (await _look(hidden.path) == null && await isGone(hidden)) {
          throw RemoteFsException(FileFailure.changed, target);
        }
        if (!await _isOurs(hidden)) {
          await discard(hidden);
          return await writeFile(
            target: target,
            open: open,
            size: size,
            overwrite: overwrite,
            like: like,
            keepAccess: keepAccess,
            onStarted: onStarted,
            onFinishing: onFinishing,
            stay: stay,
            onProgress: onProgress,
            cancel: cancel,
          );
        }
        if (overwrite && hidden.hasBegun && await _look(hidden.ready) != null) {
          // Everything had arrived; only writing it into the file broke off,
          // or taking it back after an error.
          final whole = await _recover(hidden, resuming: true);
          if (!whole) throw RemoteFsException(hidden.undo ? FileFailure.failed : FileFailure.changed, target);
          return await _finishOverwrite(hidden, await fs.stat(target, followLinks: false), onFinishing);
        }
        if (hidden.hasBegun) {
          // It had not come to that after all, and begins anew.
          hidden
            ..was = null
            ..directory = null;
          await remember?.call(hidden);
        }
        // The server writes in order, so what is there is complete.
        final there = await fs.stat(hidden.data, followLinks: false);
        sent = there.size;
        if (size != null && sent > size) throw RemoteFsException(FileFailure.incomplete, target);
        writer = await fs.openForWriting(hidden.data, offset: sent, readable: overwrite);
        // Really that file, and not where someone let its name lead.
        if (!isSame(await writer.stat(), there)) throw RemoteFsException(FileFailure.changed, target);
      }
      onProgress?.call(sent);
      await for (final chunk in open(sent)) {
        cancel?.check();
        await writer.add(chunk);
        sent += chunk.length;
        onProgress?.call(sent);
      }
      cancel?.check();
      await writer.flush();
      final written = await writer.stat();
      if (written.size != sent || size != null && sent != size) {
        throw RemoteFsException(FileFailure.incomplete, target);
      }
      if (overwrite) {
        final old = await _checkOverwrite(target, sent);
        // From the open file: this is surely what was sent.
        final content = await writer.read(sent + 1);
        if (content.length != sent) throw RemoteFsException(FileFailure.incomplete, target);
        await writer.close();
        writer = null;
        await stay();
        cancel?.check();
        final former = await _readSmall(target, old, limit: maxOverwrite);
        // An attempt before this one may have begun with it.
        if (await _look(hidden.former) != null) await fs.removeFile(hidden.former);
        await _put(hidden, hidden.former, former, owner: old);
        final now = await _overwrite(hidden, content, former: former, was: old);
        return await _finishOverwrite(hidden, now, onFinishing);
      }
      if (like != null) await _copyAttributes(writer, like, keepAccess: keepAccess);
      onFinishing?.call(await writer.stat());
      await writer.close();
      writer = null;
      await stay();
      cancel?.check();
      await fs.rename(hidden.data, target);
      await _clear(hidden);
    } on Object catch (e) {
      await writer?.abort();
      if (!_isLost(e)) await discard(hidden, undo: true);
      rethrow;
    }
    onHidden?.call(hidden, exists: false);
  }

  Future<void> _finishOverwrite(
    HiddenFiles hidden,
    RemoteFile now,
    void Function(RemoteFile written)? onFinishing,
  ) async {
    onFinishing?.call(now);
    if (await _look(hidden.former) != null) await fs.removeFile(hidden.former);
    await fs.removeFile(hidden.ready);
    await _clear(hidden);
    onHidden?.call(hidden, exists: false);
  }

  /// What the owner may do, and nobody else.
  static int _privateMode(int mode) => mode & _onlyOwner;

  /// Like `cp -p`: owner if allowed, special permissions only with it. But
  /// without [keepAccess] only for the owner: an access list of the original
  /// may have been stricter than its permissions say.
  Future<void> _copyAttributes(RemoteWriter file, RemoteFile like, {required bool keepAccess}) async {
    final mode = like.mode;
    if (keepAccess) {
      final own = await _adopt(file, like);
      if (!own && mode != null) await _tolerate(() => file.setMode(mode & 0x1ff));
    } else {
      if (like.uid != null) await _tolerate(() => file.setOwner(like.uid!, like.gid!));
      if (mode != null) await _tolerate(() => file.setMode(_privateMode(mode)));
    }
    if (like.modified case final at?) await _tolerate(() => file.setModified(at));
  }

  /// Whether [directory] still leads to [real].
  Future<void> _stays(String directory, String real) async {
    if (await fs.resolve(directory) != real) throw RemoteFsException(FileFailure.changed, directory);
  }

  /// The same for a directory this app made, with the permissions
  /// [_ownDirectory]. No other directory has those: whatever took its name
  /// keeps its attributes. Where it cannot be told, it stays private and the
  /// answer is `false`.
  Future<bool> _copyDirectoryAttributes(String path, RemoteFile like, {required bool keepAccess}) async {
    final RemoteWriter directory;
    try {
      directory = await fs.openForAttributes(path);
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.lost) rethrow;
      return false;
    }
    try {
      final now = await directory.stat();
      // A directory may hand on its group (02000).
      if (now.type != RemoteFileType.directory || (now.mode ?? 0) & ~0x400 != _ownDirectory) return false;
      await _copyAttributes(directory, like, keepAccess: keepAccess);
      return true;
    } finally {
      await directory.abort();
    }
  }

  /// Private, and with a bit nobody sets for that.
  static const _ownDirectory = 0x3c0;

  Future<void> _tolerate(Future<void> Function() change) async {
    try {
      await change();
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.lost) rethrow;
    }
  }

  // --- Whole directories ------------------------------------------------------

  /// Looks at everything below [roots]. With [forDeletion] it refuses what
  /// must not be deleted, and directories where something else is mounted:
  /// deleting them would empty a network share or a disk.
  Future<TreeScan> scan(
    List<RemoteFile> roots, {
    bool forDeletion = false,
    CancelToken? cancel,
    void Function(int entries)? onProgress,
  }) async {
    final scan = TreeScan([
      // What lies in another chosen directory goes with it.
      for (final (i, r) in roots.indexed)
        if (!roots.indexed.any(
          (o) => o.$1 != i && RemotePath.isWithin(r.path, o.$2.path) && (o.$2.path != r.path || o.$1 < i),
        ))
          r,
    ]);
    for (final root in scan.roots) {
      if (root.hasUnreadableName) throw RemoteFsException(FileFailure.unsupported, root.path);
      if (forDeletion) await checkRemovable(root.path);
      final top = await fs.stat(root.path, followLinks: false);
      scan.add(top);
      final above = RemotePath.parent(top.path);
      if (forDeletion) scan._real[above] = await fs.resolve(above);
      if (top.type != RemoteFileType.directory) continue;
      final home = forDeletion ? await fs.fileSystem(above) : null;
      if (forDeletion && home == null) scan.mountsUnknown = true;
      final open = [top.path];
      while (open.isNotEmpty) {
        cancel?.check();
        final directory = open.removeLast();
        if (forDeletion) {
          scan._real[directory] = RemotePath.join(
            scan._real[RemotePath.parent(directory)]!,
            RemotePath.name(directory),
          );
        }
        if (home != null && (await fs.fileSystem(directory))?.id != home.id) {
          throw RemoteFsException(FileFailure.mountPoint, directory);
        }
        for (final f in await fs.list(directory)) {
          if (f.hasUnreadableName) throw RemoteFsException(FileFailure.unsupported, f.path);
          scan.add(f);
          if (f.type == RemoteFileType.directory) open.add(f.path);
          if (scan.entries.length > maxEntries) throw RemoteFsException(FileFailure.tooMany, root.path);
        }
        onProgress?.call(scan.entries.length);
      }
    }
    return scan;
  }

  /// Deletes exactly what [scan] found. A directory that got new content
  /// meanwhile stays, and the deletion ends there.
  Future<void> delete(TreeScan scan, {CancelToken? cancel, void Function(int done)? onProgress}) async {
    var done = 0;
    String? checked;
    // Backwards: children before their directory.
    for (final f in scan.entries.reversed) {
      cancel?.check();
      final directory = RemotePath.parent(f.path);
      if (directory != checked || done % 20 == 0) {
        if (await fs.resolve(directory) != scan._real[directory]) {
          throw RemoteFsException(FileFailure.changed, directory);
        }
        checked = directory;
      }
      if (f.type == RemoteFileType.directory) {
        await fs.removeDirectory(f.path);
      } else {
        await fs.removeFile(f.path);
      }
      onProgress?.call(++done);
    }
  }

  static const _systemDirectories = {
    ...['bin', 'boot', 'dev', 'etc', 'home', 'lib', 'lib32', 'lib64', 'libx32', 'media', 'mnt', 'opt', 'proc'],
    ...['root', 'run', 'sbin', 'srv', 'sys', 'tmp', 'usr', 'var'],
  };
  static const _systemPaths = {
    ...['/boot/efi', '/boot/grub', '/etc/apt', '/etc/network', '/etc/pve', '/etc/ssh', '/etc/systemd'],
    ...['/usr/bin', '/usr/lib', '/usr/lib32', '/usr/lib64', '/usr/sbin', '/usr/share', '/var/cache', '/var/lib'],
    ...['/var/lib/docker', '/var/lib/dpkg', '/var/lib/lxc', '/var/lib/pve-cluster', '/var/lib/vz', '/var/log'],
  };

  /// Refuses to delete or move what the system needs to run.
  Future<void> checkRemovable(String path) async {
    final real = path == RemotePath.root
        ? path
        : RemotePath.join(await fs.resolve(RemotePath.parent(path)), RemotePath.name(path));
    final top = real.split('/');
    final virtual = top.length > 2 && const {'dev', 'proc', 'sys'}.contains(top[1]);
    if (real == RemotePath.root ||
        top.length == 2 && _systemDirectories.contains(top[1]) ||
        virtual ||
        _systemPaths.contains(real)) {
      throw RemoteFsException(FileFailure.protected, path);
    }
  }

  /// Renames or moves within one file system. It stays the same file with
  /// all its attributes, and nothing is ever replaced by it.
  Future<void> move(String from, String to) async {
    if (RemotePath.isWithin(to, from)) throw RemoteFsException(FileFailure.intoItself, from);
    await checkRemovable(from);
    final target = RemotePath.join(await fs.resolve(RemotePath.parent(to)), RemotePath.name(to));
    final file = await fs.stat(from, followLinks: false);
    if (file.type == RemoteFileType.directory && RemotePath.isWithin(target, await fs.resolve(from))) {
      throw RemoteFsException(FileFailure.intoItself, from);
    }
    try {
      await fs.rename(from, to);
    } on RemoteFsException catch (e) {
      if (e.kind != FileFailure.failed) rethrow;
      final here = await fs.fileSystem(RemotePath.parent(from));
      final there = await fs.fileSystem(RemotePath.parent(to));
      if (RemotePath.parent(from) == RemotePath.parent(to)) rethrow;
      // Without an answer this is the likely reason, and copying is asked
      // for before it happens.
      if (here != null && there != null && here.id == there.id) rethrow;
      throw RemoteFsException(FileFailure.crossDevice, from);
    }
  }

  /// Copies [root] with everything [scan] found below it to [to]. The data
  /// goes through this device: SFTP has no copy command. Copies are private
  /// unless [keepAccess].
  ///
  /// Returns how many special files (sockets, devices) were left out.
  Future<int> copy(
    RemoteFile root,
    TreeScan scan,
    String to, {
    bool overwrite = false,
    bool keepAccess = false,
    CancelToken? cancel,
    void Function(HiddenFiles hidden)? onStarted,
    void Function(int bytes)? onProgress,
  }) async {
    final parent = await fs.resolve(RemotePath.parent(to));
    if (root.type == RemoteFileType.directory &&
        RemotePath.isWithin(RemotePath.join(parent, RemotePath.name(to)), await fs.resolve(root.path))) {
      throw RemoteFsException(FileFailure.intoItself, root.path);
    }
    var skipped = 0;
    var before = 0;
    final directories = <(String, RemoteFile)>[];
    // Where each destination directory really is. Copying takes long enough
    // for someone else to put a link in its place.
    final real = {RemotePath.parent(to): parent};
    for (final f in scan.entries.where((f) => RemotePath.isWithin(f.path, root.path))) {
      cancel?.check();
      final target = '$to${f.path.substring(root.path.length)}';
      final directory = RemotePath.parent(target);
      Future<void> stay() => _stays(directory, real[directory]!);
      switch (f.type) {
        case RemoteFileType.directory:
          // Private until everything is in it.
          await stay();
          await fs.makeDirectory(target, mode: _ownDirectory);
          real[target] = RemotePath.join(real[directory]!, RemotePath.name(target));
          directories.add((target, f));
        case RemoteFileType.link:
          await stay();
          await fs.makeLink(target, await fs.readLink(f.path));
        case RemoteFileType.special:
          skipped++;
        case RemoteFileType.file:
          await writeFile(
            target: target,
            open: (offset) => fs.read(f.path, offset: offset, length: f.size - offset, expect: f),
            size: f.size,
            overwrite: overwrite,
            like: f,
            keepAccess: keepAccess,
            stay: stay,
            onStarted: onStarted,
            onProgress: (n) => onProgress?.call(before + n),
            cancel: cancel,
          );
          before += f.size;
      }
    }
    var same = true;
    // Last, because a read-only directory would refuse its own content.
    for (final (path, like) in directories.reversed) {
      await _stays(path, real[path]!);
      if (!await _copyDirectoryAttributes(path, like, keepAccess: keepAccess)) same = false;
    }
    // Everything is there, but not as it was asked for.
    if (keepAccess && !same) throw RemoteFsException(FileFailure.attributes, to, 'copied');
    return skipped;
  }

  /// The nine permission bits; special bits stay as they are. Links have no
  /// permissions of their own.
  Future<void> changeMode(RemoteFile file, int bits) async {
    final now = await fs.stat(file.path, followLinks: false);
    if (now.type == RemoteFileType.link || now.mode == null) {
      throw RemoteFsException(FileFailure.unsupported, file.path);
    }
    final mode = now.mode! & ~0x1ff | bits & 0x1ff;
    if (now.type == RemoteFileType.file) {
      final RemoteWriter open;
      try {
        open = await fs.openForAttributes(file.path);
      } on RemoteFsException catch (e) {
        // One's own file without the right to read it: only its name is left.
        if (e.kind != FileFailure.permission) rethrow;
        return await fs.setMode(file.path, mode);
      }
      try {
        if (!isSame(await open.stat(), now)) throw RemoteFsException(FileFailure.changed, file.path);
        return await open.setMode(mode);
      } finally {
        await open.abort();
      }
    }
    await fs.setMode(file.path, mode);
  }

  /// Looks for names containing [query] below [directory], the nearest
  /// first. Skips what cannot be read, follows no links and leaves out the
  /// virtual file systems.
  Stream<RemoteFile> search(String directory, String query, {bool hidden = false, CancelToken? cancel}) async* {
    final needle = query.toLowerCase();
    final open = [directory];
    var looked = 0;
    for (var i = 0; i < open.length; i++) {
      if (cancel?.isCancelled ?? false) return;
      final List<RemoteFile> files;
      try {
        files = await fs.list(open[i]);
      } on RemoteFsException catch (e) {
        if (e.kind == FileFailure.lost) rethrow;
        continue;
      }
      for (final f in files) {
        if (++looked > maxSearched) throw RemoteFsException(FileFailure.tooMany, directory);
        if (f.isHidden && !hidden) continue;
        if (f.name.toLowerCase().contains(needle)) yield f;
        if (f.type == RemoteFileType.directory &&
            !f.hasUnreadableName &&
            !const {'/proc', '/sys', '/dev'}.contains(f.path)) {
          open.add(f.path);
        }
      }
    }
  }

  static const maxSearched = 200000;
}

/// What this app put next to a file it writes, and how to know it again:
/// new and old content in a private directory, or in hidden files.
///
/// The names in the directory are random. Nobody else can look into it, so
/// what has these names is surely from this app, whoever may have put another
/// directory in its place.
final class HiddenFiles {
  HiddenFiles({
    required this.path,
    required this.target,
    required this.key,
    this.isDirectory,
    this.uid,
    this.was,
    this.directory,
    this.undo = false,
  });

  factory HiddenFiles.fromJson(String path, Map<String, Object?> json) => HiddenFiles(
    path: path,
    target: json['target']! as String,
    key: json['key']! as String,
    isDirectory: json['directory'] as bool?,
    uid: json['uid'] as int?,
    directory: json['in'] as String?,
    undo: json['undo'] == true,
    was: switch (json['was']) {
      [final int? mode, final int? uid, final int? gid] => RemoteFile(
        path: json['target']! as String,
        type: RemoteFileType.file,
        mode: mode,
        uid: uid,
        gid: gid,
      ),
      _ => null,
    },
  );

  Map<String, Object?> toJson() => {
    'target': target,
    'key': key,
    'directory': isDirectory,
    'uid': uid,
    if (undo) 'undo': true,
    if (directory != null) 'in': directory,
    if (was case final f?) 'was': [f.mode, f.uid, f.gid],
  };

  final String path;

  /// The file they are for.
  final String target;
  final String key;

  /// `null` until the server was asked.
  bool? isDirectory;

  /// Who made them, as far as the server tells.
  int? uid;

  /// Attributes of the [target] before it was overwritten.
  RemoteFile? was;

  /// Where the directory of the [target] really was then.
  String? directory;

  /// Whether this attempt came so far that the [target] may be written.
  bool get hasBegun => was != null && directory != null;

  /// Whether a broken overwriting is to be taken back instead of finished.
  bool undo;

  /// Whether the [target] may be neither the old nor the new one.
  bool _torn = false;

  String _name(String what) =>
      isDirectory ?? true ? '$path/$key.$what' : '${path.substring(0, path.length - 4)}.$what.tmp';

  String get data => isDirectory ?? true ? _name('data') : path;

  /// The same once it is complete and being written into the target.
  String get ready => _name('ready');

  /// What was in the target.
  String get former => _name('former');
}
