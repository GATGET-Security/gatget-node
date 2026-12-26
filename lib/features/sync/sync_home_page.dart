import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/container_files.dart';
import '../../app/sync_providers.dart';
import '../../data/files/file_host.dart';
import '../../data/sync/sync_pair.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/sync_labels.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/add_button.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/host_badge.dart';
import '../terminal/ssh_prompts.dart';
import 'sync_editor_page.dart';
import 'sync_page.dart';

/// The part "Sync" of the main view "Data": the folders that are kept the
/// same, and how it went the last time. Nothing here connects by itself.
class SyncHomePage extends ConsumerWidget {
  const SyncHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final pairs = ref.watch(syncPairsProvider);
    return PageList(
      storageKey: 'sync-home',
      padding: AppTheme.pagePadding.copyWith(bottom: AddButton.clearance),
      children: [
        if (pairs.isEmpty)
          Card(
            child: EmptyHint(
              icon: LucideIcons.folderSync,
              text: l.syEmpty,
              action: FilledButton.icon(
                onPressed: () => unawaited(addSyncPair(context, ref)),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(l.syAdd),
              ),
            ),
          ),
        for (final p in pairs) Padding(padding: const EdgeInsets.only(bottom: 12), child: _PairCard(p)),
      ],
    );
  }
}

/// Sets one up, and shows what it would do before it does anything.
Future<void> addSyncPair(BuildContext context, WidgetRef ref) async {
  final pair = await openSyncEditor(context);
  if (pair != null && context.mounted) openSyncPage(context, pair.id, compare: true);
}

/// The two folders below each other, and the way the files take.
class PairEnds extends ConsumerWidget {
  const PairEnds(this.pair, {super.key});
  final SyncPair pair;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hosts = ref.watch(fileHostsProvider);
    Widget end(SyncPlace p) {
      final host = hosts.byId(p.hostId);
      return Row(
        children: [
          if (host != null) HostBadge(host) else Icon(LucideIcons.unplug, size: 22, color: context.colors.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${host?.nameAmong(hosts) ?? context.l10n.syStopNoHost}  ${p.path}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodyMedium,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        end(pair.left),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 3, top: 2, bottom: 2),
          child: Icon(
            directionIcon(pair.rules.direction),
            size: 16,
            color: context.colors.textMuted,
            semanticLabel: pair.rules.direction.right && pair.rules.direction.left
                ? context.l10n.syBothWays
                : context.l10n.syOneWay,
          ),
        ),
        end(pair.right),
      ],
    );
  }
}

/// How the names of both sides read in a sentence.
({String left, String right}) sideNames(WidgetRef ref, SyncPair pair) {
  final hosts = ref.watch(fileHostsProvider);
  String of(SyncPlace p) => hosts.byId(p.hostId)?.nameAmong(hosts) ?? '?';
  final left = of(pair.left), right = of(pair.right);
  // Two folders of one system are told apart by their names.
  return left == right ? (left: pair.left.path, right: pair.right.path) : (left: left, right: right);
}

class _PairCard extends ConsumerWidget {
  const _PairCard(this.pair);
  final SyncPair pair;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final view = ref.watch(syncProvider.select((s) => s[pair.id])) ?? const SyncView();
    final last = ref.watch(syncRunsProvider(pair.id)).value?.firstOrNull;
    final names = sideNames(ref, pair);
    Future<void> start() async {
      final messenger = ScaffoldMessenger.of(context);
      // The first time, and whenever something is open, it is shown first.
      if (last == null || (last.report?.open ?? 0) > 0 || last.stop == SyncStop.alarm) {
        return openSyncPage(context, pair.id, compare: true);
      }
      final prompter = DialogSshPrompter(() => context.mounted ? context : null);
      final run = await ref.read(syncProvider.notifier).run(pair, prompter: prompter);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            run == null ? l.syBusy : '${pair.name}: ${describeRun(l, run, left: names.left, right: names.right)}',
          ),
        ),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openSyncPage(context, pair.id),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 6, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(pair.name, style: context.text.titleMedium?.copyWith(fontSize: 16))),
                  if (view.isBusy)
                    IconButton(
                      tooltip: l.syStop,
                      icon: const Icon(LucideIcons.square, size: 20),
                      onPressed: () => ref.read(syncProvider.notifier).stop(pair.id),
                    )
                  else
                    IconButton(
                      tooltip: l.syNowOf(pair.name),
                      icon: const Icon(LucideIcons.refreshCw, size: 20),
                      onPressed: () => unawaited(start()),
                    ),
                ],
              ),
              Padding(padding: const EdgeInsetsDirectional.only(end: 10), child: PairEnds(pair)),
              const SizedBox(height: 8),
              if (view.isBusy) SyncProgressLine(view) else RunLine(last, names: names, every: pair.schedule.every),
            ],
          ),
        ),
      ),
    );
  }
}

/// The result of the last run, with a sign that does not depend on colors.
class RunLine extends StatelessWidget {
  const RunLine(this.run, {super.key, required this.names, this.every});
  final SyncRun? run;
  final ({String left, String right}) names;
  final Duration? every;

  static (IconData, Color) signOf(BuildContext context, SyncRun? run) {
    final c = context.colors;
    return switch (run) {
      null => (LucideIcons.circleDashed, c.textMuted),
      SyncRun(isGood: true) => (LucideIcons.circleCheck, c.success),
      SyncRun(stop: SyncStop.offline || SyncStop.cancelled) => (LucideIcons.circlePause, c.textMuted),
      SyncRun(stop: _?) => (LucideIcons.circleAlert, c.danger),
      _ => (LucideIcons.triangleAlert, c.warning),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (icon, color) = signOf(context, run);
    final text = run == null
        ? l.syNeverRan
        : '${context.when(run!.at)}: ${describeRun(l, run!, left: names.left, right: names.right)}';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 17, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            every == null ? text : '$text\n${describeEvery(l, every)}',
            style: context.text.bodySmall?.copyWith(color: context.colors.textMuted, fontSize: 13, height: 1.35),
          ),
        ),
      ],
    );
  }
}

class SyncProgressLine extends StatelessWidget {
  const SyncProgressLine(this.view, {super.key});
  final SyncView view;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final p = view.progress;
    final running = view.phase == SyncPhase.running;
    final part = !running
        ? null
        : p.totalBytes > 0
        ? p.bytes / p.totalBytes
        : p.total > 0
        ? p.done / p.total
        : null;
    final muted = context.text.bodySmall?.copyWith(color: context.colors.textMuted, fontSize: 13);
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LinearProgressIndicator(value: part?.clamp(0, 1).toDouble()),
          const SizedBox(height: 6),
          Text(
            running
                ? [
                    l.syProgress(f.number(p.done), f.number(p.total)),
                    if (p.totalBytes > 0) f.bytesOf(p.bytes, p.totalBytes),
                  ].join(' · ')
                : l.syComparing(f.number(view.left), f.number(view.right)),
            style: muted,
          ),
          if (running && p.path != null) Text(p.path!, maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
        ],
      ),
    );
  }
}
