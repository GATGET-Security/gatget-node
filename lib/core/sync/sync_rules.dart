import 'dart:math';

import '../files/remote_path.dart';

/// Which side gets what changed.
enum SyncDirection {
  toRight,
  toLeft,
  both;

  bool get right => this != toLeft;
  bool get left => this != toRight;
}

/// What happens if a file changed on both sides since the last time.
enum SyncConflict {
  /// It stays as it is until the user decides.
  ask,
  newer,
  keepBoth,
  left,
  right,
}

/// What happens on one side to what was deleted on the other.
enum SyncDeletion {
  /// Nothing: it stays, and does not come back on the other side either.
  never,

  /// It goes into a folder of its own at the top of its side.
  keep,
  forever,
}

/// What is left alone on both sides, as if it were not there.
final class SyncFilter {
  const SyncFilter({this.hidden = false, this.exclude = const [], this.maxBytes});

  factory SyncFilter.fromJson(Map<String, Object?> j) => SyncFilter(
    hidden: j['hidden'] == true,
    exclude: [for (final p in j['exclude'] as List? ?? const []) p as String],
    maxBytes: j['max'] as int?,
  );

  /// Whether hidden files and folders take part.
  final bool hidden;

  /// `*.tmp`, `Thumbs.db`, `cache/`, `photos/raw/*`: a name anywhere, a
  /// folder with everything in it, or a path from the top.
  final List<String> exclude;
  final int? maxBytes;

  Map<String, Object?> toJson() => {
    if (hidden) 'hidden': true,
    if (exclude.isNotEmpty) 'exclude': exclude,
    'max': ?maxBytes,
  };

  /// A test for paths below the top, such as `photos/raw/a.jpg`.
  bool Function(String path, {required bool directory, required int size}) compile() {
    final rules = [
      for (final raw in exclude)
        if (raw.trim().replaceFirst(RegExp('^/+'), '') case final p when p.isNotEmpty && p != '/') _Pattern(p),
    ];
    return (path, {required directory, required size}) {
      if (!directory && maxBytes != null && size > maxBytes!) return true;
      return rules.any((r) => r.matches(path, directory: directory));
    };
  }

  @override
  bool operator ==(Object other) =>
      other is SyncFilter &&
      other.hidden == hidden &&
      other.maxBytes == maxBytes &&
      other.exclude.join('\n') == exclude.join('\n');
  @override
  int get hashCode => Object.hash(hidden, maxBytes, exclude.join('\n'));
}

final class _Pattern {
  _Pattern(String raw)
    : folder = raw.endsWith('/'),
      whole = raw.replaceFirst(RegExp(r'/+$'), '').contains('/'),
      _parts = raw.replaceFirst(RegExp(r'/+$'), '').split('/');

  final bool folder;
  final bool whole;
  final List<String> _parts;

  bool matches(String path, {required bool directory}) {
    if (folder && !directory) return false;
    if (!whole) return _wild(_parts.single, RemotePath.name('/$path'));
    final at = path.split('/');
    return at.length == _parts.length && Iterable<int>.generate(at.length).every((i) => _wild(_parts[i], at[i]));
  }

  /// `*` and `?` without going back and forth more than needed: a pattern
  /// with many stars must not take forever.
  static bool _wild(String pattern, String name) {
    final p = pattern.toLowerCase(), n = name.toLowerCase();
    var i = 0, j = 0, star = -1, mark = 0;
    while (j < n.length) {
      if (i < p.length && (p[i] == '?' || p[i] == n[j]) && p[i] != '*') {
        i++;
        j++;
      } else if (i < p.length && p[i] == '*') {
        star = i++;
        mark = j;
      } else if (star >= 0) {
        i = star + 1;
        j = ++mark;
      } else {
        return false;
      }
    }
    while (i < p.length && p[i] == '*') {
      i++;
    }
    return i == p.length;
  }
}

final class SyncRules {
  const SyncRules({
    this.direction = SyncDirection.toRight,
    this.conflict = SyncConflict.ask,
    this.deletion = SyncDeletion.never,
    this.filter = const SyncFilter(),
    this.access = false,
    this.exchange = false,
    this.verify = true,
  });

  factory SyncRules.fromJson(Map<String, Object?> j) => SyncRules(
    direction: SyncDirection.values.asNameMap()[j['direction']] ?? SyncDirection.toRight,
    conflict: SyncConflict.values.asNameMap()[j['conflict']] ?? SyncConflict.ask,
    // Whatever cannot be read never deletes.
    deletion: SyncDeletion.values.asNameMap()[j['deletion']] ?? SyncDeletion.never,
    filter: SyncFilter.fromJson((j['filter'] as Map? ?? const {}).cast()),
    access: j['access'] == true,
    exchange: j['exchange'] == true,
    verify: j['verify'] != false,
  );

  final SyncDirection direction;
  final SyncConflict conflict;
  final SyncDeletion deletion;
  final SyncFilter filter;

  /// Whether new files get the permissions of their original, where both
  /// sides have such. Otherwise only the signed-in user may read them.
  final bool access;

  /// Whether a changed file that is too large to be overwritten safely may be
  /// exchanged for a new one on a system with permissions. Owner and
  /// permissions are carried over, an access list (ACL) is not: nobody could
  /// see it over SFTP.
  final bool exchange;

  /// Whether the other side sends back what it got before that counts.
  final bool verify;

  Map<String, Object?> toJson() => {
    'direction': direction.name,
    'conflict': conflict.name,
    'deletion': deletion.name,
    'filter': filter.toJson(),
    if (access) 'access': true,
    if (exchange) 'exchange': true,
    if (!verify) 'verify': false,
  };

  SyncRules copyWith({
    SyncDirection? direction,
    SyncConflict? conflict,
    SyncDeletion? deletion,
    SyncFilter? filter,
    bool? access,
    bool? exchange,
    bool? verify,
  }) => SyncRules(
    direction: direction ?? this.direction,
    conflict: conflict ?? this.conflict,
    deletion: deletion ?? this.deletion,
    filter: filter ?? this.filter,
    access: access ?? this.access,
    exchange: exchange ?? this.exchange,
    verify: verify ?? this.verify,
  );

  /// So many deletions at once are more likely an accident than a wish. Of
  /// few files, half of them.
  static bool isMany(int deletions, int known) =>
      deletions > max(20, known ~/ 4) || deletions >= 5 && deletions * 2 >= known;
}
