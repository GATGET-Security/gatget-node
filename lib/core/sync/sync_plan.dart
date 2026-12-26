import '../files/remote_file.dart';
import '../files/remote_path.dart';
import 'sync_rules.dart';
import 'sync_scan.dart';
import 'sync_state.dart';

enum SyncAct {
  makeDirectory,

  /// To where nothing of that name is.
  create,

  /// Over the file that both sides had.
  update,

  /// Over a file that is newer than what both sides had, or never was the
  /// same. What was there is kept, unless deleting forever is the rule.
  replace,

  /// The other one is given another name first.
  keepBoth,
  delete,
  removeDirectory,

  /// Both changed; nothing happens before the user decides.
  conflict,

  /// Equal in size. Only the content tells whether there is anything to do.
  compare,
}

/// One thing to be done. It changes the side [toRight] says.
final class SyncItem {
  SyncItem(this.act, this.key, this.path, {required this.toRight, this.left, this.right, this.size = 0});
  final SyncAct act;
  final String key;

  /// Below the top, as it is written on the side that has it.
  final String path;
  final bool toRight;
  final RemoteFile? left;
  final RemoteFile? right;
  final int size;

  RemoteFile? get source => toRight ? left : right;
  RemoteFile? get target => toRight ? right : left;

  SyncItem as(SyncAct act, {bool? toRight}) =>
      SyncItem(act, key, path, toRight: toRight ?? this.toRight, left: left, right: right, size: size);
}

/// Why a plan is not carried out without somebody having seen it.
enum SyncAlarm {
  /// A side that had files has none any more: most likely it is a disk that
  /// is not there.
  leftEmpty,
  rightEmpty,
  manyDeletions,
}

/// What would make both sides the way the rules want them. It only reads.
final class SyncPlan {
  SyncPlan._(this.left, this.right, this.rules, this.fold);

  final SyncTree left;
  final SyncTree right;
  final SyncRules rules;
  final bool fold;

  final items = <SyncItem>[];
  final trouble = <({String path, SyncTrouble what})>[];
  final alarms = <SyncAlarm>{};

  /// What to remember without doing anything.
  final agreed = <String, SyncEntry>{};
  final forgotten = <String>{};

  int count(bool Function(SyncItem) test) => items.where(test).length;
  int get deletions => count((i) => i.act == SyncAct.delete);
  Iterable<SyncItem> get conflicts => items.where((i) => i.act == SyncAct.conflict);
  int get bytes => items.fold(0, (n, i) => n + (i.act.index <= SyncAct.keepBoth.index ? i.size : 0));
  bool get isEmpty => items.isEmpty;

  /// How many files both sides had agreed on.
  int known = 0;

  /// [broken] are files that were overwritten only in part, and could not be
  /// made whole: they are left alone on both sides.
  static SyncPlan of(
    SyncTree left,
    SyncTree right,
    SyncState state,
    SyncRules rules, {
    required bool fold,
    Iterable<String> broken = const [],
  }) {
    final plan = SyncPlan._(left, right, rules, fold);
    plan._make(state, broken);
    return plan;
  }

  /// Something above, or itself, that is left alone.
  bool _isApart(String key, Set<String> apart) => apart.contains(key) || SyncTree.above(key).any(apart.contains);

  void _make(SyncState state, Iterable<String> broken) {
    final entries = state.entries;
    final keys = {...left.files.keys, ...right.files.keys, ...entries.keys}.toList()..sort(_order);

    // What cannot be told, or must not be touched, on either side.
    final blocked = <String>{};
    void block(String key, String path, SyncTrouble what) {
      if (blocked.add(key)) trouble.add((path: path, what: what));
    }

    for (final below in broken) {
      block(SyncTree.keyOf(below, fold: fold), below, SyncTrouble.broken);
    }
    for (final (tree, other) in [(left, right), (right, left)]) {
      for (final MapEntry(:key, :value) in tree.trouble.entries) {
        block(key, value.path, value.what);
      }
      for (final MapEntry(:key, value: f) in tree.files.entries) {
        final there = other.files[key];
        if (there != null && there.type != f.type) block(key, tree.below(f), SyncTrouble.kind);
        final arrives =
            there == null &&
            !other.ignored.contains(key) &&
            (tree == left ? rules.direction.right : rules.direction.left);
        if (arrives && !other.traits.accepts(f.name)) block(key, tree.below(f), SyncTrouble.name);
      }
    }
    final ignored = {...left.ignored, ...right.ignored};

    final later = <SyncItem>[];
    for (final key in keys) {
      if (_isApart(key, blocked)) continue;
      if (_isApart(key, ignored)) {
        if (entries.containsKey(key)) forgotten.add(key);
        continue;
      }
      final l = left.files[key], r = right.files[key], e = entries[key];
      if (l == null && r == null) {
        forgotten.add(key);
      } else if ((l ?? r)!.type == RemoteFileType.directory) {
        _directory(key, l, r, e, later);
      } else {
        _file(key, l, r, e, state.differ[key]);
      }
    }

    // A folder is only deleted if nothing in it stays.
    final gone = {
      for (final i in items)
        if (i.act == SyncAct.delete) i.key,
    };
    final stays = <bool, Set<String>>{true: {}, false: {}};
    for (final (toRight, tree) in [(false, left), (true, right)]) {
      for (final key in tree.files.keys) {
        final there = tree.files[key]!;
        if (there.type == RemoteFileType.directory || gone.contains(key)) continue;
        stays[toRight]!.addAll(SyncTree.above(key));
      }
      for (final key in {...blocked, ...ignored}) {
        stays[toRight]!
          ..add(key)
          ..addAll(SyncTree.above(key));
      }
    }
    items.addAll(later.where((i) => !stays[i.toRight]!.contains(i.key)));
    _folders(entries);

    known = entries.values.where((e) => !e.directory && e.left != null && e.right != null).length;
    if (known > 0) {
      if (!left.files.values.any(_isFile)) alarms.add(SyncAlarm.leftEmpty);
      if (!right.files.values.any(_isFile)) alarms.add(SyncAlarm.rightEmpty);
      if (SyncRules.isMany(deletions, known)) alarms.add(SyncAlarm.manyDeletions);
    }
    // Folders first, deletions last and from the inside out.
    int rank(SyncItem i) => switch (i.act) {
      SyncAct.makeDirectory => 0,
      SyncAct.delete => 2,
      SyncAct.removeDirectory => 3,
      _ => 1,
    };
    items.sort((a, b) {
      final by = rank(a).compareTo(rank(b));
      if (by != 0) return by;
      return a.act == SyncAct.removeDirectory ? _order(b.key, a.key) : _order(a.key, b.key);
    });
  }

  static bool _isFile(RemoteFile f) => f.type == RemoteFileType.file;

  static int _order(String a, String b) => a.compareTo(b);

  void _directory(String key, RemoteFile? l, RemoteFile? r, SyncEntry? e, List<SyncItem> later) {
    if (l != null && r != null) {
      if (e == null || !e.directory) agreed[key] = const SyncEntry.directory();
      return;
    }
    final onLeft = l != null;
    final path = onLeft ? left.below(l) : right.below(r!);
    final spreads = onLeft ? rules.direction.right : rules.direction.left;
    final back = onLeft ? rules.direction.left : rules.direction.right;
    if (e != null && e.directory && back) {
      // It was deleted on the other side.
      if (rules.deletion != SyncDeletion.never) {
        later.add(SyncItem(SyncAct.removeDirectory, key, path, toRight: !onLeft, left: l, right: r));
      }
      return;
    }
    if (spreads) items.add(SyncItem(SyncAct.makeDirectory, key, path, toRight: onLeft, left: l, right: r));
  }

  void _file(String key, RemoteFile? l, RemoteFile? r, SyncEntry? e, SyncEntry? differ) {
    final direction = rules.direction;
    void add(SyncAct act, {required bool toRight}) {
      final from = (toRight ? l : r) ?? l ?? r!;
      final path = from == l ? left.below(from) : right.below(from);
      items.add(SyncItem(act, key, path, toRight: toRight, left: l, right: r, size: from.size));
    }

    if (l != null && r != null) {
      final known = e != null && e.left != null && e.right != null;
      final leftSame = known && e.left!.matches(l), rightSame = known && e.right!.matches(r);
      if (known && e.isApart) {
        // As long as the choice of the user cannot be carried out.
        final possible = e.keptRight! ? direction.left : direction.right;
        if (leftSame && rightSame && !possible) return;
      } else {
        if (leftSame && rightSame) return;
        if (rightSame && direction.right) return add(SyncAct.update, toRight: true);
        if (leftSame && direction.left) return add(SyncAct.update, toRight: false);
      }
      final different = differ != null && differ.left!.matches(l) && differ.right!.matches(r);
      if (l.size == r.size && !different) {
        final a = l.modified, b = r.modified;
        // As rsync sees it: same size and date are the same file. Small ones
        // may be equal in both by chance, and are soon compared.
        if (!known &&
            l.size > 1024 * 1024 &&
            a != null &&
            b != null &&
            a.difference(b).abs() < const Duration(seconds: 2)) {
          agreed[key] = SyncEntry.file(SyncMark.of(l), SyncMark.of(r), unread: true);
          return;
        }
        return add(SyncAct.compare, toRight: direction != SyncDirection.toLeft);
      }
      return items.add(
        decide(SyncItem(SyncAct.conflict, key, left.below(l), toRight: true, left: l, right: r, size: l.size)),
      );
    }

    final onLeft = l != null;
    final f = onLeft ? l : r!;
    final spreads = onLeft ? direction.right : direction.left;
    final back = onLeft ? direction.left : direction.right;
    // Where nothing was agreed on, nothing can follow from what is missing.
    final agreement = e == null || e.isApart ? null : e;
    final mine = onLeft ? agreement?.left : agreement?.right, other = onLeft ? agreement?.right : agreement?.left;
    if (mine == null) {
      // New here, or what is remembered was the other side.
      if (spreads) return add(SyncAct.create, toRight: onLeft);
      if (e != null) forgotten.add(key);
      return;
    }
    final same = mine.matches(f);
    if (other == null) {
      // Deleted over there before, and it was to stay here.
      if (spreads && (!same || !back)) add(SyncAct.create, toRight: onLeft);
      return;
    }
    if (!back) return add(SyncAct.create, toRight: onLeft);
    if (!same) {
      // A change counts for more than a deletion.
      if (spreads) return add(SyncAct.create, toRight: onLeft);
      forgotten.add(key);
      return;
    }
    if (rules.deletion == SyncDeletion.never) {
      agreed[key] = onLeft ? SyncEntry.stays(left: mine) : SyncEntry.stays(right: mine);
    } else {
      add(SyncAct.delete, toRight: !onLeft);
    }
  }

  /// What the rules make of a conflict.
  SyncItem decide(SyncItem c) {
    final l = c.left!, r = c.right!;
    SyncItem win({required bool left}) {
      // Against the direction nothing is ever written.
      if (left ? !rules.direction.right : !rules.direction.left) return c;
      return SyncItem(SyncAct.replace, c.key, c.path, toRight: left, left: l, right: r, size: left ? l.size : r.size);
    }

    switch (rules.conflict) {
      case SyncConflict.ask:
        return c;
      case SyncConflict.left:
        return win(left: true);
      case SyncConflict.right:
        return win(left: false);
      case SyncConflict.newer:
        final a = l.modified, b = r.modified;
        // Two clocks are never quite the same.
        if (a == null || b == null || a.difference(b).abs() < const Duration(seconds: 3)) return c;
        return win(left: a.isAfter(b));
      case SyncConflict.keepBoth:
        return c.as(SyncAct.keepBoth, toRight: rules.direction.right);
    }
  }

  /// Every folder that something is put into has to be there.
  void _folders(Map<String, SyncEntry> entries) {
    final made = <(bool, String)>{
      for (final i in items)
        if (i.act == SyncAct.makeDirectory) (i.toRight, i.key),
    };
    for (final i in items.toList()) {
      if (i.act != SyncAct.create && i.act != SyncAct.makeDirectory) continue;
      final from = i.toRight ? left : right, to = i.toRight ? right : left;
      for (final up in SyncTree.above(i.key)) {
        final there = from.files[up];
        if (to.files.containsKey(up) || there == null || !made.add((i.toRight, up))) continue;
        items
          ..add(
            SyncItem(
              SyncAct.makeDirectory,
              up,
              from.below(there),
              toRight: i.toRight,
              left: left.files[up],
              right: right.files[up],
            ),
          )
          ..removeWhere((x) => x.act == SyncAct.removeDirectory && x.key == up);
      }
    }
  }

  /// Where [i] goes on its other side: in the folder that is there, however
  /// that is written.
  String targetOf(SyncItem i) {
    final to = i.toRight ? right : left;
    if (i.target case final there?) return there.path;
    return RemotePath.join(
      _folder(to, SyncTree.parent(i.key), RemotePath.parent('/${i.path}')),
      RemotePath.name('/${i.path}'),
    );
  }

  String _folder(SyncTree to, String? key, String path) {
    if (key == null) return to.root;
    if (to.files[key] case final there?) return there.path;
    return RemotePath.join(_folder(to, SyncTree.parent(key), RemotePath.parent(path)), RemotePath.name(path));
  }
}
