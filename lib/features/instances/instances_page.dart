import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/router.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/guest_icon.dart';
import '../../ui/widgets/status.dart';
import '../session/session_gate.dart';
import 'power_actions.dart';

enum TypeFilter { all, lxc, vm }

enum StateFilter { any, running, stopped }

enum InstanceSort { id, name, cpu, memory }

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

class InstancesPage extends ConsumerStatefulWidget {
  const InstancesPage({super.key, this.initialFilter});

  /// `running`, `stopped`, `lxc` or `vm` (from dashboard shortcuts).
  final String? initialFilter;

  @override
  ConsumerState<InstancesPage> createState() => _InstancesPageState();
}

class _InstancesPageState extends ConsumerState<InstancesPage> {
  final _search = TextEditingController();
  TypeFilter _type = TypeFilter.all;
  StateFilter _state = StateFilter.any;
  InstanceSort _sort = InstanceSort.id;

  @override
  void initState() {
    super.initState();
    _apply(widget.initialFilter);
  }

  @override
  void didUpdateWidget(InstancesPage old) {
    super.didUpdateWidget(old);
    if (old.initialFilter != widget.initialFilter) setState(() => _apply(widget.initialFilter));
  }

  void _apply(String? f) {
    switch (f) {
      case 'running':
        _state = StateFilter.running;
      case 'stopped':
        _state = StateFilter.stopped;
      case 'lxc':
        _type = TypeFilter.lxc;
      case 'vm':
        _type = TypeFilter.vm;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.instances),
        actions: [
          PopupMenuButton<InstanceSort>(
            tooltip: l.sortBy,
            icon: const Icon(LucideIcons.arrowDownUp, size: 22),
            initialValue: _sort,
            onSelected: (s) => setState(() => _sort = s),
            itemBuilder: (_) => [
              PopupMenuItem(value: InstanceSort.id, child: Text(l.sortId)),
              PopupMenuItem(value: InstanceSort.name, child: Text(l.sortName)),
              PopupMenuItem(value: InstanceSort.cpu, child: Text(l.sortCpu)),
              PopupMenuItem(value: InstanceSort.memory, child: Text(l.sortMemory)),
            ],
          ),
        ],
      ),
      body: SessionGate(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l.searchInstances,
                  prefixIcon: const Icon(LucideIcons.search, size: 20),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l.clear,
                          icon: const Icon(LucideIcons.x, size: 18),
                          onPressed: () => setState(_search.clear),
                        ),
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final t in TypeFilter.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(switch (t) {
                          TypeFilter.all => l.filterAll,
                          TypeFilter.lxc => 'LXC',
                          TypeFilter.vm => 'VM',
                        }),
                        selected: _type == t,
                        onSelected: (_) => setState(() => _type = t),
                      ),
                    ),
                  const SizedBox(width: 8),
                  for (final s in [StateFilter.running, StateFilter.stopped])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(s == StateFilter.running ? l.filterRunning : l.filterStopped),
                        selected: _state == s,
                        onSelected: (on) => setState(() => _state = on ? s : StateFilter.any),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _InstanceList(query: _search.text, type: _type, state: _state, sort: _sort),
            ),
          ],
        ),
      ),
    );
  }
}

class _InstanceList extends ConsumerWidget {
  const _InstanceList({required this.query, required this.type, required this.state, required this.sort});

  final String query;
  final TypeFilter type;
  final StateFilter state;
  final InstanceSort sort;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(overviewProvider);
    return AsyncView(
      value: overview,
      onRetry: () => ref.invalidate(overviewProvider),
      builder: (context, ts, banner) {
        final o = ts.value;
        final guests = filterGuests(o.guests, query: query, type: type, state: state, sort: sort);
        final showNode = o.isCluster;
        return RefreshIndicator(
          onRefresh: () => refreshProvider(ref, overviewProvider.future),
          child: guests.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    ?banner,
                    EmptyHint(
                      icon: LucideIcons.searchX,
                      text: o.guests.isEmpty ? context.l10n.noInstances : context.l10n.noMatches,
                    ),
                  ],
                )
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: guests.length + (banner == null ? 0 : 1),
                  itemBuilder: (context, i) {
                    if (banner != null && i == 0) return banner;
                    final g = guests[i - (banner == null ? 0 : 1)];
                    final first = i == (banner == null ? 0 : 1);
                    final last = g == guests.last;
                    return _InstanceRow(guest: g, showNode: showNode, first: first, last: last);
                  },
                ),
        );
      },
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
    final metrics = g.isRunning ? '${l.cpu} ${f.percent(g.cpu)} · ${l.ram} ${f.bytes(g.mem)}' : null;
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
          onLongPress: () => showGuestActions(context, ref, g),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
            child: Row(
              children: [
                Opacity(opacity: g.template ? 0.6 : 1, child: GuestIcon(g)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        g.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.titleMedium?.copyWith(fontSize: 17),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [context.guestCode(g), if (showNode) g.node, if (g.template) l.template].join(' · '),
                        style: context.text.bodySmall?.copyWith(color: c.textMuted, fontSize: 13.5),
                      ),
                    ],
                  ),
                ),
                if (!g.template) ...[
                  const SizedBox(width: 8),
                  SizedBox(
                    // Fixed width keeps the status dots aligned across rows.
                    width: 162,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!g.template)
                          GuestStateLabel(g.state, busyLabel: pending == null ? null : context.pendingLabel(pending)),
                        if (metrics != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            metrics,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodySmall?.copyWith(color: c.textMuted, fontSize: 12.5),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                IconButton(
                  tooltip: l.actions,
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
