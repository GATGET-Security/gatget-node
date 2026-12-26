import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

enum TypeFilter { all, lxc, vm }

enum StateFilter { any, running, stopped }

enum InstanceSort { id, name, cpu, memory }

/// Search, filters and sort order of the instance list. Lives outside the
/// widget so it survives tab switches and can be set from the dashboard.
final class InstanceListState {
  const InstanceListState({
    this.query = '',
    this.type = TypeFilter.all,
    this.state = StateFilter.any,
    this.sort = InstanceSort.id,
  });

  final String query;
  final TypeFilter type;
  final StateFilter state;
  final InstanceSort sort;

  bool get isFiltered => query.isNotEmpty || type != TypeFilter.all || state != StateFilter.any;

  InstanceListState copyWith({String? query, TypeFilter? type, StateFilter? state, InstanceSort? sort}) =>
      InstanceListState(
        query: query ?? this.query,
        type: type ?? this.type,
        state: state ?? this.state,
        sort: sort ?? this.sort,
      );
}

final instanceListProvider = NotifierProvider<InstanceListController, InstanceListState>(InstanceListController.new);

class InstanceListController extends Notifier<InstanceListState> {
  @override
  InstanceListState build() {
    // A different server starts with a clean list.
    ref.watch(activeServerProvider.select((s) => s?.id));
    return const InstanceListState();
  }

  void setQuery(String q) => state = state.copyWith(query: q);
  void setType(TypeFilter t) => state = state.copyWith(type: t);
  void setState(StateFilter s) => state = state.copyWith(state: s);
  void setSort(InstanceSort s) => state = state.copyWith(sort: s);

  /// Dashboard shortcut: show only running or stopped guests.
  void showOnly(StateFilter s) => state = InstanceListState(state: s, sort: state.sort);
  void clear() => state = InstanceListState(sort: state.sort);
}

/// A second tap on the main view that is open anyway, by its place in the
/// navigation bar: views with two halves change to the other one.
final areaSwitchProvider = NotifierProvider<AreaSwitch, ({int branch, int count})>(AreaSwitch.new);

class AreaSwitch extends Notifier<({int branch, int count})> {
  @override
  ({int branch, int count}) build() => (branch: -1, count: 0);

  void ask(int branch) => state = (branch: branch, count: state.count + 1);
}

/// Terminal fullscreen hides the navigation bar and system bars.
final terminalFullscreenProvider = NotifierProvider<FullscreenController, bool>(FullscreenController.new);

class FullscreenController extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
  void toggle() => state = !state;
}
