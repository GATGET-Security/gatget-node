import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/proxmox/proxmox.dart';
import '../../data/backups/backup_overview.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/status.dart';

/// Labels and tones shared by the backup screens.
extension BackupLabels on BuildContext {
  String backupHealthLabel(BackupHealth h) {
    final l = l10n;
    return switch (h) {
      BackupHealth.failed => l.backupHealthFailed,
      BackupHealth.overdue => l.backupHealthOverdue,
      BackupHealth.notCovered => l.backupHealthNotCovered,
      BackupHealth.noArchive => l.backupHealthNoArchive,
      BackupHealth.unknown => l.outcomeUnknown,
      BackupHealth.ok => l.backupHealthOk,
    };
  }

  String verifyLabel(VerifyState v) {
    final l = l10n;
    return switch (v) {
      VerifyState.ok => l.verified,
      VerifyState.failed => l.verifyFailed,
      VerifyState.none => l.verifyNone,
      VerifyState.notSupported => l.verifyNotSupported,
    };
  }

  String jobRunLabel(JobRunState s) {
    final l = l10n;
    return switch (s) {
      JobRunState.ok => l.outcomeOk,
      JobRunState.warning => l.outcomeWarning,
      JobRunState.failed => l.outcomeFailed,
      JobRunState.running => l.outcomeRunning,
      JobRunState.notFound => l.jobRunNotFound,
      JobRunState.unknown => l.jobRunUnknown,
    };
  }

  /// "All instances", "All except 201", "100, 101", "Pool prod".
  String selectionLabel(BackupJob job) {
    final l = l10n;
    return switch (job.selection) {
      BackupSelection.all => job.exclude.isEmpty ? l.backupAllGuests : l.backupAllExcept(job.exclude.join(', ')),
      BackupSelection.include => job.vmids.join(', '),
      BackupSelection.pool => l.backupPool(job.pool ?? ''),
    };
  }

  String retentionLabel(RetentionPolicy? r) {
    final l = l10n;
    if (r == null) return l.retentionFromStorage;
    if (r.keepAll) return l.retentionKeepAll;
    final names = [l.keepLast, l.keepHourly, l.keepDaily, l.keepWeekly, l.keepMonthly, l.keepYearly];
    return [
      for (var i = 0; i < names.length; i++)
        if ((r.counts[i] ?? 0) > 0) '${names[i]} ${r.counts[i]}',
    ].join(' · ');
  }

  String storageKindLabel(BackupStorage s) => s.isPbs ? l10n.storagePbs : l10n.storageLocalKind(s.storage.type);

  String spaceLabel(SpaceWarning w) {
    final l = l10n;
    return switch (w) {
      SpaceWarning.full => l.spaceFull,
      SpaceWarning.nearlyFull => l.spaceNearlyFull,
      SpaceWarning.mayNotFit => l.spaceMayNotFit,
      SpaceWarning.none => '',
    };
  }
}

PillTone healthPillTone(BackupHealth h) => switch (h) {
  BackupHealth.failed => PillTone.danger,
  BackupHealth.overdue || BackupHealth.notCovered || BackupHealth.noArchive => PillTone.warning,
  BackupHealth.unknown => PillTone.neutral,
  BackupHealth.ok => PillTone.success,
};

PillTone verifyTone(VerifyState v) => switch (v) {
  VerifyState.ok => PillTone.success,
  VerifyState.failed => PillTone.danger,
  VerifyState.none || VerifyState.notSupported => PillTone.neutral,
};

IconData verifyIcon(VerifyState v) => switch (v) {
  VerifyState.ok => LucideIcons.shieldCheck,
  VerifyState.failed => LucideIcons.shieldX,
  VerifyState.none => LucideIcons.shield,
  VerifyState.notSupported => LucideIcons.archive,
};

PillTone jobRunTone(JobRunState s) => switch (s) {
  JobRunState.ok => PillTone.success,
  JobRunState.warning || JobRunState.notFound => PillTone.warning,
  JobRunState.failed => PillTone.danger,
  JobRunState.running => PillTone.info,
  JobRunState.unknown => PillTone.neutral,
};

PillTone spaceTone(SpaceWarning w) => switch (w) {
  SpaceWarning.full => PillTone.danger,
  SpaceWarning.nearlyFull || SpaceWarning.mayNotFit => PillTone.warning,
  SpaceWarning.none => PillTone.neutral,
};

/// Verification pill for one archive: says plainly what is known.
class VerifyPill extends StatelessWidget {
  const VerifyPill(this.state, {super.key});
  final VerifyState state;

  @override
  Widget build(BuildContext context) =>
      Pill(label: context.verifyLabel(state), tone: verifyTone(state), icon: verifyIcon(state));
}
