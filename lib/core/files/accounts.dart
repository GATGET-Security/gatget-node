import 'dart:convert';
import 'dart:typed_data';

import 'remote_fs.dart';

/// Names and numbers of users or groups, as `/etc/passwd` and `/etc/group`
/// list them. Accounts from a directory service are missing there; their
/// numbers work all the same.
final class Accounts {
  const Accounts(this.names);

  /// By number. Several names may share one: the first counts, as for `ls`.
  final Map<int, String> names;

  static const none = Accounts({});

  static Accounts parse(String text) {
    final names = <int, String>{};
    for (final line in const LineSplitter().convert(text)) {
      final parts = line.split(':');
      if (parts.length < 3 || parts[0].isEmpty || parts[0].startsWith('#')) continue;
      final id = numberOf(parts[2]);
      if (id != null) names.putIfAbsent(id, () => parts[0]);
    }
    return Accounts(names);
  }

  /// `4294967295` means "leave it as it is" to the kernel, so nobody has it.
  static int? numberOf(String text) {
    if (!RegExp(r'^\d{1,10}$').hasMatch(text)) return null;
    final n = int.parse(text);
    return n < 0xffffffff ? n : null;
  }

  /// The number behind a name or a number that was typed.
  int? find(String typed) {
    final t = typed.trim();
    // A name that looks like a number is no name for `chown` either.
    return names.entries.where((e) => e.value == t).firstOrNull?.key ?? numberOf(t);
  }

  static Future<Accounts> read(RemoteFs fs, String path) async {
    try {
      final out = BytesBuilder(copy: false);
      await for (final chunk in fs.read(path)) {
        out.add(chunk);
        if (out.length > 1024 * 1024) return none;
      }
      return parse(utf8.decode(out.takeBytes(), allowMalformed: true));
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.lost) rethrow;
      return none;
    }
  }
}
