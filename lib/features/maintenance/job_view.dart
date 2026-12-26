import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/maintenance_providers.dart';
import '../../app/maintenance_summary.dart';
import '../../core/maintenance/maintenance.dart';
import '../../data/maintenance/records.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/docker_labels.dart';
import '../../ui/labels.dart';
import '../../ui/maintenance_labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../docker/docker_page.dart';
import '../files/open_system.dart';
import '../manage/confirm_sheet.dart';
import '../provisioning/form_widgets.dart';
import '../session/session_gate.dart';
import '../terminal/ssh_prompts.dart';
import 'console_flow.dart';
import 'restart_flow.dart';

/// Progress and result of one update.
Future<void> openJobPage(BuildContext context, MaintenanceTarget target, UpdateJob job) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => JobPage(target: target, jobId: job.id),
  ),
);

class JobPage extends ConsumerWidget {
  const JobPage({super.key, required this.target, required this.jobId});
  final MaintenanceTarget target;
  final String jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    // Records belong to a server: after a switch the job is not found, and
    // nothing is asked on the new one.
    final job = ref.watch(maintenanceViewProvider.select((r) => r.job(jobId)));
    return Scaffold(
      appBar: AppBar(title: Text(target.name)),
      body: job == null
          ? Center(
              child: EmptyHint(icon: LucideIcons.serverOff, text: l.mntJobOtherServer),
            )
          : SessionGate(
              proxmox: false,
              child: PageList(
                children: [JobProgress(target: target, job: job)],
              ),
            ),
    );
  }
}

/// Live state of a job; keeps apart what the system reported and what is
/// merely not reachable.
class JobProgress extends ConsumerStatefulWidget {
  const JobProgress({super.key, required this.target, required this.job, this.compact = false});
  final MaintenanceTarget target;
  final UpdateJob job;

  /// Without follow-up actions, for the guided maintenance.
  final bool compact;

  @override
  ConsumerState<JobProgress> createState() => _JobProgressState();
}

class _JobProgressState extends ConsumerState<JobProgress> {
  bool? _showLog;

  ({MaintenanceTarget target, String jobId}) get _key => (target: widget.target, jobId: widget.job.id);

  void _markSeen() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) unawaited(ref.read(maintenanceProvider.notifier).markSeen(widget.job));
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final job = widget.job;
    final view = ref.watch(jobWatchProvider(_key));
    final status = view.status;
    final result = status?.result ?? job.result;
    final text = context.jobResult(result, failure: status?.failure ?? job.failure, kind: job.kind);
    final running = !result.isFinal;
    if (!running && !job.seen) _markSeen();
    final log = status?.log ?? const <String>[];
    final showLog = _showLog ?? (running || result == JobResult.failed);
    final waiting = running && view.error != null;
    final percent = status?.percent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (running && !waiting && result == JobResult.running)
                    const SizedBox.square(dimension: 26, child: CircularProgressIndicator(strokeWidth: 2.6))
                  else
                    Icon(jobIcon(result), size: 28, color: jobColor(context, result)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(text.title, style: context.text.titleMedium),
                        const SizedBox(height: 4),
                        Text(text.hint, style: context.text.bodyMedium?.copyWith(color: c.textMuted)),
                      ],
                    ),
                  ),
                ],
              ),
              if (result == JobResult.running && status != null) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        [context.jobPhaseLabel(status.phase, kind: job.kind), ?status.currentPackage].join(' · '),
                        style: context.text.labelLarge,
                      ),
                    ),
                    if (percent != null) Text(context.fmt.percent(percent / 100, decimals: 0)),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: waiting ? (percent ?? 0) / 100 : (percent == null ? null : percent / 100),
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
              ],
              if (context.jobExtent(job) case final extent?) ...[
                const SizedBox(height: 14),
                Text(
                  [
                    extent,
                    l.mntStartedAt(context.when(job.startedAt)),
                    if (_duration(status, job) case final d?) l.mntDuration(d),
                  ].join(' · '),
                  style: context.text.bodySmall?.copyWith(color: c.textMuted),
                ),
              ],
            ],
          ),
        ),
        if (waiting) ...[
          const SizedBox(height: 14),
          _ConnectionCard(
            error: view.error!,
            lastContact: view.lastContact,
            onRetry: () => unawaited(
              ref
                  .read(jobWatchProvider(_key).notifier)
                  .poll(prompter: DialogSshPrompter(() => context.mounted ? context : null)),
            ),
          ),
        ],
        if (running &&
            !widget.compact &&
            (waiting || result == JobResult.unknown) &&
            DateTime.now().difference(job.startedAt) > MaintenanceController.startGrace) ...[
          const SizedBox(height: 8),
          TextButton(onPressed: () => unawaited(_giveUp()), child: Text(l.mntGiveUp)),
        ],
        if (status != null && !running)
          _ResultDetails(target: widget.target, job: job, status: status, compact: widget.compact),
        if (!running && status == null) ...[
          const SizedBox(height: 14),
          if (job.remaining != null && job.remaining! > 0) FormNotice(text: l.mntRemaining(job.remaining!)),
        ],
        if (result == JobResult.failed && !widget.compact) ...[
          const SizedBox(height: 14),
          LogsButton(target: widget.target),
        ],
        if (log.isNotEmpty) ...[
          const SizedBox(height: 14),
          _LogCard(lines: log, open: showLog, follow: running, onToggle: () => setState(() => _showLog = !showLog)),
        ],
      ],
    );
  }

  /// For jobs nobody can tell anything about any more, for example because
  /// the system was restored or removed.
  Future<void> _giveUp() async {
    final l = context.l10n;
    final yes = await showConfirmSheet(
      context,
      icon: LucideIcons.circleQuestionMark,
      title: l.mntGiveUpTitle,
      body: l.mntGiveUpHint,
      confirmLabel: l.mntGiveUp,
      target: widget.target.name,
    );
    if (yes && mounted) await ref.read(maintenanceProvider.notifier).giveUpJob(widget.job);
  }

  String? _duration(JobStatus? s, UpdateJob job) {
    final start = s?.startedAt ?? job.startedAt;
    final end = s?.endedAt ?? job.endedAt;
    if (end == null || end.isBefore(start)) return null;
    final d = end.difference(start);
    return d.inMinutes == 0
        ? context.l10n.mntSeconds(d.inSeconds)
        : context.l10n.mntMinutes(d.inMinutes + (d.inSeconds % 60 >= 30 ? 1 : 0));
  }
}

class _ConnectionCard extends StatelessWidget {
  const _ConnectionCard({required this.error, required this.lastContact, required this.onRetry});
  final Object error;
  final DateTime? lastContact;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = describeError(context, error);
    return SectionCard(
      title: l.mntNoContact,
      icon: LucideIcons.wifiOff,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.mntNoContactHint, style: context.text.bodyMedium),
          const SizedBox(height: 8),
          Text(
            [d.title, if (lastContact != null) l.mntLastContact(context.fmt.time(lastContact!))].join(' · '),
            style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(LucideIcons.refreshCw, size: 18),
            label: Text(l.retry),
          ),
        ],
      ),
    );
  }
}

class _ResultDetails extends ConsumerWidget {
  const _ResultDetails({required this.target, required this.job, required this.status, required this.compact});
  final MaintenanceTarget target;
  final UpdateJob job;
  final JobStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = status;
    if (job.kind.isDocker) {
      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s.stillStarting) FormNotice(text: l.dkJobStillStarting),
            if (!compact)
              ListCard(
                children: [
                  NavRow(
                    icon: dockerIcon,
                    title: 'Docker',
                    subtitle: s.failure == JobFailure.unhealthy ? l.dkJobGoBackHint : target.name,
                    onTap: () => unawaited(
                      Navigator.of(context)
                          .pushReplacement(MaterialPageRoute<void>(builder: (_) => DockerPage(target: target))),
                    ),
                  ),
                ],
              ),
          ],
        ),
      );
    }
    // A later check or restart knows better than the result of the job.
    final now = ref.watch(systemStateProvider(target));
    final ended = s.endedAt;
    final newer = now.restartedSince || (ended != null && (now.report?.checkedAt.isAfter(ended) ?? false));
    final reboot = newer ? now.reboot : s.reboot;
    // A restart renewed them all.
    final stale = now.restartedSince ? const <String>[] : (newer ? now.report!.staleProcesses : s.staleProcesses);
    final restart = reboot.advice == RestartAdvice.required || reboot.advice == RestartAdvice.recommended;
    final console = consoleOf(ref, target);
    final children = <Widget>[
      if (s.remaining case final n? when n > 0 && !s.result.nothingInstalled)
        NavRow(icon: LucideIcons.package, title: l.mntRemaining(n), showChevron: false),
      if (restart)
        NavRow(
          icon: LucideIcons.rotateCw,
          title: context.restartText(reboot),
          subtitle: context.restartReason(reboot),
          trailing: compact ? null : RestartButton(target: target, compact: true),
          showChevron: false,
        ),
      if (stale.isNotEmpty && !restart)
        NavRow(
          icon: LucideIcons.cog,
          title: l.mntStaleServices,
          subtitle: l.mntStaleServicesHint(stale.take(12).join(', ')),
          showChevron: false,
        ),
      if (s.keptConfigs.isNotEmpty)
        NavRow(
          icon: LucideIcons.fileCog,
          title: l.mntKeptConfigs(s.keptConfigs.length),
          subtitle: '${l.mntKeptConfigsHint}\n${s.keptConfigs.take(8).join('\n')}',
          showChevron: false,
        ),
      if (s.broken != null)
        NavRow(
          icon: LucideIcons.triangleAlert,
          title: l.mntBrokenPackages,
          subtitle: l.mntBrokenPackagesHint,
          onTap: console == null || compact
              ? null
              : () => openGuide(
                  context,
                  ref,
                  target: target,
                  console: console,
                  title: l.mntRepairTitle,
                  steps: repairSteps(context),
                ),
        ),
    ];
    if (children.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: ListCard(children: children),
    );
  }
}

/// Output of the package manager, as plain text.
class _LogCard extends StatefulWidget {
  const _LogCard({required this.lines, required this.open, required this.follow, required this.onToggle});
  final List<String> lines;
  final bool open;
  final bool follow;
  final VoidCallback onToggle;

  @override
  State<_LogCard> createState() => _LogCardState();
}

class _LogCardState extends State<_LogCard> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _toEnd();
  }

  @override
  void didUpdateWidget(_LogCard old) {
    super.didUpdateWidget(old);
    final atEnd = !_scroll.hasClients || _scroll.position.pixels >= _scroll.position.maxScrollExtent - 40;
    if (atEnd) _toEnd();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && _scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NavRow(
            icon: LucideIcons.scrollText,
            title: l.mntOutput,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.open)
                  IconButton(
                    tooltip: l.copy,
                    icon: const Icon(LucideIcons.copy, size: 18),
                    onPressed: () {
                      unawaited(Clipboard.setData(ClipboardData(text: widget.lines.join('\n'))));
                      context.showSnack(l.copied);
                    },
                  ),
                Icon(widget.open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 20, color: c.textMuted),
              ],
            ),
            showChevron: false,
            onTap: widget.onToggle,
          ),
          if (widget.open)
            Container(
              height: 280,
              margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              decoration: BoxDecoration(color: c.terminalBackground, borderRadius: BorderRadius.circular(10)),
              child: SelectionArea(
                child: ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(10),
                  itemCount: widget.lines.length,
                  itemBuilder: (_, i) => Text(
                    widget.lines[i],
                    style: TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.35, color: c.terminalForeground),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
