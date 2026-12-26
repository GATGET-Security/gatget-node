/// The cards of the overview the user may move and hide. Problems and the
/// state of the connection are not among them: they always stay at the top.
enum DashboardCard { load, instances, favorites, activity }

/// Order and visibility of the cards. What a later version adds appears at its
/// usual place, what it does not know any more is left out.
final class DashboardLayout {
  const DashboardLayout._(this.order, this.hidden);

  /// [saved] holds the names in their order, hidden ones with a `-`.
  factory DashboardLayout.of(List<String> saved) {
    final names = DashboardCard.values.asNameMap();
    final order = <DashboardCard>[];
    final hidden = <DashboardCard>{};
    for (final entry in saved) {
      final off = entry.startsWith('-');
      final card = names[off ? entry.substring(1) : entry];
      if (card == null || order.contains(card)) continue;
      order.add(card);
      if (off) hidden.add(card);
    }
    for (final card in DashboardCard.values) {
      if (order.contains(card)) continue;
      // Behind the one that usually comes before it.
      final before = DashboardCard.values.take(card.index).toList().reversed.where(order.contains).firstOrNull;
      order.insert(before == null ? 0 : order.indexOf(before) + 1, card);
    }
    return DashboardLayout._(order, hidden);
  }

  static const standard = DashboardLayout._(DashboardCard.values, {});

  final List<DashboardCard> order;
  final Set<DashboardCard> hidden;

  Iterable<DashboardCard> get shown => order.where((c) => !hidden.contains(c));

  bool get isStandard =>
      hidden.isEmpty && Iterable<int>.generate(order.length).every((i) => order[i] == DashboardCard.values[i]);

  /// [to] is the place after the card was taken out.
  DashboardLayout move(int from, int to) {
    if (from < 0 || from >= order.length) return this;
    final next = [...order];
    final card = next.removeAt(from);
    next.insert(to.clamp(0, next.length), card);
    return DashboardLayout._(next, hidden);
  }

  /// The same among the [shown] cards. Hidden ones keep their place.
  DashboardLayout moveShown(int from, int to) {
    final visible = shown.toList();
    if (from < 0 || from >= visible.length) return this;
    final card = visible.removeAt(from);
    visible.insert(to.clamp(0, visible.length), card);
    final next = visible.iterator;
    return DashboardLayout._([
      for (final c in order)
        if (hidden.contains(c)) c else (next..moveNext()).current,
    ], hidden);
  }

  DashboardLayout show(DashboardCard card, {required bool visible}) =>
      DashboardLayout._(order, visible ? hidden.difference({card}) : {...hidden, card});

  /// Nothing for the standard, so that a later one reaches those who never
  /// changed theirs.
  List<String> encode() => isStandard ? const [] : [for (final c in order) hidden.contains(c) ? '-${c.name}' : c.name];
}
