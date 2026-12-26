import 'remote_path.dart';

enum RemoteFileType { file, directory, link, special }

/// One entry of a remote directory.
final class RemoteFile {
  const RemoteFile({
    required this.path,
    required this.type,
    this.size = 0,
    this.mode,
    this.uid,
    this.gid,
    this.owner,
    this.group,
    this.modified,
    this.target,
    this.targetType,
    this.version,
    this.isMarkedHidden = false,
  });

  /// What tells this version of a file from others. No names of people.
  Map<String, Object?> toJson() => {
    'path': path,
    'type': type.name,
    'size': size,
    if (mode != null) 'mode': mode,
    if (uid != null) 'uid': uid,
    if (gid != null) 'gid': gid,
    if (modified case final m?) 'modified': m.millisecondsSinceEpoch,
    if (target != null) 'target': target,
    if (targetType case final t?) 'targetType': t.name,
    if (version != null) 'version': version,
  };

  factory RemoteFile.fromJson(Map<String, Object?> j) => RemoteFile(
    path: j['path']! as String,
    type: RemoteFileType.values.byName(j['type']! as String),
    size: j['size']! as int,
    mode: j['mode'] as int?,
    uid: j['uid'] as int?,
    gid: j['gid'] as int?,
    modified: switch (j['modified']) {
      final int m => DateTime.fromMillisecondsSinceEpoch(m, isUtc: true),
      _ => null,
    },
    target: j['target'] as String?,
    targetType: RemoteFileType.values.asNameMap()[j['targetType']],
    version: j['version'] as String?,
  );

  final String path;
  final RemoteFileType type;
  final int size;

  /// The twelve permission bits (`07777`), `null` if the server sent none.
  final int? mode;
  final int? uid;
  final int? gid;

  /// Names as the server shows them; not every server does.
  final String? owner;
  final String? group;

  /// UTC, precise to the second.
  final DateTime? modified;

  /// Where a link points, as it is stored (may be relative).
  final String? target;

  /// What a link leads to; `null` while unknown or if it leads nowhere.
  final RemoteFileType? targetType;

  /// Changes with every change of the content, where the server has such a
  /// mark (the ETag of WebDAV).
  final String? version;

  /// Hidden by an attribute, as on Windows.
  final bool isMarkedHidden;

  String get name => RemotePath.name(path);
  bool get isHidden => isMarkedHidden || name.startsWith('.');

  /// Can be opened like a directory.
  bool get isDirectory => type == RemoteFileType.directory || targetType == RemoteFileType.directory;

  /// Has content that can be read, directly or through a link.
  bool get isFile => type == RemoteFileType.file || targetType == RemoteFileType.file;

  /// The name is not valid UTF-8. Every path built from it would name
  /// something else, so such an entry is only shown.
  bool get hasUnreadableName => name.contains('\uFFFD');

  /// `rwxr-xr-x`, with `s`, `S`, `t` and `T` like `ls` shows them.
  String? get permissions => mode == null ? null : formatMode(mode!);

  /// `0644`, or `4755` with special bits.
  String? get octal => mode?.toRadixString(8).padLeft(4, '0');

  String? get ownerLabel => owner ?? uid?.toString();
  String? get groupLabel => group ?? gid?.toString();

  RemoteFile copyWith({String? target, RemoteFileType? targetType, int? size}) => RemoteFile(
    path: path,
    type: type,
    size: size ?? this.size,
    mode: mode,
    uid: uid,
    gid: gid,
    owner: owner,
    group: group,
    modified: modified,
    target: target ?? this.target,
    targetType: targetType ?? this.targetType,
    version: version,
    isMarkedHidden: isMarkedHidden,
  );

  static String formatMode(int mode) {
    String part(int shift, bool special, String on, String off) {
      final bits = (mode >> shift) & 7;
      final x = bits & 1 != 0;
      return '${bits & 4 != 0 ? 'r' : '-'}${bits & 2 != 0 ? 'w' : '-'}${special ? (x ? on : off) : (x ? 'x' : '-')}';
    }

    return part(6, mode & 0x800 != 0, 's', 'S') +
        part(3, mode & 0x400 != 0, 's', 'S') +
        part(0, mode & 0x200 != 0, 't', 'T');
  }

  /// Owner and group from the `ls -l` line that SFTP servers send along with
  /// a name. The format is not standardized: anything unusual gives `null`.
  static ({String owner, String group})? ownersOf(String longname) {
    final m = RegExp(r'^[-a-zA-Z][-rwxsStT]{9}[.+@]?\s+\S+\s+(\S+)\s+(\S+)\s+\d').firstMatch(longname);
    return m == null ? null : (owner: m[1]!, group: m[2]!);
  }
}

enum FileSort { name, size, modified, type }

/// [files] in the given order. Directories come first in every order.
List<RemoteFile> sortFiles(Iterable<RemoteFile> files, FileSort by, {bool descending = false}) {
  final keys = {for (final f in files) f: naturalKey(f.name)};
  int byName(RemoteFile a, RemoteFile b) => compareNatural(keys[a]!, keys[b]!);
  String ending(RemoteFile f) {
    final dot = f.name.lastIndexOf('.');
    return dot <= 0 ? '' : f.name.substring(dot + 1).toLowerCase();
  }

  final epoch = DateTime.utc(1970);
  int compare(RemoteFile a, RemoteFile b) {
    if (a.isDirectory != b.isDirectory) return a.isDirectory ? -1 : 1;
    final c = switch (by) {
      FileSort.name => 0,
      FileSort.size => a.isDirectory ? 0 : a.size.compareTo(b.size),
      FileSort.modified => (a.modified ?? epoch).compareTo(b.modified ?? epoch),
      FileSort.type => ending(a).compareTo(ending(b)),
    };
    if (c != 0) return descending ? -c : c;
    return by == FileSort.name && descending ? -byName(a, b) : byName(a, b);
  }

  return files.toList()..sort(compare);
}

/// Text and numbers of a name, so that `log2` comes before `log10`.
List<Object> naturalKey(String name) => [
  for (final m in RegExp(r'\d+|\D+').allMatches(name.toLowerCase())) BigInt.tryParse(m[0]!) ?? m[0]!,
];

int compareNatural(List<Object> a, List<Object> b) {
  for (var i = 0; i < a.length && i < b.length; i++) {
    final x = a[i], y = b[i];
    final c = x is BigInt && y is BigInt
        ? x.compareTo(y)
        : x is BigInt
        ? -1
        : y is BigInt
        ? 1
        : (x as String).compareTo(y as String);
    if (c != 0) return c;
  }
  return a.length.compareTo(b.length);
}
