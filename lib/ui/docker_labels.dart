import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/docker/docker.dart';
import '../l10n/generated/app_localizations.dart';
import 'context_ext.dart';
import 'widgets/status.dart';

const dockerIcon = LucideIcons.container;

extension DockerLabels on BuildContext {
  /// Why there is nothing to see; `null` when Docker answers.
  String? dockerStateHint(DockerState s) => switch (s) {
    DockerState.ok => null,
    DockerState.none => l10n.dkNone,
    DockerState.noCli => l10n.dkNoCli,
    DockerState.down => l10n.dkDown,
    DockerState.denied => l10n.dkDenied,
    DockerState.rootless => l10n.dkRootless,
    DockerState.podman => l10n.dkPodman,
  };

  ({String text, PillTone tone}) containerState(DockerContainer c) => switch (c.state) {
    ContainerState.running => switch (c.health) {
      ContainerHealth.unhealthy => (text: l10n.dkUnhealthy, tone: PillTone.danger),
      ContainerHealth.starting => (text: l10n.dkStarting, tone: PillTone.info),
      _ => (text: l10n.stateRunning, tone: PillTone.success),
    },
    ContainerState.paused => (text: l10n.statePaused, tone: PillTone.warning),
    ContainerState.restarting => (text: l10n.dkRestarting, tone: PillTone.danger),
    ContainerState.created => (text: l10n.dkNeverStarted, tone: PillTone.neutral),
    ContainerState.exited when c.hasProblem => (text: l10n.dkExited(c.exitCode), tone: PillTone.danger),
    ContainerState.exited || ContainerState.removing => (text: l10n.stateStopped, tone: PillTone.neutral),
    ContainerState.dead || ContainerState.unknown => (text: l10n.stateUnknown, tone: PillTone.danger),
  };

  Color containerColor(DockerContainer c) => switch (containerState(c).tone) {
    PillTone.success => colors.success,
    PillTone.danger => colors.danger,
    PillTone.warning => colors.warning,
    PillTone.info => theme.colorScheme.primary,
    _ => colors.textMuted,
  };

  /// What is known about newer images.
  String imageCheckLabel(ImageCheck? c) {
    final l = l10n;
    return switch (c?.state) {
      null => l.dkNotAsked,
      ImageState.current => l.mntStatusUpToDate,
      ImageState.update => l.dkUpdateAvailable,
      ImageState.pulled => l.dkImgPulled,
      ImageState.pinned => l.dkImgPinned,
      ImageState.local => l.dkImgLocal,
      ImageState.unknown => switch (c!.problem) {
        ImageProblem.auth => l.dkAskAuth,
        ImageProblem.limit => l.dkAskLimit,
        ImageProblem.missing => l.dkAskMissing,
        ImageProblem.tool => l.dkAskTool,
        ImageProblem.skipped => l.dkAskSkipped,
        ImageProblem.network || null => l.dkAskNetwork,
      },
    };
  }

  /// "3 of 4 running · 1 with a problem · 2 image updates".
  String dockerSummaryText(DockerSummary s) => s.state != DockerState.ok
      ? dockerStateHint(s.state)!
      : [
          l10n.dkRunningOf(s.running, s.containers),
          if (s.problems > 0) l10n.dkProblems(s.problems),
          if ((s.updates ?? 0) > 0) l10n.dkImageUpdates(s.updates!),
        ].join(' · ');
}

String describeBlock(AppLocalizations l, DockerBlock b) => switch (b) {
  DockerBlock.gone => l.dkBlockGone,
  DockerBlock.stopped => l.dkBlockStopped,
  DockerBlock.nothing => l.dkBlockNothing,
  DockerBlock.noCompose => l.dkBlockNoCompose,
  DockerBlock.filesMissing => l.dkBlockFilesMissing,
  DockerBlock.filesDiffer => l.dkBlockFilesDiffer,
  DockerBlock.untrusted => l.dkBlockUntrusted,
  DockerBlock.config => l.dkBlockConfig,
  DockerBlock.serviceGone => l.dkBlockServiceGone,
  DockerBlock.name => l.dkBlockName,
  DockerBlock.compose => l.dkBlockCompose,
  DockerBlock.managed => l.dkBlockManaged,
  DockerBlock.kept => l.dkBlockKept,
  DockerBlock.noCurl => l.dkBlockNoCurl,
  DockerBlock.autoRemove => l.dkBlockAutoRemove,
  DockerBlock.links || DockerBlock.sharedNetwork || DockerBlock.networks => l.dkBlockNetwork,
  DockerBlock.volumes => l.dkBlockVolumes,
  DockerBlock.resources => l.dkBlockResources,
  DockerBlock.sideEffects => l.dkBlockSideEffects,
  DockerBlock.preview => l.dkBlockPreview,
  DockerBlock.sameImage => l.dkBlockSameImage,
  DockerBlock.leftover => l.dkBlockLeftover,
};
