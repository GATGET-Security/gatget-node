import 'dart:convert';

/// Paths on a remote system: always absolute, always with `/`.
abstract final class RemotePath {
  static const root = '/';

  /// Longest name common file systems accept, in bytes.
  static const maxNameBytes = 255;

  /// Resolves `.`, `..` and repeated slashes. Relative input is taken as
  /// relative to `/`.
  static String normalize(String path) {
    final parts = <String>[];
    for (final p in path.split('/')) {
      if (p.isEmpty || p == '.') continue;
      if (p == '..') {
        if (parts.isNotEmpty) parts.removeLast();
      } else {
        parts.add(p);
      }
    }
    return '/${parts.join('/')}';
  }

  static String join(String directory, String name) => directory == root ? '/$name' : '$directory/$name';

  static String parent(String path) {
    final i = path.lastIndexOf('/');
    return i <= 0 ? root : path.substring(0, i);
  }

  static String name(String path) => path == root ? root : path.substring(path.lastIndexOf('/') + 1);

  /// `/`, `/etc`, `/etc/apt` … of `/etc/apt`.
  static List<String> ancestors(String path) {
    final out = [root];
    var at = root;
    for (final part in path.split('/').where((p) => p.isNotEmpty)) {
      at = join(at, part);
      out.add(at);
    }
    return out;
  }

  /// Whether [path] is [directory] itself or lies in it.
  static bool isWithin(String path, String directory) =>
      path == directory || directory == root || path.startsWith('$directory/');

  /// Whether [name] can be used for a new file: one name, no path.
  static bool isValidName(String name) =>
      name.isNotEmpty &&
      name != '.' &&
      name != '..' &&
      !name.contains('/') &&
      !name.runes.any((r) => r < 0x20 || r == 0x7f || r == 0xfffd) &&
      utf8.encode(name).length <= maxNameBytes;

  /// `name.txt` → `name (2).txt`, for keeping both. The number goes before
  /// the ending, so the file keeps its kind.
  static String numbered(String name, int n) {
    final dot = name.lastIndexOf('.');
    final tar = name.lastIndexOf('.tar.');
    final cut = tar > 0 ? tar : dot;
    return cut <= 0 ? '$name ($n)' : '${name.substring(0, cut)} ($n)${name.substring(cut)}';
  }

  /// The first free variant of [name], where [taken] tells what exists.
  static String free(String name, bool Function(String) taken) {
    if (!taken(name)) return name;
    for (var n = 2; ; n++) {
      final next = numbered(name, n);
      if (!taken(next)) return next;
    }
  }
}

/// [text] for the eyes: a name on a server may hold line breaks, invisible
/// characters and ones that turn the direction of reading, and look like
/// another one because of them. Those are written out.
String shown(String text) => text.replaceAllMapped(
  _deceptive,
  (m) => '‹U+${m[0]!.runes.first.toRadixString(16).toUpperCase().padLeft(4, '0')}›',
);

final _deceptive = RegExp(
  '[\\x00-\\x1f\\x7f-\\x9f\\u00ad\\u034f\\u061c\\u115f\\u1160\\u17b4\\u17b5\\u180b-\\u180e\\u200b-\\u200f'
  '\\u2028-\\u202e\\u2060-\\u206f\\u3164\\ufe00-\\ufe0f\\ufeff\\uffa0\\ufff9-\\ufffb]|[\\u{e0000}-\\u{e0fff}]',
  unicode: true,
);
