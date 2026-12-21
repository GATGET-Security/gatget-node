import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/alerts.dart';
import '../../app/data_providers.dart';
import '../../app/router.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import 'dashboard_page.dart';

/// Central place for problems that need attention: full storage, failed or
/// overdue backups, disk and pool health, offline nodes, connection errors.
class AlertsSection extends ConsumerStatefulWidget {
  const AlertsSection({super.key});

  @override
  ConsumerState<AlertsSection> createState() => _AlertsSectionState();
}

class _AlertsSectionState extends ConsumerState<AlertsSection> {
  static const _collapsedCount = 3;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final alerts = ref.watch(alertsProvider);
    final c = context.colors;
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
    final visible = _expanded ? alerts : alerts.take(_collapsedCount).toList();
    final critical = alerts.where((a) => a.severity == AlertSeverity.critical).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(
            critical > 0 ? l.alertsCritical(alerts.length) : l.alertsCount(alerts.length),
            trailing: alerts.length > _collapsedCount
                ? TextButton(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    child: Text(_expanded ? l.showLess : l.showAll),
                  )
                : null,
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: ListCard(
              children: [for (final a in visible) _AlertRow(key: ValueKey(a.id), alert: a)],
            ),
          ),
        ],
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
    final (IconData icon, String title, String subtitle, VoidCallback? onTap) = switch (alert) {
      ConnectionAlert(:final lastUpdate, :final error) => (
        LucideIcons.wifiOff,
        l.alertConnection,
        '${describeError(context, error).title} · ${l.dataAsOf(context.when(lastUpdate))}',
        () => DashboardPage.refresh(ref),
      ),
      NodeOfflineAlert(:final node) => (LucideIcons.serverOff, l.alertNodeOffline(node), l.alertNodeOfflineHint, null),
      StorageFullAlert(:final storage, :final node, :final fraction, :final shared) => (
        LucideIcons.database,
        l.alertStorageFull(storage, f.percent(fraction)),
        shared ? l.sharedStorage : node,
        () => context.go(Routes.storage),
      ),
      BackupFailedAlert(:final task) => (
        LucideIcons.archiveX,
        task.vmid == null ? l.alertBackupJobFailed(task.node) : l.alertBackupFailed(_guestName(ref, task.vmid!)),
        '${context.when(task.startTime)} · ${task.status ?? ''}',
        () => unawaited(showTaskLog(context, task, title: l.alertBackupJobFailed(task.node))),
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
        () => context.go(Routes.storage),
      ),
      ZfsAlert(:final node, :final pool) => (
        LucideIcons.layers,
        l.alertZfs(pool.name, pool.health),
        node,
        () => context.go(Routes.storage),
      ),
    };
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: 19, color: color),
      ),
      title: Text(title, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: onTap == null ? null : Icon(Icons.chevron_right_rounded, color: c.textMuted),
      onTap: onTap,
    );
  }

  String _guestName(WidgetRef ref, int vmid) =>
      ref.read(overviewProvider).value?.value.guestById(vmid)?.name ?? '$vmid';
}
