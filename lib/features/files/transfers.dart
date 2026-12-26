import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_transfers.dart';
import '../../app/providers.dart';
import '../../core/files/files.dart';
import '../../data/files/file_host.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/host_badge.dart';
import '../manage/confirm_sheet.dart';
import '../provisioning/form_widgets.dart';

IconData _icon(TransferKind k) => switch (k) {
  TransferKind.upload => LucideIcons.upload,
  TransferKind.download => LucideIcons.download,
  TransferKind.copy => LucideIcons.copy,
  TransferKind.extract => LucideIcons.packageOpen,
  TransferKind.compress => LucideIcons.archive,
};

String _status(BuildContext context, AppLocalizations l, Transfer t, {int place = 0}) {
  final f = context.fmt;
  final amount = t.total == null ? f.bytes(t.bytes) : f.bytesOf(t.bytes, t.total!);
  return switch (t.status) {
    TransferStatus.waiting when place > 0 => l.fmWaitingAt(place),
    TransferStatus.waiting => l.fmWaiting,
    TransferStatus.running when t.error != null => l.fmReconnecting,
    TransferStatus.running => [
      t.verifying ? l.fmVerifying(f.bytesOf(t.checked, t.total ?? t.bytes)) : amount,
      if (t.speed > 0) f.rate(t.speed),
      if (t.remaining case final left?) l.fmTimeLeft(f.duration(left)),
    ].join(' · '),
    TransferStatus.interrupted => t.isPaused ? l.fmPaused(amount) : l.fmInterrupted(amount),
    TransferStatus.cancelled => l.fmCancelled,
    TransferStatus.failed => () {
      final d = describeError(context, t.error!);
      return d.hint.isEmpty ? d.title : '${d.title}: ${d.hint}';
    }(),
    TransferStatus.done => [
      l.fmDone(f.bytes(t.bytes)),
      if (t.verified) l.fmVerified,
      if (t.skipped > 0) l.fmSkipped(t.skipped),
      if (t.linksOut > 0) l.fmLinksOut(t.linksOut),
      if (t.unfit > 0) l.fmUnfit(t.unfit),
      if (t.refused > 0) l.fmRefused(t.refused),
      if (t.sourceChanged) l.fmSourceChanged,
    ].join(' · '),
  };
}

/// One line at the bottom of the file manager while there are transfers.
class TransferBar extends ConsumerWidget {
  const TransferBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(fileTransfersProvider);
    if (all.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final c = context.colors;
    final open = all.where((t) => !t.status.isOver).toList();
    final current = all.where((t) => t.status == TransferStatus.running).firstOrNull ?? open.firstOrNull ?? all.last;
    final failed = all.where((t) => t.status == TransferStatus.failed).length;
    return Material(
      color: context.theme.colorScheme.surfaceContainerHigh,
      child: InkWell(
        onTap: () => showTransfersSheet(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(
              minHeight: 3,
              value: current.status == TransferStatus.running
                  ? current.progress
                  : open.isEmpty
                  ? 1
                  : current.progress ?? 0,
              color: failed > 0 || current.status == TransferStatus.interrupted ? c.warning : null,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
              child: Row(
                children: [
                  Icon(_icon(current.kind), size: 19),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          open.isEmpty ? l.fmTransfersDone(all.length) : shown(current.name),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          open.isEmpty
                              ? (failed > 0 ? l.fmTransfersFailed(failed) : l.fmTransfersOk)
                              : _status(context, l, current),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodySmall?.copyWith(color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                  if (open.length > 1)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text('+${open.length - 1}', style: context.text.labelLarge),
                    ),
                  if (open.isEmpty)
                    IconButton(
                      tooltip: l.fmClearTransfers,
                      icon: const Icon(LucideIcons.x, size: 20),
                      onPressed: ref.read(fileTransfersProvider.notifier).clearFinished,
                    )
                  else
                    Icon(LucideIcons.chevronUp, size: 20, color: c.textMuted),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showTransfersSheet(BuildContext context) =>
    showAppSheet<void>(context: context, showDragHandle: true, builder: (_) => const _TransfersSheet());

class _TransfersSheet extends ConsumerWidget {
  const _TransfersSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final all = ref.watch(fileTransfersProvider);
    final transfers = ref.read(fileTransfersProvider.notifier);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 12, 4),
              child: Row(
                children: [
                  Expanded(child: Text(l.fmTransfers, style: context.text.titleLarge)),
                  if (all.any((t) => t.status.isOver))
                    TextButton(onPressed: transfers.clearFinished, child: Text(l.fmClearTransfers)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                all.isEmpty ? l.fmNoTransfers : l.fmTransfersHint,
                style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
              ),
            ),
            if (all.where((t) => !t.status.isOver).length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: all.any((t) => t.canPause)
                      ? TextButton.icon(
                          onPressed: transfers.pauseAll,
                          icon: const Icon(LucideIcons.pause, size: 18),
                          label: Text(l.fmPauseAll),
                        )
                      : TextButton.icon(
                          onPressed: transfers.resumeAll,
                          icon: const Icon(LucideIcons.play, size: 18),
                          label: Text(l.fmResumeAll),
                        ),
                ),
              ),
            for (final t in all.reversed) TransferTile(transfer: t),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SwitchRow(
                title: l.fmVerifyUploads,
                subtitle: l.fmVerifyUploadsHint,
                value: ref.watch(settingsProvider.select((s) => s.verifyUploads)),
                onChanged: (v) =>
                    unawaited(ref.read(settingsProvider.notifier).update((s) => s.copyWith(verifyUploads: v))),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

/// One transfer with its progress, and what can be done with it.
class TransferTile extends ConsumerWidget {
  const TransferTile({super.key, required this.transfer});
  final Transfer transfer;

  /// Once more. Whoever agreed to replace a file did so for what was there then.
  Future<void> _retry(BuildContext context, FileTransfers transfers) async {
    final l = context.l10n;
    final t = transfer;
    if (t.overwrites) {
      final ok = await showConfirmSheet(
        context,
        icon: LucideIcons.fileWarning,
        title: l.fmOverwriteTitle(shown(t.name)),
        body: l.fmConflictHint,
        bullets: [shown(RemotePath.join(t.place, t.name))],
        target: '${t.host.displayName} · ${t.host.address}',
        confirmLabel: l.fmOverwrite(1),
        destructive: true,
      );
      if (!ok) return;
    }
    transfers.retry(t);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = transfer;
    final transfers = ref.read(fileTransfersProvider.notifier);
    return ListTile(
      contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 8),
      leading: Icon(
        _icon(t.kind),
        color: switch (t.status) {
          TransferStatus.done => context.colors.success,
          TransferStatus.failed => context.colors.danger,
          TransferStatus.interrupted => context.colors.warning,
          _ => null,
        },
      ),
      title: Text(shown(t.name), maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (t.source case final from?) ...[
            _Place(host: from, path: t.sourcePlace ?? ''),
            _Place(host: t.host, path: t.place, arrow: true),
          ] else
            _Place(host: t.host, path: t.place),
          if (t.status == TransferStatus.running)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: LinearProgressIndicator(value: t.progress, minHeight: 3),
            ),
          Text(_status(context, l, t, place: transfers.placeOf(t))),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (t.status == TransferStatus.interrupted)
            IconButton(
              tooltip: l.actionResume,
              icon: const Icon(LucideIcons.play, size: 20),
              onPressed: () => transfers.resume(t),
            ),
          if (transfers.placeOf(t) > 1)
            IconButton(
              tooltip: l.fmFirst(shown(t.name)),
              icon: const Icon(LucideIcons.arrowUpToLine, size: 20),
              onPressed: () => transfers.first(t),
            ),
          if (t.canPause && t.status == TransferStatus.running)
            IconButton(
              tooltip: l.fmPause(shown(t.name)),
              icon: const Icon(LucideIcons.pause, size: 20),
              onPressed: () => transfers.pause(t),
            ),
          if (t.canRetry)
            IconButton(
              tooltip: l.fmRetryTransfer(shown(t.name)),
              icon: const Icon(LucideIcons.rotateCcw, size: 20),
              onPressed: () => unawaited(_retry(context, transfers)),
            ),
          if (!t.status.isOver)
            IconButton(
              tooltip: l.fmCancelTransfer(shown(t.name)),
              icon: const Icon(LucideIcons.x, size: 20),
              onPressed: () => unawaited(transfers.cancel(t)),
            ),
        ],
      ),
    );
  }
}

class _Place extends StatelessWidget {
  const _Place({required this.host, required this.path, this.arrow = false});
  final FileHost host;
  final String path;
  final bool arrow;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Row(
      children: [
        if (arrow) ...[
          Icon(LucideIcons.arrowRight, size: 14, color: context.colors.textMuted),
          const SizedBox(width: 4),
        ],
        HostBadge(host, size: 16),
        const SizedBox(width: 6),
        Expanded(child: Text('${host.displayName}: ${shown(path)}', maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
    ),
  );
}
