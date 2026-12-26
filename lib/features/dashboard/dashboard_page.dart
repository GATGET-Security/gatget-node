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
import '../../data/settings/dashboard_layout.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/guest_icon.dart';
import '../../ui/widgets/metrics.dart';
import '../../ui/widgets/status.dart';
import '../servers/server_switcher.dart';
import '../session/session_gate.dart';
import '../settings/settings_button.dart';
import '../standalone/standalone.dart';
import '../vpn/vpn_actions.dart';
import 'alerts_section.dart';
import 'customize.dart';
import 'favorites_order.dart';
import 'history_data.dart';
import 'history_page.dart';
import 'network_row.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  static void refresh(WidgetRef ref) {
    ref
      ..invalidate(overviewProvider)
      ..invalidate(clusterRrdProvider)
      ..invalidate(recentTasksProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connected = ref.watch(sessionProvider) is SessionConnected;
    final updatedAt = connected ? ref.watch(overviewProvider).value?.at : null;
    final l = context.l10n;
    if (ref.watch(noServerProvider)) {
      return Scaffold(
        appBar: AppBar(title: const Text('GATGET Node'), actions: const [SettingsButton()]),
        floatingActionButton: const StandaloneAddButton(),
        body: const StandaloneOverview(),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('GATGET Node'),
        actions: [
          IconButton(
            tooltip: l.tasksTitle,
            icon: const Icon(LucideIcons.listChecks),
            onPressed: () => context.go(Routes.tasks),
          ),
          const SettingsButton(),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                Expanded(child: ServerSwitcher(updatedAt: updatedAt)),
                const SizedBox(width: 10),
                SizedBox(
                  height: 56,
                  width: 56,
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: IconButton(
                      tooltip: l.refresh,
                      icon: const Icon(LucideIcons.refreshCw),
                      onPressed: connected ? () => refresh(ref) : () => ref.read(sessionProvider.notifier).reconnect(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Expanded(child: SessionGate(child: _DashboardContent())),
        ],
      ),
    );
  }
}

class _DashboardContent extends ConsumerWidget {
  const _DashboardContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(overviewProvider);
    final layout = ref.watch(settingsProvider.select((s) => s.dashboard));
    return AsyncView(
      value: overview,
      onRetry: () => DashboardPage.refresh(ref),
      // No stale banner here: the alerts section shows the connection
      // problem with the time of the last data and a retry.
      builder: (context, ts, _) {
        final o = ts.value;
        final shown = layout.shown.toList();
        return RefreshIndicator(
          onRefresh: () async {
            DashboardPage.refresh(ref);
            await refreshProvider(ref, overviewProvider.future);
          },
          child: CustomScrollView(
            key: const PageStorageKey('dashboard'),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Never moves: nobody should lose sight of a problem.
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.list(children: const [ConnectionNotice(), AlertsSection()]),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverReorderableList(
                  itemCount: shown.length,
                  onReorderStart: (_) => Haptics.heavy(ref),
                  onReorderItem: (from, to) {
                    if (from == to) return;
                    Haptics.selection(ref);
                    unawaited(
                      ref
                          .read(settingsProvider.notifier)
                          .update((s) => s.copyWith(dashboard: s.dashboard.moveShown(from, to))),
                    );
                  },
                  proxyDecorator: (child, _, animation) => _Lifted(animation: animation, child: child),
                  itemBuilder: (context, i) => ReorderableDelayedDragStartListener(
                    key: ValueKey(shown[i]),
                    index: i,
                    enabled: shown.length > 1,
                    child: switch (shown[i]) {
                      DashboardCard.load => Padding(
                        padding: EdgeInsets.only(top: i == 0 ? 0 : 16),
                        child: _LoadCard(overview: o),
                      ),
                      DashboardCard.instances => _InstanceCounters(overview: o),
                      DashboardCard.favorites => _FavoritesSection(overview: o),
                      DashboardCard.activity => const _ActivitySection(),
                    },
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList.list(
                  children: [
                    if (shown.isEmpty)
                      Card(
                        child: EmptyHint(icon: LucideIcons.layoutDashboard, text: context.l10n.dashAllHidden),
                      ),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => unawaited(showDashboardCustomize(context)),
                        icon: const Icon(LucideIcons.slidersHorizontal, size: 18),
                        label: Text(context.l10n.dashCustomize),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A card while it is dragged: a little larger, above the others.
class _Lifted extends StatelessWidget {
  const _Lifted({required this.animation, required this.child});
  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (context, child) {
      final t = Curves.easeOut.transform(animation.value);
      return Transform.scale(
        scale: 1 + 0.02 * t,
        child: Material(
          elevation: 10 * t,
          color: context.theme.scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(18),
          child: child,
        ),
      );
    },
    child: child,
  );
}

class _LoadCard extends ConsumerWidget {
  const _LoadCard({required this.overview});
  final ClusterOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final rrd = ref.watch(clusterRrdProvider).value ?? const <RrdPoint>[];
    final cpuHistory = [
      for (final p in rrd)
        if (p.cpu != null) p.cpu!,
    ];
    final memHistory = [
      for (final p in rrd)
        if (p.memFraction != null) p.memFraction!,
    ];
    final storage = overview.guestStorage;
    final node = overview.nodes.length == 1 ? overview.nodes.first : null;
    return SectionCard(
      title: l.load,
      child: Column(
        children: [
          MetricRow(
            icon: LucideIcons.cpu,
            label: l.cpu,
            value: f.percent(overview.cpuFraction),
            fraction: overview.cpuFraction,
            history: cpuHistory,
            tapHint: l.historyOpen,
            onTap: () => openHistoryPage(context, HistoryMetric.cpu),
          ),
          MetricRow(
            icon: LucideIcons.memoryStick,
            label: l.ram,
            value: f.percent(overview.memFraction),
            semanticValue: f.bytesOf(overview.memUsed, overview.memTotal),
            fraction: overview.memFraction,
            history: memHistory,
            tapHint: l.historyOpen,
            onTap: () => openHistoryPage(context, HistoryMetric.memory),
          ),
          MetricRow(
            icon: LucideIcons.database,
            label: l.storage,
            value: f.percent(overview.storageFraction),
            semanticValue: f.bytesOf(storage.used, storage.total),
            fraction: overview.storageFraction,
            history: const [],
            tapHint: l.storageOpen,
            onTap: () => context.openArea(Routes.storage),
          ),
          if (NetworkRow.hasData(rrd))
            NetworkRow(rrd: rrd, onTap: () => openHistoryPage(context, HistoryMetric.network)),
          const SizedBox(height: 6),
          Text(
            [
              l.coresCount(overview.cpuCores),
              f.bytes(overview.memTotal),
              if (node != null && node.uptime > Duration.zero) l.uptimeLabel(context.uptime(node.uptime)),
            ].join(' · '),
            style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _InstanceCounters extends ConsumerWidget {
  const _InstanceCounters({required this.overview});
  final ClusterOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    Widget tile(IconData icon, Color color, String text, StateFilter filter) => Expanded(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Haptics.selection(ref);
            ref.read(instanceListProvider.notifier).showOnly(filter);
            context.go(Routes.instances);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 12),
                Flexible(child: Text(text, style: context.text.titleMedium?.copyWith(fontSize: 18))),
              ],
            ),
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l.instances),
        Row(
          children: [
            tile(Icons.play_arrow_rounded, c.success, l.runningCount(overview.runningCount), StateFilter.running),
            const SizedBox(width: 10),
            tile(Icons.stop_rounded, c.textMuted, l.stoppedCount(overview.stoppedCount), StateFilter.stopped),
          ],
        ),
      ],
    );
  }
}

class _FavoritesSection extends ConsumerWidget {
  const _FavoritesSection({required this.overview});
  final ClusterOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final favorites = ref.watch(favoritesProvider);
    final pending = ref.watch(pendingActionsProvider);
    final guests = [for (final id in favorites) ?overview.guestById(id)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(
          l.favorites,
          trailing: guests.length > 1
              ? IconButton(
                  tooltip: l.sortFavorites,
                  icon: const Icon(LucideIcons.arrowUpDown, size: 20),
                  onPressed: () => unawaited(showFavoritesOrderSheet(context)),
                )
              : null,
        ),
        if (guests.isEmpty)
          Card(
            child: EmptyHint(
              icon: LucideIcons.star,
              text: l.favoritesEmpty,
              action: TextButton(onPressed: () => context.go(Routes.instances), child: Text(l.showInstances)),
            ),
          )
        else
          ListCard(
            children: [
              for (final g in guests)
                NavRow(
                  leading: GuestIcon(g),
                  title: g.name,
                  subtitle: context.guestCode(g),
                  trailing: GuestStateLabel(
                    g.state,
                    busyLabel: pending[g.vmid] == null ? null : context.pendingLabel(pending[g.vmid]!),
                  ),
                  onTap: () => context.go(Routes.instance(g.vmid)),
                ),
            ],
          ),
      ],
    );
  }
}

/// What happened lately, folded away: problems have their own place at the
/// top. Looks and works like the files opened last.
class _ActivitySection extends ConsumerWidget {
  const _ActivitySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final open = ref.watch(settingsProvider.select((s) => s.activityExpanded));
    final tasks = ref.watch(recentTasksProvider);
    final overview = ref.watch(overviewProvider).value?.value;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: ListCard(
        children: [
          Semantics(
            expanded: open,
            child: ListTile(
              minTileHeight: 52,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: const Icon(LucideIcons.history, size: 21),
              title: Text(l.recentActivity, style: context.text.titleMedium?.copyWith(fontSize: 16)),
              trailing: Icon(open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 20),
              onTap: () => unawaited(
                ref.read(settingsProvider.notifier).update((s) => s.copyWith(activityExpanded: !s.activityExpanded)),
              ),
            ),
          ),
          if (open) ...[
            ...switch (tasks) {
              AsyncValue(:final value?) when value.isEmpty => [
                EmptyHint(icon: LucideIcons.listChecks, text: l.noTasks),
              ],
              AsyncValue(:final value?) => [
                for (final t in value.take(3)) TaskRow(task: t, guestName: overview?.guestById(t.vmid ?? -1)?.name),
              ],
              AsyncValue(:final error?) => [ErrorPanel(error: error)],
              _ => const [SizedBox(height: 64, child: Center(child: CircularProgressIndicator()))],
            },
            TextButton(onPressed: () => context.go(Routes.tasks), child: Text(l.showAll)),
          ],
        ],
      ),
    );
  }
}

/// One task in activity lists. Tapping opens its log.
class TaskRow extends StatelessWidget {
  const TaskRow({super.key, required this.task, this.guestName});

  final ClusterTask task;
  final String? guestName;

  @override
  Widget build(BuildContext context) {
    final title = context.taskTitle(task.type);
    final target = guestName ?? (task.id?.isNotEmpty ?? false ? task.id : null);
    final outcome = task.outcome;
    return NavRow(
      leading: OutcomeIcon(outcome),
      title: target == null ? title : '$title · $target',
      subtitle: outcome == TaskOutcome.failed && task.status != null ? task.status : context.outcomeLabel(outcome),
      value: context.when(task.startTime),
      showChevron: false,
      onTap: () => unawaited(showTaskLog(context, task, title: target == null ? title : '$title · $target')),
    );
  }
}

Future<void> showTaskLog(BuildContext context, ClusterTask task, {required String title}) => showAppSheet<void>(
  context: context,
  builder: (_) => _TaskLogSheet(task: task, title: title),
);

class _TaskLogSheet extends ConsumerWidget {
  const _TaskLogSheet({required this.task, required this.title});
  final ClusterTask task;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final log = ref.watch(taskLogProvider((node: task.node, upid: task.upid)));
    final c = context.colors;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, controller) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text(title, style: context.text.titleLarge),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(
              '${task.node} · ${context.fmt.dateTime(task.startTime)} · ${task.user ?? ''}',
              style: context.text.bodySmall?.copyWith(color: c.textMuted),
            ),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              decoration: BoxDecoration(color: c.terminalBackground, borderRadius: BorderRadius.circular(12)),
              child: AsyncView(
                value: log,
                builder: (context, lines, _) => ListView.builder(
                  controller: controller,
                  padding: const EdgeInsets.all(12),
                  itemCount: lines.length,
                  itemBuilder: (_, i) => SelectableText(
                    lines[i].text,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12.5,
                      height: 1.4,
                      color: lines[i].text.contains('ERROR') ? c.danger : c.terminalForeground,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
