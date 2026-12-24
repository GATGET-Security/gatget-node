import 'dart:typed_data';

import 'remote_file.dart';

enum FileFailure {
  notFound,
  permission,
  exists,

  /// Not enough free space, as far as the server lets us know.
  noSpace,
  readOnly,

  /// A plain "failure" without a reason.
  failed,

  /// The server lacks what is needed.
  unsupported,

  /// The connection broke. Whether the last change took effect is unknown.
  lost,

  /// The file is not what it was when the user looked at it.
  changed,

  /// Source and destination are on different file systems.
  crossDevice,

  /// Something else is mounted below a directory that was to be deleted.
  mountPoint,

  /// Deleting this would break the system.
  protected,

  /// A directory into itself, or a file onto itself.
  intoItself,

  /// Owner or permissions could not be kept, or nothing can be created in
  /// the directory.
  attributes,

  /// Too large to be overwritten: a lost connection could leave half of it.
  unsafe,

  /// What arrived is not what was sent.
  incomplete,

  /// More entries than one action may touch.
  tooMany,

  /// A file or folder on the phone could not be read or written.
  device,
  deviceFull,
  cancelled,
}

/// Errors of file operations with a stable kind for the UI.
final class RemoteFsException implements Exception {
  const RemoteFsException(this.kind, [this.path, this.detail]);
  final FileFailure kind;
  final String? path;
  final String? detail;

  @override
  String toString() => 'RemoteFsException(${kind.name}${detail == null ? '' : ', $detail'})';
}

/// Identifies a mounted file system and its room.
final class FileSystemInfo {
  const FileSystemInfo({required this.id, required this.total, required this.free, this.readOnly = false});
  final String id;

  /// Bytes; [free] is what the signed-in user may still write.
  final int total;
  final int free;
  final bool readOnly;
}

/// A file opened for writing. Chunks go to the end of what was written.
abstract interface class RemoteWriter {
  Future<void> add(Uint8List chunk);

  /// Waits until the server has everything.
  Future<void> flush();

  /// Goes back to the start of the file, also after an error.
  Future<void> restart();

  /// Up to [length] bytes from the start of the file, if it was opened for
  /// that. Waits for what was sent before.
  Future<Uint8List> read(int length);

  /// These work on the open file, whatever its name leads to by now.
  Future<RemoteFile> stat();
  Future<void> setMode(int mode);
  Future<void> setOwner(int uid, int gid);
  Future<void> setModified(DateTime modified);

  /// Cuts or extends the file.
  Future<void> setSize(int size);

  /// Waits for everything and closes the file.
  Future<void> close();

  /// Closes without waiting for what is still on its way.
  Future<void> abort();
}

/// The file system of a remote computer. Every method throws only
/// [RemoteFsException]. None of them asks, overwrites or deletes more than
/// its name says; the rules for that are in `file_operations.dart`.
abstract interface class RemoteFs {
  /// The directory a session starts in.
  Future<String> home();

  /// The real path behind all links. The file must exist.
  Future<String> resolve(String path);

  Future<List<RemoteFile>> list(String path);

  /// The same in parts, as the server sends them, without looking where
  /// links lead and without a limit. For looking through whole trees.
  Stream<List<RemoteFile>> entries(String path);

  /// With [followLinks] the target of a link, else the link itself.
  Future<RemoteFile> stat(String path, {bool followLinks = true});

  Future<String> readLink(String path);
  Future<FileSystemInfo?> fileSystem(String path);

  /// With [mode] it has these permissions from the start.
  Future<void> makeDirectory(String path, {int? mode});
  Future<void> makeLink(String path, String target);

  /// Fails with [FileFailure.exists] if there is something at [to].
  Future<void> rename(String from, String to);

  Future<void> removeFile(String path);

  /// Only an empty directory.
  Future<void> removeDirectory(String path);
  Future<void> setMode(String path, int mode);
  Future<void> setOwner(String path, int uid, int gid);
  Future<void> setModified(String path, DateTime modified);

  /// With [expect] only if it still is a file with that owner and those
  /// permissions, and not one that took its name: else
  /// [FileFailure.changed].
  Stream<Uint8List> read(String path, {int offset = 0, int? length, RemoteFile? expect});

  /// Opens a file only to look at it and to change its attributes.
  Future<RemoteWriter> openForAttributes(String path);

  /// Creates [path], also to be read; fails with [FileFailure.exists] if it is there. The
  /// new file is private (0600) before the first byte is written if
  /// [private].
  Future<RemoteWriter> create(String path, {bool private = false});

  /// Writes into the existing file, starting at [offset]. Nothing is cut.
  Future<RemoteWriter> openForWriting(String path, {int offset = 0, bool readable = false});

  bool get isClosed;
  Future<void> close();
}

/// See [RemoteFs.read].
void checkExpected(RemoteFile? expect, RemoteFile now) {
  if (expect == null) return;
  if (now.type != expect.type || now.uid != expect.uid || now.gid != expect.gid || now.mode != expect.mode) {
    throw RemoteFsException(FileFailure.changed, now.path);
  }
}
