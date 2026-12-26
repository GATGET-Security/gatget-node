import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/alerts.dart';
import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../app/remote_access.dart';
import '../../app/router.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/async_view.dart';
import '../files/open_system.dart';
import '../maintenance/maintenance_page.dart' show maintenanceHeadline;
import '../storage/storage_page.dart' show selectedStorageNodeProvider;
import '../vpn/vpn_actions.dart';
import 'dashboard_page.dart';

/// Central place for problems that need attention: full storage, failed or
/// overdue backups, disk and pool health, offline nodes, connection errors.
///
/// Sorted by urgency and foldable. Folded, the summary line still shows how
/// many alerts there are and how urgent the worst one is. The choice is
/// remembered.
class AlertsSection extends ConsumerWidget {
  const AlertsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    // The notice above already explains a lost connection.
    final explained = ConnectionNotice.needed(ref.watch(connectionStatusProvider));
    final alerts = ref.watch(alertsProvider).where((a) => !explained || a is! ConnectionAlert).toList();
    final c = context.colors;
    if (alerts.isEmpty && explained) return const SizedBox.shrink();
    if (alerts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Icon(LucideIcons.circleCheck, size: 18, color: c.success),
            const SizedBox(width: 8),
            Expanded(
              child: Text(l.noAlerts, style: context.text.bodyMedium?.copyWith(color: c.textMuted)),
            ),
          ],
        ),
      );
    }
    final collapsed = ref.watch(settingsProvider.select((s) => s.alertsCollapsed));
    void toggle() {
      Haptics.selection(ref);
      unawaited(ref.read(settingsProvider.notifier).update((s) => s.copyWith(alertsCollapsed: !collapsed)));
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AlertsSummary(alerts: alerts, collapsed: collapsed, onToggle: toggle),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              alignment: Alignment.topCenter,
              child: collapsed
                  ? const SizedBox(width: double.infinity)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(height: 1, color: c.cardBorder),
                        for (final a in alerts) _AlertRow(key: ValueKey(a.id), alert: a),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "3 alerts · 1 critical · 2 warnings" with the colour and icon of the most
/// urgent alert; tapping folds or unfolds the list.
class _AlertsSummary extends StatelessWidget {
  const _AlertsSummary({required this.alerts, required this.collapsed, required this.onToggle});

  final List<HealthAlert> alerts;
  final bool collapsed;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final highest = highestSeverity(alerts)!;
    int count(AlertSeverity s) => alerts.where((a) => a.severity == s).length;
    Color tone(AlertSeverity s) => switch (s) {
      AlertSeverity.critical => c.danger,
      AlertSeverity.warning => c.warning,
      AlertSeverity.info => context.theme.colorScheme.primary,
    };
    final color = tone(highest);
    final parts = [
      for (final s in AlertSeverity.values)
        if (count(s) > 0)
          (
            s,
            switch (s) {
              AlertSeverity.critical => l.alertsSummaryCritical(count(s)),
              AlertSeverity.warning => l.alertsSummaryWarning(count(s)),
              AlertSeverity.info => l.alertsSummaryInfo(count(s)),
            },
          ),
    ];
    final title = parts.length == 1
        ? parts.single.$2
        : highest == AlertSeverity.info
        ? l.alertsCount(alerts.length)
        : l.alertsCritical(alerts.length);
    return Semantics(
      button: true,
      expanded: !collapsed,
      hint: collapsed ? l.alertsExpand : l.alertsCollapse,
      child: InkWell(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  switch (highest) {
                    AlertSeverity.critical => LucideIcons.octagonAlert,
                    AlertSeverity.warning => LucideIcons.triangleAlert,
                    AlertSeverity.info => LucideIcons.info,
                  },
                  size: 19,
                  color: color,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.text.titleMedium),
                    // Says no more than the title if all are of one kind.
                    if (parts.length > 1)
                      Text.rich(
                        TextSpan(
                          children: [
                            for (var i = 0; i < parts.length; i++) ...[
                              if (i > 0)
                                TextSpan(
                                  text: ' · ',
                                  style: TextStyle(color: c.textMuted),
                                ),
                              TextSpan(
                                text: parts[i].$2,
                                style: TextStyle(color: tone(parts[i].$1), fontWeight: FontWeight.w600),
                              ),
                            ],
                          ],
                        ),
                        style: context.text.bodyMedium,
                      ),
                  ],
                ),
              ),
              AnimatedRotation(
                turns: collapsed ? 0 : 0.5,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.expand_more_rounded, color: c.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlertRow extends ConsumerWidget {
  const _AlertRow({super.key, required this.alert});
  final HealthAlert alert;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final c = context.colors;
    final color = switch (alert.severity) {
      AlertSeverity.critical => c.danger,
      AlertSeverity.warning => c.warning,
      AlertSeverity.info => context.theme.colorScheme.primary,
    };
    final (IconData icon, String title, String subtitle, VoidCallback onTap) = switch (alert) {
      ConnectionAlert(:final lastUpdate, :final error) => (
        LucideIcons.wifiOff,
        l.alertConnection,
        '${describeError(context, error).title} · ${l.dataAsOf(context.when(lastUpdate))}',
        () => DashboardPage.refresh(ref),
      ),
      NodeOfflineAlert(:final node) => (
        LucideIcons.serverOff,
        l.alertNodeOffline(node),
        l.alertNodeOfflineHint,
        () => context.go(Routes.node(node)),
      ),
      StorageFullAlert(:final storage, :final node, :final fraction, :final shared) => (
        LucideIcons.database,
        l.alertStorageFull(storage, f.percent(fraction)),
        shared ? l.sharedStorage : node,
        () => _openStorage(context, ref, node),
      ),
      BackupFailedAlert(:final task) => (
        LucideIcons.archiveX,
        task.vmid == null ? l.alertBackupJobFailed(task.node) : l.alertBackupFailed(_guestName(ref, task.vmid!)),
        '${context.when(task.startTime)} · ${task.status ?? ''}',
        () => context.openArea(Routes.backups),
      ),
      BackupOverdueAlert(:final guest, :final lastBackup) => (
        LucideIcons.clockAlert,
        l.alertBackupOverdue(guest.name),
        l.lastBackupAt(context.when(lastBackup)),
        () => context.go('${Routes.instance(guest.vmid)}/backups'),
      ),
      DiskAlert(:final node, :final disk) => (
        LucideIcons.hardDrive,
        disk.health?.toUpperCase() == 'FAILED'
            ? l.alertDiskFailed(disk.model ?? disk.devPath)
            : (disk.lifeUsed != null && disk.lifeUsed! >= 80)
            ? l.alertDiskWear(disk.model ?? disk.devPath, disk.lifeUsed!)
            : l.alertDiskTemperature(disk.model ?? disk.devPath),
        '$node · ${disk.devPath}',
        () => _openStorage(context, ref, node),
      ),
      ZfsAlert(:final node, :final pool) => (
        LucideIcons.layers,
        l.alertZfs(pool.name, pool.health),
        node,
        () => _openStorage(context, ref, node),
      ),
      MaintenanceAlert(:final summary) => (
        LucideIcons.wrench,
        l.mntAttention(summary.attention),
        maintenanceHeadline(context, summary),
        () => context.openArea(Routes.updatesArea),
      ),
    };
    final directory = switch (alert) {
      StorageFullAlert(:final storage, :final type) => storageDirectory(storage, type),
      _ => null,
    };
    final failed = switch (alert) {
      BackupFailedAlert(:final task) => task,
      _ => null,
    };
    return ListTile(
      contentPadding: EdgeInsetsDirectional.only(start: 14, end: directory == null && failed == null ? 14 : 4),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: 19, color: color),
      ),
      title: Text(title, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: directory != null
          ? IconButton(
              tooltip: l.fmFindSpace,
              icon: const Icon(LucideIcons.chartPie, size: 20),
              onPressed: () => unawaited(
                openSystemSpace(context, ref, MaintenanceTarget.node((alert as StorageFullAlert).node), directory),
              ),
            )
          : failed != null
          ? IconButton(
              tooltip: l.taskLog,
              icon: const Icon(LucideIcons.scrollText, size: 20),
              onPressed: () => unawaited(showTaskLog(context, failed, title: l.alertBackupJobFailed(failed.node))),
            )
          : Icon(Icons.chevron_right_rounded, color: c.textMuted),
      onTap: onTap,
    );
  }

  /// In a cluster, the storage of the node it is about.
  void _openStorage(BuildContext context, WidgetRef ref, String node) {
    ref.read(selectedStorageNodeProvider.notifier).select(node);
    context.openArea(Routes.storage);
  }

  String _guestName(WidgetRef ref, int vmid) =>
      ref.read(overviewProvider).value?.value.guestById(vmid)?.name ?? '$vmid';
}
