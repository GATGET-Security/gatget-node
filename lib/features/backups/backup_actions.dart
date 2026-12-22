import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/backups/backup_overview.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/status.dart';
import '../manage/confirm_sheet.dart';
import '../manage/restore_page.dart';
import '../provisioning/form_widgets.dart';
import '../tasks/task_runner.dart';
import 'backup_labels.dart';

String _storagePath(String storage) => '/storage/$storage';

/// Enables or disables a job. Not destructive: no confirmation, but the
/// server is pinned and double taps are dropped.
Future<void> setJobEnabled(BuildContext context, WidgetRef ref, BackupJob job, {required bool enabled}) async {
  final l = context.l10n;
  await runTask(
    context,
    ref,
    title: enabled ? l.backupJobEnable(job.id) : l.backupJobDisable(job.id),
    node: job.node ?? '',
    serverId: activeServerId(ref),
    actionKey: 'backupjob|${job.id}',
    start: (repo) async {
      await repo.setBackupJobEnabled(job.id, enabled: enabled);
      return null;
    },
    successMessage: enabled ? l.backupJobEnabled(job.id) : l.backupJobDisabledDone(job.id),
    onFinished: invalidateBackups,
  );
}

/// "Run now": shows the nodes it will start on, then starts the job once.
/// The node list is frozen when the confirmation is shown.
Future<void> runJobNow(BuildContext context, WidgetRef ref, BackupJob job, BackupOverview data) async {
  final l = context.l10n;
  final nodes = List<String>.unmodifiable(data.runNodesOf(job));
  if (nodes.isEmpty) return;
  final serverId = activeServerId(ref);
  final access = privilegeAccess(ref, _storagePath(job.storage ?? ''), [Privilege.datastoreAllocateSpace]);
  final name = job.comment?.isNotEmpty ?? false ? job.comment! : job.id;
  final ok = await showConfirmSheet(
    context,
    icon: LucideIcons.play,
    title: l.backupRunNowTitle(name),
    body: l.backupRunNowBody,
    confirmLabel: l.backupRunNow,
    bullets: [
      l.backupRunNodes(nodes.join(', ')),
      '${l.storage}: ${job.storage ?? '–'}',
      '${l.backupSelection}: ${context.selectionLabel(job)}',
    ],
    target: actionTarget(context, ref, nodes.join(', ')),
    access: access,
  );
  if (!ok || !context.mounted) return;
  await runTask(
    context,
    ref,
    title: l.backupRunNowTitle(name),
    node: nodes.first,
    serverId: serverId,
    actionKey: 'backupjob-run|${job.id}',
    showProgress: nodes.length == 1,
    start: (repo) async {
      final run = await repo.runBackupJob(job.id, nodes);
      // A single node is followed like any task; several are listed in the
      // task overview.
      return nodes.length == 1 ? run.started[nodes.first] : null;
    },
    successMessage: nodes.length == 1 ? null : l.backupJobStartedOn(nodes.length),
    onFinished: invalidateBackups,
  );
}

/// Restore, protection and deletion for one archive.
Future<void> showArchiveActions(
  BuildContext context,
  WidgetRef ref,
  BackupEntry archive, {
  required ClusterOverview? cluster,
}) async {
  final l = context.l10n;
  final f = context.fmt;
  final guest = cluster?.guestById(archive.vmid ?? -1);
  final perms = ref.read(permissionsProvider(_storagePath(archive.storage))).value ?? PermissionSet.unknown;
  final canWrite = perms.has(Privilege.datastoreAllocateSpace);
  final action = await showAppSheet<String>(
    context: context,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(
                '${guest?.name ?? 'ID ${archive.vmid ?? '–'}'} · ${context.when(archive.created)}',
                style: context.text.titleLarge,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  VerifyPill(archive.verify),
                  if (archive.protected) Pill(label: l.archiveProtected, icon: LucideIcons.lock, tone: PillTone.info),
                  Text(
                    '${archive.storage} · ${f.bytes(archive.size)}',
                    style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: SelectableText(
                archive.volid,
                style: context.text.bodySmall?.copyWith(fontFamily: 'monospace', color: context.colors.textMuted),
              ),
            ),
            ListTile(
              enabled: guest != null,
              leading: const Icon(LucideIcons.archiveRestore),
              title: Text(l.restore),
              subtitle: Text(guest == null ? l.restoreNeedsGuest : l.restoreFromArchiveHint),
              onTap: () => Navigator.of(context).pop('restore'),
            ),
            ListTile(
              enabled: canWrite,
              leading: Icon(archive.protected ? LucideIcons.lockOpen : LucideIcons.lock),
              title: Text(archive.protected ? l.archiveUnprotect : l.archiveProtect),
              subtitle: Text(
                canWrite
                    ? (archive.protected ? l.archiveUnprotectHint : l.archiveProtectHint)
                    : l.missingPrivilege(Privilege.datastoreAllocateSpace),
              ),
              onTap: () => Navigator.of(context).pop('protect'),
            ),
            ListTile(
              enabled: canWrite && !archive.protected,
              leading: Icon(LucideIcons.trash2, color: archive.protected ? null : context.colors.danger),
              title: Text(l.archiveDelete, style: archive.protected ? null : TextStyle(color: context.colors.danger)),
              subtitle: Text(
                archive.protected
                    ? l.archiveDeleteProtected
                    : canWrite
                    ? l.archiveDeleteHint
                    : l.missingPrivilege(Privilege.datastoreAllocateSpace),
              ),
              onTap: () => Navigator.of(context).pop('delete'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
  if (action == null || !context.mounted) return;
  switch (action) {
    case 'restore':
      if (guest != null) await openRestorePage(context, guest, archive);
    case 'protect':
      await _toggleProtection(context, ref, archive, guest, perms);
    case 'delete':
      await _deleteArchive(context, ref, archive, guest, perms);
  }
}

String _archiveNode(BackupEntry a, Guest? guest) => a.node ?? guest?.node ?? '';

Future<void> _toggleProtection(
  BuildContext context,
  WidgetRef ref,
  BackupEntry archive,
  Guest? guest,
  PermissionSet perms,
) async {
  final l = context.l10n;
  final serverId = activeServerId(ref);
  final protect = !archive.protected;
  if (!protect) {
    // Removing protection makes the archive prunable: confirm it.
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.lockOpen,
      title: l.archiveUnprotect,
      body: l.archiveUnprotectBody,
      confirmLabel: l.archiveUnprotect,
      bullets: [archive.volid],
      target: actionTarget(context, ref, _archiveNode(archive, guest)),
      access: perms.access(Privilege.datastoreAllocateSpace),
    );
    if (!ok || !context.mounted) return;
  }
  await runTask(
    context,
    ref,
    title: protect ? l.archiveProtect : l.archiveUnprotect,
    node: _archiveNode(archive, guest),
    serverId: serverId,
    actionKey: 'archive|${archive.volid}',
    start: (repo) async {
      await repo.setBackupProtected(archive, protected: protect);
      return null;
    },
    successMessage: protect ? l.archiveProtectedDone : l.archiveUnprotectedDone,
    onFinished: invalidateBackups,
  );
}

Future<void> _deleteArchive(
  BuildContext context,
  WidgetRef ref,
  BackupEntry archive,
  Guest? guest,
  PermissionSet perms,
) async {
  final l = context.l10n;
  final f = context.fmt;
  if (archive.protected) {
    context.showSnack(l.archiveDeleteProtected, error: true);
    return;
  }
  final serverId = activeServerId(ref);
  final name = guest?.name ?? 'ID ${archive.vmid ?? '–'}';
  final ok = await showConfirmSheet(
    context,
    icon: LucideIcons.trash2,
    title: l.archiveDeleteTitle(name),
    body: l.archiveDeleteBody,
    confirmLabel: l.archiveDelete,
    destructive: true,
    bullets: [context.when(archive.created), '${archive.storage} · ${f.bytes(archive.size)}', archive.volid],
    target: actionTarget(context, ref, _archiveNode(archive, guest)),
    access: perms.access(Privilege.datastoreAllocateSpace),
  );
  if (!ok || !context.mounted) return;
  await runTask(
    context,
    ref,
    title: l.archiveDeleteTitle(name),
    node: _archiveNode(archive, guest),
    serverId: serverId,
    actionKey: 'archive|${archive.volid}',
    start: (repo) => repo.deleteBackup(archive),
    successMessage: l.archiveDeleted,
    onFinished: invalidateBackups,
  );
}

// -----------------------------------------------------------------------------
// Prune preview
// -----------------------------------------------------------------------------

/// Shows which archives the retention rules would remove, and only then –
/// after a second, explicit confirmation – prunes with the same frozen
/// arguments. Right before deleting, the preview is computed again; if the
/// set of archives to remove changed in the meantime, nothing is deleted.
Future<void> openPrunePreview(
  BuildContext context,
  WidgetRef ref, {
  required BackupOverview data,
  required String storage,
  int? vmid,
  ClusterOverview? cluster,
}) async {
  final target = data.storageNamed(storage);
  if (target == null) return;
  final guest = vmid == null ? null : cluster?.guestById(vmid);
  final jobPolicies = <String, RetentionPolicy>{
    for (final j in data.jobs)
      if (j.storage == storage && j.retention != null) j.comment?.isNotEmpty ?? false ? j.comment! : j.id: j.retention!,
  };
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => _PrunePage(
        storage: target,
        vmid: vmid,
        guestType: guest?.type.apiName,
        guestName: guest?.name,
        jobPolicies: jobPolicies,
        cluster: cluster,
      ),
    ),
  );
}

class _PrunePage extends ConsumerStatefulWidget {
  const _PrunePage({
    required this.storage,
    required this.vmid,
    required this.guestType,
    required this.guestName,
    required this.jobPolicies,
    required this.cluster,
  });

  final BackupStorage storage;
  final int? vmid;
  final String? guestType;
  final String? guestName;
  final Map<String, RetentionPolicy> jobPolicies;
  final ClusterOverview? cluster;

  @override
  ConsumerState<_PrunePage> createState() => _PrunePageState();
}

class _PrunePageState extends ConsumerState<_PrunePage> {
  /// `null` = the storage's own settings.
  String? _source;
  Future<List<PruneCandidate>>? _preview;
  PruneRequest? _request;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  PruneRequest _buildRequest() => PruneRequest(
    node: widget.storage.node,
    storage: widget.storage.name,
    policy: _source == null ? null : widget.jobPolicies[_source],
    vmid: widget.vmid,
    type: widget.vmid == null ? null : widget.guestType,
  );

  void _load() {
    final request = _buildRequest();
    final repo = ref.read(repositoryProvider);
    setState(() {
      _request = request;
      _preview = repo.pruneSimulation(request);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.prunePreview)),
      body: FutureBuilder<List<PruneCandidate>>(
        future: _preview,
        builder: (context, snap) {
          final list = snap.data;
          final remove = list?.where((c) => c.mark == PruneMark.remove).toList() ?? const <PruneCandidate>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              FormNotice(text: l.pruneExplained, icon: LucideIcons.info),
              Text(
                [
                  widget.storage.name,
                  context.storageKindLabel(widget.storage),
                  if (widget.vmid != null) widget.guestName ?? 'ID ${widget.vmid}',
                ].join(' · '),
                style: context.text.titleMedium,
              ),
              const SizedBox(height: 10),
              PickerField(
                label: l.retention,
                value: _source ?? l.retentionFromStorage,
                icon: LucideIcons.layers,
                helper: _source == null ? null : context.retentionLabel(widget.jobPolicies[_source]),
                onTap: widget.jobPolicies.isEmpty || _busy
                    ? null
                    : () async {
                        final picked = await showAppSheet<(String?,)>(
                          context: context,
                          showDragHandle: true,
                          isScrollControlled: false,
                          builder: (context) => SafeArea(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ListTile(
                                  title: Text(l.retentionFromStorage),
                                  onTap: () => Navigator.of(context).pop((null,)),
                                ),
                                for (final e in widget.jobPolicies.entries)
                                  ListTile(
                                    title: Text(e.key),
                                    subtitle: Text(context.retentionLabel(e.value)),
                                    onTap: () => Navigator.of(context).pop((e.key,)),
                                  ),
                              ],
                            ),
                          ),
                        );
                        if (picked != null) {
                          _source = picked.$1;
                          _load();
                        }
                      },
              ),
              const SizedBox(height: 12),
              if (snap.connectionState != ConnectionState.done)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: LoadingPanel()),
                )
              else if (snap.hasError)
                ErrorPanel(error: snap.error!, onRetry: _load)
              else ...[
                Text(
                  l.pruneSummary(remove.length, list!.length - remove.length),
                  style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      for (final c in list)
                        ListTile(
                          dense: true,
                          leading: Icon(
                            switch (c.mark) {
                              PruneMark.remove => LucideIcons.trash2,
                              PruneMark.protected => LucideIcons.lock,
                              PruneMark.keep => LucideIcons.check,
                              _ => LucideIcons.circleHelp,
                            },
                            color: c.mark == PruneMark.remove ? context.colors.danger : context.colors.textMuted,
                            size: 20,
                          ),
                          title: Text(
                            '${widget.cluster?.guestById(c.vmid ?? -1)?.name ?? 'ID ${c.vmid ?? '–'}'} · '
                            '${context.when(c.created)}',
                          ),
                          subtitle: Text(_markLabel(context, c.mark)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: context.colors.danger),
                  onPressed: remove.isEmpty || _busy ? null : () => unawaited(_confirmPrune(remove)),
                  icon: const Icon(LucideIcons.trash2, size: 20),
                  label: Text(l.pruneRun(remove.length)),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  String _markLabel(BuildContext context, PruneMark m) {
    final l = context.l10n;
    return switch (m) {
      PruneMark.keep => l.pruneKeep,
      PruneMark.remove => l.pruneRemove,
      PruneMark.protected => l.archiveProtected,
      PruneMark.renamed || PruneMark.unknown => l.pruneUntouched,
    };
  }

  Future<void> _confirmPrune(List<PruneCandidate> previewed) async {
    final request = _request;
    if (request == null || _busy) return;
    final l = context.l10n;
    final serverId = activeServerId(ref);
    final perms = await checkAccess(ProviderScope.containerOf(context, listen: false), _storagePath(request.storage), [
      widget.vmid == null ? Privilege.datastoreAllocate : Privilege.datastoreAllocateSpace,
    ]);
    if (!mounted) return;
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.trash2,
      title: l.pruneConfirmTitle(previewed.length),
      body: l.pruneConfirmBody,
      confirmLabel: l.pruneRun(previewed.length),
      destructive: true,
      typeToConfirm: '${previewed.length}',
      bullets: [for (final c in previewed.take(8)) c.volid, if (previewed.length > 8) l.andMore(previewed.length - 8)],
      target: actionTarget(context, ref, request.node),
      access: perms,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      // Same frozen request, simulated once more right before deleting:
      // if the result differs from what the user confirmed (a backup ran,
      // an archive was protected), nothing is deleted.
      final expected = {for (final c in previewed) c.volid};
      if (activeServerId(ref) != serverId) {
        context.showSnack(l.serverChangedAbort, error: true);
        return;
      }
      final List<PruneCandidate> again;
      try {
        again = await ref.read(repositoryProvider).pruneSimulation(request);
      } on Object catch (e) {
        if (mounted) await showErrorDetails(context, e, title: l.taskFailedTitle(l.prunePreview));
        return;
      }
      final current = {
        for (final c in again)
          if (c.mark == PruneMark.remove) c.volid,
      };
      if (current.length != expected.length || !current.containsAll(expected)) {
        if (mounted) context.showSnack(l.pruneChanged, error: true);
        return;
      }
      if (!mounted) return;
      await runTask(
        context,
        ref,
        title: l.pruneConfirmTitle(previewed.length),
        node: request.node,
        serverId: serverId,
        actionKey: 'prune|${request.storage}|${request.vmid ?? ''}',
        start: (repo) => repo.prune(request),
        successMessage: l.pruneDone(previewed.length),
        onFinished: invalidateBackups,
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _load();
      }
    }
  }
}
