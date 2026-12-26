import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/sync_providers.dart';
import '../../app/sync_runner.dart';
import '../../core/files/files.dart' show shown;
import '../../core/sync/sync.dart';
import '../../data/sync/sync_pair.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/sync_labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../manage/confirm_sheet.dart';
import '../provisioning/form_widgets.dart';
import '../terminal/ssh_prompts.dart';
import 'sync_editor_page.dart';
import 'sync_home_page.dart';

/// Opens a pair. With [compare] it looks right away what there is to do.
void openSyncPage(BuildContext context, String id, {bool compare = false}) => unawaited(
  Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => SyncPage(id: id, compare: compare),
    ),
  ),
);

class SyncPage extends ConsumerStatefulWidget {
  const SyncPage({super.key, required this.id, this.compare = false});
  final String id;
  final bool compare;

  @override
  ConsumerState<SyncPage> createState() => _SyncPageState();
}

class _SyncPageState extends ConsumerState<SyncPage> {
  late final _sync = ref.read(syncProvider.notifier);
  late final _prompter = DialogSshPrompter(() => mounted ? context : null);
  final _choices = <String, SyncChoice>{};
  bool _all = false;

  @override
  void initState() {
    super.initState();
    if (widget.compare) WidgetsBinding.instance.addPostFrameCallback((_) => _compare());
  }

  @override
  void dispose() {
    // A plan grows old. Leaving does not stop what is running.
    final id = widget.id, sync = _sync;
    Future.microtask(() {
      sync.leave(id);
    });
    super.dispose();
  }

  SyncPair? get _pair => ref.read(syncPairsProvider.notifier).byId(widget.id);

  void _compare() {
    final pair = _pair;
    if (!mounted || pair == null) return;
    setState(() {
      _choices.clear();
      _all = false;
    });
    unawaited(_sync.compare(pair, prompter: _prompter));
  }

  Future<void> _run(SyncPlan plan) async {
    final pair = _pair;
    if (pair == null) return;
    final names = sideNames(ref, pair);
    final l = context.l10n;
    final risky = [
      for (final a in plan.alarms) _alarm(l, a, names),
      ..._deletions(l, plan, names),
      if (plan.rules.deletion == SyncDeletion.forever)
        if (_replaced(plan) case final n when n > 0) '${l.fmOverwrite(n)} (${l.syDelForever})',
    ];
    if (risky.isNotEmpty) {
      final ok = await showConfirmSheet(
        context,
        icon: LucideIcons.folderSync,
        title: l.syConfirm,
        body: l.syConfirmBody,
        bullets: risky,
        target: pair.name,
        confirmLabel: l.syNow,
        destructive: true,
      );
      if (!ok || !mounted) return;
    }
    await _sync.run(pair, seen: plan, choices: {..._choices}, prompter: _prompter);
    _choices.clear();
  }

  /// Files of which only one version is left afterwards.
  int _replaced(SyncPlan plan) =>
      plan.count((i) => i.act == SyncAct.replace) +
      plan.conflicts.where((c) => _choices[c.key] == SyncChoice.left || _choices[c.key] == SyncChoice.right).length;

  static String _alarm(AppLocalizations l, SyncAlarm a, ({String left, String right}) names) => switch (a) {
    SyncAlarm.leftEmpty => l.syAlarmEmpty(names.left),
    SyncAlarm.rightEmpty => l.syAlarmEmpty(names.right),
    SyncAlarm.manyDeletions => l.syAlarmMany,
  };

  static List<String> _deletions(AppLocalizations l, SyncPlan plan, ({String left, String right}) names) => [
    for (final right in [true, false])
      if (plan.count((i) => i.act == SyncAct.delete && i.toRight == right) case final n when n > 0)
        plan.rules.deletion == SyncDeletion.forever
            ? l.syPlanDeleted(n, right ? names.right : names.left)
            : l.syPlanMoved(n, right ? names.right : names.left),
  ];

  Future<void> _delete(SyncPair pair) async {
    final l = context.l10n;
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.trash2,
      title: l.sshDeleteHostTitle(pair.name),
      body: l.syDeleteBody,
      confirmLabel: l.syDelete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    final navigator = Navigator.of(context);
    await ref.read(syncPairsProvider.notifier).remove(pair.id);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final pair = ref.watch(syncPairsProvider.select((all) => all.where((p) => p.id == widget.id).firstOrNull));
    if (pair == null) return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
    final view = ref.watch(syncProvider.select((s) => s[widget.id])) ?? const SyncView();
    final names = sideNames(ref, pair);
    final runs = ref.watch(syncRunsProvider(widget.id)).value ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: Text(pair.name),
        actions: [
          IconButton(
            tooltip: l.syEdit,
            icon: const Icon(LucideIcons.pencil),
            onPressed: view.isBusy
                ? null
                : () async {
                    final changed = await openSyncEditor(context, pair: pair);
                    if (changed != null) _sync.leave(pair.id);
                  },
          ),
          IconButton(
            tooltip: l.syDelete,
            icon: const Icon(LucideIcons.trash2),
            onPressed: view.isBusy ? null : () => unawaited(_delete(pair)),
          ),
        ],
      ),
      bottomNavigationBar: _Buttons(
        view: view,
        onCompare: _compare,
        onRun: () => unawaited(_run(view.plan!)),
        onStop: () => _sync.stop(pair.id),
      ),
      body: PageList(
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PairEnds(pair),
                const SizedBox(height: 10),
                Text(
                  [describeEvery(l, pair.schedule.every), describeDeletion(l, pair.rules.deletion)].join(' · '),
                  style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (view.isBusy) SectionCard(child: SyncProgressLine(view)),
          if (view.error case final e?)
            e is SyncBusyException
                ? FormNotice(text: l.syBusy)
                : e is SyncHostException
                ? FormNotice(text: l.syStopNoHost, warning: true)
                : ErrorPanel(error: e, onRetry: _compare),
          if (view.plan case final plan?) ..._plan(context, plan, names),
          if (runs.isNotEmpty) ...[
            SectionHeading(l.syHistory),
            ListCard(children: [for (final r in runs.take(20)) _RunTile(r, names: names)]),
          ],
        ],
      ),
    );
  }

  List<Widget> _plan(BuildContext context, SyncPlan plan, ({String left, String right}) names) {
    final l = context.l10n;
    final f = context.fmt;
    Widget line(IconData icon, String text, {bool warning = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: warning ? context.colors.warning : context.colors.textMuted),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: context.text.bodyMedium)),
        ],
      ),
    );
    ({int n, int bytes}) sum(Set<SyncAct> acts, {required bool toRight}) {
      final found = plan.items.where((i) => acts.contains(i.act) && i.toRight == toRight);
      return (n: found.length, bytes: found.fold(0, (a, i) => a + i.size));
    }

    final conflicts = plan.conflicts.toList();
    final changes = plan.items.where((i) => i.act != SyncAct.conflict).toList();
    return [
      for (final a in plan.alarms) FormNotice(text: _alarm(l, a, names), warning: true),
      SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (plan.isEmpty) line(LucideIcons.circleCheck, l.syNothing),
            for (final right in [true, false]) ...[
              if (sum({SyncAct.create}, toRight: right) case (:final n, :final bytes) when n > 0)
                line(LucideIcons.filePlus, '${l.syPlanNew(n, right ? names.right : names.left)}, ${f.bytes(bytes)}'),
              if (sum({SyncAct.update, SyncAct.replace}, toRight: right) case (:final n, :final bytes) when n > 0)
                line(LucideIcons.filePen, '${l.syPlanChanged(n, right ? names.right : names.left)}, ${f.bytes(bytes)}'),
            ],
            if (plan.count((i) => i.act == SyncAct.keepBoth) case final n when n > 0)
              line(LucideIcons.files, l.syPlanBoth(n)),
            if (plan.count((i) => i.act == SyncAct.compare) case final n when n > 0)
              line(LucideIcons.fileSearch, l.syPlanCompare(n)),
            for (final d in _deletions(l, plan, names)) line(LucideIcons.fileMinus, d, warning: true),
            if (conflicts.isNotEmpty)
              line(LucideIcons.fileQuestionMark, l.syConflicts(conflicts.length), warning: true),
            if (plan.trouble.isNotEmpty) line(LucideIcons.fileX, l.syTrouble(plan.trouble.length)),
          ],
        ),
      ),
      if (conflicts.isNotEmpty) ...[
        SectionHeading(l.syConflicts(conflicts.length)),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.syConflictBody, style: context.text.bodyMedium),
              const SizedBox(height: 4),
              Text(l.syConfKept, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
              if (conflicts.length > 1) ...[
                const SizedBox(height: 12),
                Text(l.syForAll, style: context.text.labelLarge),
                const SizedBox(height: 6),
                _choice(names, null, (c) => setState(() => _choices.addAll({for (final i in conflicts) i.key: c}))),
              ],
              for (final i in conflicts.take(100)) ...[
                const Divider(height: 24),
                Text(shown(i.path), style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
                for (final (name, file) in [(names.left, i.left!), (names.right, i.right!)])
                  Text(
                    [name, f.bytes(file.size), if (file.modified case final at?) f.dateTime(at.toLocal())].join(' · '),
                    style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                  ),
                const SizedBox(height: 8),
                _choice(names, _choices[i.key] ?? SyncChoice.later, (c) => setState(() => _choices[i.key] = c)),
              ],
            ],
          ),
        ),
      ],
      if (changes.isNotEmpty) ...[
        SectionHeading(l.syPreview),
        ListCard(
          children: [
            for (final i in changes.take(_all ? 500 : 8)) _ItemTile(i, names: names),
            if (!_all && changes.length > 8)
              TextButton(onPressed: () => setState(() => _all = true), child: Text('${l.showAll} (${changes.length})')),
            if (_all && changes.length > 500)
              Padding(padding: const EdgeInsets.all(14), child: Text(l.andMore(changes.length - 500))),
          ],
        ),
      ],
      if (plan.trouble.isNotEmpty) ...[
        SectionHeading(l.syTrouble(plan.trouble.length)),
        ListCard(children: _troubles(context, plan.trouble, 0)),
      ],
    ];
  }

  Widget _choice(({String left, String right}) names, SyncChoice? chosen, ValueChanged<SyncChoice> onChanged) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final (c, label) in [
        (SyncChoice.left, names.left),
        (SyncChoice.right, names.right),
        (SyncChoice.both, context.l10n.syBoth),
        (SyncChoice.later, context.l10n.syLater),
      ])
        ChoiceChip(label: Text(label), selected: chosen == c, onSelected: (_) => onChanged(c)),
    ],
  );
}

List<Widget> _troubles(BuildContext context, List<({String path, SyncTrouble what})> all, int more) => [
  for (final t in all.take(100))
    NavRow(
      icon: t.what == SyncTrouble.link ? LucideIcons.link : LucideIcons.fileX,
      title: shown(t.path),
      subtitle: describeSyncTrouble(context.l10n, t.what),
      showChevron: false,
    ),
  if (all.length - 100 + more case final n when n > 0)
    Padding(padding: const EdgeInsets.all(14), child: Text(context.l10n.andMore(n))),
];

/// Within reach of the thumb, and never away with the list.
class _Buttons extends StatelessWidget {
  const _Buttons({required this.view, required this.onCompare, required this.onRun, required this.onStop});
  final SyncView view;
  final VoidCallback onCompare;
  final VoidCallback onRun;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ready = view.phase == SyncPhase.ready && !view.plan!.isEmpty;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: view.isBusy
            ? OutlinedButton.icon(
                onPressed: onStop,
                icon: const Icon(LucideIcons.square, size: 18),
                label: Text(l.syStop),
              )
            : ready
            ? FilledButton.icon(
                onPressed: onRun,
                icon: const Icon(LucideIcons.folderSync, size: 18),
                label: Text(l.syNow),
              )
            : FilledButton.tonalIcon(
                onPressed: onCompare,
                icon: const Icon(LucideIcons.search, size: 18),
                label: Text(l.syPreview),
              ),
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile(this.item, {required this.names});
  final SyncItem item;
  final ({String left, String right}) names;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final to = item.toRight ? names.right : names.left;
    final (icon, what) = switch (item.act) {
      SyncAct.makeDirectory => (LucideIcons.folderPlus, '→ $to'),
      SyncAct.create => (LucideIcons.filePlus, '→ $to · ${context.fmt.bytes(item.size)}'),
      SyncAct.update || SyncAct.replace => (LucideIcons.filePen, '→ $to · ${context.fmt.bytes(item.size)}'),
      SyncAct.keepBoth => (LucideIcons.files, l.syConfBoth),
      SyncAct.compare => (LucideIcons.fileSearch, context.fmt.bytes(item.size)),
      SyncAct.delete => (LucideIcons.fileMinus, '${l.delete}: $to'),
      SyncAct.removeDirectory => (LucideIcons.folderMinus, '${l.delete}: $to'),
      SyncAct.conflict => (LucideIcons.fileQuestionMark, ''),
    };
    final danger = item.act == SyncAct.delete || item.act == SyncAct.removeDirectory;
    return NavRow(icon: icon, title: shown(item.path), subtitle: what, danger: danger, showChevron: false);
  }
}

class _RunTile extends StatefulWidget {
  const _RunTile(this.run, {required this.names});
  final SyncRun run;
  final ({String left, String right}) names;

  @override
  State<_RunTile> createState() => _RunTileState();
}

class _RunTileState extends State<_RunTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final run = widget.run;
    final (icon, color) = RunLine.signOf(context, run);
    final report = run.report;
    final details = report != null && report.trouble.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NavRow(
          leading: Icon(icon, size: 20, color: color),
          title: describeRun(l, run, left: widget.names.left, right: widget.names.right),
          subtitle: [
            context.when(run.at),
            if (report != null && report.bytes > 0) context.fmt.bytes(report.bytes),
            if (run.scheduled) l.syScheduled,
          ].join(' · '),
          showChevron: false,
          trailing: details ? Icon(_open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 18) : null,
          onTap: details ? () => setState(() => _open = !_open) : null,
        ),
        if (_open) ..._troubles(context, report!.trouble, report.more),
      ],
    );
  }
}
