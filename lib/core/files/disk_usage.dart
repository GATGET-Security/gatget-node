import 'dart:async';

import 'file_operations.dart';
import 'mounts.dart';
import 'remote_file.dart';
import 'remote_fs.dart';
import 'remote_path.dart';

/// What a directory takes, with everything below it.
final class UsageNode {
  UsageNode(this.name, this.parent);
  final String name;
  final UsageNode? parent;
  final children = <UsageNode>[];

  /// Of the files directly in it.
  int ownBytes = 0;
  int ownFiles = 0;

  /// With everything below.
  int bytes = 0;
  int files = 0;

  /// It, or something below it, could not be looked at.
  bool incomplete = false;

  String pathIn(String root) => parent == null ? root : RemotePath.join(parent!.pathIn(root), name);
}

enum UsageSkip { mount, network, virtual, denied }

/// Something that was left out, and why.
typedef SkippedPlace = ({String path, UsageSkip why, String? type});

/// Adds up how much space the files below a directory take.
///
/// It only reads directories: links are never followed, and other file
/// systems mounted below are left out, as they take no space here. Sizes are
/// those of the content; what the file system makes of it (compression,
/// holes, several names for one file) SFTP does not tell.
final class DiskUsage {
  DiskUsage._(this.root, this.fileSystem);

  /// The real path that was looked at.
  final String root;
  final FileSystemInfo? fileSystem;
  final UsageNode top = UsageNode('', null);

  /// The largest files, the largest first.
  final largest = <RemoteFile>[];
  final skipped = <SkippedPlace>[];

  /// Directories that could not be read; only the first are in [skipped].
  int denied = 0;
  int directories = 0;

  /// The server does not show where other file systems begin. Then the usual
  /// places for them are left out.
  bool mountsUnknown = false;

  /// It ended at a limit.
  bool cut = false;

  /// Counted so far, and in the end everything.
  int files = 0;
  int bytes = 0;

  static const maxLargest = 100;
  static const maxDirectories = 400000;
  static const _together = 12;
  static const _kernel = {'/dev', '/proc', '/run', '/sys'};
  static const _usualMounts = {'/media', '/mnt'};

  /// Looks through [path]. [onProgress] gets the result so far; it is the
  /// one that is returned.
  static Future<DiskUsage> scan(
    RemoteFs fs,
    String path, {
    CancelToken? cancel,
    void Function(DiskUsage soFar, String at)? onProgress,
  }) async {
    final root = await fs.resolve(path);
    if (_kernel.any((k) => k != '/run' && RemotePath.isWithin(root, k))) {
      throw RemoteFsException(FileFailure.unsupported, root, 'virtual');
    }
    final usage = DiskUsage._(root, await fs.fileSystem(root));
    final all = await Mount.read(fs);
    final mounts = {
      for (final m in all ?? const <Mount>[])
        if (m.path != root && RemotePath.isWithin(m.path, root)) m.path: m,
    };
    // Without the list each directory is asked for its file system.
    final home = all == null ? usage.fileSystem?.id : null;
    usage.mountsUnknown = all == null && home == null;

    void add(UsageNode node, List<RemoteFile> part) {
      for (final f in part) {
        if (f.type == RemoteFileType.directory) continue;
        final size = f.type == RemoteFileType.file ? f.size : 0;
        node
          ..ownFiles += 1
          ..ownBytes += size;
        usage
          ..files += 1
          ..bytes += size;
        if (f.type == RemoteFileType.file) usage._rank(f);
      }
    }

    void leaveOut(String path, UsageSkip why, [String? type]) {
      if (why == UsageSkip.denied && ++usage.denied > 200) return;
      usage.skipped.add((path: path, why: why, type: type));
    }

    final open = <(UsageNode, String)>[(usage.top, root)];
    Future<void> look(UsageNode node, String path) async {
      // Its answers arrive in any order; the sums are made at the end.
      try {
        if (home != null && node.parent != null && (await fs.fileSystem(path))?.id != home) {
          node.parent!.children.remove(node);
          leaveOut(path, UsageSkip.mount);
          return;
        }
        await for (final part in fs.entries(path)) {
          cancel?.check();
          add(node, part);
          for (final f in part) {
            if (f.type != RemoteFileType.directory) continue;
            final mount = mounts[f.path];
            if (mount != null) {
              leaveOut(
                f.path,
                mount.isVirtual
                    ? UsageSkip.virtual
                    : mount.isNetwork
                    ? UsageSkip.network
                    : UsageSkip.mount,
                mount.type,
              );
            } else if (_kernel.contains(f.path)) {
              leaveOut(f.path, UsageSkip.virtual);
            } else if (usage.mountsUnknown && _usualMounts.contains(f.path)) {
              leaveOut(f.path, UsageSkip.mount);
            } else if (usage.directories >= maxDirectories) {
              usage.cut = true;
            } else {
              usage.directories++;
              final child = UsageNode(f.name, node);
              if (f.hasUnreadableName) {
                // Its path would name something else.
                child.incomplete = true;
                usage.denied++;
              } else {
                open.add((child, f.path));
              }
              node.children.add(child);
            }
          }
        }
        onProgress?.call(usage, path);
      } on RemoteFsException catch (e) {
        if (e.kind == FileFailure.lost || e.kind == FileFailure.cancelled || node.parent == null) rethrow;
        node.incomplete = true;
        // Gone meanwhile is nothing to report.
        if (e.kind != FileFailure.notFound) leaveOut(path, UsageSkip.denied);
      }
    }

    // Depth first keeps the list of what is still to do short.
    final running = <Future<void>>{};
    Object? error;
    while (error == null && (open.isNotEmpty || running.isNotEmpty)) {
      while (open.isNotEmpty && running.length < _together && error == null) {
        if (cancel?.isCancelled ?? false) error = const RemoteFsException(FileFailure.cancelled);
        final (node, path) = open.removeLast();
        late final Future<void> one;
        one = look(node, path)
            .catchError((Object e) {
              error ??= e;
            })
            .whenComplete(() => running.remove(one));
        running.add(one);
      }
      if (running.isNotEmpty) await Future.any(running);
    }
    await Future.wait(running.toList());
    if (error case final e?) throw e;
    usage._sum();
    return usage;
  }

  void _rank(RemoteFile f) {
    if (f.size == 0 || largest.length == maxLargest && f.size <= largest.last.size) return;
    var low = 0, high = largest.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      largest[mid].size >= f.size ? low = mid + 1 : high = mid;
    }
    largest.insert(low, f);
    if (largest.length > maxLargest) largest.removeLast();
  }

  /// Without recursion: a tree may be deeper than the stack.
  void _sum() {
    final order = [top];
    for (var i = 0; i < order.length; i++) {
      order.addAll(order[i].children);
    }
    for (final n in order.reversed) {
      n
        ..bytes += n.ownBytes
        ..files += n.ownFiles
        ..children.sort((a, b) => b.bytes.compareTo(a.bytes));
      final p = n.parent;
      if (p == null) continue;
      p
        ..bytes += n.bytes
        ..files += n.files
        ..incomplete = p.incomplete || n.incomplete;
    }
  }

  /// Directories by what lies directly in them, the largest first. By their
  /// whole size, those above them would come first every time.
  List<UsageNode> largestDirectories([int count = 50]) {
    final all = [top];
    for (var i = 0; i < all.length; i++) {
      all.addAll(all[i].children);
    }
    all.sort((a, b) => b.ownBytes.compareTo(a.ownBytes));
    return all.take(count).where((n) => n.ownBytes > 0).toList();
  }

  UsageNode? find(String path) {
    UsageNode? at = top;
    if (path == root) return at;
    if (!RemotePath.isWithin(path, root)) return null;
    for (final part in path.substring(root == '/' ? 1 : root.length + 1).split('/')) {
      at = at?.children.where((c) => c.name == part).firstOrNull;
    }
    return at;
  }
}
