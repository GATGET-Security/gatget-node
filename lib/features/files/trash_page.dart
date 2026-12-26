import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_session.dart';
import '../../core/files/files.dart';
import '../../data/files/file_host.dart';
import '../../data/ssh/ssh_session.dart';
import '../../ui/context_ext.dart';
import '../../ui/file_labels.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/host_badge.dart';
import '../manage/confirm_sheet.dart';
import '../terminal/ssh_prompts.dart';
import 'careful.dart';
import 'file_actions.dart';
import 'file_progress.dart';

Future<void> openTrashPage(BuildContext context, FileHost host) =>
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(builder: (_) => TrashPage(host: host)));

/// Why something cannot go into the trash.
Future<void> showTrashProblem(BuildContext context, TrashException e) {
  final d = describeFileError(context.l10n, e)!;
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      icon: const Icon(LucideIcons.trash2),
      title: Text(d.title),
      content: Text(d.hint),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.l10n.close))],
    ),
  );
}

/// What was moved to the trash of the signed-in user on one system.
class TrashPage extends ConsumerStatefulWidget {
  const TrashPage({super.key, required this.host});
  final FileHost host;

  @override
  ConsumerState<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends ConsumerState<TrashPage> {
  late final SshPrompter _prompter = DialogSshPrompter(() => mounted ? context : null);
  CancelToken _cancel = CancelToken();
  List<TrashItem>? _items;
  int? _bytes;
  Object? _error;

  Future<T> _run<T>(Future<T> Function(Trash trash) action) =>
      ref.read(fileSessionProvider(widget.host.id)).run((ops) => action(Trash(ops)), prompter: _prompter);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  @override
  void dispose() {
    _cancel.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    _cancel.cancel();
    final cancel = _cancel = CancelToken();
    setState(() {
      _error = null;
      _bytes = null;
    });
    try {
      final items = await _run((t) => t.list());
      if (!mounted || cancel.isCancelled) return;
      setState(() => _items = items);
      if (items.isEmpty) return;
      final bytes = await _run((t) async {
        var sum = 0;
        for (final place in await t.places()) {
          sum += (await DiskUsage.scan(t.ops.fs, place, cancel: cancel)).bytes;
        }
        return sum;
      });
      if (mounted && !cancel.isCancelled) setState(() => _bytes = bytes);
    } on Object catch (e) {
      if (!mounted || cancel.isCancelled) return;
      // The size is only an extra.
      if (_items == null) setState(() => _error = e);
    }
  }

  void _fail(Object e) {
    if (!mounted) return;
    final d = describeError(context, e);
    context.showSnack('${d.title}: ${d.hint}', error: true);
  }

  Future<void> _restore(TrashItem item) async {
    final l = context.l10n;
    try {
      final (to, concern) = await _run((t) async {
        // Without a note about its place: into the home directory.
        final to = item.original ?? RemotePath.join(await t.ops.fs.home(), item.file.name);
        return (to, await t.ops.concerns(to));
      });
      if (!mounted) return;
      final ok = await confirmCritical(
        context,
        widget.host,
        [concern],
        title: l.fmCriticalAdd,
        confirmLabel: l.fmTrashRestore,
      );
      if (!ok) return;
      await _run((t) => t.restore(item, to: to));
      if (mounted) {
        context.showSnack(l.fmTrashRestored(shown(RemotePath.parent(to)), shown(RemotePath.name(to))));
      }
    } on Object catch (e) {
      _fail(e);
    }
    await _load();
  }

  Future<void> _purge(List<TrashItem> items, {required bool all}) async {
    final l = context.l10n;
    final TrashScan? scan;
    try {
      scan = await runWithProgress(
        context,
        l.fmCounting,
        (cancel, report) => _run((t) => t.scan(items, cancel: cancel, onProgress: (n) => report(l.fmEntries(n)))),
      );
    } on Object catch (e) {
      _fail(e);
      return _load();
    }
    if (scan == null || !mounted) return;
    if (scan.found.isEmpty) {
      if (scan.left.firstOrNull case (_, final why)?) _fail(why);
      return _load();
    }
    final found = scan, count = scan.entries, going = [for (final (i, _) in scan.found) i];
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.trash2,
      title: all ? l.fmTrashEmptyTitle : l.fmDeleteTitle(shown(items.single.name)),
      body: found.directories == 0
          ? l.fmTrashPurgeBody
          : l.fmDeleteFolderBody(l.fmFiles(found.files), l.fmFolders(found.directories)),
      bullets: [
        for (final i in going.take(5)) shown(i.name),
        if (going.length > 5) l.andMore(going.length - 5),
        if (found.left.isNotEmpty) l.fmTrashStays(found.left.length),
        if (found.mountsUnknown) l.fmMountsUnknown,
        if (found.bytes > 0) l.fmDeleteSize(context.fmt.bytes(found.bytes)),
      ],
      target: '${widget.host.displayName} · ${widget.host.address}',
      confirmLabel: l.deletePermanently,
      destructive: true,
      typeToConfirm: count > FileActions.manyEntries ? '$count' : null,
    );
    if (!ok || !mounted) return;
    try {
      await runWithProgress<bool>(context, l.fmDeleting, (cancel, report) async {
        await _run((t) => t.purge(found, cancel: cancel, onProgress: (n) => report(l.fmProgressOf(n, count))));
        return true;
      });
    } on Object catch (e) {
      _fail(e);
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    ref.watch(fileSessionProvider(widget.host.id));
    final items = _items;
    final muted = context.text.bodySmall?.copyWith(color: context.colors.textMuted);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            HostBadge(widget.host, size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.fmTrash, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(
                    [
                      widget.host.displayName,
                      if (_bytes case final b? when items?.isNotEmpty ?? false) context.fmt.bytes(b),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: _error != null
            ? Center(
                child: SingleChildScrollView(
                  child: ErrorPanel(error: _error!, onRetry: () => unawaited(_load())),
                ),
              )
            : items == null
            ? const Center(child: LoadingPanel())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: items.length + 1,
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                        child: Column(
                          children: [
                            Text(l.fmTrashAbout(widget.host.displayName), style: muted),
                            if (items.isEmpty) EmptyHint(icon: LucideIcons.trash2, text: l.fmTrashEmpty),
                          ],
                        ),
                      );
                    }
                    final item = items[i - 1];
                    return ListTile(
                      contentPadding: const EdgeInsetsDirectional.only(start: 20, end: 4),
                      leading: Icon(fileIcon(item.file)),
                      title: Text(shown(item.name), maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text(
                        [
                          if (item.original case final o?) l.fmTrashFrom(shown(RemotePath.parent(o))),
                          if (item.deleted case final d?) context.when(d),
                          if (item.file.isFile) context.fmt.bytes(item.file.size),
                        ].join(' · '),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: PopupMenuButton<void>(
                        tooltip: l.fmActionsFor(shown(item.name)),
                        icon: const Icon(Icons.more_vert_rounded),
                        itemBuilder: (_) => [
                          PopupMenuItem(onTap: () => unawaited(_restore(item)), child: Text(l.fmTrashRestore)),
                          PopupMenuItem(
                            onTap: () => unawaited(_purge([item], all: false)),
                            child: Text(l.deletePermanently, style: TextStyle(color: context.colors.danger)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
      ),
      bottomNavigationBar: items == null || items.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: OutlinedButton.icon(
                  onPressed: () => unawaited(_purge(items, all: true)),
                  icon: const Icon(LucideIcons.trash2, size: 18),
                  label: Text(l.fmTrashEmptyDo),
                ),
              ),
            ),
    );
  }
}
