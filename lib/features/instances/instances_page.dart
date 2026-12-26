import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/ui_state.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/add_button.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/guest_icon.dart';
import '../../ui/widgets/status.dart';
import '../provisioning/create_sheet.dart';
import '../servers/server_switcher.dart';
import '../session/session_gate.dart';
import '../settings/settings_button.dart';
import '../standalone/standalone.dart';
import 'node_card.dart';
import 'power_actions.dart';

export '../../app/ui_state.dart' show InstanceSort, StateFilter, TypeFilter;

/// Filters and sorts guests. Pure function – unit tested.
List<Guest> filterGuests(
  List<Guest> guests, {
  String query = '',
  TypeFilter type = TypeFilter.all,
  StateFilter state = StateFilter.any,
  InstanceSort sort = InstanceSort.id,
}) {
  final q = query.trim().toLowerCase();
  final result = guests.where((g) {
    if (type == TypeFilter.lxc && g.type != GuestType.lxc) return false;
    if (type == TypeFilter.vm && g.type != GuestType.qemu) return false;
    if (state == StateFilter.running && !g.isRunning) return false;
    if (state == StateFilter.stopped && (g.isRunning || g.template)) return false;
    if (q.isEmpty) return true;
    return g.name.toLowerCase().contains(q) ||
        '${g.vmid}'.contains(q) ||
        g.node.toLowerCase().contains(q) ||
        g.tags.any((t) => t.toLowerCase().contains(q));
  }).toList();
  int byTemplate(Guest a, Guest b) => (a.template ? 1 : 0) - (b.template ? 1 : 0);
  result.sort((a, b) {
    final t = byTemplate(a, b);
    if (t != 0) return t;
    return switch (sort) {
      InstanceSort.id => a.vmid.compareTo(b.vmid),
      InstanceSort.name => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      InstanceSort.cpu => (b.cpu * b.cpus).compareTo(a.cpu * a.cpus),
      InstanceSort.memory => b.mem.compareTo(a.mem),
    };
  });
  return result;
}

/// Which nodes to show above the instances: all of them, those that match the
/// search, or none while a filter asks for something only instances have.
List<NodeSummary> filterNodes(List<NodeSummary> nodes, InstanceListState list) {
  if (list.type != TypeFilter.all || list.state != StateFilter.any) return const [];
  final q = list.query.trim().toLowerCase();
  return [
    for (final n in nodes)
      if (q.isEmpty || n.name.toLowerCase().contains(q)) n,
  ]..sort((a, b) => a.name.compareTo(b.name));
}

/// Main view "Systems": the nodes of the server, and all instances on them.
class InstancesPage extends ConsumerStatefulWidget {
  const InstancesPage({super.key});

  @override
  ConsumerState<InstancesPage> createState() => _InstancesPageState();
}

class _InstancesPageState extends ConsumerState<InstancesPage> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.text = ref.read(instanceListProvider).query;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (ref.watch(noServerProvider)) {
      return Scaffold(
        appBar: AppBar(title: Text(l.navSystems), actions: const [SettingsButton()]),
        floatingActionButton: const StandaloneAddButton(shell: true),
        body: const StandaloneSystems(),
      );
    }
    final list = ref.watch(instanceListProvider);
    final ctrl = ref.read(instanceListProvider.notifier);
    // Keep the field in sync when the dashboard resets the filters.
    ref.listen(instanceListProvider.select((s) => s.query), (_, q) {
      if (_search.text != q) _search.text = q;
    });
    return Scaffold(
      appBar: AppBar(
        title: Text(l.navSystems),
        actions: [
          PopupMenuButton<InstanceSort>(
            tooltip: l.sortBy,
            icon: const Icon(LucideIcons.arrowDownUp, size: 21),
            initialValue: list.sort,
            onSelected: (s) {
              Haptics.selection(ref);
              ctrl.setSort(s);
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: InstanceSort.id, child: Text(l.sortId)),
              PopupMenuItem(value: InstanceSort.name, child: Text(l.sortName)),
              PopupMenuItem(value: InstanceSort.cpu, child: Text(l.sortCpu)),
              PopupMenuItem(value: InstanceSort.memory, child: Text(l.sortMemory)),
            ],
          ),
          const SettingsButton(),
        ],
      ),
      floatingActionButton: ref.watch(sessionConnectedProvider)
          ? AddButton(tooltip: l.createInstance, onPressed: () => showCreateInstanceSheet(context, ref))
          : null,
      body: SessionGate(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: TextField(
                controller: _search,
                onChanged: ctrl.setQuery,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: l.systemsHint,
                  prefixIcon: const Icon(LucideIcons.search, size: 19),
                  suffixIcon: list.query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l.clear,
                          icon: const Icon(LucideIcons.x, size: 18),
                          onPressed: () {
                            _search.clear();
                            ctrl.setQuery('');
                          },
                        ),
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final t in TypeFilter.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(switch (t) {
                          TypeFilter.all => l.filterAll,
                          TypeFilter.lxc => 'LXC',
                          TypeFilter.vm => 'VM',
                        }),
                        selected: list.type == t,
                        onSelected: (_) {
                          Haptics.selection(ref);
                          ctrl.setType(t);
                        },
                      ),
                    ),
                  const SizedBox(width: 6),
                  for (final s in [StateFilter.running, StateFilter.stopped])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(s == StateFilter.running ? l.filterRunning : l.filterStopped),
                        selected: list.state == s,
                        onSelected: (on) {
                          Haptics.selection(ref);
                          ctrl.setState(on ? s : StateFilter.any);
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Expanded(child: _InstanceList(state: list)),
          ],
        ),
      ),
    );
  }
}

class _InstanceList extends ConsumerWidget {
  const _InstanceList({required this.state});

  final InstanceListState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(overviewProvider);
    return AsyncView(
      value: overview,
      onRetry: () => ref.invalidate(overviewProvider),
      builder: (context, ts, banner) {
        final o = ts.value;
        final guests = filterGuests(
          o.guests,
          query: state.query,
          type: state.type,
          state: state.state,
          sort: state.sort,
        );
        final nodes = filterNodes(o.nodes, state);
        final searched = state.query.trim().isNotEmpty;
        final several = ref.watch(serversProvider.select((s) => s.profiles.length > 1));
        final head = <Widget>[
          ?banner,
          if (nodes.isNotEmpty) ...[
            if (o.isCluster || several) _NodesHeading(cluster: o.isCluster ? o.clusterName : null, several: several),
            for (final n in nodes) NodeCard(key: ValueKey('node/${n.name}'), node: n),
            if (guests.isNotEmpty && nodes.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: SectionHeading(context.l10n.instances, dense: true),
              ),
          ],
          if (guests.isEmpty && !(searched && nodes.isNotEmpty))
            EmptyHint(
              icon: LucideIcons.searchX,
              text: o.guests.isEmpty ? context.l10n.noInstances : context.l10n.noMatches,
              action: state.isFiltered
                  ? TextButton(
                      onPressed: () => ref.read(instanceListProvider.notifier).clear(),
                      child: Text(context.l10n.clearFilters),
                    )
                  : null,
            ),
        ];
        return RefreshIndicator(
          onRefresh: () => refreshProvider(ref, overviewProvider.future),
          child: ListView.builder(
            key: const PageStorageKey('instances'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, AddButton.clearance),
            itemCount: head.length + guests.length,
            itemBuilder: (context, i) {
              if (i < head.length) return head[i];
              final at = i - head.length;
              return _InstanceRow(
                guest: guests[at],
                showNode: o.isCluster,
                first: at == 0,
                last: at == guests.length - 1,
              );
            },
          ),
        );
      },
    );
  }
}

/// Names the cluster and, with several servers in the app, the one whose
/// systems these are. Leads to the others; none of them is asked before.
class _NodesHeading extends ConsumerWidget {
  const _NodesHeading({required this.cluster, required this.several});
  final String? cluster;
  final bool several;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final name = ref.watch(activeServerProvider.select((s) => s?.displayName)) ?? '';
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              cluster == null ? l.nodes : '${l.nodes} · $cluster',
              style: context.text.titleMedium?.copyWith(fontSize: 16),
            ),
          ),
          if (several)
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Tooltip(
                  message: l.switchServer,
                  child: TextButton.icon(
                    // As high as a chip row: more would only be empty space.
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 40),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
                    ),
                    onPressed: () => unawaited(showServerPicker(context)),
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(LucideIcons.chevronsUpDown, size: 16),
                    label: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InstanceRow extends ConsumerWidget {
  const _InstanceRow({required this.guest, required this.showNode, required this.first, required this.last});

  final Guest guest;
  final bool showNode;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = guest;
    final f = context.fmt;
    final c = context.colors;
    final l = context.l10n;
    final pending = ref.watch(pendingActionsProvider)[g.vmid];
    final radius = BorderRadius.vertical(
      top: first ? const Radius.circular(16) : Radius.zero,
      bottom: last ? const Radius.circular(16) : Radius.zero,
    );
    final muted = context.text.bodySmall?.copyWith(color: c.textMuted, fontSize: 13);
    final details = [
      context.guestCode(g),
      if (showNode) g.node,
      if (g.template) l.template,
      if (g.lock != null) l.lockedAs(g.lock!),
      if (g.isRunning) '${l.cpu} ${f.percent(g.cpu)}',
      if (g.isRunning) '${l.ram} ${f.bytes(g.mem)}',
    ].join(' · ');
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: radius,
        border: Border(
          left: BorderSide(color: c.cardBorder),
          right: BorderSide(color: c.cardBorder),
          top: first ? BorderSide(color: c.cardBorder) : BorderSide.none,
          bottom: BorderSide(color: c.cardBorder),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go(Routes.instance(g.vmid)),
          onLongPress: () {
            Haptics.tap(ref);
            showGuestActions(context, ref, g);
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 9, 2, 9),
            child: Row(
              children: [
                Opacity(opacity: g.template ? 0.6 : 1, child: GuestIcon(g, size: 24)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Full name: wraps instead of being cut off.
                      Text(
                        g.name,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.titleMedium?.copyWith(fontSize: 16, height: 1.25),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          if (!g.template) ...[
                            Flexible(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: GuestStateLabel(
                                  g.state,
                                  key: ValueKey('${g.state}-$pending'),
                                  busyLabel: pending == null ? null : context.pendingLabel(pending),
                                  compact: true,
                                ),
                              ),
                            ),
                            Text('  ·  ', style: muted),
                          ],
                          Expanded(
                            child: Text(details, maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l.actions,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.more_vert_rounded, color: c.textMuted),
                  onPressed: () => showGuestActions(context, ref, g),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
