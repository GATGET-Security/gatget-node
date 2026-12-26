import 'dart:async';

import 'package:flutter/services.dart';

import '../../core/files/remote_fs.dart';

/// A file on the phone the user picked for an upload.
final class DeviceFile {
  const DeviceFile({required this.name, required this.ref, this.size, this.modified});

  /// As the system names it: not to be trusted as a path.
  final String name;
  final String ref;
  final int? size;

  /// When it changed last, in the phone's own count; `null` if unknown.
  final int? modified;
}

/// A file or folder on the phone that the app may write to because the user
/// chose it. The app has no other access to the storage.
final class DevicePlace {
  const DevicePlace(this.ref, {this.tree});
  final String ref;

  /// The folder the user chose, for everything created below it.
  final String? tree;
}

abstract interface class DeviceWriter {
  Future<void> add(Uint8List chunk);
  Future<void> close();
}

/// Files of the phone, through the system's own pickers (no storage
/// permission). Content passes in pieces, never as a whole.
abstract interface class DeviceFiles {
  /// Empty if the user picked nothing.
  Future<List<DeviceFile>> pickFiles();
  Future<DevicePlace?> pickFolder();

  /// The user chooses folder and name; [name] is the suggestion.
  Future<DevicePlace?> pickDestination(String name);

  /// Never overwrites: the system adds a number if [name] is taken.
  Future<DevicePlace> createFile(DevicePlace folder, String name);
  Future<DevicePlace> createFolder(DevicePlace folder, String name);
  Stream<Uint8List> read(DeviceFile file, {int offset = 0});

  /// Empties the file; with [offset] what is there up to it stays instead.
  Future<DeviceWriter> write(DevicePlace file, {int offset = 0});

  /// `null` if the system does not say.
  Future<int?> size(DevicePlace file);

  /// SHA-256 of what is really there, in hex; `null` if nobody can tell.
  Future<String?> digest(DevicePlace file);

  /// Asks Android to remember the permission for what the user chose until
  /// [release], also after the app has ended. Returns whether this is new.
  Future<bool> keep(String ref, {bool write = false});
  Future<void> release(String ref);

  /// With [onlyEmpty] a file with content stays.
  Future<void> delete(DevicePlace file, {bool onlyEmpty = false});

  /// As in [DeviceFile.modified], now.
  Future<int?> modified(DeviceFile file);

  /// Keeps the screen on, so that Android does not cut the connection.
  Future<void> keepAwake({required bool enabled});
}

final class PlatformDeviceFiles implements DeviceFiles {
  const PlatformDeviceFiles([this._channel = const MethodChannel('dev.gatget.node/files')]);
  final MethodChannel _channel;

  static const _chunk = 256 * 1024;

  Future<T?> _call<T>(String method, [Map<String, Object?>? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (e) {
      throw RemoteFsException(e.code == 'full' ? FileFailure.deviceFull : FileFailure.device, null, e.code);
    } on MissingPluginException {
      throw const RemoteFsException(FileFailure.device, null, 'unsupported');
    }
  }

  @override
  Future<List<DeviceFile>> pickFiles() async => [
    for (final f in await _call<List<Object?>>('pickFiles') ?? const [])
      if (f is Map)
        DeviceFile(name: '${f['name']}', ref: '${f['uri']}', size: f['size'] as int?, modified: f['modified'] as int?),
  ];

  @override
  Future<DevicePlace?> pickFolder() async {
    final uri = await _call<String>('pickFolder');
    return uri == null ? null : DevicePlace(uri, tree: uri);
  }

  @override
  Future<DevicePlace?> pickDestination(String name) async {
    final uri = await _call<String>('pickDestination', {'name': name});
    return uri == null ? null : DevicePlace(uri);
  }

  Future<DevicePlace> _create(DevicePlace folder, String name, {required bool directory}) async {
    final uri = await _call<String>('create', {'parent': folder.ref, 'name': name, 'directory': directory});
    if (uri == null) throw const RemoteFsException(FileFailure.device);
    return DevicePlace(uri, tree: folder.tree);
  }

  @override
  Future<DevicePlace> createFile(DevicePlace folder, String name) => _create(folder, name, directory: false);

  @override
  Future<DevicePlace> createFolder(DevicePlace folder, String name) => _create(folder, name, directory: true);

  @override
  Stream<Uint8List> read(DeviceFile file, {int offset = 0}) async* {
    final id = await _call<int>('openRead', {'uri': file.ref, 'offset': offset});
    try {
      while (true) {
        final chunk = await _call<Uint8List>('read', {'id': id, 'max': _chunk});
        if (chunk == null || chunk.isEmpty) return;
        yield chunk;
      }
    } finally {
      await _call<void>('close', {'id': id});
    }
  }

  @override
  Future<DeviceWriter> write(DevicePlace file, {int offset = 0}) async =>
      _PlatformWriter(this, await _call<int>('openWrite', {'uri': file.ref, 'offset': offset}) ?? 0);

  @override
  Future<int?> size(DevicePlace file) => _call<int>('size', {'uri': file.ref});

  @override
  Future<String?> digest(DevicePlace file) => _call<String>('digest', {'uri': file.ref});

  @override
  Future<bool> keep(String ref, {bool write = false}) async {
    try {
      return await _call<String>('keep', {'uri': ref, 'write': write}) == 'new';
    } on RemoteFsException {
      // Not every app that offers files allows that.
      return false;
    }
  }

  @override
  Future<void> release(String ref) async {
    try {
      await _call<void>('release', {'uri': ref});
    } on RemoteFsException {
      // It was not held any more.
    }
  }

  @override
  Future<void> delete(DevicePlace file, {bool onlyEmpty = false}) =>
      _call<void>('delete', {'uri': file.ref, 'onlyEmpty': onlyEmpty});

  @override
  Future<int?> modified(DeviceFile file) => _call<int>('modified', {'uri': file.ref});

  @override
  Future<void> keepAwake({required bool enabled}) async {
    try {
      await _call<void>('keepAwake', {'enabled': enabled});
    } on RemoteFsException {
      // Not available here: nothing depends on it.
    }
  }
}

final class _PlatformWriter implements DeviceWriter {
  _PlatformWriter(this._files, this._id);
  final PlatformDeviceFiles _files;
  final int _id;
  bool _closed = false;

  @override
  Future<void> add(Uint8List chunk) => _files._call<void>('write', {'id': _id, 'bytes': chunk});

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _files._call<void>('close', {'id': _id});
  }
}
