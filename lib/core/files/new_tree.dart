import 'dart:typed_data';

import 'content_hash.dart';
import 'file_operations.dart';
import 'remote_file.dart';
import 'remote_fs.dart';
import 'remote_path.dart';
import 'text_file.dart';

/// A directory this app builds: a copy, or an unpacked archive.
///
/// It grows under a hidden name that only the signed-in user can enter, and
/// gets the name [target] when everything is in it. So nobody mistakes half
/// of it for the whole, nobody else can put a link into it, and nothing that
/// exists is ever touched.
///
/// It outlives a broken connection: every step can be repeated with the next
/// one, and finds what it did before.
final class NewTree {
  NewTree(this.target);

  /// Goes on with what [save] wrote down, with the [directories] that are in
  /// it already.
  factory NewTree.restore(String target, Map<String, Object?> saved, Map<String, RemoteFile?> directories) =>
      NewTree(target)
        .._hidden = HiddenFiles.fromJson(saved['path']! as String, saved)
        .._above = saved['above']! as String
        .._hasModes = saved['modes'] == true
        .._made = true
        .._restored = true
        .._directories.addAll(directories);

  /// `null` before the hidden directory is there.
  Map<String, Object?>? save() =>
      _made ? {'path': _hidden!.path, ..._hidden!.toJson(), 'above': _above, 'modes': _hasModes} : null;

  /// Of an earlier run of the app: any file may be there already, in part.
  bool _restored = false;

  final String target;

  /// Where it grows; `null` before [begin].
  HiddenFiles? get hidden => _hidden;
  HiddenFiles? _hidden;

  /// Where the directory above really is.
  late String _above;

  /// The file system keeps the permissions it is told. Where it does not
  /// (FAT, /etc/pve) or there are none (SMB, WebDAV), nothing can be told by
  /// them.
  bool _hasModes = true;
  bool _made = false;
  bool _placed = false;
  bool _attributes = false;

  /// Another user could put something else in the place of the hidden
  /// directory: then every step looks where it ended up.
  bool _exposed = true;

  /// Directories by their path in the tree, and what they are to be like.
  final _directories = <String, RemoteFile?>{};
  int _finished = 0;

  /// Files that are being written, or broke off.
  final _partial = <String>{};

  String _path(String inside) => inside.isEmpty ? _hidden!.path : '${_hidden!.path}/$inside';

  /// Creates the hidden directory, or makes sure that it is still there.
  /// With [like], the finished one gets its attributes.
  Future<void> begin(FileOperations ops, {RemoteFile? like, void Function(HiddenFiles hidden)? onStarted}) async {
    final fs = ops.fs;
    if (_hidden == null) {
      _above = await fs.resolve(RemotePath.parent(target));
      if (await ops.look(target) != null) throw RemoteFsException(FileFailure.exists, target);
      _hidden = ops.hiddenFor(target, tree: true);
      _directories[''] = like;
      ops.onHidden?.call(_hidden!, exists: true);
      onStarted?.call(_hidden!);
    }
    if (_placed) return;
    final hidden = _hidden!;
    if (!_made) {
      _hasModes = fs.traits.rights;
      try {
        await fs.makeDirectory(hidden.path, mode: _hasModes ? FileOperations.ownDirectory : null);
      } on RemoteFsException catch (e) {
        // Its name is random: it is from the attempt whose answer was lost.
        if (e.kind != FileFailure.exists) rethrow;
      }
      final made = await fs.stat(hidden.path, followLinks: false);
      hidden.uid = made.uid;
      // Without its owner nobody could tidy it away later.
      await ops.remember?.call(hidden);
      if (!_isOwn(made)) {
        await fs.removeDirectory(hidden.path);
        // Where permissions can be set, this was not the directory that was made.
        if (made.type != RemoteFileType.directory || await ops.keepsModes(hidden.path)) {
          throw RemoteFsException(FileFailure.attributes, RemotePath.parent(target), 'directory');
        }
        _hasModes = false;
        await fs.makeDirectory(hidden.path);
      }
      _made = true;
    }
    if (await _isPlaced(ops)) return;
    _exposed = !fs.traits.rights || await ops.isExposed(_above, _hidden!.uid ?? -1);
    await guard(ops);
  }

  /// Whether the last step had already given it its name.
  Future<bool> _isPlaced(FileOperations ops) async {
    // It gets its name last, so with the name everything before was done.
    if (_finished < _directories.length - 1 && !_restored) return false;
    if (await ops.look(_hidden!.path) != null) return false;
    final there = await ops.look(target);
    if (there == null || !_isOwn(there) || there.uid != _hidden!.uid) return false;
    _finished = _directories.length - 1;
    return _placed = true;
  }

  bool _isOwn(RemoteFile f) =>
      f.type == RemoteFileType.directory &&
      // A directory may hand on its group (02000).
      (!_hasModes || (f.mode ?? 0) & ~0x400 == FileOperations.ownDirectory);

  /// Throws if the hidden directory is no longer the one that was made.
  Future<void> guard(FileOperations ops) async {
    final above = RemotePath.parent(target);
    final [real, now] = await Future.wait<Object?>([ops.fs.resolve(above), ops.look(_hidden!.path)]);
    if (real != _above || now is! RemoteFile || !_isOwn(now) || now.uid != _hidden!.uid) {
      throw RemoteFsException(FileFailure.changed, above);
    }
  }

  /// Adds a directory; [inside] is its path in the tree, without a leading
  /// slash. The one above it must be there.
  Future<void> directory(FileOperations ops, String inside, {RemoteFile? like}) async {
    if (_placed) return;
    _checkParent(inside);
    await guard(ops);
    final path = _path(inside);
    try {
      await ops.fs.makeDirectory(path, mode: _hasModes ? FileOperations.ownDirectory : null);
    } on RemoteFsException catch (e) {
      if (e.kind != FileFailure.exists || _directories.containsKey(inside)) rethrow;
      final there = await ops.look(path);
      if (there == null || !_isOwn(there)) rethrow;
    }
    _directories[inside] = like;
  }

  /// Says later what a directory is to be like: an archive may name it after
  /// what is in it.
  void describe(String inside, RemoteFile like) => _directories[inside] = like;

  /// These were never made.
  void leaveOut(Iterable<String> inside) => inside.forEach(_directories.remove);

  bool hasDirectory(String inside) => _directories.containsKey(inside);

  void _checkParent(String inside) {
    final at = inside.lastIndexOf('/');
    if (inside.isEmpty || !_directories.containsKey(at < 0 ? '' : inside.substring(0, at))) {
      throw RemoteFsException(FileFailure.unsupported, inside);
    }
    if (!isPlainName(inside.substring(at + 1))) throw RemoteFsException(FileFailure.unsupported, inside);
  }

  /// Nothing that would lead to another place than the one it is put.
  static bool isPlainName(String name) =>
      name.isNotEmpty && name != '.' && name != '..' && !name.contains('/') && !name.contains('\u0000');

  /// Adds a link. The caller decides where it may lead.
  Future<void> link(FileOperations ops, String inside, String to) async {
    if (_placed) return;
    _checkParent(inside);
    await guard(ops);
    try {
      await ops.fs.makeLink(_path(inside), to);
    } on RemoteFsException catch (e) {
      if (e.kind != FileFailure.exists) rethrow;
      final there = await ops.look(_path(inside));
      if (there?.type != RemoteFileType.link || await ops.fs.readLink(_path(inside)) != to) rethrow;
    }
    if (!await _isWhereItBelongs(ops, _path(inside), type: RemoteFileType.link)) {
      throw RemoteFsException(FileFailure.changed, _path(inside));
    }
  }

  /// Adds a file; several may be added at once. [open] gives its content from a position on; if it
  /// cannot begin in the middle, [resumable] is false and a file that broke
  /// off is sent anew.
  Future<void> file(
    FileOperations ops,
    String inside, {
    required Stream<Uint8List> Function(int offset) open,
    required int size,
    RemoteFile? like,
    bool keepAccess = false,
    bool resumable = true,
    bool verify = false,
    void Function(int bytes)? onProgress,
    void Function(int bytes)? onVerify,
    CancelToken? cancel,
  }) async {
    if (_placed) return;
    _checkParent(inside);
    await guard(ops);
    final fs = ops.fs;
    final path = _path(inside);
    var sent = 0;
    RemoteWriter? writer;
    final hash = verify ? ContentHash() : null;
    try {
      if (_restored || _partial.contains(inside)) {
        final there = await ops.look(path);
        if (there != null) {
          if (there.type != RemoteFileType.file) throw RemoteFsException(FileFailure.changed, path);
          if (resumable && there.size <= size) writer = await _reopen(ops, there, open);
          if (writer != null) {
            sent = there.size;
          } else {
            // It may have got its owner already.
            if (!await _isWhereItBelongs(ops, path, given: true)) throw RemoteFsException(FileFailure.changed, path);
            await fs.removeFile(path);
          }
        } else if (fs case final WholeFileFs whole when resumable) {
          if (await whole.resumeCreate(path, size: size) case final begun?) {
            writer = begun.writer;
            sent = begun.offset;
          }
        }
      }
      _partial.add(inside);
      writer ??= await fs.create(path, private: true, size: size);
      // Before the first byte: its name may have led somewhere else.
      if (!await _isWhereItBelongs(ops, path)) throw RemoteFsException(FileFailure.changed, path);
      onProgress?.call(sent);
      await hash?.addStart(open, sent, cancel);
      if (sent < size) {
        await for (final chunk in open(sent)) {
          cancel?.check();
          sent += chunk.length;
          if (sent > size) throw RemoteFsException(FileFailure.incomplete, inside);
          await writer.add(chunk);
          hash?.add(chunk);
          onProgress?.call(sent);
        }
      }
      cancel?.check();
      await writer.flush();
      if (sent != size || (await writer.stat()).size != size) throw RemoteFsException(FileFailure.incomplete, inside);
      await hash?.check(fs, path, size, cancel: cancel, onProgress: onVerify);
      if (like != null) await ops.copyAttributes(writer, like, keepAccess: keepAccess);
      await writer.close();
      _partial.remove(inside);
    } on Object {
      await writer?.abort();
      rethrow;
    }
  }

  Future<bool> _isWhereItBelongs(
    FileOperations ops,
    String path, {
    RemoteFileType type = RemoteFileType.file,
    bool given = false,
  }) async => !_exposed || !_hasModes || await ops.isInside(_hidden!, path, type: type, given: given);

  /// Opens the file [there] that broke off, to go on with it. `null` if that
  /// is not possible, or if another user could have put something else in its
  /// place: writing into a file that is not ours would destroy it.
  Future<RemoteWriter?> _reopen(FileOperations ops, RemoteFile there, Stream<Uint8List> Function(int) open) async {
    // It only is there because it is complete: whether it is the right one,
    // reading it again would tell. Sending it again does not take longer.
    if (!ops.fs.traits.partialWrites) return null;
    // It was private, and gets other attributes only at the end.
    if (_exposed && _hasModes && (there.uid != _hidden!.uid || (there.mode ?? 0) & 0xfff != 0x180)) return null;
    final RemoteWriter writer;
    try {
      writer = await ops.fs.openForWriting(there.path, offset: there.size, readable: _exposed);
    } on RemoteFsException catch (e) {
      // It may be read-only already, like the original.
      if (e.kind == FileFailure.permission) return null;
      rethrow;
    }
    try {
      // The open file itself, whatever its name leads to by now.
      if (FileOperations.isSame(await writer.stat(), there) &&
          (!_exposed || there.size > 0 && await _beginsLike(writer, there.size, open))) {
        return writer;
      }
    } on Object {
      await writer.abort();
      rethrow;
    }
    await writer.abort();
    return null;
  }

  static Future<bool> _beginsLike(RemoteWriter writer, int size, Stream<Uint8List> Function(int) open) async {
    final length = size < 0x10000 ? size : 0x10000;
    final start = BytesBuilder();
    await for (final chunk in open(0)) {
      start.add(chunk);
      if (start.length >= length) break;
    }
    if (start.length < length) return false;
    final want = Uint8List.sublistView(start.takeBytes(), 0, length);
    return sameBytes(await writer.read(length), want);
  }

  /// Where a file that was added is until [finish].
  String pathOf(String inside) => _path(inside);

  /// Gives everything the attributes it is to have, and the whole its name.
  /// Returns whether they could be kept.
  Future<bool> finish(FileOperations ops, {bool keepAccess = false, CancelToken? cancel}) async {
    final all = _directories.entries.toList();
    // Last, because a read-only directory would refuse its own content, and
    // the innermost first.
    for (; _finished < all.length - 1; _finished++) {
      cancel?.check();
      final MapEntry(key: inside, value: like) = all[all.length - 1 - _finished];
      if (_exposed || _finished % 20 == 0) await guard(ops);
      if (!await _dress(ops, _path(inside), like, keepAccess: keepAccess)) _same = false;
    }
    if (!_placed) {
      cancel?.check();
      await guard(ops);
      await ops.fs.rename(_hidden!.path, target);
      _placed = true;
    }
    if (!_attributes) {
      final (real, now) = (await ops.fs.resolve(RemotePath.parent(target)), await ops.look(target));
      final ours = _dressing == target
          ? now?.type == RemoteFileType.directory
          : now != null && _isOwn(now) && now.uid == _hidden!.uid;
      if (real != _above || !ours) throw RemoteFsException(FileFailure.changed, target);
      if (!await _dress(ops, target, _directories[''], keepAccess: keepAccess)) _same = false;
      _attributes = true;
    }
    ops.onHidden?.call(_hidden!, exists: false);
    return _same;
  }

  bool _same = true;

  /// The directory whose attributes were begun last.
  String? _dressing;

  /// Whether the finished directory is at its place, even if something
  /// failed after that.
  bool get isPlaced => _placed;

  Future<bool> _dress(FileOperations ops, String path, RemoteFile? like, {required bool keepAccess}) async {
    if (!_hasModes) return !keepAccess;
    if (_dressing == path && !_isOwn(await ops.fs.stat(path, followLinks: false))) {
      // The attempt before came at least as far as the permissions.
      return true;
    }
    _dressing = path;
    return ops.copyDirectoryAttributes(path, like ?? _plain(path), keepAccess: keepAccess);
  }

  /// A directory nobody described: like a new one of the user.
  static RemoteFile _plain(String path) => RemoteFile(path: path, type: RemoteFileType.directory, mode: 0x1ed);

  /// Removes what was built, unless it is complete.
  Future<void> discard(FileOperations ops) async {
    if (_placed || _hidden == null) return;
    await ops.discard(_hidden!);
  }
}
