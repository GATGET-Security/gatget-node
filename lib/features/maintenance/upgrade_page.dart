import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/data_providers.dart';
import '../../app/maintenance_providers.dart';
import '../../app/maintenance_summary.dart';
import '../../app/providers.dart';
import '../../app/upgrade_providers.dart';
import '../../core/maintenance/maintenance.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/backups/backup_overview.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/maintenance_labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/status.dart';
import '../instances/power_actions.dart';
import '../manage/confirm_sheet.dart';
import '../manage/snapshots_page.dart';
import '../provisioning/form_widgets.dart';
import '../session/session_gate.dart';
import '../tasks/task_runner.dart';
import '../terminal/console_guide.dart';
import 'console_flow.dart';
import 'install_flow.dart';
import 'system_page.dart' show osName;

/// Guided release upgrade of a guest or SSH host.
Future<void> openUpgradePage(BuildContext context, MaintenanceTarget target) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => UpgradePage(target: target)));

/// Checks before a Proxmox VE major upgrade.
Future<void> openNodeReadinessPage(BuildContext context, MaintenanceTarget target) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => NodeReadinessPage(target: target)));

/// Belongs to the server it was opened on; after a switch it shows nothing.
class _ServerBound extends ConsumerStatefulWidget {
  const _ServerBound({required this.title, required this.builder});
  final String title;
  final WidgetBuilder builder;

  @override
  ConsumerState<_ServerBound> createState() => _ServerBoundState();
}

class _ServerBoundState extends ConsumerState<_ServerBound> {
  late final String? _server = ref.read(activeServerProvider)?.id;

  @override
  Widget build(BuildContext context) {
    final same = ref.watch(activeServerProvider.select((s) => s?.id)) == _server;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: same
          ? SessionGate(child: Builder(builder: widget.builder))
          : Center(
              child: EmptyHint(icon: LucideIcons.serverOff, text: context.l10n.mntJobOtherServer),
            ),
    );
  }
}

class UpgradePage extends ConsumerStatefulWidget {
  const UpgradePage({super.key, required this.target});
  final MaintenanceTarget target;

  @override
  ConsumerState<UpgradePage> createState() => _UpgradePageState();
}

class _UpgradePageState extends ConsumerState<UpgradePage> {
  /// Fixed when the page opens: after the upgrade the system itself would
  /// already point to the next release.
  late final UpgradePath? _path = switch (ref.read(maintenanceViewProvider).reports[widget.target.key]) {
    final r? => nextUpgrade(r.os),
    null => null,
  };

  /// The user confirmed and is working through the steps.
  bool _guiding = false;

  MaintenanceTarget get _target => widget.target;
  UpgradeKey get _key => (target: _target, path: _path!);

  void _recheck() => ref
    ..invalidate(backupOverviewProvider)
    ..invalidate(upgradeAssessmentProvider(_key));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final path = _path;
    return _ServerBound(
      title: _target.name,
      builder: (context) {
        if (path == null) {
          return Center(
            child: EmptyHint(icon: LucideIcons.circleCheck, text: l.mntUpgradeNone),
          );
        }
        final data = ref.watch(upgradeAssessmentProvider(_key));
        final a = data.value;
        return PageList(
          onRefresh: () async {
            _recheck();
            await refreshProvider(ref, upgradeAssessmentProvider(_key).future);
          },
          children: [
            _ReleaseCard(path: path, target: _target),
            const SizedBox(height: 14),
            if (data.isLoading && a == null)
              SectionCard(child: LoadingPanel(message: l.mntUpgradeChecking))
            else if (a == null)
              Card(
                child: ErrorPanel(
                  error: data.error!,
                  onRetry: () async {
                    // May ask for a password, which the assistant cannot.
                    await checkSystem(context, ref, _target, refresh: false);
                    if (mounted) _recheck();
                  },
                ),
              )
            else
              ..._content(context, a, loading: data.isLoading),
          ],
        );
      },
    );
  }

  List<Widget> _content(BuildContext context, UpgradeAssessment a, {required bool loading}) {
    final l = context.l10n;
    switch (a.progress) {
      case UpgradeProgress.finished:
        return [_FinishedCard(assessment: a, target: _target)];
      case UpgradeProgress.unfinished:
        return [
          FormNotice(text: l.mntUpgradeUnfinished, warning: true),
          _StepsCard(target: _target, assessment: a, loading: loading, onCheck: _recheck),
          const SizedBox(height: 14),
          _RecoveryCard(target: _target),
        ];
      case UpgradeProgress.notStarted:
        if (_guiding) {
          return [
            _StepsCard(target: _target, assessment: a, loading: loading, onCheck: _recheck),
            const SizedBox(height: 14),
            _RecoveryCard(target: _target),
          ];
        }
        return [
          _ChecksCard(readiness: a.readiness, loading: loading, onRecheck: _recheck),
          if (_target.isGuest) ...[
            const SizedBox(height: 14),
            _SafetyCard(target: _target, assessment: a, onChanged: _recheck),
          ],
          const SizedBox(height: 14),
          _ImpactCard(target: _target),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: a.readiness.blocked || loading ? null : () => unawaited(_confirm(context, a)),
            icon: const Icon(LucideIcons.circleArrowUp, size: 20),
            label: Text(l.mntUpgradeStart),
          ),
          if (a.readiness.blocked)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                l.mntUpgradeBlocked,
                textAlign: TextAlign.center,
                style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
              ),
            ),
        ];
    }
  }

  Future<void> _confirm(BuildContext context, UpgradeAssessment a) async {
    final l = context.l10n;
    final serverId = activeServerId(ref);
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.circleArrowUp,
      title: l.mntUpgradeConfirmTitle(_target.name, osName(a.path.id), a.path.to),
      body: l.mntUpgradeConfirmBody,
      target: [context.systemCode(_target), ?ref.read(activeServerProvider)?.name].join(' · '),
      bullets: [for (final w in a.readiness.at(CheckLevel.warning)) _checkText(context, w).title],
      typeToConfirm: '${_target.vmid ?? a.path.to}',
      confirmLabel: l.mntUpgradeStart,
      destructive: true,
    );
    if (!ok || !mounted || serverId != activeServerId(ref)) return;
    setState(() => _guiding = true);
  }
}

class _ReleaseCard extends StatelessWidget {
  const _ReleaseCard({required this.path, required this.target});
  final UpgradePath path;
  final MaintenanceTarget target;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final now = DateTime.now();
    final from = context.supportLabel(OsRelease(id: path.id, version: path.from), now);
    final to = context.supportLabel(OsRelease(id: path.id, version: path.to), now);
    Widget release(String version, ({String text, PillTone tone})? support) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${osName(path.id)} $version', style: context.text.titleMedium),
          if (support != null)
            Text(support.text, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
        ],
      ),
    );
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              release(path.from, from),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Icon(LucideIcons.arrowRight, size: 20),
              ),
              release(path.to, to),
            ],
          ),
          const SizedBox(height: 12),
          Text(l.mntUpgradeIntro, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
        ],
      ),
    );
  }
}

/// Every check with its outcome; passed ones are folded away.
class _ChecksCard extends StatelessWidget {
  const _ChecksCard({required this.readiness, required this.loading, required this.onRecheck});
  final UpgradeReadiness readiness;
  final bool loading;
  final VoidCallback onRecheck;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final blockers = readiness.at(CheckLevel.blocker).toList();
    final warnings = readiness.at(CheckLevel.warning).toList();
    final infos = readiness.at(CheckLevel.info).toList();
    final passed = readiness.at(CheckLevel.ok).toList();
    Widget row(UpgradeCheck check, IconData icon, Color color) {
      final text = _checkText(context, check);
      return NavRow(
        leading: Icon(icon, size: 21, color: color),
        title: text.title,
        subtitle: text.hint,
        showChevron: false,
      );
    }

    return ListCard(
      title: blockers.isNotEmpty
          ? l.mntChecksBlocked(blockers.length)
          : warnings.isNotEmpty
          ? l.mntChecksWarnings(warnings.length)
          : l.mntChecksPassed,
      icon: blockers.isNotEmpty
          ? LucideIcons.octagonX
          : warnings.isNotEmpty
          ? LucideIcons.triangleAlert
          : LucideIcons.circleCheck,
      trailing: loading
          ? const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.2)),
            )
          : IconButton(
              tooltip: l.mntCheckAgain,
              icon: const Icon(LucideIcons.refreshCw, size: 18),
              onPressed: onRecheck,
            ),
      children: [
        for (final k in blockers) row(k, LucideIcons.octagonX, c.danger),
        for (final k in warnings) row(k, LucideIcons.triangleAlert, c.warning),
        for (final k in infos) row(k, LucideIcons.info, c.textMuted),
        if (passed.isNotEmpty)
          Theme(
            data: context.theme.copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 14),
              leading: Icon(LucideIcons.circleCheck, size: 21, color: c.success),
              title: Text(l.mntChecksOk(passed.length), style: context.text.bodyLarge),
              children: [for (final k in passed) row(k, LucideIcons.check, c.success)],
            ),
          ),
      ],
    );
  }
}

({String title, String? hint}) _checkText(BuildContext context, UpgradeCheck c) {
  final l = context.l10n;
  final f = context.fmt;
  final ok = c.level == CheckLevel.ok;
  final items = c.items.take(12).join(', ');
  String? none(String hint) => ok ? null : hint;
  return switch (c.kind) {
    UpgradeCheckKind.systemKnown => (title: l.mntCkSystem, hint: ok ? items : l.mntCkSystemBad),
    UpgradeCheckKind.root => (title: l.mntCkRoot, hint: none(l.mntProblemNotRootHint)),
    UpgradeCheckKind.busy => (title: l.mntCkBusy, hint: l.mntBusy(items)),
    UpgradeCheckKind.pendingUpdates => (
      title: ok ? l.mntCkUpToDate : l.mntCkPending(c.value ?? 0),
      hint: none(l.mntCkPendingHint),
    ),
    UpgradeCheckKind.brokenPackages => (
      title: ok ? l.mntCkNoBroken : l.mntBrokenPackages,
      hint: none(l.mntBrokenPackagesHint),
    ),
    UpgradeCheckKind.heldPackages => (
      title: ok ? l.mntCkNoHeld : l.mntCkHeld(c.items.length),
      hint: none('$items\n${l.mntCkHeldHint}'),
    ),
    UpgradeCheckKind.rebootPending => (title: l.mntRestartNeeded, hint: l.mntCkRebootHint),
    UpgradeCheckKind.rootSpace => (
      title: l.mntCkSpace,
      hint: c.value == null ? l.mntCkSpaceUnknown : l.mntCkSpaceValue(f.bytes(c.value!), f.bytes(c.limit ?? 0)),
    ),
    UpgradeCheckKind.bootSpace => (
      title: l.mntCkBootSpace,
      hint: l.mntCkSpaceValue(f.bytes(c.value ?? 0), f.bytes(c.limit ?? 0)),
    ),
    UpgradeCheckKind.sources => (
      title: l.mntCkSources,
      hint: ok
          ? null
          : c.items.isEmpty
          ? l.mntCkSourcesNone
          : l.mntCkSourcesMixed(items),
    ),
    UpgradeCheckKind.thirdPartySources => (
      title: ok ? l.mntCkNoThirdParty : l.mntCkThirdParty(c.items.length),
      hint: none('$items\n${l.mntCkThirdPartyHint}'),
    ),
    UpgradeCheckKind.backports => (title: l.mntCkBackports, hint: l.mntCkBackportsHint),
    UpgradeCheckKind.foreignPackages => (title: l.mntCkForeign(c.items.length), hint: '$items\n${l.mntCkForeignHint}'),
    UpgradeCheckKind.services => (title: l.mntCkServices, hint: '$items\n${l.mntCkServicesHint}'),
    UpgradeCheckKind.failedUnits => (title: l.mntCkFailedUnits(c.items.length), hint: items),
    UpgradeCheckKind.containerSupport => (
      title: l.mntCkContainer,
      hint: switch (c.level) {
        CheckLevel.ok => null,
        CheckLevel.blocker => l.mntCkContainerBad(items),
        _ => l.mntCkContainerUnknown,
      },
    ),
    UpgradeCheckKind.nesting => (title: l.mntCkNesting, hint: none(l.mntCkNestingHint)),
    UpgradeCheckKind.backup => (title: l.mntCkBackup, hint: none(l.mntCkBackupHint)),
    UpgradeCheckKind.backupVerified => (
      title: switch (c.level) {
        CheckLevel.ok => l.mntCkVerified,
        CheckLevel.blocker => l.mntCkVerifyFailed,
        _ => l.mntCkNotVerified,
      },
      hint: ok ? null : l.mntCkNotVerifiedHint,
    ),
    UpgradeCheckKind.excludedVolumes => (title: l.mntCkExcluded, hint: '$items\n${l.mntCkExcludedHint}'),
  };
}

/// Backup (required) and snapshot (optional) before the upgrade.
class _SafetyCard extends ConsumerWidget {
  const _SafetyCard({required this.target, required this.assessment, required this.onChanged});
  final MaintenanceTarget target;
  final UpgradeAssessment assessment;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final guest = guestOf(target, ref.watch(overviewProvider).value?.value);
    if (guest == null) return const SizedBox.shrink();
    final backup = assessment.backup;
    final latest = backup?.latest;
    final recent = backup?.isRecent(DateTime.now()) ?? false;
    final busy = ref.watch(pendingActionsProvider).containsKey(guest.vmid);
    final canSnapshot = hasPrivileges(ref, '/vms/${guest.vmid}', [Privilege.vmSnapshot]);
    return SectionCard(
      title: l.mntSafety,
      icon: LucideIcons.archive,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            backup?.lastRunFailed ?? false
                ? l.mntBackupLastFailed
                : latest == null
                ? l.mntBackupNone
                : l.mntBackupRecent(context.when(latest)),
            style: context.text.bodyMedium,
          ),
          if (backup != null && !backup.complete) ...[
            const SizedBox(height: 6),
            Text(l.backupIncompleteNote, style: context.text.bodySmall),
          ],
          if (assessment.backupSpace != SpaceWarning.none) ...[
            const SizedBox(height: 6),
            Text(l.mntBackupSpace, style: context.text.bodySmall?.copyWith(color: context.colors.warning)),
          ],
          const SizedBox(height: 12),
          if (recent)
            OutlinedButton.icon(
              onPressed: busy ? null : () => unawaited(_backup(context, ref, guest)),
              icon: const Icon(LucideIcons.archive, size: 18),
              label: Text(l.createBackup),
            )
          else
            FilledButton.icon(
              onPressed: busy ? null : () => unawaited(_backup(context, ref, guest)),
              icon: const Icon(LucideIcons.archive, size: 18),
              label: Text(l.createBackup),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: busy || !canSnapshot ? null : () => unawaited(takeSnapshot(context, ref, guest)),
            icon: const Icon(LucideIcons.camera, size: 18),
            label: Text(l.takeSnapshot),
          ),
          const SizedBox(height: 10),
          Text(l.mntSnapshotNote, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
        ],
      ),
    );
  }

  Future<void> _backup(BuildContext context, WidgetRef ref, Guest guest) async {
    await showBackupSheet(context, ref, guest);
    // Whatever happened: the checks decide by the archives that exist.
    if (context.mounted) onChanged();
  }
}

class _ImpactCard extends StatelessWidget {
  const _ImpactCard({required this.target});
  final MaintenanceTarget target;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final points = [
      l.mntImpactDuration,
      l.mntImpactServices,
      if (target.kind == SystemKind.lxc) l.mntImpactLxc else l.mntImpactVm,
      l.mntImpactQuestions,
      l.mntImpactNoWayBack,
    ];
    return SectionCard(
      title: l.mntImpact,
      icon: LucideIcons.info,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final p in points)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  '),
                  Expanded(child: Text(p, style: context.text.bodyMedium)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

String _stepTitle(BuildContext context, UpgradeStepKind k) => switch (k) {
  UpgradeStepKind.saveSources => context.l10n.mntStepSaveSources,
  UpgradeStepKind.switchSources => context.l10n.mntStepSwitchSources,
  UpgradeStepKind.refresh => context.l10n.mntStepRefresh,
  UpgradeStepKind.minimalUpgrade => context.l10n.mntStepMinimal,
  UpgradeStepKind.fullUpgrade => context.l10n.mntStepFull,
  UpgradeStepKind.installUpgrader => context.l10n.mntStepInstallUpgrader,
  UpgradeStepKind.releaseUpgrade => context.l10n.mntStepRelease,
};

/// The commands, run by the user in the system's console.
class _StepsCard extends ConsumerWidget {
  const _StepsCard({required this.target, required this.assessment, required this.loading, required this.onCheck});
  final MaintenanceTarget target;
  final UpgradeAssessment assessment;
  final bool loading;
  final VoidCallback onCheck;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final console = consoleOf(ref, target);
    final facts = assessment.facts;
    // The container console keeps running without the phone; an SSH shell
    // does not, unless a terminal multiplexer holds it.
    final keepsRunning = console?.startsWith('guest:') ?? false;
    final hold = keepsRunning
        ? null
        : switch (facts.multiplexer) {
            'tmux' => 'tmux new-session -A -s upgrade',
            'screen' => 'screen -D -R upgrade',
            _ => 'apt-get install tmux && tmux new-session -A -s upgrade',
          };
    final steps = [
      if (hold != null) GuideStep(title: l.mntStepHold, command: hold, hint: l.mntStepHoldHint),
      for (final s in upgradeSteps(assessment.path, releaseUpgrader: facts.releaseUpgrader))
        GuideStep(title: _stepTitle(context, s.kind), command: s.command),
    ];
    return SectionCard(
      title: l.mntSteps,
      icon: LucideIcons.listChecks,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            keepsRunning ? l.mntStepsConsoleHint : l.mntStepsSshHint,
            style: context.text.bodyMedium?.copyWith(color: c.textMuted),
          ),
          for (final (i, s) in steps.indexed) ...[
            const SizedBox(height: 14),
            Text('${i + 1}. ${s.title}', style: context.text.labelLarge),
            const SizedBox(height: 6),
            CommandText(s.command),
          ],
          const SizedBox(height: 16),
          if (console == null)
            FormNotice(text: l.mntNoConsole, warning: true)
          else
            FilledButton.icon(
              onPressed: () =>
                  openGuide(context, ref, target: target, console: console, title: l.mntSteps, steps: steps),
              icon: const Icon(LucideIcons.squareTerminal, size: 20),
              label: Text(l.mntOpenConsole),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: loading ? null : onCheck,
            icon: const Icon(LucideIcons.clipboardCheck, size: 18),
            label: Text(l.mntUpgradeVerify),
          ),
        ],
      ),
    );
  }
}

class _FinishedCard extends ConsumerWidget {
  const _FinishedCard({required this.assessment, required this.target});
  final UpgradeAssessment assessment;
  final MaintenanceTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final guest = guestOf(target, ref.watch(overviewProvider).value?.value);
    final facts = assessment.facts;
    return SectionCard(
      title: l.mntUpgradeDone(facts.os.displayName),
      icon: LucideIcons.circleCheck,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.mntUpgradeDoneHint, style: context.text.bodyMedium),
          if (facts.failedUnits.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              '${l.mntCkFailedUnits(facts.failedUnits.length)}: ${facts.failedUnits.join(', ')}',
              style: context.text.bodyMedium?.copyWith(color: context.colors.warning),
            ),
          ],
          if (guest != null) ...[
            const SizedBox(height: 14),
            FilledButton.tonalIcon(
              onPressed: () => unawaited(confirmAndRunPowerAction(context, ref, guest, PowerAction.reboot)),
              icon: const Icon(LucideIcons.rotateCw, size: 18),
              label: Text(l.actionReboot),
            ),
          ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () {
              unawaited(checkSystem(context, ref, target));
              Navigator.of(context).pop();
            },
            icon: const Icon(LucideIcons.refreshCw, size: 18),
            label: Text(l.mntCheck),
          ),
        ],
      ),
    );
  }
}

class _RecoveryCard extends StatelessWidget {
  const _RecoveryCard({required this.target});
  final MaintenanceTarget target;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SectionCard(
      title: l.mntRecovery,
      icon: LucideIcons.lifeBuoy,
      child: Text(target.isGuest ? l.mntRecoveryGuest : l.mntRecoverySsh, style: context.text.bodyMedium),
    );
  }
}

// -----------------------------------------------------------------------------
// Proxmox VE itself
// -----------------------------------------------------------------------------

/// Preparation of a Proxmox VE major upgrade: runs the official checklist
/// and explains the way. The upgrade itself is not offered.
class NodeReadinessPage extends ConsumerWidget {
  const NodeReadinessPage({super.key, required this.target});
  final MaintenanceTarget target;

  static String? _guide(String? version) => switch (version?.split('.').first) {
    '7' => 'https://pve.proxmox.com/wiki/Upgrade_from_7_to_8',
    '8' => 'https://pve.proxmox.com/wiki/Upgrade_from_8_to_9',
    _ => null,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return _ServerBound(
      title: l.mntPveReadiness,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final c = context.colors;
          final data = ref.watch(proxmoxChecklistProvider(target));
          final list = data.value;
          if (list == null) {
            return data.hasError && !data.isLoading
                ? Center(
                    child: SingleChildScrollView(
                      child: ErrorPanel(
                        error: data.error!,
                        onRetry: () async {
                          await checkSystem(context, ref, target, refresh: false);
                          ref.invalidate(proxmoxChecklistProvider(target));
                        },
                      ),
                    ),
                  )
                : Center(child: LoadingPanel(message: l.mntPveChecking));
          }
          final version = RegExp(r'\d+(\.\d+)*').stringMatch(list.pveVersion ?? '');
          final support = context.supportLabel(OsRelease(id: 'proxmox', version: version), DateTime.now());
          final guide = _guide(version);
          final backups = ref.watch(backupOverviewProvider).value?.value;
          final guests = ref.watch(overviewProvider).value?.value.guests.where((g) => g.node == target.node).toList();
          final unsafe = backups == null || guests == null
              ? null
              : guestBackupStatuses(guests, backups, DateTime.now()).where((s) => s.latestArchive == null).length;
          List<ChecklistLine> of(ChecklistLevel level) => list.lines.where((e) => e.level == level).toList();
          final fails = of(ChecklistLevel.fail);
          final warns = of(ChecklistLevel.warn);
          final notices = of(ChecklistLevel.notice);
          final passed = of(ChecklistLevel.pass);
          Widget line(ChecklistLine e, IconData icon, Color color) => NavRow(
            leading: Icon(icon, size: 20, color: color),
            title: e.text,
            showChevron: false,
          );
          return PageList(
            onRefresh: () => refreshProvider(ref, proxmoxChecklistProvider(target).future),
            children: [
              ListCard(
                children: [
                  NavRow(
                    icon: LucideIcons.server,
                    title: 'Proxmox VE ${version ?? ''}',
                    subtitle: support?.text ?? l.mntSupportUnknown,
                    showChevron: false,
                  ),
                  if (unsafe != null)
                    NavRow(
                      icon: LucideIcons.archive,
                      title: unsafe == 0 ? l.mntPveAllBackedUp : l.mntPveNoBackup(unsafe),
                      showChevron: false,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (list.tool == null)
                FormNotice(text: l.mntPveNoTool)
              else ...[
                if (!list.finished) FormNotice(text: l.mntPveIncomplete, warning: true),
                ListCard(
                  title: l.mntPveResult(list.tool!),
                  icon: LucideIcons.clipboardCheck,
                  children: [
                    for (final e in fails) line(e, LucideIcons.octagonX, c.danger),
                    for (final e in warns) line(e, LucideIcons.triangleAlert, c.warning),
                    for (final e in notices) line(e, LucideIcons.info, c.textMuted),
                    if (passed.isNotEmpty)
                      Theme(
                        data: context.theme.copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                          leading: Icon(LucideIcons.circleCheck, size: 21, color: c.success),
                          title: Text(l.mntChecksOk(passed.length), style: context.text.bodyLarge),
                          children: [for (final e in passed) line(e, LucideIcons.check, c.success)],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                FormNotice(text: l.mntPveNotAutomated),
              ],
              if (guide != null)
                OutlinedButton.icon(
                  onPressed: () => unawaited(launchUrl(Uri.parse(guide), mode: LaunchMode.externalApplication)),
                  icon: const Icon(LucideIcons.externalLink, size: 18),
                  label: Text(l.mntPveGuide),
                ),
            ],
          );
        },
      ),
    );
  }
}
