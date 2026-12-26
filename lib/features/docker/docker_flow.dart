import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/docker_providers.dart';
import '../../app/maintenance_providers.dart';
import '../../app/maintenance_summary.dart';
import '../../app/providers.dart';
import '../../core/docker/docker.dart';
import '../../data/maintenance/records.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/docker_labels.dart';
import '../../ui/haptics.dart';
import '../../ui/maintenance_labels.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../instances/power_actions.dart';
import '../maintenance/access_setup.dart';
import '../maintenance/install_flow.dart';
import '../maintenance/job_view.dart';
import '../manage/confirm_sheet.dart';
import '../tasks/task_runner.dart';
import '../terminal/ssh_prompts.dart';

/// Looks at Docker on request of the user; may ask for a password or lead
/// through the one-time setup.
Future<void> lookAtDocker(BuildContext context, WidgetRef ref, MaintenanceTarget target, {bool updates = false}) async {
  if (!await ensureAccess(context, ref, target) || !context.mounted) return;
  await ref
      .read(dockerProvider.notifier)
      .load(target, updates: updates, prompter: DialogSshPrompter(() => context.mounted ? context : null));
}

/// Starts, stops or restarts a container or project, or removes the kept
/// former version of a container. What interrupts something is confirmed.
Future<void> runDockerAction(
  BuildContext context,
  WidgetRef ref,
  MaintenanceTarget target,
  DockerUnit unit,
  DockerAction action, {
  required String name,
}) async {
  final l = context.l10n;
  final serverId = activeServerId(ref);
  if (serverId == null && target.kind != SystemKind.ssh) return;
  Haptics.tap(ref);
  final confirm = switch (action) {
    DockerAction.start => null,
    DockerAction.stop => (LucideIcons.square, l.dkStopTitle(name), l.dkStopHint, l.dkStop),
    DockerAction.restart => (LucideIcons.rotateCw, l.dkRestartTitle(name), l.dkRestartHint, l.dkRestart),
    DockerAction.removeKept => (LucideIcons.trash2, l.dkRemoveKeptTitle, l.dkRemoveKeptHint, l.dkRemoveKept),
  };
  if (confirm != null) {
    final yes = await showConfirmSheet(
      context,
      icon: confirm.$1,
      title: confirm.$2,
      body: confirm.$3,
      confirmLabel: confirm.$4,
      destructive: action == DockerAction.removeKept,
      target: target.name,
    );
    if (!yes || !context.mounted) return;
  }
  try {
    final result = await ref
        .read(dockerProvider.notifier)
        .act(
          target,
          unit,
          action,
          serverId: serverId ?? '',
          prompter: DialogSshPrompter(() => context.mounted ? context : null),
        );
    if (!context.mounted) return;
    final (title, hint) = switch (result.outcome) {
      DockerActionOutcome.ok => (null, null),
      DockerActionOutcome.failed => (l.dkActionFailed, result.output.join('\n')),
      DockerActionOutcome.busy => (l.dkActionBusy, null),
      DockerActionOutcome.wrongSystem => (l.mntProblemWrongMachine, l.mntProblemWrongMachineHint),
      DockerActionOutcome.unknown => (l.dkActionUnknown, l.dkActionUnknownHint),
    };
    if (title == null) return;
    if (hint == null || hint.isEmpty) {
      context.showSnack(title);
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: SelectableText(hint)),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.close))],
      ),
    );
  } on Object catch (e) {
    if (context.mounted) await showErrorDetails(context, e, title: l.dkActionFailed);
  }
}

/// Shows exactly what an update – or, with [restore], going back – changes,
/// asks, starts it and follows it.
Future<void> changeDockerUnit(
  BuildContext context,
  WidgetRef ref,
  MaintenanceTarget target,
  DockerUnit unit, {
  required String name,
  bool restore = false,
}) async {
  final serverId = activeServerId(ref);
  if (serverId == null && target.kind != SystemKind.ssh) return;
  Haptics.tap(ref);
  final kind = restore ? JobKind.dockerRestore : JobKind.dockerUpdate;
  final open = ref.read(maintenanceViewProvider).openJobOf(target.key);
  if (open != null && open.kind == kind && open.subject == name) return openJobPage(context, target, open);
  if (open != null) return context.showSnack(context.l10n.dkActionBusy);
  if (!await ensureAccess(context, ref, target)) return;
  while (true) {
    if (!context.mounted || !sameServer(context, ref, serverId)) return;
    final prompter = DialogSshPrompter(() => context.mounted ? context : null);
    final plan = ref.read(dockerBackendProvider).plan(target, unit, restore: restore, prompter: prompter);
    final choice = await showAppSheet<_Choice>(
      context: context,
      builder: (_) => _PlanSheet(target: target, unit: unit, name: name, restore: restore, plan: plan),
    );
    if (choice == null || !context.mounted) {
      // Its error belongs to a sheet that is gone.
      plan.ignore();
      return;
    }
    if (choice == _Choice.backup) {
      final guest = guestOf(target, ref.read(overviewProvider).value?.value);
      // A failed or unknown backup ends here; the user decides anew.
      if (guest == null || !await showBackupSheet(context, ref, guest)) return;
      continue;
    }
    final confirmed = await plan;
    if (!context.mounted) return;
    // What was read long ago is looked at again before it is confirmed.
    if (DateTime.now().difference(confirmed.at) > planMaxAge) continue;
    try {
      final job = await ref
          .read(maintenanceProvider.notifier)
          .startDocker(
            target,
            unit,
            confirmed,
            name: name,
            serverId: serverId ?? '',
            restore: restore,
            prompter: prompter,
          );
      if (context.mounted) await openJobPage(context, target, job);
    } on Object catch (e) {
      if (context.mounted) await showErrorDetails(context, e, title: context.l10n.mntNotStarted);
    }
    return;
  }
}

enum _Choice { go, backup }

class _PlanSheet extends ConsumerWidget {
  const _PlanSheet({
    required this.target,
    required this.unit,
    required this.name,
    required this.restore,
    required this.plan,
  });
  final MaintenanceTarget target;
  final DockerUnit unit;
  final String name;
  final bool restore;
  final Future<DockerPlan> plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final server = ref.watch(activeServerProvider);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(restore ? l.dkRestoreTitle(name) : l.dkUpdateTitle(name), style: context.text.titleLarge),
            const SizedBox(height: 4),
            Text(
              [
                if (unit.kind == DockerUnitKind.project) l.dkProject,
                target.name,
                context.systemCode(target),
                ?server?.name,
              ].join(' · '),
              style: context.text.bodySmall?.copyWith(color: c.textMuted),
            ),
            const SizedBox(height: 12),
            FutureBuilder(
              future: plan,
              builder: (context, s) => s.hasError
                  ? _message(context, describeError(context, s.error!))
                  : s.hasData
                  ? _plan(context, ref, s.data!)
                  : Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Row(
                        children: [
                          const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4)),
                          const SizedBox(width: 14),
                          Expanded(child: Text(l.dkPlanLoading, style: context.text.bodyMedium)),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
          ],
        ),
      ),
    );
  }

  Widget _message(BuildContext context, ({String title, String hint}) d) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(d.title, style: context.text.titleMedium),
      const SizedBox(height: 4),
      Text(d.hint, style: context.text.bodyMedium),
    ],
  );

  Widget _line(BuildContext context, IconData icon, String text, {Color? color}) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color ?? context.colors.textMuted),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: context.text.bodyMedium)),
      ],
    ),
  );

  Widget _plan(BuildContext context, WidgetRef ref, DockerPlan p) {
    final l = context.l10n;
    final c = context.colors;
    if (!p.possible) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final b in p.blocks.isEmpty && p.isRoot ? const [DockerBlock.nothing] : p.blocks)
            _line(
              context,
              b == DockerBlock.nothing ? LucideIcons.circleCheck : LucideIcons.info,
              b == DockerBlock.nothing && restore ? l.dkBlockNoPrevious : describeBlock(l, b),
              color: b == DockerBlock.nothing ? c.success : c.warning,
            ),
          if (!p.isRoot) _line(context, LucideIcons.lock, l.mntProblemNotRootHint, color: c.warning),
        ],
      );
    }
    final project = unit.kind == DockerUnitKind.project;
    final inventory = ref.watch(dockerViewProvider(target.key)).inventory;
    final backup = target.vmid == null ? null : ref.watch(guestBackupStatusProvider(target.vmid!));
    final space = p.space;
    final lowSpace = !restore && space != null && space.free < 3 * 1024 * 1024 * 1024;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final i in p.changes) ...[
                const SizedBox(height: 8),
                Text(i.name, style: context.text.titleSmall),
                Text(i.image, style: context.text.bodySmall?.copyWith(color: c.textMuted)),
                Text(
                  '${_version(inventory, i.imageId)} → '
                  '${restore ? _version(inventory, i.restoreTo!) : shortDigest(i.check.digest ?? '?')}',
                  style: context.text.bodySmall,
                ),
              ],
            ],
          ),
        ),
        if (p.drift.isNotEmpty)
          _line(context, LucideIcons.fileCog, l.dkNoteDrift(p.drift.join(', ')), color: c.warning),
        if (p.also.isNotEmpty) _line(context, LucideIcons.fileCog, l.dkNoteAlso(p.also.join(', ')), color: c.warning),
        _line(context, LucideIcons.rotateCw, l.dkNoteDowntime),
        if (restore) ...[
          _line(context, LucideIcons.triangleAlert, l.dkNoteRestoreData, color: c.warning),
          _line(context, LucideIcons.undo2, l.dkNoteRestoreSwap),
        ] else ...[
          _line(context, LucideIcons.undo2, project ? l.dkNoteKeepImage : l.dkNoteKeepContainer),
          _line(context, LucideIcons.bookOpen, l.dkNoteRelease),
        ],
        _line(context, LucideIcons.database, l.dkNoteData),
        if (lowSpace)
          _line(context, LucideIcons.hardDrive, l.dkNoteSpace(context.fmt.bytes(space.free)), color: c.warning),
        if (backup != null)
          BackupLine(
            status: backup,
            line: (icon, text, {color}) => _line(context, icon, text, color: color),
          ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(_Choice.go),
          icon: Icon(restore ? LucideIcons.undo2 : LucideIcons.packageCheck, size: 20),
          label: Text(restore ? l.dkRestoreNow : l.dkUpdateNow),
        ),
        if (backup != null) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pop(_Choice.backup),
            icon: const Icon(LucideIcons.archive, size: 18),
            label: Text(l.mntBackupFirst),
          ),
        ],
      ],
    );
  }

  /// Version the publisher states, otherwise the start of the digest.
  static String _version(DockerInventory? i, String image) => i?.image(image)?.version ?? shortDigest(image);
}
