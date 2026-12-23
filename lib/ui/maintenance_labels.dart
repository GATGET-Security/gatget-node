import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/maintenance_providers.dart' show NotStartedReason, ServerChangedException, UpdateNotStarted;
import '../app/maintenance_summary.dart';
import '../core/maintenance/maintenance.dart';
import '../data/maintenance/records.dart';
import '../data/maintenance/target.dart';
import '../l10n/generated/app_localizations.dart';
import 'context_ext.dart';
import 'labels.dart';
import 'widgets/status.dart';

/// Title and explanation of an [AccessProblem]. Says what is missing; the
/// app never installs or changes anything to fix it.
({String title, String hint}) describeAccessProblem(AppLocalizations l, AccessProblem p) => switch (p) {
  AccessProblem.nodeNotLinked => (title: l.mntProblemNotLinked, hint: l.mntProblemNotLinkedHint),
  AccessProblem.wrongMachine => (title: l.mntProblemWrongMachine, hint: l.mntProblemWrongMachineHint),
  AccessProblem.notRoot => (title: l.mntProblemNotRoot, hint: l.mntProblemNotRootHint),
  AccessProblem.guestStopped => (title: l.mntProblemStopped, hint: l.mntProblemStoppedHint),
  AccessProblem.guestMissing => (title: l.mntProblemMissing, hint: l.mntProblemMissingHint),
  AccessProblem.agentDisabled => (title: l.mntProblemAgentDisabled, hint: l.mntProblemAgentDisabledHint),
  AccessProblem.agentNotRunning => (title: l.mntProblemAgentNotRunning, hint: l.mntProblemAgentNotRunningHint),
  AccessProblem.agentForbidden => (title: l.mntProblemAgentForbidden, hint: l.mntProblemAgentForbiddenHint),
  AccessProblem.agentExecDisabled => (title: l.mntProblemAgentExec, hint: l.mntProblemAgentExecHint),
  AccessProblem.windows => (title: l.mntProblemWindows, hint: l.mntProblemWindowsHint),
  AccessProblem.noShell => (title: l.mntProblemNoShell, hint: l.mntProblemNoShellHint),
  AccessProblem.signInNeeded => (title: l.mntProblemSignIn, hint: l.mntProblemSignInHint),
};

String describeNotStarted(AppLocalizations l, NotStartedReason r) => switch (r) {
  NotStartedReason.serverChanged => l.serverChangedAbort,
  NotStartedReason.checkAgain => l.mntNotStartedCheckAgain,
  NotStartedReason.inProgress => l.mntNotStartedInProgress,
  NotStartedReason.wrongSystem => l.mntNotStartedWrongSystem,
  NotStartedReason.refused => l.mntNotStartedRefused,
};

/// Text for errors of the maintenance backend; `null` for other errors.
({String title, String hint})? describeMaintenanceError(AppLocalizations l, Object error) => switch (error) {
  MaintenanceException(:final problem) => describeAccessProblem(l, problem),
  UpdateNotStarted(:final reason) => (title: l.mntNotStarted, hint: describeNotStarted(l, reason)),
  ServerChangedException() => (title: l.mntNotStarted, hint: l.serverChangedAbort),
  // The answer broke off or came from something unexpected.
  FormatException() => (title: l.mntIncomplete, hint: l.mntIncompleteHint),
  _ => null,
};

extension MaintenanceLabels on BuildContext {
  String systemKindLabel(SystemKind k) => switch (k) {
    SystemKind.node => l10n.mntKindNode,
    SystemKind.lxc => 'LXC',
    SystemKind.qemu => 'VM',
    SystemKind.ssh => 'SSH',
  };

  /// "LXC 100 · pve", "Proxmox node", "SSH".
  String systemCode(MaintenanceTarget t) => switch (t.kind) {
    SystemKind.node => l10n.mntKindNode,
    SystemKind.lxc || SystemKind.qemu => '${systemKindLabel(t.kind)} ${t.vmid} · ${t.node}',
    SystemKind.ssh => l10n.mntKindSsh,
  };

  /// "4 updates", "2 image updates", "Up to date" … With [packagesOnly]
  /// without the containers, which have their own entry.
  String systemStatusLabel(SystemState s, {bool packagesOnly = false}) {
    final l = l10n;
    return switch (packagesOnly ? s.packageStatus : s.status) {
      MaintenanceStatus.working => s.openJob!.result == JobResult.running ? l.mntStatusRunning : l.mntStatusUnknownJob,
      MaintenanceStatus.failed => l.mntStatusFailed,
      MaintenanceStatus.updates when s.updateCount == 0 => l.dkImageUpdates(s.imageUpdates),
      MaintenanceStatus.updates => l.updatesCount(s.updateCount),
      MaintenanceStatus.restart => l.mntStatusRestart,
      MaintenanceStatus.problem => l.mntStatusProblem,
      MaintenanceStatus.notChecked => l.mntStatusNotChecked,
      MaintenanceStatus.upToDate => l.mntStatusUpToDate,
      MaintenanceStatus.unsupported => l.mntStatusUnsupported,
      MaintenanceStatus.stopped => l.stateStopped,
    };
  }

  PillTone systemStatusTone(SystemState s, {bool packagesOnly = false}) =>
      switch (packagesOnly ? s.packageStatus : s.status) {
        MaintenanceStatus.working => PillTone.info,
        MaintenanceStatus.failed => PillTone.danger,
        MaintenanceStatus.updates => s.securityCount > 0 ? PillTone.warning : PillTone.info,
        MaintenanceStatus.restart || MaintenanceStatus.problem => PillTone.warning,
        MaintenanceStatus.upToDate => PillTone.success,
        MaintenanceStatus.notChecked || MaintenanceStatus.unsupported || MaintenanceStatus.stopped => PillTone.neutral,
      };

  /// Whether a restart is needed: confirmed, recommended, not, or unknown.
  String restartText(RebootNeed r) => switch (r.advice) {
    RestartAdvice.required => l10n.mntRestartNeeded,
    RestartAdvice.recommended => l10n.mntRestartRecommended,
    RestartAdvice.none => l10n.mntRestartNotNeeded,
    RestartAdvice.unknown => l10n.mntRestartUnknown,
  };

  String? restartReason(RebootNeed r) => switch (r) {
    RebootNeed.flagged => l10n.mntRestartFlagged,
    RebootNeed.newerKernel => l10n.mntRestartKernel,
    RebootNeed.kernelListed => l10n.mntRestartKernelListed,
    RebootNeed.services => l10n.mntRestartServices,
    RebootNeed.none || RebootNeed.unknown => null,
  };

  String jobPhaseLabel(JobPhase p, {JobKind kind = JobKind.packages}) => switch (p) {
    JobPhase.starting => l10n.mntPhaseStarting,
    JobPhase.verifying => l10n.mntPhaseVerifying,
    JobPhase.downloading => l10n.mntPhaseDownloading,
    JobPhase.installing => kind.isDocker ? l10n.dkPhaseReplacing : l10n.mntPhaseInstalling,
    JobPhase.checking => l10n.mntPhaseChecking,
  };

  ({String title, String hint}) jobResult(JobResult r, {JobFailure? failure, JobKind kind = JobKind.packages}) {
    final l = l10n;
    final restore = kind == JobKind.dockerRestore;
    return switch (r) {
      JobResult.running when restore => (title: l.dkJobRestoring, hint: l.mntJobRunningHint),
      JobResult.succeeded when restore => (title: l.dkJobRestored, hint: l.dkJobRestoredHint),
      JobResult.succeeded when kind.isDocker => (title: l.dkJobUpdated, hint: l.dkJobUpdatedHint),
      JobResult.failed when kind.isDocker => (
        title: restore ? l.dkJobRestoreFailed : l.mntStatusFailed,
        hint: jobFailure(failure),
      ),
      JobResult.planChanged when kind.isDocker => (title: l.dkJobPlanChanged, hint: l.dkJobPlanChangedHint),
      JobResult.running => (title: l.mntJobRunning, hint: l.mntJobRunningHint),
      JobResult.succeeded => (title: l.mntJobSucceeded, hint: l.mntJobSucceededHint),
      JobResult.failed => (title: l.mntJobFailed, hint: jobFailure(failure)),
      JobResult.planChanged => (title: l.mntJobPlanChanged, hint: l.mntJobPlanChangedHint),
      JobResult.wrongSystem => (title: l.mntJobWrongSystem, hint: l.mntJobWrongSystemHint),
      JobResult.interrupted => (title: l.mntJobInterrupted, hint: l.mntJobInterruptedHint),
      JobResult.notStarted => (title: l.mntJobNotStarted, hint: l.mntJobNotStartedHint),
      JobResult.lost => (title: l.mntJobLost, hint: l.mntJobLostHint),
      JobResult.unknown => (title: l.mntJobUnknown, hint: l.mntJobUnknownHint),
    };
  }

  String jobFailure(JobFailure? f) => switch (f) {
    JobFailure.locked => l10n.mntFailLocked,
    JobFailure.noSpace => l10n.mntFailNoSpace,
    JobFailure.network => l10n.mntFailNetwork,
    JobFailure.interruptedBefore => l10n.mntFailInterruptedBefore,
    JobFailure.imagePull => l10n.dkFailPull,
    JobFailure.recreate => l10n.dkFailRecreate,
    JobFailure.undone => l10n.dkFailUndone,
    JobFailure.unhealthy => l10n.dkFailUnhealthy,
    JobFailure.daemon => l10n.dkFailDaemon,
    JobFailure.package || null => l10n.mntFailPackage,
  };

  /// "8 packages", "immich · 2 containers".
  String? jobExtent(UpdateJob j) => j.kind.isDocker
      ? [?j.subject, if (j.packages > 0) l10n.dkContainersCount(j.packages)].join(' · ')
      : j.packages > 0
      ? l10n.mntPackages(j.packages)
      : null;

  /// "8 packages · 2 minutes ago".
  String jobSubtitle(UpdateJob j) =>
      [jobResult(j.result, failure: j.failure, kind: j.kind).title, ?jobExtent(j), when(j.startedAt)].join(' · ');

  ({String text, PillTone tone})? supportLabel(OsRelease os, DateTime now) {
    final l = l10n;
    final support = osSupport(os.id, os.version);
    String month(DateTime d) => fmt.month(d);
    return switch (supportPhase(support, now)) {
      SupportPhase.supported => (text: l.mntSupportedUntil(month(support!.standardEnd)), tone: PillTone.success),
      SupportPhase.extended => (text: l.mntSupportLts(month(support!.extendedEnd!)), tone: PillTone.info),
      SupportPhase.endingSoon => (
        text: l.mntSupportEnding(month(support!.extendedEnd ?? support.standardEnd)),
        tone: PillTone.warning,
      ),
      SupportPhase.ended => (
        text: l.mntSupportEnded(month(support!.extendedEnd ?? support.standardEnd)),
        tone: PillTone.danger,
      ),
      SupportPhase.unknown => null,
    };
  }
}

IconData systemIcon(SystemKind k) => switch (k) {
  SystemKind.node => LucideIcons.server,
  SystemKind.lxc => LucideIcons.box,
  SystemKind.qemu => LucideIcons.monitor,
  SystemKind.ssh => LucideIcons.keyRound,
};

IconData jobIcon(JobResult r) => switch (r) {
  JobResult.running => LucideIcons.loader,
  JobResult.succeeded => LucideIcons.circleCheck,
  JobResult.failed || JobResult.interrupted => LucideIcons.circleX,
  JobResult.planChanged || JobResult.wrongSystem || JobResult.notStarted => LucideIcons.ban,
  JobResult.lost || JobResult.unknown => LucideIcons.circleQuestionMark,
};

Color jobColor(BuildContext context, JobResult r) => switch (r) {
  JobResult.running => context.theme.colorScheme.primary,
  JobResult.succeeded => context.colors.success,
  JobResult.failed || JobResult.interrupted => context.colors.danger,
  JobResult.planChanged || JobResult.wrongSystem || JobResult.notStarted => context.colors.textMuted,
  JobResult.lost || JobResult.unknown => context.colors.warning,
};
