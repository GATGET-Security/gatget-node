import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/maintenance_providers.dart';
import '../../app/maintenance_summary.dart';
import '../../app/providers.dart';
import '../../app/restart_providers.dart';
import '../../core/maintenance/maintenance.dart';
import '../../data/maintenance/records.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/labels.dart';
import '../../ui/maintenance_labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/status.dart';
import '../docker/docker_page.dart';
import '../provisioning/form_widgets.dart';
import '../session/session_gate.dart';
import '../terminal/console_guide.dart';
import 'access_setup.dart';
import 'console_flow.dart';
import 'install_flow.dart';
import 'job_view.dart';
import 'package_sheet.dart';
import 'restart_flow.dart';
import 'sources_card.dart';
import 'upgrade_page.dart';

/// Updates of one system: node, container, VM or SSH host.
class SystemMaintenancePage extends ConsumerWidget {
  const SystemMaintenancePage({super.key, required this.targetKey});

  /// See [MaintenanceTarget.key].
  final String targetKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final connected = ref.watch(sessionConnectedProvider) || ref.watch(noServerProvider);
    final target = connected ? ref.watch(maintenanceTargetProvider(targetKey)).value : null;
    return Scaffold(
      appBar: AppBar(title: Text(target == null ? l.mntUpdates : l.mntUpdatesOf(target.name))),
      body: SessionGate(
        proxmox: false,
        child: Consumer(
          builder: (context, ref, _) => AsyncView(
            value: ref.watch(maintenanceTargetProvider(targetKey)),
            builder: (context, target, _) => target == null
                ? Center(
                    child: EmptyHint(icon: LucideIcons.searchX, text: l.mntSystemGone),
                  )
                : _SystemBody(target: target),
          ),
        ),
      ),
    );
  }
}

class _SystemBody extends ConsumerWidget {
  const _SystemBody({required this.target});
  final MaintenanceTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(openJobsProvider);
    final s = ref.watch(systemStateProvider(target));
    final job = s.openJob;
    final report = s.report;
    return PageList(
      onRefresh: () => checkSystem(context, ref, target),
      children: [
        RestartCard(target: target),
        if (job != null) ...[JobCard(target: target, job: job), const SizedBox(height: 14)],
        _StatusCard(state: s, onInstall: () => unawaited(_install(context, ref))),
        if (!s.needsSetup && (s.problem != null || s.failure != null)) ...[
          const SizedBox(height: 14),
          _ProblemCard(state: s),
        ],
        if (s.hasDocker) ...[
          const SizedBox(height: 14),
          ListCard(children: [DockerRow(target: target)]),
        ],
        if (report != null) ...[
          _Hints(state: s, report: report),
          if (report.updates.isNotEmpty) ...[const SizedBox(height: 14), _UpdatesCard(target: target, report: report)],
          const SizedBox(height: 14),
          _SystemCard(target: target, report: report),
        ],
        if (target.kind == SystemKind.node) ...[const SizedBox(height: 14), SourcesCard(node: target.node!)],
        _HistoryCard(target: target),
      ],
    );
  }

  /// Belongs to the page, not to the card with the button: the card is built
  /// anew when the one of the running job appears above it, and the progress
  /// would not open.
  Future<void> _install(BuildContext context, WidgetRef ref) async {
    Haptics.tap(ref);
    final job = await confirmAndInstall(context, ref, target);
    if (job != null && context.mounted) await openJobPage(context, target, job);
  }
}

/// Entry to a running update, or one whose outcome is not known.
class JobCard extends StatelessWidget {
  const JobCard({super.key, required this.target, required this.job});
  final MaintenanceTarget target;
  final UpdateJob job;

  @override
  Widget build(BuildContext context) {
    final text = context.jobResult(job.result, failure: job.failure, kind: job.kind);
    return ListCard(
      children: [
        NavRow(
          leading: job.result == JobResult.running
              ? const SizedBox.square(dimension: 21, child: CircularProgressIndicator(strokeWidth: 2.4))
              : Icon(jobIcon(job.result), size: 21, color: jobColor(context, job.result)),
          title: text.title,
          subtitle: [?job.subject, context.l10n.mntStartedAt(context.when(job.startedAt))].join(' · '),
          onTap: () => unawaited(openJobPage(context, target, job)),
        ),
      ],
    );
  }
}

class _StatusCard extends ConsumerWidget {
  const _StatusCard({required this.state, required this.onInstall});
  final SystemState state;
  final VoidCallback onInstall;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final s = state;
    final target = s.target;
    final activity = ref.watch(maintenanceProvider);
    final checking = activity.checking.contains(target.key);
    final starting = activity.starting.contains(target.key);
    final report = s.report;
    final now = DateTime.now();
    final installable = report?.packageManager.installable ?? true;
    final count = s.updateCount;
    final restarting = ref.watch(restartProvider.select((r) => r[target.key]?.phase.isActive ?? false));
    final canCheck = (s.known == null || s.needsSetup) && !checking && !starting && !restarting;
    final canInstall = count > 0 && installable && s.openJob == null && canCheck;
    final restart = s.reboot.advice;
    final offersRestart =
        (restart == RestartAdvice.required || restart == RestartAdvice.recommended) &&
        s.openJob == null &&
        s.status != MaintenanceStatus.stopped;

    // The containers have their own entry below.
    final (icon, color, title) = switch (s.packageStatus) {
      _ when checking => (LucideIcons.refreshCw, context.theme.colorScheme.primary, l.mntChecking),
      MaintenanceStatus.updates || MaintenanceStatus.working when count > 0 => (
        LucideIcons.packagePlus,
        s.securityCount > 0 ? c.warning : context.theme.colorScheme.primary,
        l.nodeUpdatesCount(count),
      ),
      MaintenanceStatus.upToDate => (LucideIcons.circleCheck, c.success, l.mntStatusUpToDate),
      MaintenanceStatus.restart => (LucideIcons.rotateCw, c.warning, l.mntStatusRestart),
      MaintenanceStatus.failed => (LucideIcons.circleX, c.danger, l.mntStatusFailed),
      MaintenanceStatus.problem => (LucideIcons.triangleAlert, c.warning, l.mntStatusProblem),
      MaintenanceStatus.unsupported => (LucideIcons.packageSearch, c.textMuted, l.mntStatusUnsupported),
      MaintenanceStatus.stopped => (LucideIcons.power, c.textMuted, l.stateStopped),
      _ => (LucideIcons.packageSearch, c.textMuted, l.mntStatusNotChecked),
    };

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (checking)
                const SizedBox.square(dimension: 26, child: CircularProgressIndicator(strokeWidth: 2.6))
              else
                Icon(icon, size: 28, color: color),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.text.titleLarge?.copyWith(fontSize: 20)),
                    const SizedBox(height: 2),
                    Text(
                      [
                        report?.os.displayName ?? context.systemCode(target),
                        if (report != null) l.mntCheckedAt(context.when(report.checkedAt)),
                      ].join(' · '),
                      style: context.text.bodySmall?.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (count > 0 || report != null || s.needsSetup) const SizedBox(height: 12),
          if (count > 0)
            _Fact(
              icon: s.securityCount > 0 ? LucideIcons.shieldAlert : LucideIcons.shield,
              color: s.securityCount > 0 ? c.warning : null,
              text: s.securityCount > 0
                  ? l.mntSecurityCount(s.securityCount)
                  : s.securityKnown
                  ? l.mntSecurityNone
                  : l.mntSecurityUnknown,
            ),
          if (report != null && report.packageManager != PackageManager.none)
            _Fact(
              icon: LucideIcons.rotateCw,
              color: restart == RestartAdvice.required ? c.warning : null,
              text: context.restartText(s.reboot),
              hint: context.restartReason(s.reboot),
            ),
          if (s.isStale(now)) _Fact(icon: LucideIcons.clock, text: l.mntStale),
          if (report == null && s.needsSetup) _Fact(icon: LucideIcons.info, text: l.accFirstTime(target.node!)),
          const SizedBox(height: 16),
          if (canInstall) ...[
            FilledButton.icon(
              onPressed: onInstall,
              icon: const Icon(LucideIcons.packageCheck, size: 20),
              label: Text(l.mntInstall),
            ),
            const SizedBox(height: 8),
          ] else if (starting) ...[
            FilledButton(onPressed: null, child: Text(l.mntStarting)),
            const SizedBox(height: 8),
          ],
          if (canInstall || starting)
            OutlinedButton.icon(
              onPressed: canCheck ? () => unawaited(checkSystem(context, ref, target)) : null,
              icon: const Icon(LucideIcons.refreshCw, size: 18),
              label: Text(l.mntCheck),
            )
          else
            FilledButton.tonalIcon(
              onPressed: canCheck ? () => unawaited(checkSystem(context, ref, target)) : null,
              icon: const Icon(LucideIcons.refreshCw, size: 18),
              label: Text(l.mntCheck),
            ),
          if (offersRestart) ...[
            const SizedBox(height: 8),
            RestartButton(target: target, urgent: restart == RestartAdvice.required),
          ],
        ],
      ),
    );
  }
}

/// One line below the headline of the status card.
class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text, this.hint, this.color});
  final IconData icon;
  final String text;
  final String? hint;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.textMuted;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 5, top: 1),
            child: Icon(icon, size: 18, color: color ?? muted),
          ),
          const SizedBox(width: 19),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: context.text.bodyMedium?.copyWith(color: color)),
                if (hint != null) Text(hint!, style: context.text.bodySmall?.copyWith(color: muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Why nothing can be checked or installed, and what the user can do.
class _ProblemCard extends ConsumerWidget {
  const _ProblemCard({required this.state});
  final SystemState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final target = state.target;
    final problem = state.problem;
    final failure = state.failure;
    final text = problem != null
        ? describeAccessProblem(l, problem)
        : failure?.message != null
        ? describeError(context, failure!.message!)
        : (title: l.mntCheckFailed, hint: l.mntCheckFailedHint);
    final node = target.node;
    final relink = problem == AccessProblem.wrongMachine;
    final linkVm =
        target.kind == SystemKind.qemu &&
        const {
          AccessProblem.agentDisabled,
          AccessProblem.agentNotRunning,
          AccessProblem.agentForbidden,
          AccessProblem.agentExecDisabled,
          AccessProblem.noShell,
        }.contains(problem);
    return SectionCard(
      title: text.title,
      icon: problem == AccessProblem.guestStopped ? LucideIcons.power : LucideIcons.triangleAlert,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(text.hint, style: context.text.bodyMedium),
          if (relink || linkVm) ...[
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () async {
                // Containers are reached through their node.
                final to = target.kind == SystemKind.lxc ? MaintenanceTarget.node(node!) : target;
                if (await setUpAccess(context, ref, to) && context.mounted) {
                  unawaited(checkSystem(context, ref, target));
                }
              },
              icon: const Icon(LucideIcons.keyRound, size: 18),
              label: Text(l.accSetUp),
            ),
          ] else if (problem == AccessProblem.signInNeeded) ...[
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () => unawaited(checkSystem(context, ref, target)),
              icon: const Icon(LucideIcons.logIn, size: 18),
              label: Text(l.mntSignIn),
            ),
          ],
        ],
      ),
    );
  }
}

/// Findings of the last check that need attention.
class _Hints extends ConsumerWidget {
  const _Hints({required this.state, required this.report});
  final SystemState state;
  final SystemReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final r = report;
    final target = state.target;
    final console = consoleOf(ref, target);
    final hints = <Widget>[
      if (r.problems.contains(CheckProblem.busy))
        FormNotice(text: l.mntBusy(r.busyWith ?? '?'), warning: true, icon: LucideIcons.lock),
      if (r.problems.contains(CheckProblem.refreshFailed))
        _DetailNotice(text: l.mntRefreshFailed, details: r.problemDetails),
      if (r.problems.contains(CheckProblem.planFailed)) _DetailNotice(text: l.mntPlanFailed, details: r.problemDetails),
      if (r.problems.contains(CheckProblem.brokenPackages))
        _DetailNotice(
          text: l.mntBrokenPackagesHint,
          details: [?r.brokenDetails],
          action: console == null
              ? null
              : TextButton(
                  onPressed: () => openGuide(
                    context,
                    ref,
                    target: target,
                    console: console,
                    title: l.mntRepairTitle,
                    steps: repairSteps(context),
                  ),
                  child: Text(l.mntRepairOpen),
                ),
        ),
      if (r.enoughSpace == false) FormNotice(text: l.mntNoSpaceBlock, warning: true, icon: LucideIcons.hardDrive),
      if (!r.isRoot && r.packageManager.managed)
        FormNotice(text: l.mntProblemNotRootHint, warning: true, icon: LucideIcons.lock),
      if (!r.packageManager.managed || (!r.packageManager.installable && r.updateCount > 0))
        _ConsoleOnly(target: target, report: r, console: console),
    ];
    if (hints.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: hints),
    );
  }
}

/// Notice whose technical details are shown on request.
class _DetailNotice extends StatelessWidget {
  const _DetailNotice({required this.text, this.details = const [], this.action});
  final String text;
  final List<String> details;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final lines = details.where((d) => d.trim().isNotEmpty).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormNotice(text: text, warning: true),
        if (lines.isNotEmpty || action != null)
          Transform.translate(
            offset: const Offset(0, -10),
            child: Wrap(
              alignment: WrapAlignment.end,
              children: [
                if (lines.isNotEmpty)
                  TextButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(l.mntDetails),
                        content: SingleChildScrollView(
                          child: SelectableText(
                            lines.join('\n'),
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                          ),
                        ),
                        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.close))],
                      ),
                    ),
                    child: Text(l.mntDetails),
                  ),
                ?action,
              ],
            ),
          ),
      ],
    );
  }
}

/// Recognised systems whose updates the app does not install itself:
/// explain, and offer the usual command in the console.
class _ConsoleOnly extends ConsumerWidget {
  const _ConsoleOnly({required this.target, required this.report, required this.console});
  final MaintenanceTarget target;
  final SystemReport report;
  final String? console;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final command = report.packageManager.consoleCommand;
    final listed = report.packageManager.managed;
    return SectionCard(
      title: listed ? l.mntConsoleOnlyTitle : l.mntUnmanagedTitle(report.os.displayName),
      icon: LucideIcons.info,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            listed
                ? l.mntConsoleOnlyHint
                : command == null
                ? l.mntUnmanagedHint
                : l.mntUnmanagedConsoleHint,
            style: context.text.bodyMedium,
          ),
          if (command != null) ...[
            const SizedBox(height: 10),
            CommandText(command),
            if (console != null) ...[
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                onPressed: () => openGuide(
                  context,
                  ref,
                  target: target,
                  console: console!,
                  title: l.mntUpdates,
                  steps: [GuideStep(title: l.mntUpdatesOf(target.name), command: command)],
                ),
                icon: const Icon(LucideIcons.squareTerminal, size: 18),
                label: Text(l.mntOpenConsole),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _UpdatesCard extends StatefulWidget {
  const _UpdatesCard({required this.target, required this.report});
  final MaintenanceTarget target;
  final SystemReport report;

  @override
  State<_UpdatesCard> createState() => _UpdatesCardState();
}

class _UpdatesCardState extends State<_UpdatesCard> {
  static const _preview = 6;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final r = widget.report;
    final shown = _all ? r.updates : r.updates.take(_preview);
    final size = r.downloadSize;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListCard(
          title: l.mntAvailable,
          icon: LucideIcons.packagePlus,
          trailing: size == null
              ? null
              : Text(
                  context.fmt.bytes(size),
                  style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted),
                ),
          children: [
            for (final u in shown) PackageRow(target: widget.target, update: u),
            if (r.updates.length > _preview && !_all)
              TextButton(
                onPressed: () => setState(() => _all = true),
                child: Text(l.mntShowAllPackages(r.updates.length)),
              ),
          ],
        ),
      ],
    );
  }
}

/// Release, support and technical details.
class _SystemCard extends ConsumerWidget {
  const _SystemCard({required this.target, required this.report});
  final MaintenanceTarget target;
  final SystemReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final r = report;
    final support = context.supportLabel(r.os, DateTime.now());
    final path = r.upgradePath;
    final isNode = target.kind == SystemKind.node;
    final details = <(String, String)>[
      (l.mntPackageManager, r.packageManager == PackageManager.none ? '–' : r.packageManager.name),
      if (r.kernel != null) (l.nodeKernel, r.kernel!),
      if (r.indexAge != null) (l.mntIndexAge, context.when(r.indexAge!)),
      for (final s in r.space) (l.mntFreeSpaceOn(s.mount), l.freeOf(f.bytes(s.free), f.bytes(s.total))),
      if (r.held.isNotEmpty) (l.mntHeld, r.held.join(', ')),
      if (r.keptBack.isNotEmpty) (l.mntKeptBack, r.keptBack.join(', ')),
      if (r.rebootPackages.isNotEmpty) (l.mntRestartBecause, r.rebootPackages.join(', ')),
      if (r.staleProcesses.isNotEmpty) (l.mntStaleServices, r.staleProcesses.take(20).join(', ')),
    ];
    return ListCard(
      children: [
        NavRow(
          icon: LucideIcons.disc3,
          title: [if (r.os.id != 'proxmox') ?r.product?.label, r.os.displayName].join(' · '),
          subtitle: support?.text ?? (isNode ? null : l.mntSupportUnknown),
          trailing: support == null || support.tone == PillTone.success
              ? null
              : StatusDot(color: support.tone == PillTone.danger ? context.colors.danger : context.colors.warning),
          showChevron: false,
        ),
        if (path != null && !isNode)
          NavRow(
            icon: LucideIcons.circleArrowUp,
            title: l.mntUpgradeTo(osName(path.id), path.to),
            subtitle: l.mntUpgradeSubtitle,
            onTap: () => unawaited(openUpgradePage(context, target)),
          ),
        if (isNode && !r.viaApi)
          NavRow(
            icon: LucideIcons.clipboardCheck,
            title: l.mntPveReadiness,
            subtitle: l.mntPveReadinessHint,
            onTap: () => unawaited(openNodeReadinessPage(context, target)),
          ),
        Theme(
          data: context.theme.copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 14),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            leading: const Icon(LucideIcons.info, size: 21),
            title: Text(l.mntTechnicalDetails, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
            children: [
              _AccessDetail(target: target, report: r),
              for (final (label, value) in details)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
                      SelectableText(value, style: context.text.bodyMedium),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// How the app reaches a system. A technical detail: what is missing is
/// asked for when it is needed.
class _AccessDetail extends ConsumerWidget {
  const _AccessDetail({required this.target, required this.report});
  final MaintenanceTarget target;
  final SystemReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final linkable = target.kind == SystemKind.node || target.kind == SystemKind.qemu;
    final linked = target.kind == SystemKind.lxc ? MaintenanceTarget.nodeKey(target.node!) : target.key;
    final host = ref.watch(maintenanceLinkProvider(linked));
    final text = switch (target.kind) {
      SystemKind.ssh => l.accViaSsh,
      _ when host != null && !host.demo => l.accViaHost(host.displayName, host.address),
      SystemKind.qemu => l.accViaAgent,
      _ when report.viaApi => l.accViaApi,
      _ => l.accViaRoot,
    };
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.accVia, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
              Text(text, style: context.text.bodyMedium),
            ],
          ),
        ),
        if (linkable && host != null && !host.demo)
          IconButton(
            tooltip: l.mntUnlink,
            icon: const Icon(LucideIcons.unlink, size: 18),
            onPressed: () => unawaited(ref.read(maintenanceProvider.notifier).unlink(target)),
          )
        else if (linkable && host == null)
          TextButton(
            onPressed: () async {
              if (await setUpAccess(context, ref, target) && context.mounted) {
                unawaited(checkSystem(context, ref, target, refresh: false));
              }
            },
            child: Text(l.accChange),
          ),
      ],
    );
  }
}

class _HistoryCard extends ConsumerWidget {
  const _HistoryCard({required this.target});
  final MaintenanceTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobs = ref
        .watch(maintenanceViewProvider.select((r) => r.jobs))
        .where((j) => j.targetKey == target.key && !j.isOpen)
        .take(5)
        .toList();
    if (jobs.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(context.l10n.mntHistory),
        ListCard(
          children: [for (final j in jobs) JobHistoryRow(job: j, target: target)],
        ),
      ],
    );
  }
}

/// Finished update in a history list.
class JobHistoryRow extends StatelessWidget {
  const JobHistoryRow({super.key, required this.job, required this.target, this.showName = false});
  final UpdateJob job;

  /// `null` when the system is gone; its result stays readable.
  final MaintenanceTarget? target;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final text = context.jobResult(job.result, failure: job.failure, kind: job.kind);
    return NavRow(
      leading: Icon(jobIcon(job.result), size: 21, color: jobColor(context, job.result)),
      title: showName ? job.targetName : text.title,
      subtitle: [if (showName) text.title, ?context.jobExtent(job)].join(' · '),
      value: context.when(job.startedAt),
      onTap: target == null ? null : () => unawaited(openJobPage(context, target!, job)),
    );
  }
}

String osName(String id) => switch (id) {
  'debian' => 'Debian',
  'ubuntu' => 'Ubuntu',
  _ => id,
};
