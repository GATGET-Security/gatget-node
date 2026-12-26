import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ui_state.dart';
import '../context_ext.dart';
import '../haptics.dart';

/// A wish from outside to show one half of an [AreaPage]. A new [stamp] makes
/// it a new wish.
typedef AreaRequest = ({int tab, Object? stamp});

/// One half of an [AreaPage].
class AreaTab {
  const AreaTab({required this.label, required this.child, this.badge = 0, this.badgeLabel, this.actions, this.button});
  final String label;
  final Widget child;

  /// How much waits here, and how that is read out.
  final int badge;
  final String? badgeLabel;

  /// Buttons of the app bar, before those of the main view.
  final List<Widget>? actions;

  /// The "+" at the bottom right.
  final Widget? button;
}

/// A main view with two or three parts next to each other: the heading, right
/// below it the rounded bar with all of them, and the open one. Heading and bar
/// stay where they are while the content scrolls or is swiped. Each part stays
/// as it is while another one is open.
class AreaPage extends ConsumerStatefulWidget {
  const AreaPage({
    super.key,
    required this.branch,
    required this.title,
    required this.tabs,
    required this.initial,
    required this.onChanged,
    this.request,
    this.actions = const [],
  });

  /// Its place in the navigation bar, see [areaSwitchProvider].
  final int branch;
  final String title;
  final List<AreaTab> tabs;

  /// Open at first, without a [request].
  final int initial;

  /// Another half was opened, by the user or by a [request].
  final ValueChanged<int> onChanged;
  final AreaRequest? request;
  final List<Widget> actions;

  @override
  ConsumerState<AreaPage> createState() => _AreaPageState();
}

class _AreaPageState extends ConsumerState<AreaPage> with SingleTickerProviderStateMixin {
  late int _index = widget.request?.tab ?? widget.initial;
  late final _tabs = TabController(length: widget.tabs.length, initialIndex: _index, vsync: this);

  @override
  void initState() {
    super.initState();
    _tabs.addListener(_moved);
    if (_index != widget.initial) WidgetsBinding.instance.addPostFrameCallback((_) => _tell());
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _tell() {
    if (mounted) widget.onChanged(_index);
  }

  void _moved() {
    if (_tabs.index == _index) return;
    setState(() => _index = _tabs.index);
    _tell();
  }

  @override
  void didUpdateWidget(AreaPage old) {
    super.didUpdateWidget(old);
    final request = widget.request;
    if (request == null || request == old.request) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _tabs.index = request.tab;
      // Pages without an address of their own would hide what was asked for.
      if (request.stamp == null) return;
      final here = ModalRoute.of(context);
      Navigator.of(context).popUntil((r) => r == here || r.settings is Page);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(areaSwitchProvider, (_, wish) {
      if (wish.branch == widget.branch) _tabs.animateTo((_tabs.index + 1) % widget.tabs.length);
    });
    final open = widget.tabs[_index];
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), actions: [...?open.actions, ...widget.actions]),
      floatingActionButton: open.button,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: AreaTabBar(controller: _tabs, tabs: widget.tabs),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [for (final (i, t) in widget.tabs.indexed) _Half(controller: _tabs, index: i, child: t.child)],
            ),
          ),
        ],
      ),
    );
  }
}

/// The choices in a rounded bar. The marked one moves along with a swipe.
class AreaTabBar extends ConsumerWidget {
  const AreaTabBar({super.key, required this.controller, required this.tabs});
  final TabController controller;
  final List<AreaTab> tabs;

  static const _radius = 14.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final scheme = context.theme.colorScheme;
    final style = context.text.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w600);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Material(
          color: c.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_radius),
            side: BorderSide(color: c.cardBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: TabBar(
              controller: controller,
              onTap: (_) => Haptics.selection(ref),
              dividerHeight: 0,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(_radius - 4),
              ),
              splashBorderRadius: BorderRadius.circular(_radius - 4),
              labelPadding: const EdgeInsets.symmetric(horizontal: 6),
              labelStyle: style,
              unselectedLabelStyle: style,
              labelColor: scheme.onPrimaryContainer,
              unselectedLabelColor: c.textMuted,
              tabs: [
                for (final t in tabs)
                  Tab(
                    height: 40,
                    // Whole words, however large the text of the system is.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: [
                          Text(t.label, maxLines: 1),
                          if (t.badge > 0)
                            Semantics(
                              label: t.badgeLabel,
                              excludeSemantics: t.badgeLabel != null,
                              child: Badge(label: Text(t.badge > 99 ? '99+' : '${t.badge}')),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps its content, and lets it rest while nobody sees it.
class _Half extends StatefulWidget {
  const _Half({required this.controller, required this.index, required this.child});
  final TabController controller;
  final int index;
  final Widget child;

  @override
  State<_Half> createState() => _HalfState();
}

class _HalfState extends State<_Half> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return AnimatedBuilder(
      animation: widget.controller.animation!,
      builder: (context, child) =>
          TickerMode(enabled: (widget.controller.animation!.value - widget.index).abs() < 0.999, child: child!),
      child: widget.child,
    );
  }
}
