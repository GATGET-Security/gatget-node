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
/// (ADR 0029):
///
/// * new content goes into a hidden file next to its destination and takes
///   its place in one step, so a broken connection never leaves half a file
///   under the real name;
/// * nothing is overwritten unless the caller says so;
/// * no write is repeated on its own. After [FileFailure.lost] only the
///   server knows whether the last step took effect.
final class FileOperations {
  FileOperations(this.fs, {Random? random, DateTime Function()? clock, this.onTemporary, this.beforeAside})
    : _random = random ?? Random.secure(),
      _clock = clock ?? DateTime.now;

  final RemoteFs fs;
  final Random _random;
  final DateTime Function() _clock;

  /// Told about every hidden file of this class: `true` before it is
  /// created, `false` when it is gone. After a broken connection the caller
  /// knows what to clean up.
  final void Function(String temporary, String target, {required bool exists})? onTemporary;

  /// Awaited before the old file is moved aside on servers that need two
  /// steps for an exchange. If the app ends in between, only what was
  /// written down here leads back to it.
  final Future<void> Function(String temporary)? beforeAside;

  /// Most entries one deletion, copy or download may touch.
  static const maxEntries = 20000;

  // --- Text files -----------------------------------------------------------

  /// Reads a file for the editor. Throws [FileFailure.tooMany] if it is
  /// larger than [TextFile.maxSize].
  Future<OpenedText> openText(String path) async {
    final real = await fs.resolve(path);
    final file = await fs.stat(real);
    if (file.type != RemoteFileType.file) throw RemoteFsException(FileFailure.unsupported, path);
    return OpenedText(path: path, realPath: real, file: file, bytes: await _readSmall(real));
  }

  Future<Uint8List> _readSmall(String path) async {
    final out = BytesBuilder(copy: false);
    // Not the reported size: files below /proc claim to be empty.
    await for (final chunk in fs.read(path)) {
      out.add(chunk);
      if (out.length > TextFile.maxSize) throw RemoteFsException(FileFailure.tooMany, path);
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

  /// Saves [content] in the place of [opened] and returns the file as it is
  /// now. The former version stays next to it (see [versions]).
  ///
  /// * [FileFailure.changed]: someone else changed or deleted the file.
  ///   With [force] their version becomes the former one.
  /// * [FileFailure.attributes]: the file cannot be exchanged without
  ///   giving it another owner or other permissions, or the directory is
  ///   not writable. With [inPlace] it is written directly instead: not in
  ///   one step, but it stays the same file.
  Future<OpenedText> saveText(
    OpenedText opened,
    Uint8List content, {
    bool force = false,
    bool inPlace = false,
    bool backup = true,
  }) async {
    final path = opened.realPath;
    final Uint8List current;
    final RemoteFile now;
    try {
      now = await fs.stat(path, followLinks: false);
      if (now.type != RemoteFileType.file) throw RemoteFsException(FileFailure.changed, path);
      current = await _readSmall(path);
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

    if (inPlace) {
      return _reopen(opened, content, () => _writeInPlace(path, content, current, now, backup: backup));
    }
    await _staged(path, (stage) async {
      await _prepare(stage, content, now);
      if (backup) await _writeVersion(path, current, now);
      await _unchanged(path, now);
      await _swap(stage, path);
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
    await _fill(writer, content);
  }

  Future<void> _createLike(String path, Uint8List content, RemoteFile like) => _staged(path, (stage) async {
    await _prepare(stage, content, like);
    await fs.rename(stage.data, path);
  });

  // --- Hidden files ---------------------------------------------------------

  /// Runs [action] with a place for new content next to [target], and
  /// removes what is left of it.
  Future<void> _staged(String target, Future<void> Function(_Stage stage) action) async {
    final temporary = temporaryFor(target);
    try {
      final stage = await _stage(temporary, target);
      await action(stage);
      await _clear(stage);
    } on Object catch (e) {
      if (!_isLost(e)) await discard(temporary, target);
      if (e is RemoteFsException && e.kind == FileFailure.permission && RemotePath.isWithin(e.path ?? '', temporary)) {
        throw RemoteFsException(FileFailure.attributes, RemotePath.parent(target), 'directory');
      }
      rethrow;
    }
    onTemporary?.call(temporary, target, exists: false);
  }

  bool _isLost(Object e) => fs.isClosed || e is RemoteFsException && e.kind == FileFailure.lost;

  /// A directory only the signed-in user can enter, from its first moment
  /// on: nobody else can read new content early, or put a link in its
  /// place. Where that is not possible (/etc/pve chooses the permissions
  /// itself), a private file has to do.
  Future<_Stage> _stage(String temporary, String target) async {
    onTemporary?.call(temporary, target, exists: true);
    try {
      await fs.makeDirectory(temporary, private: true);
    } on RemoteFsException catch (e) {
      if (e.kind != FileFailure.failed && e.kind != FileFailure.unsupported) rethrow;
      return _Stage.file(temporary);
    }
    final made = await fs.stat(temporary, followLinks: false);
    if (made.type == RemoteFileType.directory && (made.mode ?? 0) & 0x1ff == 0x1c0) {
      return _Stage.directory(temporary, made.uid);
    }
    await fs.removeDirectory(temporary);
    return _Stage.file(temporary);
  }

  /// The place an interrupted attempt left, `null` if it is gone.
  Future<_Stage?> _restage(String temporary) async {
    final f = await _look(temporary);
    if (f == null) return null;
    return f.type == RemoteFileType.directory ? _Stage.directory(temporary, f.uid) : _Stage.file(temporary);
  }

  /// The new file of [stage], after making sure that nobody put another
  /// directory in its place: a file belongs to the one who created it.
  Future<(RemoteWriter, RemoteFile)> _create(_Stage stage, {bool private = true}) async {
    final writer = await fs.create(stage.data, private: private);
    try {
      final made = await writer.stat();
      if (stage.isDirectory && made.uid != stage.uid) throw RemoteFsException(FileFailure.changed, stage.path);
      return (writer, made);
    } on Object {
      await writer.abort();
      rethrow;
    }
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
  Future<void> _clear(_Stage stage) async {
    if (stage.isDirectory) await _tolerate(() => fs.removeDirectory(stage.path));
  }

  /// Removes the hidden files of an attempt that ended. If the old file was
  /// moved aside and nothing took its place, it comes back first. If
  /// something else did, it stays as a former version.
  Future<void> discard(String temporary, String target) async {
    try {
      final stage = await _restage(temporary) ?? _Stage.file(temporary);
      if (await _look(stage.aside) != null) {
        if (await _look(target) == null) {
          await fs.rename(stage.aside, target);
        } else if (await _look(stage.data) == null) {
          // The exchange was complete.
          await fs.removeFile(stage.aside);
        } else {
          await _keepVersion(stage.aside, target);
        }
      }
      if (await _look(stage.data) != null) await fs.removeFile(stage.data);
      if (stage.isDirectory) await fs.removeDirectory(stage.path);
    } on RemoteFsException {
      // The caller still knows of it.
      return;
    }
    onTemporary?.call(temporary, target, exists: false);
  }

  /// Whether the content of an interrupted attempt is no longer in its
  /// hidden place. Only the last step takes it away.
  Future<bool> isGone(String temporary) async {
    final stage = await _restage(temporary);
    return stage == null || await _look(stage.data) == null;
  }

  /// Whether [stage] is surely what this app left as [part], and not
  /// something another user put there.
  Future<bool> _isOurs(_Stage stage, PartialFile part) async {
    if (stage.isDirectory != part.isDirectory) return false;
    final data = await _look(stage.data);
    if (data == null || data.type != RemoteFileType.file || data.uid != part.uid) return false;
    if (!stage.isDirectory) return true;
    final directory = await fs.stat(stage.path, followLinks: false);
    return (directory.mode ?? 0) & 0x1ff == 0x1c0 && directory.uid == part.uid;
  }

  /// Writes [content] into the new file of [stage], gives it owner and
  /// permissions of [like] and reads everything back.
  Future<void> _prepare(_Stage stage, Uint8List content, RemoteFile like) async {
    final (writer, _) = await _create(stage);
    await _fill(
      writer,
      content,
      finish: () async {
        if (!await _adopt(writer, like)) throw RemoteFsException(FileFailure.attributes, like.path);
      },
    );
    if (!sameBytes(await _readBack(stage.data, content.length), content)) {
      throw RemoteFsException(FileFailure.incomplete, like.path);
    }
  }

  Future<void> _fill(RemoteWriter writer, Uint8List content, {Future<void> Function()? finish}) async {
    try {
      for (var i = 0; i < content.length; i += chunkSize) {
        await writer.add(Uint8List.sublistView(content, i, min(i + chunkSize, content.length)));
      }
      await writer.flush();
      await finish?.call();
      await writer.close();
    } on Object {
      await writer.abort();
      rethrow;
    }
  }

  /// One byte more than expected, to notice what does not belong there.
  Future<Uint8List> _readBack(String path, int length) async {
    final out = BytesBuilder(copy: false);
    await for (final chunk in fs.read(path, length: length + 1)) {
      out.add(chunk);
    }
    return out.takeBytes();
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

  Future<void> _unchanged(String path, RemoteFile was) async {
    final now = await fs.stat(path, followLinks: false);
    if (now.type != was.type || !isSame(now, was)) throw RemoteFsException(FileFailure.changed, path);
  }

  /// Whether two looks at a file show the same state of the same file.
  static bool isSame(RemoteFile a, RemoteFile b) =>
      a.size == b.size && a.modified == b.modified && a.mode == b.mode && a.uid == b.uid;

  /// Exchanges the file in one step. Servers without that get the next best
  /// thing: the old file is moved aside and comes back if the second step
  /// fails.
  Future<void> _swap(_Stage stage, String path) async {
    try {
      return await fs.replace(stage.data, path);
    } on RemoteFsException catch (e) {
      if (e.kind != FileFailure.unsupported) rethrow;
    }
    await beforeAside?.call(stage.path);
    await fs.rename(path, stage.aside);
    try {
      await fs.rename(stage.data, path);
    } on RemoteFsException catch (e) {
      if (e.kind != FileFailure.lost) await fs.rename(stage.aside, path);
      rethrow;
    }
    await fs.removeFile(stage.aside);
  }

  Future<void> _writeInPlace(
    String path,
    Uint8List content,
    Uint8List current,
    RemoteFile was, {
    required bool backup,
  }) async {
    if (backup) await _writeVersion(path, current, was);
    await _unchanged(path, was);
    final writer = await fs.openForWriting(path);
    if (!isSame(await writer.stat(), was)) {
      await writer.abort();
      throw RemoteFsException(FileFailure.changed, path);
    }
    await _fill(
      writer,
      content,
      finish: () async {
        if (content.length < current.length) await writer.setSize(content.length);
      },
    );
    if (!sameBytes(await _readBack(path, content.length), content)) {
      throw RemoteFsException(FileFailure.incomplete, path);
    }
  }

  // --- Former versions ------------------------------------------------------

  Future<void> _writeVersion(String path, Uint8List content, RemoteFile like) async {
    await _staged(path, (stage) async {
      final (writer, _) = await _create(stage);
      // If the owner cannot be kept, the copy stays private.
      await _fill(writer, content, finish: () async => _adopt(writer, like));
      if (!sameBytes(await _readBack(stage.data, content.length), content)) {
        throw RemoteFsException(FileFailure.incomplete, path);
      }
      // Under its name only once it is whole.
      await _keepVersion(stage.data, path);
    });
  }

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

  /// A hidden name next to [path] that nothing else uses.
  String temporaryFor(String path) {
    final id = List.generate(4, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    return RemotePath.join(RemotePath.parent(path), '.${_short(RemotePath.name(path))}.$id.gatget.tmp');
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
  /// takes its place: only that tells later whether it did.
  ///
  /// [stay] throws if the directory is no longer the one that was meant.
  Future<void> writeFile({
    required String target,
    required Stream<Uint8List> Function(int offset) open,
    required int? size,
    bool overwrite = false,
    RemoteFile? like,
    PartialFile? resume,
    void Function(PartialFile part)? onStarted,
    void Function(RemoteFile written)? onFinishing,
    Future<void> Function()? stay,
    void Function(int bytes)? onProgress,
    CancelToken? cancel,
  }) async {
    final temporary = resume?.path ?? temporaryFor(target);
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
      final _Stage stage;
      if (resume == null) {
        stage = await _stage(temporary, target);
        await stay();
        // In a directory of its own the permissions may be the usual ones.
        final RemoteFile made;
        (writer, made) = await _create(stage, private: overwrite || like != null);
        onStarted?.call(PartialFile(temporary, uid: made.uid, isDirectory: stage.isDirectory));
      } else {
        stage = await _restage(temporary) ?? (throw RemoteFsException(FileFailure.changed, target));
        if (!await _isOurs(stage, resume)) {
          await discard(temporary, target);
          return await writeFile(
            target: target,
            open: open,
            size: size,
            overwrite: overwrite,
            like: like,
            onStarted: onStarted,
            onFinishing: onFinishing,
            stay: stay,
            onProgress: onProgress,
            cancel: cancel,
          );
        }
        // The server writes in order, so what is there is complete.
        final there = await fs.stat(stage.data, followLinks: false);
        sent = there.size;
        if (size != null && sent > size) throw RemoteFsException(FileFailure.incomplete, target);
        writer = await fs.openForWriting(stage.data, offset: sent);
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
        // Between the two steps of an exchange the old file lies aside.
        final old = await _look(target) ?? await _look(stage.aside);
        if (old == null) throw RemoteFsException(FileFailure.notFound, target);
        if (old.type != RemoteFileType.file) throw RemoteFsException(FileFailure.exists, target);
        if (!await _adopt(writer, old)) throw RemoteFsException(FileFailure.attributes, target);
      } else if (like != null) {
        await _copyAttributes(writer, like);
      }
      onFinishing?.call(await writer.stat());
      await writer.close();
      writer = null;
      await stay();
      cancel?.check();
      if (!overwrite) {
        await fs.rename(stage.data, target);
      } else if (await _look(target) != null) {
        await _swap(stage, target);
      } else {
        await fs.rename(stage.data, target);
        if (await _look(stage.aside) != null) await fs.removeFile(stage.aside);
      }
      await _clear(stage);
    } on Object catch (e) {
      await writer?.abort();
      if (!_isLost(e)) await discard(temporary, target);
      rethrow;
    }
    onTemporary?.call(temporary, target, exists: false);
  }

  /// Like `cp -p`: owner if allowed, special permissions only with it.
  Future<void> _copyAttributes(RemoteWriter file, RemoteFile like) async {
    final mode = like.mode;
    final own = await _adopt(file, like);
    if (!own && mode != null) await _tolerate(() => file.setMode(mode & 0x1ff));
    if (like.modified case final at?) await _tolerate(() => file.setModified(at));
  }

  /// Whether [directory] still leads to [real].
  Future<void> _stays(String directory, String real) async {
    if (await fs.resolve(directory) != real) throw RemoteFsException(FileFailure.changed, directory);
  }

  /// The same for a directory this app made. SFTP can only name it, so the
  /// caller checks just before that it is still that one.
  Future<void> _copyDirectoryAttributes(String path, RemoteFile like) async {
    final now = await fs.stat(path, followLinks: false);
    if (now.type != RemoteFileType.directory) throw RemoteFsException(FileFailure.changed, path);
    var own = now.uid == like.uid && now.gid == like.gid;
    if (!own && like.uid != null) {
      await _tolerate(() async {
        await fs.setOwner(path, like.uid!, like.gid!);
        own = true;
      });
    }
    if (like.mode case final mode?) await _tolerate(() => fs.setMode(path, own ? mode : mode & 0x1ff));
    if (like.modified case final at?) await _tolerate(() => fs.setModified(path, at));
  }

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

  /// Renames or moves within one file system.
  Future<void> move(String from, String to, {bool overwrite = false}) async {
    if (RemotePath.isWithin(to, from)) throw RemoteFsException(FileFailure.intoItself, from);
    await checkRemovable(from);
    final target = RemotePath.join(await fs.resolve(RemotePath.parent(to)), RemotePath.name(to));
    final file = await fs.stat(from, followLinks: false);
    if (file.type == RemoteFileType.directory && RemotePath.isWithin(target, await fs.resolve(from))) {
      throw RemoteFsException(FileFailure.intoItself, from);
    }
    try {
      if (overwrite) {
        final old = await fs.stat(to, followLinks: false);
        if (old.type != RemoteFileType.file || file.type == RemoteFileType.directory) {
          throw RemoteFsException(FileFailure.exists, to);
        }
        await fs.replace(from, to);
      } else {
        await fs.rename(from, to);
      }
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
  /// goes through this device: SFTP has no copy command.
  ///
  /// Returns how many special files (sockets, devices) were left out.
  Future<int> copy(
    RemoteFile root,
    TreeScan scan,
    String to, {
    bool overwrite = false,
    CancelToken? cancel,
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
          await fs.makeDirectory(target, private: true);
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
            stay: stay,
            onProgress: (n) => onProgress?.call(before + n),
            cancel: cancel,
          );
          before += f.size;
      }
    }
    // Last, because a read-only directory would refuse its own content.
    for (final (path, like) in directories.reversed) {
      await _stays(path, real[path]!);
      await _copyDirectoryAttributes(path, like);
    }
    return skipped;
  }

  /// Second half of moving to another file system: deletes the originals,
  /// but only if none of them changed since they were copied.
  Future<void> deleteCopied(TreeScan scan, {CancelToken? cancel}) async {
    for (final f in scan.entries.where((f) => f.type == RemoteFileType.file)) {
      cancel?.check();
      final now = await fs.stat(f.path, followLinks: false);
      if (now.type != f.type || now.size != f.size || now.modified != f.modified) {
        throw RemoteFsException(FileFailure.changed, f.path);
      }
    }
    await delete(scan, cancel: cancel);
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

/// Where new content is until it is complete: `data` in a private directory,
/// or the hidden file itself.
final class _Stage {
  const _Stage.directory(this.path, this.uid) : isDirectory = true;
  const _Stage.file(this.path) : isDirectory = false, uid = null;
  final String path;

  /// Who made the directory, as far as the server tells.
  final int? uid;
  final bool isDirectory;

  String get data => isDirectory ? '$path/data' : path;

  /// The old file, on servers that need two steps for an exchange.
  String get aside => isDirectory ? '$path/former' : '${path.substring(0, path.length - 4)}.former.tmp';
}

/// What an interrupted [FileOperations.writeFile] left, and how to know it
/// again.
final class PartialFile {
  const PartialFile(this.path, {required this.uid, required this.isDirectory});
  final String path;
  final int? uid;
  final bool isDirectory;
}
