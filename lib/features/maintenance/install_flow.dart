import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/maintenance_providers.dart';
import '../../app/maintenance_summary.dart';
import '../../app/providers.dart';
import '../../core/maintenance/maintenance.dart';
import '../../data/backups/backup_overview.dart';
import '../../data/maintenance/records.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/maintenance_labels.dart';
import '../../ui/widgets/app_sheet.dart';
import '../instances/power_actions.dart';
import '../tasks/task_runner.dart';
import '../terminal/ssh_prompts.dart';
import 'access_setup.dart';

/// Plans older than this are made again before the user confirms them.
const planMaxAge = Duration(minutes: 15);

/// Checks a system on request of the user; may ask for a password or lead
/// through the one-time setup.
Future<SystemReport?> checkSystem(
  BuildContext context,
  WidgetRef ref,
  MaintenanceTarget target, {
  bool refresh = true,
}) async {
  // Containers have no other way in. A node can be checked through the API.
  if (target.kind == SystemKind.lxc && !await ensureAccess(context, ref, target)) return null;
  if (!context.mounted) return null;
  return ref
      .read(maintenanceProvider.notifier)
      .check(target, refresh: refresh, prompter: DialogSshPrompter(() => context.mounted ? context : null));
}

/// Shows exactly what would be installed, asks, and starts the job.
/// Returns the job, or `null` if nothing was started.
Future<UpdateJob?> confirmAndInstall(BuildContext context, WidgetRef ref, MaintenanceTarget target) async {
  final serverId = activeServerId(ref);
  if (serverId == null && target.kind != SystemKind.ssh) return null;
  var report = ref.read(maintenanceViewProvider).reports[target.key];
  final open = ref.read(maintenanceViewProvider).openJobOf(target.key);
  if (open != null && open.kind.isDocker) {
    context.showSnack(context.l10n.dkActionBusy);
    return null;
  }
  if (open != null) return open;

  // What is missing for installing is asked for now, not before.
  if (!await ensureAccess(context, ref, target) || !context.mounted) return null;

  // Stored results carry no plan, and an old one would be refused anyway.
  if (report?.planDigest == null || DateTime.now().difference(report!.checkedAt) > planMaxAge) {
    report = await checkSystem(context, ref, target);
    if (!context.mounted) return null;
    if (report != null && report.viaApi && report.updates.isNotEmpty) {
      // The console of the root sign-in gave no usable shell.
      if (!await ensureAccess(context, ref, target) || !context.mounted) return null;
      report = await checkSystem(context, ref, target, refresh: false);
      if (!context.mounted) return null;
    }
    if (report != null && report.updates.isEmpty) context.showSnack(context.l10n.mntNothingToInstall);
  }
  // Without a plan there is nothing to confirm; the page shows the reason.
  if (report == null || report.updates.isEmpty || report.planDigest == null) return null;
  final plan = report;
  while (true) {
    if (!context.mounted) return null;
    final choice = await showAppSheet<_Choice>(
      context: context,
      builder: (_) => _InstallSheet(target: target, report: plan),
    );
    if (choice == null || !context.mounted) return null;
    if (choice == _Choice.backup) {
      final guest = guestOf(target, ref.read(overviewProvider).value?.value);
      if (guest == null) return null;
      final ok = await showBackupSheet(context, ref, guest);
      // A failed or unknown backup ends here; the user decides anew.
      if (!ok || !context.mounted) return null;
      continue;
    }
    try {
      return await ref
          .read(maintenanceProvider.notifier)
          .startUpdate(
            target,
            plan,
            serverId: serverId ?? '',
            prompter: DialogSshPrompter(() => context.mounted ? context : null),
          );
    } on Object catch (e) {
      if (context.mounted) await showErrorDetails(context, e, title: context.l10n.mntNotStarted);
      return null;
    }
  }
}

enum _Choice { install, backup }

class _InstallSheet extends ConsumerWidget {
  const _InstallSheet({required this.target, required this.report});
  final MaintenanceTarget target;
  final SystemReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final f = context.fmt;
    final server = ref.watch(activeServerProvider);
    final r = report;
    final removals = r.removals;
    final noSpace = r.enoughSpace == false;
    final broken = r.problems.contains(CheckProblem.brokenPackages);
    final backup = target.vmid == null ? null : ref.watch(guestBackupStatusProvider(target.vmid!));
    final delta = r.diskDelta;

    Widget line(IconData icon, String text, {Color? color}) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color ?? c.textMuted),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: context.text.bodyMedium)),
        ],
      ),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.mntInstallTitle(r.updateCount), style: context.text.titleLarge),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.cardBorder),
              ),
              child: Row(
                children: [
                  Icon(systemIcon(target.kind)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(target.name, style: context.text.titleMedium),
                        Text(
                          [context.systemCode(target), ?server?.name].join(' · '),
                          style: context.text.bodySmall?.copyWith(color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (r.securityCount > 0)
              line(LucideIcons.shieldAlert, l.mntSecurityCount(r.securityCount), color: c.warning),
            if (r.downloadSize != null || delta != null)
              line(
                LucideIcons.download,
                [
                  if (r.downloadSize != null) l.mntDownloadSize(f.bytes(r.downloadSize!)),
                  if (delta != null && delta >= 0) l.mntSpaceUsed(f.bytes(delta)),
                  if (delta != null && delta < 0) l.mntSpaceFreed(f.bytes(-delta)),
                ].join(' · '),
              ),
            if (removals.isNotEmpty)
              line(
                LucideIcons.packageX,
                l.mntRemovals(removals.length, removals.map((u) => u.name).join(', ')),
                color: c.danger,
              ),
            line(
              LucideIcons.rotateCw,
              target.kind == SystemKind.node ? l.mntInstallNodeNote : l.mntInstallServicesNote,
            ),
            line(LucideIcons.fileCog, l.mntInstallConfigNote),
            if (backup != null) BackupLine(status: backup, line: line),
            if (noSpace) line(LucideIcons.triangleAlert, l.mntNoSpaceBlock, color: c.danger),
            if (broken) line(LucideIcons.triangleAlert, l.mntBrokenBlock, color: c.danger),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: noSpace || broken ? null : () => Navigator.of(context).pop(_Choice.install),
              icon: const Icon(LucideIcons.packageCheck, size: 20),
              label: Text(l.mntInstallNow),
            ),
            if (backup != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop(_Choice.backup),
                icon: const Icon(LucideIcons.archive, size: 18),
                label: Text(l.mntBackupFirst),
              ),
            ],
            const SizedBox(height: 8),
            TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
          ],
        ),
      ),
    );
  }
}

/// How old the last backup of a guest is, before something is changed.
class BackupLine extends StatelessWidget {
  const BackupLine({super.key, required this.status, required this.line});
  final AsyncValue<GuestBackupStatus?> status;
  final Widget Function(IconData icon, String text, {Color? color}) line;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final s = status.value;
    if (s == null) {
      return line(LucideIcons.archive, status.isLoading ? l.mntBackupChecking : l.mntBackupUnknown);
    }
    final latest = s.latestArchive;
    if (s.health == BackupHealth.failed) {
      return line(LucideIcons.archiveX, l.mntBackupLastFailed, color: c.danger);
    }
    if (latest == null) return line(LucideIcons.archiveX, l.mntBackupNone, color: c.warning);
    final old = DateTime.now().difference(latest.created) > const Duration(days: 2);
    return line(
      LucideIcons.archive,
      old ? l.mntBackupOld(context.when(latest.created)) : l.mntBackupRecent(context.when(latest.created)),
      color: old ? c.warning : c.success,
    );
  }
}
