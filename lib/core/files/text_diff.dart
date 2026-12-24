import 'dart:math';

enum DiffKind { same, removed, added }

/// One line of a comparison, with its number before and after.
typedef DiffLine = ({DiffKind kind, String text, int? before, int? after});

/// Compares two texts line by line (Myers 1986).
final class TextDiff {
  TextDiff._(this.lines, {required this.exact});
  final List<DiffLine> lines;

  /// Otherwise they were too different to look for the shortest way, and the
  /// changed part is shown as a whole.
  final bool exact;

  int get added => lines.where((l) => l.kind == DiffKind.added).length;
  int get removed => lines.where((l) => l.kind == DiffKind.removed).length;
  bool get isEmpty => lines.every((l) => l.kind == DiffKind.same);

  static const _maxSteps = 1200;

  static TextDiff of(String before, String after) {
    final a = before.split('\n'), b = after.split('\n');
    var start = 0;
    while (start < a.length && start < b.length && a[start] == b[start]) {
      start++;
    }
    var end = 0;
    while (end < a.length - start && end < b.length - start && a[a.length - 1 - end] == b[b.length - 1 - end]) {
      end++;
    }
    final out = <DiffLine>[
      for (var i = 0; i < start; i++) (kind: DiffKind.same, text: a[i], before: i + 1, after: i + 1),
    ];
    final middle = _middle(a.sublist(start, a.length - end), b.sublist(start, b.length - end));
    var x = start, y = start;
    if (middle == null) {
      for (; x < a.length - end; x++) {
        out.add((kind: DiffKind.removed, text: a[x], before: x + 1, after: null));
      }
      for (; y < b.length - end; y++) {
        out.add((kind: DiffKind.added, text: b[y], before: null, after: y + 1));
      }
    } else {
      for (final kind in middle) {
        switch (kind) {
          case DiffKind.same:
            out.add((kind: kind, text: a[x], before: ++x, after: ++y));
          case DiffKind.removed:
            out.add((kind: kind, text: a[x], before: ++x, after: null));
          case DiffKind.added:
            out.add((kind: kind, text: b[y], before: null, after: ++y));
        }
      }
    }
    for (; x < a.length; x++, y++) {
      out.add((kind: DiffKind.same, text: a[x], before: x + 1, after: y + 1));
    }
    return TextDiff._(out, exact: middle != null);
  }

  static List<DiffKind>? _middle(List<String> a, List<String> b) {
    final n = a.length, m = b.length;
    if (n == 0 || m == 0) {
      return [for (var i = 0; i < n; i++) DiffKind.removed, for (var i = 0; i < m; i++) DiffKind.added];
    }
    final limit = min(n + m, _maxSteps);
    final v = List.filled(2 * limit + 2, 0);
    final trace = <List<int>>[];
    for (var d = 0; d <= limit; d++) {
      // Only what this step can reach.
      trace.add(v.sublist(limit - d, limit + d + 1));
      for (var k = -d; k <= d; k += 2) {
        final down = k == -d || k != d && v[limit + k - 1] < v[limit + k + 1];
        var x = down ? v[limit + k + 1] : v[limit + k - 1] + 1;
        var y = x - k;
        while (x < n && y < m && a[x] == b[y]) {
          x++;
          y++;
        }
        v[limit + k] = x;
        if (x >= n && y >= m) return _back(trace, n, m);
      }
    }
    return null;
  }

  static List<DiffKind> _back(List<List<int>> trace, int n, int m) {
    final out = <DiffKind>[];
    var x = n, y = m;
    for (var d = trace.length - 1; d > 0; d--) {
      final v = trace[d];
      int at(int k) => k.abs() > d ? 0 : v[d + k];
      final k = x - y;
      final down = k == -d || k != d && at(k - 1) < at(k + 1);
      final px = at(down ? k + 1 : k - 1);
      final py = px - (down ? k + 1 : k - 1);
      while (x > px && y > py) {
        out.add(DiffKind.same);
        x--;
        y--;
      }
      out.add(down ? DiffKind.added : DiffKind.removed);
      x = px;
      y = py;
    }
    for (; x > 0; x--) {
      out.add(DiffKind.same);
    }
    return out.reversed.toList();
  }

  /// [lines] without the long stretches that did not change; `null` stands
  /// for what is left out.
  List<DiffLine?> brief([int around = 3]) {
    final keep = List.filled(lines.length, false);
    for (final (i, l) in lines.indexed) {
      if (l.kind == DiffKind.same) continue;
      for (var j = max(0, i - around); j <= min(lines.length - 1, i + around); j++) {
        keep[j] = true;
      }
    }
    final out = <DiffLine?>[];
    for (final (i, l) in lines.indexed) {
      if (keep[i]) {
        out.add(l);
      } else if (out.isEmpty || out.last != null) {
        out.add(null);
      }
    }
    return out;
  }
}
