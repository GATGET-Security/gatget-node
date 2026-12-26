import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/router.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/backups/backup_overview.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/add_button.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/choice_segments.dart';
import '../../ui/widgets/guest_icon.dart';
import '../../ui/widgets/metrics.dart';
import '../../ui/widgets/status.dart';
import '../dashboard/dashboard_page.dart' show TaskRow;
import '../instances/power_actions.dart';
import '../provisioning/form_widgets.dart';
import '../session/session_gate.dart';
import '../tasks/task_runner.dart';
import 'backup_actions.dart';
import 'backup_job_page.dart';
import 'backup_labels.dart';

enum _Tab { jobs, guests, archives }

/// The last entry can be scrolled clear of the button.
const _padding = EdgeInsets.fromLTRB(16, 4, 16, AddButton.clearance);

/// The half "Backups" of the main view "Maintenance", for the whole cluster:
/// jobs and their targets, the backup state of every instance, and all
/// archives.
class BackupManagementPage extends StatelessWidget {
  const BackupManagementPage({super.key});

  @override
  Widget build(BuildContext context) => const SessionGate(child: _Management());
}

class _Management extends ConsumerStatefulWidget {
  const _Management();

  @override
  ConsumerState<_Management> createState() => _ManagementState();
}

class _ManagementState extends ConsumerState<_Management> {
  _Tab _tab = _Tab.jobs;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final backups = ref.watch(backupOverviewProvider);
    final overview = ref.watch(overviewProvider);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: ChoiceSegments<_Tab>(
            showSelectedIcon: false,
            choices: [
              Choice(_Tab.jobs, l.backupTabJobs),
              Choice(_Tab.guests, l.backupTabGuests),
              Choice(_Tab.archives, l.backupTabArchives),
            ],
            selected: _tab,
            onChanged: (t) => setState(() => _tab = t),
          ),
        ),
        Expanded(
          child: AsyncView(
            value: backups,
            onRetry: () => ref.invalidate(backupOverviewProvider),
            builder: (context, data, banner) {
              final o = overview.value?.value;
              Future<void> refresh() => refreshProvider(ref, backupOverviewProvider.future);
              return switch (_tab) {
                _Tab.jobs => _JobsTab(data: data.value, cluster: o, banner: banner, onRefresh: refresh),
                _Tab.guests => _GuestsTab(data: data.value, cluster: o, banner: banner, onRefresh: refresh),
                _Tab.archives => _ArchivesTab(data: data.value, cluster: o, banner: banner, onRefresh: refresh),
              };
            },
          ),
        ),
      ],
    );
  }
}

/// Asks for the instance, then for the storage.
Future<void> pickGuestForBackup(BuildContext context, WidgetRef ref) async {
  final guests = ref.read(overviewProvider).value?.value.realGuests.toList() ?? const <Guest>[];
  final picked = await showAppSheet<Guest>(
    context: context,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      builder: (context, controller) => ListView(
        controller: controller,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(context.l10n.backupPickGuest, style: context.text.titleLarge),
          ),
          for (final g in guests)
            ListTile(
              leading: GuestIcon(g, size: 22),
              title: Text(g.name),
              subtitle: Text(context.guestCode(g)),
              onTap: () => Navigator.of(context).pop(g),
            ),
        ],
      ),
    ),
  );
  if (picked != null && context.mounted) unawaited(showBackupSheet(context, ref, picked));
}

class _IncompleteNotice extends StatelessWidget {
  const _IncompleteNotice({required this.data});
  final BackupOverview data;

  @override
  Widget build(BuildContext context) {
    if (data.complete) return const SizedBox.shrink();
    return FormNotice(text: context.l10n.backupIncompleteNote, warning: true, icon: LucideIcons.eyeOff);
  }
}

// -----------------------------------------------------------------------------
// Jobs
// -----------------------------------------------------------------------------

class _JobsTab extends ConsumerWidget {
  const _JobsTab({required this.data, required this.cluster, required this.banner, required this.onRefresh});
  final BackupOverview data;
  final ClusterOverview? cluster;
  final Widget? banner;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final canModify = hasPrivileges(ref, '/', [Privilege.sysModify]);
    final now = DateTime.now();
    final runs = [...data.tasks]..sort((a, b) => b.startTime.compareTo(a.startTime));
    return PageList(
      storageKey: 'backups-jobs',
      padding: _padding,
      onRefresh: onRefresh,
      children: [
        ?banner,
        _IncompleteNotice(data: data),
        SectionHeading(l.backupTargets),
        if (data.storages.isEmpty)
          Card(
            child: EmptyHint(icon: LucideIcons.hardDrive, text: l.backupNoTargets),
          )
        else
          ListCard(
            children: [for (final s in data.storages) _TargetRow(storage: s, data: data)],
          ),
        SectionHeading(
          l.backupJobs,
          trailing: TextButton.icon(
            onPressed: canModify && data.jobsReadable && cluster != null
                ? () => unawaited(openBackupJobPage(context, data: data, cluster: cluster!))
                : null,
            icon: const Icon(LucideIcons.plus, size: 18),
            label: Text(l.backupJobNew),
          ),
        ),
        if (!canModify) const NoPermissionHint(privilege: Privilege.sysModify),
        if (!data.jobsReadable)
          Card(
            child: EmptyHint(icon: LucideIcons.lock, text: l.backupJobsUnreadable),
          )
        else if (data.jobs.isEmpty)
          Card(
            child: EmptyHint(icon: LucideIcons.calendarClock, text: l.backupNoJobs),
          )
        else
          for (final j in data.jobs) _JobCard(job: j, data: data, cluster: cluster, now: now, canModify: canModify),
        if (runs.isNotEmpty) ...[
          SectionHeading(l.backupRecentRuns),
          ListCard(
            children: [
              for (final t in runs.take(8)) TaskRow(task: t, guestName: cluster?.guestById(t.vmid ?? -1)?.name),
            ],
          ),
        ],
      ],
    );
  }
}

class _TargetRow extends StatelessWidget {
  const _TargetRow({required this.storage, required this.data});
  final BackupStorage storage;
  final BackupOverview data;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final s = storage.storage;
    final warning = spaceWarning(storage, const []);
    final count = data.archives.where((a) => a.storage == storage.name).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(storage.isPbs ? LucideIcons.server : LucideIcons.hardDrive, size: 21),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Long states move below the name.
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Text(storage.name, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
                          if (!storage.readable)
                            Pill(label: l.outcomeUnknown, icon: LucideIcons.eyeOff)
                          else if (warning != SpaceWarning.none)
                            Pill(label: context.spaceLabel(warning), tone: spaceTone(warning)),
                        ],
                      ),
                    ),
                    Text(
                      [
                        context.storageKindLabel(storage),
                        if (s.shared) l.storageShared,
                        if (storage.readable) l.archiveCount(count),
                      ].join(' · '),
                      style: context.text.bodySmall?.copyWith(color: context.colors.textMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (s.total > 0) ...[
            const SizedBox(height: 8),
            UsageBar(fraction: storage.fraction),
            const SizedBox(height: 4),
            Text(
              l.storageFree(f.bytes(s.available), f.bytes(s.total)),
              style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _JobCard extends ConsumerWidget {
  const _JobCard({
    required this.job,
    required this.data,
    required this.cluster,
    required this.now,
    required this.canModify,
  });

  final BackupJob job;
  final BackupOverview data;
  final ClusterOverview? cluster;
  final DateTime now;
  final bool canModify;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final last = jobLastRun(job, data, now);
    final target = data.storageNamed(job.storage ?? '');
    final latest = <int, BackupEntry>{};
    for (final a in data.archives.where((a) => a.storage == job.storage && a.vmid != null)) {
      if ((job.includes(a.vmid!) ?? false) && (latest[a.vmid!]?.created.isBefore(a.created) ?? true)) {
        latest[a.vmid!] = a;
      }
    }
    final space = spaceWarning(target, latest.values);
    final time = data.timeOf(job);
    final next = job.enabled
        ? job.nextRun ??
              CalendarSchedule.tryParse(job.schedule)?.next(now.toUtc(), offset: time?.offset ?? Duration.zero)
        : null;
    final otherZone = time != null && time.offset != now.timeZoneOffset;
    final muted = context.text.bodySmall?.copyWith(color: c.textMuted, fontSize: 13);

    Widget line(IconData icon, String label, String value, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: c.textMuted),
          const SizedBox(width: 8),
          SizedBox(width: 96, child: Text(label, style: muted)),
          // The label moves below the value where both do not fit in a line.
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 6,
              runSpacing: 4,
              children: [
                Text(value, style: context.text.bodyMedium),
                ?trailing,
              ],
            ),
          ),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.comment?.isNotEmpty ?? false ? job.comment! : job.id,
                        style: context.text.titleMedium?.copyWith(fontSize: 16),
                      ),
                      Text(job.enabled ? job.id : '${job.id} · ${l.backupJobDisabled}', style: muted),
                    ],
                  ),
                ),
                Switch(
                  value: job.enabled,
                  onChanged: canModify ? (v) => unawaited(setJobEnabled(context, ref, job, enabled: v)) : null,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  line(LucideIcons.calendarClock, l.backupScheduleLabel, job.schedule ?? '–'),
                  if (otherZone) line(LucideIcons.globe, l.backupTimezone, time.timezone),
                  line(
                    LucideIcons.history,
                    l.backupLastRun,
                    last.tasks.isNotEmpty
                        ? context.when(last.tasks.first.startTime.toLocal())
                        : last.scheduled == null
                        ? '–'
                        : context.when(last.scheduled!.toLocal()),
                    trailing: Pill(label: context.jobRunLabel(last.state), tone: jobRunTone(last.state)),
                  ),
                  line(LucideIcons.clock, l.backupNextRun, next == null ? '–' : context.when(next.toLocal())),
                  line(
                    LucideIcons.hardDrive,
                    l.storage,
                    job.storage ?? '–',
                    trailing: space == SpaceWarning.none
                        ? null
                        : Pill(label: context.spaceLabel(space), tone: spaceTone(space)),
                  ),
                  line(
                    LucideIcons.boxes,
                    l.backupSelection,
                    [context.selectionLabel(job), if (job.node != null) l.backupOnNode(job.node!)].join(' · '),
                  ),
                  line(LucideIcons.layers, l.retention, context.retentionLabel(job.retention)),
                ],
              ),
            ),
            if (last.state == JobRunState.unknown && CalendarSchedule.tryParse(job.schedule) == null)
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 6),
                child: Text(l.jobRunUnknownHint, style: muted),
              ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 4,
              children: [
                TextButton.icon(
                  onPressed: canModify && cluster != null
                      ? () => unawaited(openBackupJobPage(context, data: data, cluster: cluster!, job: job))
                      : null,
                  icon: const Icon(LucideIcons.pencil, size: 18),
                  label: Text(l.edit),
                ),
                TextButton.icon(
                  onPressed: data.runNodesOf(job).isEmpty ? null : () => unawaited(runJobNow(context, ref, job, data)),
                  icon: const Icon(LucideIcons.play, size: 18),
                  label: Text(l.backupRunNow),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Instances
// -----------------------------------------------------------------------------

class _GuestsTab extends StatefulWidget {
  const _GuestsTab({required this.data, required this.cluster, required this.banner, required this.onRefresh});
  final BackupOverview data;
  final ClusterOverview? cluster;
  final Widget? banner;
  final Future<void> Function() onRefresh;

  @override
  State<_GuestsTab> createState() => _GuestsTabState();
}

class _GuestsTabState extends State<_GuestsTab> {
  bool _problemsOnly = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cluster = widget.cluster;
    if (cluster == null) return const Center(child: LoadingPanel());
    final all = guestBackupStatuses(cluster.guests, widget.data, DateTime.now());
    final counts = <BackupHealth, int>{};
    for (final s in all) {
      counts[s.health] = (counts[s.health] ?? 0) + 1;
    }
    final shown = _problemsOnly
        ? all.where((s) => s.health != BackupHealth.ok && s.health != BackupHealth.unknown).toList()
        : all;
    return PageList(
      storageKey: 'backups-guests',
      padding: _padding,
      onRefresh: widget.onRefresh,
      children: [
        ?widget.banner,
        _IncompleteNotice(data: widget.data),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final h in BackupHealth.values)
              if ((counts[h] ?? 0) > 0)
                Pill(label: '${context.backupHealthLabel(h)}: ${counts[h]}', tone: healthPillTone(h)),
          ],
        ),
        const SizedBox(height: 10),
        ChoiceSegments<bool>(
          showSelectedIcon: false,
          choices: [Choice(false, l.filterAll), Choice(true, l.backupProblemsOnly)],
          selected: _problemsOnly,
          onChanged: (v) => setState(() => _problemsOnly = v),
        ),
        const SizedBox(height: 10),
        if (shown.isEmpty)
          Card(
            child: EmptyHint(icon: LucideIcons.shieldCheck, text: l.backupNoProblems),
          )
        else
          ListCard(children: [for (final s in shown) _GuestStatusRow(status: s)]),
        const SizedBox(height: 10),
        FormNotice(text: l.backupStatusExplained),
      ],
    );
  }
}

class _GuestStatusRow extends StatelessWidget {
  const _GuestStatusRow({required this.status});
  final GuestBackupStatus status;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final latest = status.latestArchive;
    final task = status.latestTask;
    return NavRow(
      leading: GuestIcon(status.guest, size: 24),
      title: status.guest.name,
      subtitle: [
        if (latest == null)
          l.backupNoArchiveFound
        else ...[
          l.backupLatestArchive(context.when(latest.created), latest.storage),
          context.verifyLabel(latest.verify),
        ],
        if (task != null && task.outcome == TaskOutcome.failed) l.backupLastTaskFailed(context.when(task.startTime)),
        if (status.covered == null) l.backupCoverageUnknown,
      ].join(' · '),
      trailing: Pill(label: context.backupHealthLabel(status.health), tone: healthPillTone(status.health)),
      onTap: () => context.push('${Routes.instance(status.guest.vmid)}/backups'),
    );
  }
}

// -----------------------------------------------------------------------------
// Archives
// -----------------------------------------------------------------------------

enum _Period { week, month, all }

class _ArchivesTab extends ConsumerStatefulWidget {
  const _ArchivesTab({required this.data, required this.cluster, required this.banner, required this.onRefresh});
  final BackupOverview data;
  final ClusterOverview? cluster;
  final Widget? banner;
  final Future<void> Function() onRefresh;

  @override
  ConsumerState<_ArchivesTab> createState() => _ArchivesTabState();
}

class _ArchivesTabState extends ConsumerState<_ArchivesTab> {
  int? _vmid;
  String? _storage;
  _Period _period = _Period.all;

  static const _pageSize = 100;
  int _limit = _pageSize;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final data = widget.data;
    final cluster = widget.cluster;
    final now = DateTime.now();
    final since = switch (_period) {
      _Period.week => now.subtract(const Duration(days: 7)),
      _Period.month => now.subtract(const Duration(days: 30)),
      _Period.all => null,
    };
    final list =
        data.archives
            .where(
              (a) =>
                  (_vmid == null || a.vmid == _vmid) &&
                  (_storage == null || a.storage == _storage) &&
                  (since == null || a.created.isAfter(since)),
            )
            .toList()
          ..sort((a, b) => b.created.compareTo(a.created));
    final vmids = {for (final a in data.archives) ?a.vmid}.toList()..sort();
    String guestName(int vmid) => cluster?.guestById(vmid)?.name ?? 'ID $vmid';
    final pruneStorage = _storage ?? (data.storages.length == 1 ? data.storages.first.name : null);

    return PageList(
      storageKey: 'backups-archives',
      padding: _padding,
      onRefresh: widget.onRefresh,
      children: [
        ?widget.banner,
        _IncompleteNotice(data: data),
        Row(
          children: [
            Expanded(
              child: PickerField(
                label: l.instance,
                value: _vmid == null ? l.filterAll : guestName(_vmid!),
                icon: LucideIcons.box,
                onTap: () async {
                  final picked = await showChoiceList<int?>(
                    context,
                    title: l.instance,
                    options: [(null, l.filterAll), for (final v in vmids) (v, '${guestName(v)} ($v)')],
                    selected: _vmid,
                  );
                  if (picked != null) setState(() => _vmid = picked.$1);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PickerField(
                label: l.storage,
                value: _storage ?? l.filterAll,
                icon: LucideIcons.hardDrive,
                onTap: () async {
                  final picked = await showChoiceList<String?>(
                    context,
                    title: l.storage,
                    options: [(null, l.filterAll), for (final s in data.storages) (s.name, s.name)],
                    selected: _storage,
                  );
                  if (picked != null) setState(() => _storage = picked.$1);
                },
              ),
            ),
          ],
        ),
        ChoiceSegments<_Period>(
          showSelectedIcon: false,
          choices: [
            Choice(_Period.week, l.period7Days),
            Choice(_Period.month, l.period30Days),
            Choice(_Period.all, l.filterAll),
          ],
          selected: _period,
          onChanged: (p) => setState(() => _period = p),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                l.archivesSummary(list.length, f.bytes(list.fold<int>(0, (s, a) => s + a.size))),
                style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted),
              ),
            ),
            TextButton.icon(
              onPressed: pruneStorage == null
                  ? null
                  : () => unawaited(
                      openPrunePreview(context, ref, data: data, storage: pruneStorage, vmid: _vmid, cluster: cluster),
                    ),
              icon: const Icon(LucideIcons.listFilter, size: 18),
              label: Text(l.prunePreview),
            ),
          ],
        ),
        if (pruneStorage == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(l.prunePickStorage, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
          ),
        if (list.isEmpty)
          Card(
            child: EmptyHint(icon: LucideIcons.archive, text: l.noBackupsYet),
          )
        else
          ListCard(
            children: [
              for (final a in list.take(_limit))
                NavRow(
                  icon: a.protected ? LucideIcons.lock : LucideIcons.archive,
                  title: '${a.vmid == null ? '–' : guestName(a.vmid!)} · ${context.when(a.created)}',
                  subtitle: [
                    a.storage,
                    f.bytes(a.size),
                    if (a.protected) l.archiveProtected,
                    if (a.encrypted) l.archiveEncrypted,
                    if (a.notes != null && a.notes!.isNotEmpty && a.notes != guestName(a.vmid ?? -1)) a.notes!,
                  ].join(' · '),
                  trailing: VerifyPill(a.verify),
                  onTap: () => unawaited(showArchiveActions(context, ref, a, cluster: cluster)),
                ),
            ],
          ),
        if (list.length > _limit)
          TextButton(onPressed: () => setState(() => _limit += _pageSize), child: Text(l.showMore)),
      ],
    );
  }
}

/// Picks one option; returns a record so "All" (null) can be told apart from
/// a dismissed sheet.
Future<(T,)?> showChoiceList<T>(
  BuildContext context, {
  required String title,
  required List<(T, String)> options,
  required T selected,
}) => showAppSheet<(T,)>(
  context: context,
  showDragHandle: true,
  builder: (context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: options.length > 6 ? 0.6 : 0.4,
    builder: (context, controller) => ListView(
      controller: controller,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Text(title, style: context.text.titleLarge),
        ),
        for (final (value, label) in options)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            title: Text(label),
            selected: value == selected,
            trailing: value == selected ? const Icon(Icons.check_rounded) : null,
            onTap: () => Navigator.of(context).pop((value,)),
          ),
      ],
    ),
  ),
);
