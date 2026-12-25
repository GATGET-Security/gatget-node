import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/maintenance_summary.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/ui_state.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/guest_icon.dart';
import '../../ui/widgets/metrics.dart';
import '../../ui/widgets/status.dart';
import '../maintenance/maintenance_page.dart';
import '../servers/server_switcher.dart';
import '../session/session_gate.dart';
import '../settings/settings_button.dart';
import '../vpn/vpn_actions.dart';
import 'alerts_section.dart';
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
    return AsyncView(
      value: overview,
      onRetry: () => DashboardPage.refresh(ref),
      // No stale banner here: the alerts section shows the connection
      // problem with the time of the last data and a retry.
      builder: (context, ts, _) {
        final o = ts.value;
        return PageList(
          storageKey: 'dashboard',
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          onRefresh: () async {
            DashboardPage.refresh(ref);
            await refreshProvider(ref, overviewProvider.future);
          },
          children: [
            const ConnectionNotice(),
            const AlertsSection(),
            _LoadCard(overview: o),
            _InstanceCounters(overview: o),
            _StorageSection(overview: o),
            _NodesSection(overview: o),
            _FavoritesSection(overview: o),
            const _ActivitySection(),
          ],
        );
      },
    );
  }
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
            onTap: () => context.go(Routes.storage),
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

/// The ways into storage and backups, with the numbers that matter most.
class _StorageSection extends ConsumerWidget {
  const _StorageSection({required this.overview});
  final ClusterOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final storage = overview.guestStorage;
    // Already loaded for the alerts above.
    final backups = ref.watch(backupOverviewProvider).value?.value;
    final latest = backups?.latestPerGuest.firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l.storageAndBackups),
        ListCard(
          children: [
            NavRow(
              icon: LucideIcons.database,
              title: l.storage,
              subtitle: storage.total > 0
                  ? l.usedOf(f.bytes(storage.used), f.bytes(storage.total))
                  : l.storageOverviewHint,
              onTap: () => context.go(Routes.storage),
            ),
            NavRow(
              icon: LucideIcons.archive,
              title: l.backupManagement,
              subtitle: backups == null
                  ? l.backupManagementHint
                  : latest == null
                  ? l.noBackupsYet
                  : l.lastBackupAt(context.when(latest.created)),
              onTap: () => context.push(Routes.backups),
            ),
          ],
        ),
      ],
    );
  }
}

/// Compact system state: one row per node, opening the node page. Problems
/// themselves are listed in the alerts above; here only a status dot and
/// the number of available updates, so nothing is shown twice.
class _NodesSection extends ConsumerWidget {
  const _NodesSection({required this.overview});
  final ClusterOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final c = context.colors;
    final heading = !overview.isCluster
        ? l.nodeSystem
        : overview.clusterName == null
        ? l.nodes
        : '${l.nodes} · ${overview.clusterName}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(heading),
        ListCard(
          children: [
            for (final n in overview.nodes)
              () {
                final storage = n.online ? ref.watch(storageOverviewProvider(n.name)).value : null;
                final updates = n.online ? ref.watch(aptUpdatesProvider(n.name)).value : null;
                final levels = [
                  for (final p in storage?.zfsPools ?? const <ZfsPool>[]) p.healthLevel,
                  for (final d in storage?.disks ?? const <PhysicalDisk>[]) d.healthLevel,
                ];
                final color = !n.online || levels.contains(HealthLevel.critical)
                    ? c.danger
                    : levels.contains(HealthLevel.warning)
                    ? c.warning
                    : c.success;
                return NavRow(
                  icon: LucideIcons.server,
                  title: n.name,
                  subtitle: n.online
                      ? [
                          '${l.cpu} ${f.percent(n.cpu)}',
                          '${l.ram} ${f.percent(n.memFraction)}',
                          if (n.uptime > Duration.zero) l.uptimeLabel(context.uptime(n.uptime)),
                        ].join(' · ')
                      : l.nodeOffline,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (updates != null && updates.isNotEmpty) ...[
                        Flexible(
                          child: Pill(label: l.updatesCount(updates.length), tone: PillTone.info),
                        ),
                        const SizedBox(width: 8),
                      ],
                      StatusDot(color: color),
                    ],
                  ),
                  onTap: () => context.go(Routes.node(n.name)),
                );
              }(),
            const _MaintenanceEntry(),
          ],
        ),
      ],
    );
  }
}

/// One line about updates of all systems, from remembered results: opening
/// the dashboard never asks a system.
class _MaintenanceEntry extends ConsumerWidget {
  const _MaintenanceEntry();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(maintenanceSummaryProvider).value;
    final urgent = summary != null && (summary.count(MaintenanceStatus.failed) > 0 || summary.withSecurity > 0);
    final due = summary?.attention ?? 0;
    return NavRow(
      icon: LucideIcons.wrench,
      title: context.l10n.navMaintenance,
      subtitle: summary == null ? null : maintenanceHeadline(context, summary),
      trailing: due == 0 ? null : Pill(label: '$due', tone: urgent ? PillTone.warning : PillTone.info),
      onTap: () => context.go(Routes.maintenance),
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
