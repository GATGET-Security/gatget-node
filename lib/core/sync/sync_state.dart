import '../files/file_operations.dart';
import '../files/remote_file.dart';

/// How a file looked on one side when both were the same.
final class SyncMark {
  const SyncMark(this.size, this.modified, [this.version]);

  factory SyncMark.of(RemoteFile f) =>
      SyncMark(f.size, f.modified == null ? null : f.modified!.millisecondsSinceEpoch ~/ 1000, f.version);

  final int size;

  /// Seconds since 1970; only compared with what the same side says later.
  final int? modified;
  final String? version;

  bool matches(RemoteFile f) {
    final now = SyncMark.of(f);
    if (size != now.size) return false;
    // A mark for the content says more than a date.
    if (version != null && now.version != null) return version == now.version;
    return modified == now.modified;
  }

  List<Object?> toJson() => [size, modified, ?version];
  static SyncMark fromJson(List<Object?> j) => SyncMark(j[0]! as int, j[1] as int?, j.elementAtOrNull(2) as String?);
}

/// What the two sides agreed on for one path.
final class SyncEntry {
  const SyncEntry.directory() : left = null, right = null, directory = true, unread = false, keptRight = null;
  const SyncEntry.file(SyncMark this.left, SyncMark this.right, {this.unread = false})
    : directory = false,
      keptRight = null;

  /// They are different, and the user wants the one stay that the direction
  /// does not allow to copy. This is no agreement: it never justifies that
  /// either of them is overwritten or deleted.
  const SyncEntry.apart(SyncMark this.left, SyncMark this.right, {required bool this.keptRight})
    : directory = false,
      unread = false;

  /// One side was deleted, and the rules say that the other one stays.
  const SyncEntry.stays({this.left, this.right}) : directory = false, unread = false, keptRight = null;

  final bool directory;

  /// `null` for a directory, or if the side was deleted.
  final SyncMark? left;
  final SyncMark? right;

  /// Taken for the same by size and date alone. Should that be wrong, what
  /// is overwritten or deleted first is kept in any case.
  final bool unread;

  /// Only of two that are [SyncEntry.apart]: which one the user chose.
  final bool? keptRight;
  bool get isApart => keptRight != null;

  Object toJson() => directory
      ? 0
      : [
          left?.toJson(),
          right?.toJson(),
          if (unread) 'unread',
          if (keptRight case final right?) right ? 'keptRight' : 'keptLeft',
        ];

  static SyncEntry? fromJson(Object? j) => switch (j) {
    0 => const SyncEntry.directory(),
    [final List<Object?> l, final List<Object?> r, 'unread'] => SyncEntry.file(
      SyncMark.fromJson(l),
      SyncMark.fromJson(r),
      unread: true,
    ),
    [final List<Object?> l, final List<Object?> r, final String kept && ('keptRight' || 'keptLeft')] => SyncEntry.apart(
      SyncMark.fromJson(l),
      SyncMark.fromJson(r),
      keptRight: kept == 'keptRight',
    ),
    [final List<Object?>? l, final List<Object?>? r] => SyncEntry.stays(
      left: l == null ? null : SyncMark.fromJson(l),
      right: r == null ? null : SyncMark.fromJson(r),
    ),
    _ => null,
  };
}

/// A large file that is on its way, and how far it is.
final class SyncPending {
  const SyncPending({required this.path, required this.toRight, required this.source, required this.hidden});
  final String path;
  final bool toRight;
  final SyncMark source;

  /// `HiddenFiles` as JSON, with its path under `at`.
  final Map<String, Object?> hidden;

  Map<String, Object?> toJson() => {'path': path, 'right': toRight, 'source': source.toJson(), 'hidden': hidden};
  static SyncPending? fromJson(Object? j) => switch (j) {
    {
      'path': final String path,
      'right': final bool right,
      'source': final List<Object?> source,
      'hidden': final Map<Object?, Object?> hidden,
    } =>
      SyncPending(path: path, toRight: right, source: SyncMark.fromJson(source), hidden: hidden.cast()),
    _ => null,
  };
}

/// An existing file that is being exchanged for the new one next to it.
final class SyncSwap {
  const SyncSwap({required this.right, required this.target, required this.fresh, required this.old});
  final bool right;
  final String target;
  final String fresh;
  final String old;

  Map<String, Object?> toJson() => {'right': right, 'target': target, 'fresh': fresh, 'old': old};
  static SyncSwap? fromJson(Object? j) => switch (j) {
    {'right': final bool right, 'target': final String target, 'fresh': final String fresh, 'old': final String old} =>
      SyncSwap(right: right, target: target, fresh: fresh, old: old),
    _ => null,
  };
}

/// Everything the app remembers about two folders between two runs. Without
/// it nothing is lost: then all is compared as for the first time, and what
/// differs is a conflict.
final class SyncState {
  SyncState({Map<String, SyncEntry>? entries, this.pending, this.swap, this.of}) : entries = entries ?? {};

  static HiddenFiles? _hidden(Object? j) => switch (j) {
    {'at': final String at, 'target': String _, 'key': String _} when at.endsWith('.gatget.tmp') =>
      HiddenFiles.fromJson(at, (j as Map).cast()),
    _ => null,
  };

  factory SyncState.fromJson(Map<String, Object?> j) {
    if (j['v'] != version) return SyncState();
    return SyncState(
        entries: {
          for (final MapEntry(:key, :value) in (j['entries'] as Map? ?? const {}).entries)
            key as String: ?SyncEntry.fromJson(value),
        },
        pending: SyncPending.fromJson(j['pending']),
        swap: SyncSwap.fromJson(j['swap']),
        of: switch (j['of']) {
          [final String l, final String r] => (l, r),
          _ => null,
        },
      )
      ..differ.addAll({
        for (final MapEntry(:key, :value) in (j['differ'] as Map? ?? const {}).entries)
          key as String: ?SyncEntry.fromJson(value),
      })
      ..hiddenLeft.addAll([for (final h in j['hiddenLeft'] as List? ?? const []) ?_hidden(h)])
      ..hiddenRight.addAll([for (final h in j['hiddenRight'] as List? ?? const []) ?_hidden(h)]);
  }

  static const version = 1;

  /// By the path below the top, such as `photos/a.jpg`.
  final Map<String, SyncEntry> entries;

  /// Files of the same size whose content was found to be different. As long
  /// as neither changes, nobody has to read them again to know.
  final differ = <String, SyncEntry>{};

  /// Which two folders this is about. For others it says nothing: what is
  /// not there was not deleted.
  final (String, String)? of;

  /// What still counts if the two folders are [now]: nothing about files, as
  /// all is compared as for the first time. But what this app left half done
  /// in a folder that is still the same is brought to an end.
  SyncState forFolders((String, String) now) {
    if (of == now) return this;
    final next = SyncState(of: now);
    if (of?.$1 == now.$1) next.hiddenLeft.addAll(hiddenLeft);
    if (of?.$2 == now.$2) next.hiddenRight.addAll(hiddenRight);
    if (swap case final s? when s.right ? of?.$2 == now.$2 : of?.$1 == now.$1) next.swap = s;
    return next;
  }

  SyncPending? pending;
  SyncSwap? swap;

  /// What lies next to files that are being written, on each side. If the
  /// connection or the app ends, the next run tidies it up, and makes a file
  /// whole that was overwritten only in part.
  final hiddenLeft = <HiddenFiles>{};
  final hiddenRight = <HiddenFiles>{};

  Map<String, Object?> toJson() => {
    'v': version,
    'entries': {for (final e in entries.entries) e.key: e.value.toJson()},
    if (of case (final l, final r)) 'of': [l, r],
    if (differ.isNotEmpty) 'differ': {for (final e in differ.entries) e.key: e.value.toJson()},
    'pending': ?pending?.toJson(),
    'swap': ?swap?.toJson(),
    if (hiddenLeft.isNotEmpty)
      'hiddenLeft': [
        for (final h in hiddenLeft) {...h.toJson(), 'at': h.path},
      ],
    if (hiddenRight.isNotEmpty)
      'hiddenRight': [
        for (final h in hiddenRight) {...h.toJson(), 'at': h.path},
      ],
  };
}
