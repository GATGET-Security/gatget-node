import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../../core/files/remote_file.dart';
import '../../core/files/remote_fs.dart';
import '../../core/files/remote_path.dart';
import 'file_connection.dart';
import 'file_host.dart';
import 'share_exception.dart';

/// The folders of this phone the user gave the app for good. Android keeps
/// the list; the user can take each of them back in its settings.
abstract interface class DeviceFolders {
  /// Lets the user choose one. `null` if they chose none. Throws
  /// [ShareException] if it is one of another app.
  Future<String?> pick();

  /// What Android allows right now.
  Future<Set<String>> held();
  Future<void> release(String folder);
  Future<FileConnection> open(String folder);
}

final class PlatformDeviceFolders implements DeviceFolders {
  const PlatformDeviceFolders([
    this._folders = const MethodChannel('dev.gatget.node/folders'),
    this._files = const MethodChannel('dev.gatget.node/files'),
  ]);
  final MethodChannel _folders;
  final MethodChannel _files;

  @override
  Future<String?> pick() async {
    try {
      return await _files.invokeMethod<String>('keepFolder');
    } on PlatformException catch (e) {
      throw ShareException(e.code == 'otherApp' ? ShareFailure.wrongService : ShareFailure.other, e.code);
    } on MissingPluginException {
      throw const ShareException(ShareFailure.other, 'unsupported');
    }
  }

  @override
  Future<Set<String>> held() async {
    try {
      return {...?await _folders.invokeListMethod<String>('folders')};
    } on PlatformException {
      return const {};
    } on MissingPluginException {
      return const {};
    }
  }

  @override
  Future<void> release(String folder) async {
    try {
      await _folders.invokeMethod<void>('release', {'tree': folder});
    } on PlatformException {
      // Gone already.
    } on MissingPluginException {
      // Nothing was ever given.
    }
  }

  @override
  Future<FileConnection> open(String folder) async {
    final fs = DeviceFs(_folders, folder);
    try {
      await fs.stat('/');
    } on RemoteFsException {
      throw const ShareException(ShareFailure.folderGone);
    }
    return _DeviceConnection(() => DeviceFs(_folders, folder));
  }
}

/// There is no connection that could break: the folder is there or not.
final class _DeviceConnection implements FileConnection {
  _DeviceConnection(this._make);
  final DeviceFs Function() _make;
  bool _closed = false;

  @override
  Future<RemoteFs> open() async => _make();
  @override
  bool get isClosed => _closed;
  @override
  Future<void> close() async => _closed = true;
}

/// A folder of Android's own storage as a file system (ADR 0041). `/` is the
/// folder the user chose; nothing leads out of it.
final class DeviceFs implements RemoteFs {
  DeviceFs(this._channel, this._tree);
  final MethodChannel _channel;
  final String _tree;

  static const _piece = 256 * 1024;

  @override
  FileTraits get traits => ShareHost.deviceTraits;
  @override
  bool get isClosed => _closed;
  bool _closed = false;

  /// Nothing is begun after this, as with a connection that ended.
  @override
  Future<void> close() async => _closed = true;

  Future<T?> _call<T>(
    String path,
    String method, [
    Map<String, Object?> more = const {},
    bool evenClosed = false,
  ]) async {
    if (_closed && !evenClosed) throw RemoteFsException(FileFailure.lost, path);
    try {
      return await _channel.invokeMethod<T>(method, {'tree': _tree, ...more});
    } on PlatformException catch (e) {
      throw RemoteFsException(
        switch (e.code) {
          'notFound' => FileFailure.notFound,
          'exists' => FileFailure.exists,
          'full' => FileFailure.deviceFull,
          'readOnly' => FileFailure.readOnly,
          'protected' => FileFailure.protected,
          'changed' => FileFailure.changed,
          'gone' => FileFailure.permission,
          'notEmpty' || 'name' => FileFailure.failed,
          _ => FileFailure.device,
        },
        path,
        e.code,
      );
    } on MissingPluginException {
      throw RemoteFsException(FileFailure.device, path, 'unsupported');
    }
  }

  static RemoteFile _file(String path, Map<Object?, Object?> raw) {
    final directory = raw['directory'] == true;
    final modified = raw['modified'] as int?;
    return RemoteFile(
      path: path,
      type: directory ? RemoteFileType.directory : RemoteFileType.file,
      size: directory ? 0 : raw['size'] as int? ?? 0,
      modified: modified == null ? null : DateTime.fromMillisecondsSinceEpoch(modified ~/ 1000 * 1000, isUtc: true),
    );
  }

  Never _unsupported(String path) => throw RemoteFsException(FileFailure.unsupported, path);

  @override
  Future<String> home() async => RemotePath.root;
  @override
  Future<String> resolve(String path) async {
    final p = RemotePath.normalize(path);
    await stat(p);
    return p;
  }

  @override
  Future<RemoteFile> stat(String path, {bool followLinks = true}) async =>
      _file(path, (await _call<Map<Object?, Object?>>(path, 'stat', {'path': path}))!);

  @override
  Future<List<RemoteFile>> list(String path) async => [
    for (final raw in await _call<List<Object?>>(path, 'list', {'path': path}) ?? const [])
      if (raw case {'name': final String name} when RemotePath.isValidName(name))
        _file(RemotePath.join(path, name), raw as Map<Object?, Object?>),
  ];

  @override
  Stream<List<RemoteFile>> entries(String path) => Stream.fromFuture(list(path));

  @override
  Future<FileSystemInfo?> fileSystem(String path) async {
    final raw = await _call<Map<Object?, Object?>>(path, 'space');
    return raw == null ? null : FileSystemInfo(id: 'device', total: raw['total']! as int, free: raw['free']! as int);
  }

  Future<void> _create(String path, {required bool directory}) async {
    if (!traits.accepts(RemotePath.name(path))) throw RemoteFsException(FileFailure.failed, path, 'name');
    await _call<void>(path, 'create', {'path': path, 'directory': directory});
  }

  @override
  Future<void> makeDirectory(String path, {int? mode}) => _create(path, directory: true);

  @override
  Future<void> rename(String from, String to) async {
    if (!traits.accepts(RemotePath.name(to))) throw RemoteFsException(FileFailure.failed, to, 'name');
    await _call<void>(from, 'rename', {'from': from, 'to': to});
  }

  @override
  Future<void> removeFile(String path) => _call<void>(path, 'delete', {'path': path, 'directory': false});
  @override
  Future<void> removeDirectory(String path) => _call<void>(path, 'delete', {'path': path, 'directory': true});

  Future<int> _open(String path, {bool write = false, int offset = 0}) async =>
      (await _call<int>(path, 'open', {'path': path, 'write': write, 'offset': offset}))!;

  @override
  Stream<Uint8List> read(String path, {int offset = 0, int? length, RemoteFile? expect}) async* {
    if (expect != null) checkExpected(expect, await stat(path));
    final id = await _open(path, offset: offset);
    try {
      var left = length;
      while (left == null || left > 0) {
        final max = left == null || left > _piece ? _piece : left;
        final chunk = await _call<Uint8List>(path, 'read', {'id': id, 'max': max});
        if (chunk == null || chunk.isEmpty) return;
        if (left != null) left -= chunk.length;
        yield chunk;
      }
    } finally {
      await _call<void>(path, 'close', {'id': id}, true);
    }
  }

  @override
  Future<RemoteWriter> create(String path, {bool private = false, int? size}) async {
    await _create(path, directory: false);
    return _DeviceWriter(this, path, await _open(path, write: true));
  }

  @override
  Future<RemoteWriter> openForWriting(String path, {int offset = 0, bool readable = false}) async =>
      _DeviceWriter(this, path, await _open(path, write: true, offset: offset));

  @override
  Future<RemoteWriter> openForAttributes(String path) async => _DeviceWriter(this, path, await _open(path));

  @override
  Future<String> readLink(String path) async => _unsupported(path);
  @override
  Future<void> makeLink(String path, String target) async => _unsupported(path);
  @override
  Future<void> setMode(String path, int mode) async => _unsupported(path);
  @override
  Future<void> setOwner(String path, int uid, int gid) async => _unsupported(path);
  @override
  Future<void> setModified(String path, DateTime modified) async => _unsupported(path);
}

final class _DeviceWriter implements RemoteWriter {
  _DeviceWriter(this._fs, this._path, this._id);
  final DeviceFs _fs;
  final String _path;
  final int _id;
  bool _closed = false;

  Future<T?> _call<T>(String method, [Map<String, Object?> more = const {}]) =>
      _fs._call<T>(_path, method, {'id': _id, ...more});
  Future<void> _free() => _fs._call<void>(_path, 'close', {'id': _id}, true);

  @override
  Future<void> add(Uint8List chunk) async {
    for (var i = 0; i < chunk.length; i += DeviceFs._piece) {
      final end = i + DeviceFs._piece;
      await _call<void>('write', {'bytes': Uint8List.sublistView(chunk, i, end > chunk.length ? chunk.length : end)});
    }
  }

  @override
  Future<void> flush() => _call<void>('sync');
  @override
  Future<void> restart() => _call<void>('seek', {'offset': 0});

  @override
  Future<Uint8List> read(int length) async {
    final out = BytesBuilder(copy: false);
    while (out.length < length) {
      final left = length - out.length;
      final chunk = await _call<Uint8List>('read', {
        'at': out.length,
        'max': left > DeviceFs._piece ? DeviceFs._piece : left,
      });
      if (chunk == null || chunk.isEmpty) break;
      out.add(chunk);
    }
    return out.takeBytes();
  }

  @override
  Future<RemoteFile> stat() async => DeviceFs._file(_path, (await _call<Map<Object?, Object?>>('fstat'))!);
  @override
  Future<void> setSize(int size) => _call<void>('setSize', {'size': size});
  @override
  Future<void> setMode(int mode) async => _fs._unsupported(_path);
  @override
  Future<void> setOwner(int uid, int gid) async => _fs._unsupported(_path);
  @override
  Future<void> setModified(DateTime modified) async => _fs._unsupported(_path);

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      await flush();
    } finally {
      await _free();
    }
  }

  @override
  Future<void> abort() async {
    if (_closed) return;
    _closed = true;
    unawaited(_free().then((_) {}, onError: (Object _) {}));
  }
}
