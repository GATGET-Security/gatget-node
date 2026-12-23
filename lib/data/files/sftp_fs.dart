import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';

import '../../core/files/file_operations.dart';
import '../../core/files/remote_file.dart';
import '../../core/files/remote_fs.dart';
import '../../core/files/remote_path.dart';
import '../ssh/ssh_host.dart';
import '../ssh/ssh_session.dart';
import 'file_connection.dart';

/// SFTP over the SSH connection of a saved host (ADR 0029). Signing in and
/// the check of the host key are those of the terminal.
final class SftpConnection implements FileConnection {
  SftpConnection._(this._client);
  final SSHClient _client;

  static Future<SftpConnection> connect({
    required SshHost host,
    required SshCredentials credentials,
    required SshPrompter prompter,
    required Future<void> Function(SshHostKey key) onPin,
    Duration timeout = const Duration(seconds: 15),
  }) => withSshClient(
    host: host,
    credentials: credentials,
    prompter: prompter,
    onPin: onPin,
    timeout: timeout,
    use: (client) async => SftpConnection._(client),
  );

  @override
  bool get isClosed => _client.isClosed;

  @override
  Future<RemoteFs> open() async {
    try {
      final sftp = await _client.sftp().timeout(_greeting);
      final handshake = await sftp.handshake.timeout(_greeting);
      return SftpFs._(_client, sftp, handshake.extensions);
    } on TimeoutException {
      // A server without SFTP says nothing at all. If it answers otherwise,
      // that is what is missing, not the connection.
      try {
        await _client.ping().timeout(_greeting);
      } on Object {
        await close();
        throw const RemoteFsException(FileFailure.lost);
      }
      throw const RemoteFsException(FileFailure.unsupported, null, noSftp);
    } on Object {
      if (_client.isClosed) throw const RemoteFsException(FileFailure.lost);
      // Signed in, but the server offers no SFTP.
      throw const RemoteFsException(FileFailure.unsupported, null, noSftp);
    }
  }

  static const _greeting = Duration(seconds: 12);

  /// Detail of [FileFailure.unsupported] when there is no SFTP at all.
  static const noSftp = 'no sftp';

  @override
  Future<void> close() async {
    unawaited(_client.close());
  }
}

final class SftpFs implements RemoteFs {
  /// The library always prefers a rename that overwrites if the server
  /// offers one. [rename] must never overwrite, so that offer is taken out
  /// of the list and only put back for [replace].
  SftpFs._(this._client, this._sftp, this._extensions) : _posixRename = _extensions.remove(_posix);

  final SSHClient _client;
  final SftpClient _sftp;
  final Map<String, String> _extensions;
  final String? _posixRename;
  Future<void> _renames = Future.value();
  bool _closed = false;

  static const _posix = 'posix-rename@openssh.com';

  /// Longest wait for a single answer. A server that is silent for longer is
  /// treated as gone.
  static const patience = Duration(seconds: 30);

  static const _window = 32;
  static const _chunk = 32 * 1024;

  @override
  bool get isClosed => _closed || _client.isClosed;

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    unawaited(_sftp.close().then((_) {}, onError: (Object _) {}));
  }

  Future<T> _do<T>(String path, Future<T> Function() action) async {
    if (isClosed) throw RemoteFsException(FileFailure.lost, path);
    try {
      return await action().timeout(patience);
    } on Object catch (e) {
      throw _translate(e, path);
    }
  }

  RemoteFsException _translate(Object e, String path) {
    if (e is RemoteFsException) return e;
    if (e is TimeoutException) {
      // The answer may still come, but to a question nobody remembers.
      _closed = true;
      unawaited(_client.close());
      return RemoteFsException(FileFailure.lost, path);
    }
    if (e is SftpAbortError || e is SocketException || isClosed) return RemoteFsException(FileFailure.lost, path);
    if (e is SftpExtensionError) return RemoteFsException(FileFailure.unsupported, path);
    if (e is SftpStatusError) {
      return RemoteFsException(switch (e.code) {
        SftpStatusCode.noSuchFile => FileFailure.notFound,
        SftpStatusCode.permissionDenied => FileFailure.permission,
        SftpStatusCode.opUnsupported => FileFailure.unsupported,
        SftpStatusCode.noConnection || SftpStatusCode.connectionLost => FileFailure.lost,
        _ => FileFailure.failed,
      }, path);
    }
    return RemoteFsException(FileFailure.failed, path, e.runtimeType.toString());
  }

  /// SFTP knows no code for "exists", "full" or "read-only"; servers answer
  /// all of them with a plain failure. This finds out which it was.
  Future<RemoteFsException> _explain(RemoteFsException e, String path, {bool mayExist = false}) async {
    if (e.kind != FileFailure.failed) return e;
    try {
      if (mayExist && await _exists(path)) return RemoteFsException(FileFailure.exists, path);
      final fs = await fileSystem(RemotePath.parent(path));
      if (fs != null && fs.readOnly) return RemoteFsException(FileFailure.readOnly, path);
      if (fs != null && fs.free < _chunk) return RemoteFsException(FileFailure.noSpace, path);
    } on RemoteFsException catch (other) {
      if (other.kind == FileFailure.lost) return other;
    }
    return e;
  }

  Future<bool> _exists(String path) async {
    try {
      await stat(path, followLinks: false);
      return true;
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.notFound) return false;
      rethrow;
    }
  }

  Future<void> _change(String path, Future<void> Function() action, {bool mayExist = false}) async {
    try {
      await _do(path, action);
    } on RemoteFsException catch (e) {
      throw await _explain(e, path, mayExist: mayExist);
    }
  }

  // --- Looking ----------------------------------------------------------------

  @override
  Future<String> home() => resolve('.');

  @override
  Future<String> resolve(String path) => _do(path, () => _sftp.absolute(path));

  static RemoteFileType _type(SftpFileAttrs a) => switch (a.type) {
    SftpFileType.regularFile => RemoteFileType.file,
    SftpFileType.directory => RemoteFileType.directory,
    SftpFileType.symbolicLink => RemoteFileType.link,
    _ => RemoteFileType.special,
  };

  static RemoteFile _file(String path, SftpFileAttrs a, [String longname = '']) {
    final owners = RemoteFile.ownersOf(longname);
    return RemoteFile(
      path: path,
      type: _type(a),
      size: a.size ?? 0,
      mode: a.mode == null ? null : a.mode!.value & 0xfff,
      uid: a.userID,
      gid: a.groupID,
      owner: owners?.owner,
      group: owners?.group,
      modified: a.modifyTime == null ? null : DateTime.fromMillisecondsSinceEpoch(a.modifyTime! * 1000, isUtc: true),
    );
  }

  @override
  Future<RemoteFile> stat(String path, {bool followLinks = true}) =>
      _do(path, () async => _file(path, await _sftp.stat(path, followLink: followLinks)));

  @override
  Future<String> readLink(String path) => _do(path, () => _sftp.readlink(path));

  @override
  Future<List<RemoteFile>> list(String path) async {
    final out = <RemoteFile>[];
    final names = StreamIterator(_sftp.readdir(path));
    // Every part of the answer gets the full patience, not all together.
    while (await _do(path, names.moveNext)) {
      for (final n in names.current) {
        if (n.filename == '.' || n.filename == '..' || n.filename.contains('/')) continue;
        out.add(_file(RemotePath.join(path, n.filename), n.attr, n.longname));
      }
      if (out.length > FileOperations.maxEntries) {
        unawaited(Future.sync(names.cancel).then((_) {}, onError: (Object _) {}));
        throw RemoteFsException(FileFailure.tooMany, path);
      }
    }
    final links = [
      for (final (i, f) in out.indexed)
        if (f.type == RemoteFileType.link) i,
    ];
    for (var i = 0; i < links.length; i += _window) {
      await Future.wait([for (final at in links.skip(i).take(_window)) _follow(out[at]).then((f) => out[at] = f)]);
    }
    return out;
  }

  /// Where a link leads; a broken one stays without a target type.
  Future<RemoteFile> _follow(RemoteFile link) async {
    try {
      final target = await readLink(link.path);
      final named = link.copyWith(target: target);
      try {
        final to = await stat(link.path);
        return named.copyWith(targetType: to.type, size: to.size);
      } on RemoteFsException catch (e) {
        if (e.kind == FileFailure.lost) rethrow;
        return named;
      }
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.lost) rethrow;
      return link;
    }
  }

  @override
  Future<FileSystemInfo?> fileSystem(String path) async {
    try {
      final s = await _do(path, () => _sftp.statvfs(path));
      return FileSystemInfo(
        // Some file systems have no id; size and block size help to tell
        // them apart.
        id: '${s.fileSystemId}/${s.blockSize}/${s.totalBlocks}',
        total: s.totalBlocks * s.fundamentalBlockSize,
        free: s.freeBlocksForNonRoot * s.fundamentalBlockSize,
        readOnly: s.isReadOnly,
      );
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.unsupported || e.kind == FileFailure.failed) return null;
      rethrow;
    }
  }

  @override
  Stream<Uint8List> read(String path, {int offset = 0, int? length, RemoteFile? expect}) async* {
    final file = await _do(path, () => _sftp.open(path));
    try {
      if (expect != null) checkExpected(expect, await _do(path, () async => _file(path, await file.stat())));
      if (length == 0) return;
      final chunks = StreamIterator(
        file.read(offset: offset, length: length, chunkSize: _chunk, maxPendingRequests: _window),
      );
      try {
        while (await _do(path, chunks.moveNext)) {
          yield chunks.current;
        }
      } finally {
        unawaited(chunks.cancel().then((_) {}, onError: (Object _) {}));
      }
    } finally {
      unawaited(file.close().then((_) {}, onError: (Object _) {}));
    }
  }

  // --- Changing ---------------------------------------------------------------

  @override
  Future<void> makeDirectory(String path, {bool private = false}) => _change(
    path,
    () => _sftp.mkdir(path, private ? SftpFileAttrs(mode: SftpFileMode.value(0x1c0)) : null),
    mayExist: true,
  );

  /// The library sends the arguments the way OpenSSH expects them.
  @override
  Future<void> makeLink(String path, String target) => _change(path, () => _sftp.link(target, path), mayExist: true);

  /// One rename at a time, because they share the list of extensions.
  Future<void> _rename(String from, String to, {required bool posix}) {
    final turn = _renames.then((_) async {
      if (posix) _extensions[_posix] = _posixRename!;
      try {
        await _do(from, () => _sftp.rename(from, to));
      } finally {
        _extensions.remove(_posix);
      }
    });
    _renames = turn.then((_) {}, onError: (Object _) {});
    return turn;
  }

  @override
  Future<void> rename(String from, String to) async {
    // Not every server refuses by itself.
    if (await _exists(to)) throw RemoteFsException(FileFailure.exists, to);
    try {
      await _rename(from, to, posix: false);
    } on RemoteFsException catch (e) {
      throw await _explain(e, to, mayExist: true);
    }
  }

  @override
  Future<void> replace(String from, String to) async {
    if (_posixRename != '1') throw RemoteFsException(FileFailure.unsupported, to);
    try {
      await _rename(from, to, posix: true);
    } on RemoteFsException catch (e) {
      throw await _explain(e, to);
    }
  }

  @override
  Future<void> removeFile(String path) => _change(path, () => _sftp.remove(path));

  @override
  Future<void> removeDirectory(String path) => _change(path, () => _sftp.rmdir(path));

  @override
  Future<void> setMode(String path, int mode) =>
      _change(path, () => _sftp.setStat(path, SftpFileAttrs(mode: SftpFileMode.value(mode & 0xfff))));

  @override
  Future<void> setOwner(String path, int uid, int gid) =>
      _change(path, () => _sftp.setStat(path, SftpFileAttrs(userID: uid, groupID: gid)));

  @override
  Future<void> setModified(String path, DateTime modified) {
    final seconds = modified.millisecondsSinceEpoch ~/ 1000;
    return _change(path, () => _sftp.setStat(path, SftpFileAttrs(accessTime: seconds, modifyTime: seconds)));
  }

  @override
  Future<RemoteWriter> create(String path, {bool private = false}) async {
    final SftpFile file;
    try {
      file = await _do(
        path,
        () => _sftp.open(path, mode: SftpFileOpenMode.write | SftpFileOpenMode.create | SftpFileOpenMode.exclusive),
      );
    } on RemoteFsException catch (e) {
      throw await _explain(e, path, mayExist: true);
    }
    if (private) {
      try {
        await _do(path, () => file.setStat(SftpFileAttrs(mode: SftpFileMode.value(0x180))));
      } on RemoteFsException catch (e) {
        if (e.kind == FileFailure.lost) rethrow;
        // Some file systems (/etc/pve) choose the permissions themselves.
        final mode = (await stat(path, followLinks: false)).mode;
        if (mode == null || mode & 7 != 0) {
          unawaited(file.close().then((_) {}, onError: (Object _) {}));
          await removeFile(path);
          throw RemoteFsException(FileFailure.attributes, path);
        }
      }
    }
    return _SftpWriter(this, file, path, 0);
  }

  @override
  Future<RemoteWriter> openForAttributes(String path) async =>
      _SftpWriter(this, await _do(path, () => _sftp.open(path)), path, 0);

  @override
  Future<RemoteWriter> openForWriting(String path, {int offset = 0}) async =>
      _SftpWriter(this, await _do(path, () => _sftp.open(path, mode: SftpFileOpenMode.write)), path, offset);
}

/// Sends chunks ahead, but never more than the window allows: that bounds
/// the memory whatever the size of the file.
final class _SftpWriter implements RemoteWriter {
  _SftpWriter(this._fs, this._file, this._path, this._offset);

  final SftpFs _fs;
  final SftpFile _file;
  final String _path;
  int _offset;
  final _pending = <Future<void>>{};
  RemoteFsException? _error;

  @override
  Future<void> add(Uint8List chunk) async {
    for (var i = 0; i < chunk.length; i += SftpFs._chunk) {
      while (_pending.length >= SftpFs._window && _error == null) {
        await Future.any(_pending);
      }
      await _check();
      final part = Uint8List.sublistView(chunk, i, min(i + SftpFs._chunk, chunk.length));
      final at = _offset;
      _offset += part.length;
      late final Future<void> sent;
      sent = _fs
          ._do(_path, () => _file.writeBytes(part, offset: at, chunkSize: SftpFs._chunk, maxPendingRequests: 1))
          .then(
            (_) {},
            onError: (Object e) {
              _error ??= e as RemoteFsException;
            },
          )
          .whenComplete(() => _pending.remove(sent));
      _pending.add(sent);
    }
  }

  Future<void> _check() async {
    final e = _error;
    if (e != null) throw await _fs._explain(e, _path);
  }

  @override
  Future<void> flush() async {
    await Future.wait(_pending.toList());
    await _check();
  }

  @override
  Future<RemoteFile> stat() => _fs._do(_path, () async => SftpFs._file(_path, await _file.stat()));

  Future<void> _set(SftpFileAttrs attrs) => _fs._change(_path, () => _file.setStat(attrs));

  @override
  Future<void> setMode(int mode) => _set(SftpFileAttrs(mode: SftpFileMode.value(mode & 0xfff)));

  @override
  Future<void> setOwner(int uid, int gid) => _set(SftpFileAttrs(userID: uid, groupID: gid));

  @override
  Future<void> setModified(DateTime modified) {
    final seconds = modified.millisecondsSinceEpoch ~/ 1000;
    return _set(SftpFileAttrs(accessTime: seconds, modifyTime: seconds));
  }

  @override
  Future<void> setSize(int size) => _set(SftpFileAttrs(size: size));

  @override
  Future<void> close() async {
    await flush();
    await _fs._do(_path, _file.close);
  }

  @override
  Future<void> abort() async {
    if (_fs.isClosed || _file.isClosed) return;
    unawaited(_file.close().then((_) {}, onError: (Object _) {}));
  }
}
