import 'dart:typed_data';

import 'remote_file.dart';
import 'remote_path.dart';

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

/// What a file system can do, and what not. The rules and the pages go by
/// this and offer nothing that would not be done, or only seem to be
/// (ADR 0040).
final class FileTraits {
  const FileTraits({
    this.system = false,
    this.sharesOnTop = false,
    this.rights = false,
    this.links = false,
    this.partialWrites = false,
    this.setsModified = false,
    this.caseSensitive = true,
    this.modifiedStep = const Duration(seconds: 1),
    this.forbidden = '',
    this.windowsNames = false,
  });

  /// The disk of a computer: with `/etc`, `/proc` and what else a system
  /// needs. Otherwise it is a share or a folder, where a directory of that
  /// name is one like any other.
  final bool system;

  /// What `/` lists are shares, which are not the user's to rename or delete.
  final bool sharesOnTop;

  /// Permissions and owners as on Unix.
  final bool rights;
  final bool links;

  /// A file can be written from any position on, so a broken upload goes on
  /// where it stopped. If not, a file only arrives as a whole.
  final bool partialWrites;

  /// A copy can get the date of its original.
  final bool setsModified;

  /// Whether `a` and `A` are two files.
  final bool caseSensitive;

  /// The smallest difference between two dates that shows.
  final Duration modifiedStep;

  /// Characters no name may have here, besides `/`.
  final String forbidden;

  /// Names must not end with a dot or blank, nor be one of a device (`CON`).
  final bool windowsNames;

  /// A Unix system, over SFTP.
  static const unix = FileTraits(system: true, rights: true, links: true, partialWrites: true, setsModified: true);

  /// Whether a file may be called [name] here.
  bool accepts(String name) {
    if (!RemotePath.isValidName(name) || name.split('').any(forbidden.contains)) return false;
    return !windowsNames || !name.endsWith('.') && !name.endsWith(' ') && !_devices.hasMatch(name);
  }

  /// [name] as it can be written here, for files whose names come from
  /// somewhere else and that the user has not named themselves.
  String adapt(String name) {
    if (accepts(name)) return name;
    var n = name
        .replaceAll(RegExp(r'[/\x00-\x1f\x7f]'), '_')
        .split('')
        .map((c) => forbidden.contains(c) ? '_' : c)
        .join();
    if (windowsNames) {
      n = n.replaceFirst(RegExp(r'[. ]+$'), '_');
      if (_devices.hasMatch(n)) n = '_$n';
    }
    return accepts(n) ? n : 'file';
  }

  static final _devices = RegExp(r'^(con|prn|aux|nul|com[1-9]|lpt[1-9])(\.|$)', caseSensitive: false);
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
  FileTraits get traits;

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
  /// permissions (or that [RemoteFile.version]), and not one that took its name: else
  /// [FileFailure.changed].
  Stream<Uint8List> read(String path, {int offset = 0, int? length, RemoteFile? expect});

  /// Opens a file only to look at it and to change its attributes.
  Future<RemoteWriter> openForAttributes(String path);

  /// Creates [path], also to be read; fails with [FileFailure.exists] if it is there. The
  /// new file is private (0600) before the first byte is written if
  /// [private] and there are such rights. [size] is what will be written, if
  /// that is known: some protocols have to say it first.
  Future<RemoteWriter> create(String path, {bool private = false, int? size});

  /// Writes into the existing file, starting at [offset]. Nothing is cut.
  Future<RemoteWriter> openForWriting(String path, {int offset = 0, bool readable = false});

  bool get isClosed;
  Future<void> close();
}

/// A file system that takes files only as a whole ([FileTraits.partialWrites]
/// is false): what is there is always complete, the old or the new content.
///
/// A file that [create] began is not there before [RemoteWriter.flush], which
/// ends it: nothing can be added after that. [openForWriting] is not possible.
abstract interface class WholeFileFs implements RemoteFs {
  /// Exchanges the content of the existing file [path] in one step, if it
  /// still is what [was] says ([RemoteFile.version]), else
  /// [FileFailure.changed]. Returns the file as it is now.
  Future<RemoteFile> replaceContent(
    String path,
    Stream<Uint8List> Function() open,
    int size, {
    required RemoteFile was,
    void Function(int bytes)? onProgress,
  });

  /// Copies one file without its content passing through this device. Fails
  /// with [FileFailure.exists] if there is something at [to].
  Future<void> copyFile(String from, String to);

  /// Goes on with a file that [create] began and a broken connection cut off.
  /// `null` if the server kept nothing of it, as most do.
  Future<({RemoteWriter writer, int offset})?> resumeCreate(String path, {required int size});

  /// Gives up what such an attempt left.
  Future<void> dropCreate(String path);
}

/// See [RemoteFs.read].
void checkExpected(RemoteFile? expect, RemoteFile now) {
  if (expect == null) return;
  final other = now.version != null && expect.version != null && now.version != expect.version;
  if (other || now.type != expect.type || now.uid != expect.uid || now.gid != expect.gid || now.mode != expect.mode) {
    throw RemoteFsException(FileFailure.changed, now.path);
  }
}
