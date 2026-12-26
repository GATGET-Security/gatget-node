import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/maintenance_providers.dart';
import '../../app/maintenance_summary.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/maintenance/maintenance.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/docker_labels.dart';
import '../../ui/labels.dart';
import '../../ui/maintenance_labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/guest_icon.dart';
import '../../ui/widgets/status.dart';
import '../session/session_gate.dart';
import 'access_setup.dart';
import 'guided_page.dart';
import 'restart_flow.dart';

/// Status filters of the list.
enum SystemFilter {
  all,
  updates,
  security,
  restart,
  problems,
  outdated,
  docker;

  bool matches(SystemState s, DateTime now) => switch (this) {
    all => true,
    updates => s.updateCount + s.imageUpdates > 0 && s.status != MaintenanceStatus.stopped,
    security => s.securityCount > 0,
    restart => s.needsRestart || s.suggestsRestart,
    problems =>
      s.status == MaintenanceStatus.failed ||
          s.status == MaintenanceStatus.problem ||
          s.status == MaintenanceStatus.working,
    outdated => const {SupportPhase.ended, SupportPhase.endingSoon}.contains(s.support(now)),
    docker => s.hasDocker,
  };
}

/// The half "Updates" of the main view "Maintenance": what is due, the
/// systems, and further areas. Shows remembered results; systems are asked only when the user starts a
/// check.
class MaintenancePage extends ConsumerStatefulWidget {
  const MaintenancePage({super.key});

  @override
  ConsumerState<MaintenancePage> createState() => _MaintenancePageState();
}

class _MaintenancePageState extends ConsumerState<MaintenancePage> {
  /// Longer lists start with what needs attention, so the areas below stay
  /// within reach.
  static const _short = 6;

  SystemFilter _filter = SystemFilter.all;
  SystemKind? _kind;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    ref.watch(openJobsProvider);
    return SessionGate(
      proxmox: false,
      child: Consumer(
        builder: (context, ref, _) => AsyncView(
          value: ref.watch(maintenanceSummaryProvider),
          onRetry: () => ref.invalidate(overviewProvider),
          builder: (context, summary, banner) => _content(context, summary, banner),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, MaintenanceSummary summary, Widget? banner) {
    final l = context.l10n;
    final now = DateTime.now();
    final kinds = {for (final s in summary.systems) s.target.kind};
    final kind = kinds.contains(_kind) ? _kind : null;
    final matching = [
      for (final s in summary.systems)
        if ((kind == null || s.target.kind == kind) && _filter.matches(s, now)) s,
    ]..sort(compareSystems);
    final urgent = matching.where((s) => s.needsAttention || s.openJob != null).length;
    final cut = !_all && _filter == SystemFilter.all && kind == null && matching.length > _short + 2;
    final shown = cut ? matching.take(urgent > _short ? urgent : _short).toList() : matching;
    return PageList(
      storageKey: 'maintenance',
      onRefresh: () => refreshProvider(ref, overviewProvider.future),
      children: [
        ?banner,
        if (summary.systems.isEmpty)
          Card(
            child: EmptyHint(icon: LucideIcons.wrench, text: l.saSystemsEmpty),
          )
        else
          _SummaryCard(summary: summary),
        for (final node in {
          for (final s in summary.systems)
            if (s.needsSetup) s.target.node!,
        }) ...[
          const SizedBox(height: 10),
          ListCard(
            children: [
              NavRow(
                icon: LucideIcons.keyRound,
                title: l.accNodeRow(node),
                subtitle: l.accNodeRowHint(summary.systems.where((s) => s.needsSetup && s.target.node == node).length),
                onTap: () => unawaited(setUpAccess(context, ref, MaintenanceTarget.node(node))),
              ),
            ],
          ),
        ],
        if (summary.systems.isNotEmpty) ...[
          SectionHeading(
            l.mntSystems,
            dense: true,
            trailing: kinds.length < 2
                ? null
                : PopupMenuButton<SystemKind?>(
                    tooltip: l.mntFilterKind,
                    style: IconButton.styleFrom(visualDensity: VisualDensity.compact),
                    icon: Icon(LucideIcons.listFilter, color: kind == null ? null : context.theme.colorScheme.primary),
                    initialValue: kind,
                    // `null` counts as a dismissed menu, so "all" has its own
                    // entry with a tap handler.
                    onSelected: (k) => setState(() => _kind = k),
                    itemBuilder: (_) => [
                      PopupMenuItem(onTap: () => setState(() => _kind = null), child: Text(l.mntFilterAll)),
                      for (final k in SystemKind.values)
                        if (kinds.contains(k)) PopupMenuItem(value: k, child: Text(context.systemKindLabel(k))),
                    ],
                  ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in SystemFilter.values)
                  if (f == SystemFilter.all || f == _filter || summary.systems.any((s) => f.matches(s, now)))
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(_filterLabel(context, f)),
                        selected: _filter == f,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          if (matching.isEmpty)
            Card(
              child: EmptyHint(icon: LucideIcons.circleCheck, text: l.mntFilterEmpty),
            )
          else
            ListCard(
              children: [
                for (final s in shown) SystemRow(state: s, offerRestart: _filter == SystemFilter.restart),
                if (shown.length < matching.length)
                  TextButton(
                    onPressed: () => setState(() => _all = true),
                    child: Text(l.mntShowAllPackages(matching.length)),
                  ),
              ],
            ),
        ],
        SectionHeading(l.mntMore),
        _Areas(summary: summary),
      ],
    );
  }
}

/// Entrances to everything that is not an update of one system. Tells what
/// is known already and asks nothing.
class _Areas extends ConsumerWidget {
  const _Areas({required this.summary});
  final MaintenanceSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final ended = summary.unsupportedReleases(DateTime.now());
    final last = ref.watch(maintenanceViewProvider.select((r) => r.jobs.firstOrNull));
    final docker = summary.withDocker.length;
    final proxmox = !ref.watch(noServerProvider);
    return ListCard(
      children: [
        NavRow(
          icon: dockerIcon,
          title: 'Docker',
          subtitle: docker == 0
              ? l.dkAreaHint
              : [l.dkSystems(docker), if (summary.imageUpdates > 0) l.dkImageUpdates(summary.imageUpdates)].join(' · '),
          onTap: () => context.go(Routes.docker),
        ),
        NavRow(
          icon: LucideIcons.circleArrowUp,
          title: l.mntUpgrades,
          subtitle: ended > 0
              ? l.mntUpgradesEnded(ended)
              : summary.upgradable > 0
              ? l.mntUpgradesReady(summary.upgradable)
              : l.mntUpgradesHint,
          trailing: ended > 0 ? StatusDot(color: context.colors.danger) : null,
          onTap: () => context.go(Routes.upgrades),
        ),
        if (proxmox)
          NavRow(
            icon: LucideIcons.shieldCheck,
            title: l.mntCertificates,
            subtitle: l.mntCertificatesHint,
            onTap: () => context.go(Routes.nodeCertificates),
          ),
        if (proxmox)
          NavRow(
            icon: LucideIcons.box,
            title: l.mntTemplates,
            subtitle: l.mntTemplatesHint,
            onTap: () => context.go(Routes.templates),
          ),
        NavRow(
          icon: LucideIcons.history,
          title: l.mntHistory,
          subtitle: last == null ? l.mntHistoryEmpty : '${last.targetName} · ${context.when(last.startedAt)}',
          onTap: () => context.go(Routes.updateHistory),
        ),
      ],
    );
  }
}

String _filterLabel(BuildContext context, SystemFilter f) => switch (f) {
  SystemFilter.all => context.l10n.mntFilterAll,
  SystemFilter.updates => context.l10n.mntFilterUpdates,
  SystemFilter.security => context.l10n.mntSecurity,
  SystemFilter.restart => context.l10n.mntFilterRestart,
  SystemFilter.problems => context.l10n.mntFilterProblems,
  SystemFilter.outdated => context.l10n.mntFilterOutdated,
  SystemFilter.docker => 'Docker',
};

/// "3 systems with updates · 1 restart needed".
String maintenanceHeadline(BuildContext context, MaintenanceSummary s) {
  final parts = _maintenanceParts(context, s);
  if (parts.isNotEmpty) return parts.join(' · ');
  return s.checked == 0 ? context.l10n.mntSumNone : context.l10n.mntSumOk;
}

List<String> _maintenanceParts(BuildContext context, MaintenanceSummary s) {
  final l = context.l10n;
  return [
    if (s.count(MaintenanceStatus.working) case final n when n > 0) l.mntSumRunning(n),
    if (s.count(MaintenanceStatus.failed) case final n when n > 0) l.mntSumFailed(n),
    if (s.withUpdates > 0) l.mntSumUpdates(s.withUpdates),
    if (s.withSecurity > 0) l.mntSumSecurity(s.withSecurity),
    if (s.imageUpdates > 0) l.dkImageUpdates(s.imageUpdates),
    if (s.restarts > 0) l.mntSumRestart(s.restarts),
  ];
}

/// What is due across all systems, and the two actions for all of them.
class _SummaryCard extends ConsumerWidget {
  const _SummaryCard({required this.summary});
  final MaintenanceSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final batch = ref.watch(maintenanceProvider.select((a) => a.batch));
    final checkable = [
      for (final s in summary.systems)
        if (s.known == null && s.openJob == null) s.target,
    ];
    final due = summary.attention;
    final several = summary.systems.where(canUpdateInOrder).length > 1;
    final parts = _maintenanceParts(context, summary);
    final last = summary.lastCheck;
    final (icon, color) = due > 0
        ? (LucideIcons.wrench, summary.count(MaintenanceStatus.failed) > 0 ? c.danger : c.warning)
        : summary.checked == 0
        ? (LucideIcons.packageSearch, c.textMuted)
        : (LucideIcons.circleCheck, c.success);
    final check = FilledButton.tonalIcon(
      onPressed: checkable.isEmpty ? null : () => unawaited(ref.read(maintenanceProvider.notifier).checkAll(checkable)),
      icon: const Icon(LucideIcons.refreshCw, size: 18),
      label: Text(l.mntCheckAll(checkable.length)),
    );
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 26, color: color),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      due > 0
                          ? l.mntAttention(due)
                          : summary.checked == 0
                          ? l.mntSumNone
                          : l.mntSumOk,
                      style: context.text.titleMedium,
                    ),
                    if (parts.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(parts.join(' · '), style: context.text.bodyMedium),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      [
                        l.mntSumChecked(summary.checked, summary.systems.length),
                        if (last != null) l.mntCheckedAt(context.when(last)),
                      ].join(' · '),
                      style: context.text.bodySmall?.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (batch != null) ...[
            LinearProgressIndicator(
              value: batch.total == 0 ? null : batch.done / batch.total,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(child: Text(l.mntCheckingAll(batch.done, batch.total), style: context.text.bodyMedium)),
                TextButton(
                  onPressed: batch.cancelled ? null : () => ref.read(maintenanceProvider.notifier).cancelBatch(),
                  child: Text(l.cancel),
                ),
              ],
            ),
          ] else
            check,
          if (several) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => unawaited(
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const GuidedMaintenancePage())),
              ),
              icon: const Icon(LucideIcons.listOrdered, size: 18),
              label: Text(l.mntGuided),
            ),
          ],
        ],
      ),
    );
  }
}

/// One system in the overview.
class SystemRow extends ConsumerWidget {
  const SystemRow({super.key, required this.state, this.offerRestart = false});
  final SystemState state;

  /// Restart button even next to outstanding updates.
  final bool offerRestart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = state;
    final now = DateTime.now();
    final checking = ref.watch(maintenanceProvider.select((a) => a.isBusy(s.target.key)));
    final guest = guestOf(s.target, ref.watch(overviewProvider).value?.value);
    final support = s.support(now);
    final failure = s.failure;
    final subtitle = [
      context.systemCode(s.target),
      if (failure != null && failure.problem != null && failure.problem != AccessProblem.guestStopped)
        describeAccessProblem(l, failure.problem!).title
      else if (s.known != null && s.known != AccessProblem.guestStopped && !s.needsSetup)
        describeAccessProblem(l, s.known!).title
      else if (s.report != null)
        context.when(s.report!.checkedAt),
      if (s.securityCount > 0) l.mntSecurityCount(s.securityCount),
      if (s.imageUpdates > 0 && s.updateCount > 0) l.dkImageUpdates(s.imageUpdates),
      if (s.needsRestart) l.mntStatusRestart,
      if (s.suggestsRestart) l.mntRestartRecommended,
      if (support == SupportPhase.ended) l.mntSupportEndedShort,
      if (support == SupportPhase.endingSoon) l.mntSupportEndingShort,
    ].join(' · ');
    return NavRow(
      leading: guest != null ? GuestIcon(guest) : Icon(systemIcon(s.target.kind), size: 23),
      title: s.target.name,
      subtitle: subtitle,
      trailing: checking
          ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.2))
          : s.openJob == null &&
                (s.status == MaintenanceStatus.restart || (offerRestart && s.status != MaintenanceStatus.stopped))
          ? RestartButton(target: s.target, compact: true)
          : Pill(label: context.systemStatusLabel(s), tone: context.systemStatusTone(s)),
      onTap: () => context.go(Routes.maintenanceOf(s.target.key)),
    );
  }
}

/// Compact entry on node and instance pages.
class MaintenanceRow extends ConsumerWidget {
  const MaintenanceRow({super.key, required this.target, required this.onTap});
  final MaintenanceTarget target;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(systemStateProvider(target));
    final report = s.report;
    final row = NavRow(
      icon: LucideIcons.packagePlus,
      title: l.mntUpdates,
      subtitle: report != null && s.status != MaintenanceStatus.stopped
          ? [
              l.mntCheckedAt(context.when(report.checkedAt)),
              if (s.securityCount > 0) l.mntSecurityCount(s.securityCount),
              if (s.support(DateTime.now()) == SupportPhase.ended) l.mntSupportEndedShort,
            ].join(' · ')
          : null,
      trailing: Pill(
        label: context.systemStatusLabel(s, packagesOnly: true),
        tone: context.systemStatusTone(s, packagesOnly: true),
      ),
      onTap: onTap,
    );
    if (!s.needsRestart || s.openJob != null || s.status == MaintenanceStatus.stopped) return row;
    return Column(
      children: [
        row,
        const Divider(indent: 14, endIndent: 14),
        NavRow(
          icon: LucideIcons.rotateCw,
          title: l.mntRestartNeeded,
          subtitle: context.restartReason(s.reboot),
          trailing: RestartButton(target: target, compact: true),
          showChevron: false,
        ),
      ],
    );
  }
}
