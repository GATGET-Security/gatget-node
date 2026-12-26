import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/sync/sync.dart';
import '../data/sync/sync_pair.dart';
import '../l10n/generated/app_localizations.dart';

String describeSyncTrouble(AppLocalizations l, SyncTrouble t) => switch (t) {
  SyncTrouble.unreadable => l.syTUnreadable,
  SyncTrouble.link => l.syTLink,
  SyncTrouble.sameName => l.syTSameName,
  SyncTrouble.name => l.syTName,
  SyncTrouble.kind => l.syTKind,
  SyncTrouble.changed => l.syTChanged,
  SyncTrouble.large => l.syTLarge,
  SyncTrouble.permission => l.syTPermission,
  SyncTrouble.noSpace => l.fmErrNoSpace,
  SyncTrouble.damaged => l.syTDamaged,
  SyncTrouble.failed => l.syTFailed,
  SyncTrouble.broken => l.syTBroken,
};

String describeSyncStop(AppLocalizations l, SyncStop s) => switch (s) {
  SyncStop.offline => l.syStopOffline,
  SyncStop.signIn => l.syStopSignIn,
  SyncStop.trust => l.syStopTrust,
  SyncStop.noHost => l.syStopNoHost,
  SyncStop.gone => l.syStopGone,
  SyncStop.lost => l.syStopLost,
  SyncStop.noSpace => l.fmErrNoSpace,
  SyncStop.permission => l.syTPermission,
  SyncStop.tooMany => l.syStopTooMany,
  SyncStop.cancelled => l.syStopCancelled,
  SyncStop.alarm => l.syStopAlarm,
  SyncStop.other => l.syTFailed,
};

String describeEvery(AppLocalizations l, Duration? every) => switch (every) {
  null => l.syNever,
  Duration(inMinutes: < 60) => l.syEveryMinutes(every.inMinutes),
  Duration(inHours: < 24) => l.syEveryHours(every.inHours),
  Duration(inDays: < 7) => l.syDaily,
  _ => l.syWeekly,
};

String describeDeletion(AppLocalizations l, SyncDeletion d) => switch (d) {
  SyncDeletion.never => l.syDelNever,
  SyncDeletion.keep => l.syDelKeep,
  SyncDeletion.forever => l.syDelForever,
};

IconData directionIcon(SyncDirection d) => switch (d) {
  SyncDirection.toRight => LucideIcons.arrowDown,
  SyncDirection.toLeft => LucideIcons.arrowUp,
  SyncDirection.both => LucideIcons.arrowDownUp,
};

/// What a run did, in one line.
String describeRun(AppLocalizations l, SyncRun run, {required String left, required String right}) {
  final r = run.report;
  final parts = [
    if (run.stop case final s?) describeSyncStop(l, s),
    if (r != null) ...[
      if (r.toRight > 0) l.syDoneTo(r.toRight, right),
      if (r.toLeft > 0) l.syDoneTo(r.toLeft, left),
      if (r.deleted > 0) l.syDoneDeleted(r.deleted),
      if (r.open > 0) l.syConflicts(r.open),
      if (r.trouble.length + r.more case final n when n > 0) l.syTrouble(n),
    ],
  ];
  return parts.isEmpty ? l.syDoneNothing : parts.join(' · ');
}
