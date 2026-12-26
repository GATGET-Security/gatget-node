import '../files/file_operations.dart';
import '../files/remote_file.dart';
import '../files/remote_fs.dart';
import '../files/remote_path.dart';
import 'sync_rules.dart';

/// Why something is left as it is.
enum SyncTrouble {
  /// It could not be looked into, so nobody knows what is in it.
  unreadable,

  /// A link or a device: neither followed nor copied.
  link,

  /// Two names that are one on the other side.
  sameName,

  /// The other side does not accept the name.
  name,

  /// A file on one side, a folder on the other.
  kind,

  /// It changed after it was compared.
  changed,

  /// Changed, and too large to be overwritten safely.
  large,
  permission,
  noSpace,

  /// What arrived was not what was sent. It was thrown away.
  damaged,
  failed,

  /// An earlier run overwrote it only in part, and it cannot be repaired now.
  broken,
}

/// Everything below a folder at one moment.
final class SyncTree {
  SyncTree(this.root, this.traits);

  /// The real path, without links.
  final String root;
  final FileTraits traits;

  /// By key; see [keyOf].
  final files = <String, RemoteFile>{};

  /// What does not take part.
  final ignored = <String>{};

  /// By key, with the path as it is written.
  final trouble = <String, ({String path, SyncTrouble what})>{};
  int bytes = 0;

  /// The path of [f] below the top.
  String below(RemoteFile f) => f.path.substring(root == '/' ? 1 : root.length + 1);

  /// Where what replaced files goes, and what was deleted.
  static const removed = '.gatget-removed';

  /// More than anyone could look over, and than fits into memory twice.
  static const maxEntries = 200000;

  /// Both sides call the same file the same: without regard to case as soon
  /// as one of them has none.
  static String keyOf(String below, {required bool fold}) => fold ? below.toLowerCase() : below;

  static final _own = RegExp(r'^\..*\.gatget\.((former\.|ready\.)?tmp|bak)$');

  /// Looks through [root]. Throws unless it is a folder that can be read:
  /// one that is gone is not an empty one.
  static Future<SyncTree> read(
    RemoteFs fs,
    String root, {
    required SyncFilter filter,
    required bool fold,
    CancelToken? cancel,
    void Function(int entries)? onProgress,
  }) async {
    final real = await fs.resolve(root);
    final top = await fs.stat(real, followLinks: false);
    if (top.type != RemoteFileType.directory) throw RemoteFsException(FileFailure.notFound, root);
    final tree = SyncTree(real, fs.traits);
    final ignore = filter.compile();
    var count = 0;
    final waiting = [real];
    while (waiting.isNotEmpty) {
      cancel?.check();
      final directory = waiting.removeLast();
      try {
        await for (final part in fs.entries(directory)) {
          cancel?.check();
          for (final f in part) {
            final below = tree.below(f);
            if (directory == real && f.name == removed || _own.hasMatch(f.name)) continue;
            final key = keyOf(below, fold: fold);
            final isDirectory = f.type == RemoteFileType.directory;
            if (!filter.hidden && f.isHidden || ignore(below, directory: isDirectory, size: f.size)) {
              tree.ignored.add(key);
              continue;
            }
            if (++count > maxEntries) throw RemoteFsException(FileFailure.tooMany, root);
            if (f.hasUnreadableName) {
              tree.trouble[key] = (path: below, what: SyncTrouble.name);
            } else if (tree.files.containsKey(key) || tree.trouble[key]?.what == SyncTrouble.sameName) {
              tree.files.remove(key);
              tree.trouble[key] = (path: below, what: SyncTrouble.sameName);
            } else if (f.type == RemoteFileType.link || f.type == RemoteFileType.special) {
              tree.trouble[key] = (path: below, what: SyncTrouble.link);
            } else {
              tree.files[key] = f;
              if (isDirectory) {
                waiting.add(f.path);
              } else {
                tree.bytes += f.size;
              }
            }
          }
          onProgress?.call(count);
        }
      } on RemoteFsException catch (e) {
        const closed = {FileFailure.permission, FileFailure.failed, FileFailure.notFound, FileFailure.unsupported};
        if (directory == real || !closed.contains(e.kind)) rethrow;
        final below = directory.substring(real == '/' ? 1 : real.length + 1);
        tree.trouble[keyOf(below, fold: fold)] = (path: below, what: SyncTrouble.unreadable);
      }
    }
    return tree;
  }

  /// `a`, `a/b` … of `a/b/c`, without itself.
  static Iterable<String> above(String key) sync* {
    for (var i = key.indexOf('/'); i > 0; i = key.indexOf('/', i + 1)) {
      yield key.substring(0, i);
    }
  }

  static String? parent(String key) {
    final p = RemotePath.parent('/$key');
    return p == '/' ? null : p.substring(1);
  }
}
