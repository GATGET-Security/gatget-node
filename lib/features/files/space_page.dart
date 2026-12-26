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
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/host_badge.dart';
import '../../ui/widgets/metrics.dart';
import '../terminal/ssh_prompts.dart';

/// Looks for what takes the space below [path]. Returns a directory the user
/// wants to go to.
Future<String?> openSpacePage(BuildContext context, FileHost host, String path) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<String>(
        builder: (_) => SpacePage(host: host, path: path),
      ),
    );

enum _View { folders, files, single }

class SpacePage extends ConsumerStatefulWidget {
  const SpacePage({super.key, required this.host, required this.path});
  final FileHost host;
  final String path;

  @override
  ConsumerState<SpacePage> createState() => _SpacePageState();
}

class _SpacePageState extends ConsumerState<SpacePage> {
  late final SshPrompter _prompter = DialogSshPrompter(() => mounted ? context : null);
  CancelToken? _cancel;
  DiskUsage? _usage;
  UsageNode? _node;
  Object? _error;
  var _view = _View.folders;

  /// While it counts; updated a few times a second at most.
  final _soFar = ValueNotifier<({int files, int bytes, String at})?>(null);
  final _since = Stopwatch()..start();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_scan()));
  }

  @override
  void dispose() {
    _cancel?.cancel();
    _soFar.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    if (!mounted) return;
    final cancel = _cancel = CancelToken();
    // The same folder again, if it is still there afterwards.
    final before = _usage == null ? null : _node?.pathIn(_usage!.root);
    _soFar.value = null;
    setState(() => _usage = _error = null);
    try {
      final usage = await ref
          .read(fileSessionProvider(widget.host.id))
          .run(
            (ops) => DiskUsage.scan(
              ops.fs,
              widget.path,
              cancel: cancel,
              onProgress: (u, at) {
                if (!mounted || _since.elapsedMilliseconds < 150) return;
                _since.reset();
                _soFar.value = (files: u.files, bytes: u.bytes, at: at);
              },
            ),
            prompter: _prompter,
          );
      if (!mounted || cancel != _cancel) return;
      setState(() {
        _usage = usage;
        _node = (before == null ? null : usage.find(before)) ?? usage.top;
      });
    } on Object catch (e) {
      if (!mounted || cancel != _cancel) return;
      if (e is RemoteFsException && e.kind == FileFailure.cancelled) return context.closePage();
      setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    ref.watch(fileSessionProvider(widget.host.id));
    final usage = _usage, node = _node;
    final up = usage == null || _view != _View.folders ? null : node?.parent;
    return PopScope(
      canPop: up == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _node = up);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const BackButtonIcon(),
            onPressed: () => context.closePage(),
          ),
          titleSpacing: 0,
          title: Row(
            children: [
              HostBadge(widget.host, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.fmSpace, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(
                      widget.host.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            if (usage != null)
              IconButton(
                tooltip: l.refresh,
                icon: const Icon(LucideIcons.refreshCw),
                onPressed: () => unawaited(_scan()),
              ),
          ],
        ),
        body: SafeArea(
          child: _error != null
              ? Center(
                  child: SingleChildScrollView(
                    child: ErrorPanel(error: _error!, onRetry: () => unawaited(_scan())),
                  ),
                )
              : usage == null || node == null
              ? _counting(context)
              : _result(context, usage, node),
        ),
      ),
    );
  }

  Widget _counting(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: ValueListenableBuilder(
        valueListenable: _soFar,
        builder: (context, s, _) {
          final l = context.l10n;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LinearProgressIndicator(),
              const SizedBox(height: 20),
              Text(
                s == null ? l.fmCounting : l.fmSpaceSoFar(l.fmFiles(s.files), context.fmt.bytes(s.bytes)),
                textAlign: TextAlign.center,
                style: context.text.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                shown(s?.at ?? widget.path),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: monoStyle(context),
              ),
              const SizedBox(height: 20),
              OutlinedButton(onPressed: () => _cancel?.cancel(), child: Text(l.cancel)),
            ],
          );
        },
      ),
    ),
  );

  Widget _result(BuildContext context, DiskUsage usage, UsageNode node) {
    final l = context.l10n;
    final f = context.fmt;
    final muted = context.text.bodySmall?.copyWith(color: context.colors.textMuted);
    final disk = usage.fileSystem;
    final path = node.pathIn(usage.root);
    final folders = _view == _View.single ? usage.largestDirectories() : const <UsageNode>[];
    final rows = switch (_view) {
      _View.folders => node.children.length + (node.ownFiles > 0 ? 1 : 0),
      _View.files => usage.largest.length,
      _View.single => folders.length,
    };
    Widget warning(String text) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.triangleAlert, size: 18, color: context.colors.warning),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: context.text.bodySmall)),
        ],
      ),
    );

    Widget row(int i) {
      switch (_view) {
        case _View.files:
          final file = usage.largest[i];
          return _Row(
            icon: fileIcon(file),
            title: shown(file.name),
            subtitle: shown(RemotePath.parent(file.path)),
            size: file.size,
            of: usage.largest.first.size,
            total: usage.bytes,
            onTap: () => Navigator.of(context).pop(RemotePath.parent(file.path)),
          );
        case _View.single:
          final n = folders[i];
          return _Row(
            icon: LucideIcons.folder,
            title: n.parent == null ? shown(usage.root) : shown(n.name),
            subtitle: '${shown(n.pathIn(usage.root))}\n${l.fmFiles(n.ownFiles)}',
            size: n.ownBytes,
            of: folders.first.ownBytes,
            total: usage.bytes,
            onTap: () => Navigator.of(context).pop(n.pathIn(usage.root)),
          );
        case _View.folders:
          if (i == node.children.length) {
            return _Row(
              icon: LucideIcons.files,
              title: l.fmSpaceDirect,
              subtitle: l.fmFiles(node.ownFiles),
              size: node.ownBytes,
              of: node.bytes,
              total: node.bytes,
              onTap: () => Navigator.of(context).pop(path),
            );
          }
          final n = node.children[i];
          return _Row(
            icon: LucideIcons.folder,
            title: shown(n.name),
            subtitle: [l.fmFiles(n.files), if (n.incomplete) l.fmSpacePartly].join(' · '),
            size: n.bytes,
            of: node.bytes,
            total: node.bytes,
            onTap: () => setState(() => _node = n),
          );
      }
    }

    return CustomScrollView(
      key: ValueKey((_view, path)),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          sliver: SliverList.list(
            children: [
              Text(
                l.fmSpaceUsedBy(shown(_view == _View.folders ? path : usage.root), f.bytes(node.bytes)),
                style: context.text.titleLarge,
              ),
              if (disk != null && disk.total > 0) ...[
                const SizedBox(height: 10),
                UsageBar(fraction: (disk.total - disk.free) / disk.total),
                const SizedBox(height: 4),
                Text(l.fmFree(f.bytes(disk.free), f.bytes(disk.total)), style: muted),
              ],
              if (usage.cut) warning(l.fmSpaceCut),
              if (usage.mountsUnknown) warning(l.fmSpaceMountsUnknown),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final (v, label) in [
                    (_View.folders, l.fmSpaceFolders),
                    (_View.files, l.fmSpaceLargestFiles),
                    (_View.single, l.fmSpaceLargestFolders),
                  ])
                    ChoiceChip(label: Text(label), selected: _view == v, onSelected: (_) => setState(() => _view = v)),
                ],
              ),
              if (_view == _View.folders)
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    if (node.parent != null)
                      TextButton.icon(
                        onPressed: () => setState(() => _node = node.parent),
                        icon: const Icon(LucideIcons.cornerLeftUp, size: 18),
                        label: Text(l.fmSpaceUpTo),
                      ),
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).pop(path),
                      icon: const Icon(LucideIcons.folderOpen, size: 18),
                      label: Text(l.fmShowFolder),
                    ),
                  ],
                ),
            ],
          ),
        ),
        if (rows == 0)
          SliverToBoxAdapter(
            child: EmptyHint(icon: LucideIcons.folderOpen, text: l.fmEmpty),
          ),
        SliverList.builder(itemCount: rows, itemBuilder: (_, i) => row(i)),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          sliver: SliverList.list(
            children: [
              if (usage.skipped.isNotEmpty) ...[
                Text(l.fmSpaceSkipped, style: context.text.titleSmall),
                const SizedBox(height: 4),
                for (final s in usage.skipped.take(30))
                  Text(
                    '${shown(s.path)} · ${switch (s.why) {
                      UsageSkip.mount => l.fmSkipMount,
                      UsageSkip.network => l.fmSkipNetwork,
                      UsageSkip.virtual => l.fmSkipVirtual,
                      UsageSkip.denied => l.fmSkipDenied,
                    }}',
                    style: muted,
                  ),
                if (usage.skipped.length > 30) Text(l.andMore(usage.skipped.length - 30), style: muted),
                const SizedBox(height: 12),
              ],
              Text(l.fmSpaceNote, style: muted),
            ],
          ),
        ),
      ],
    );
  }
}

/// Name, size, and a bar that compares it with the others.
class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.size,
    required this.of,
    required this.total,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final int size;

  /// The length of a full bar.
  final int of;

  /// What the percentage refers to.
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final f = context.fmt;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
        child: Row(
          children: [
            Icon(icon, size: 22, color: context.colors.textMuted),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        flex: 3,
                        child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.text.bodyLarge),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        flex: 2,
                        child: Text(
                          total == 0 ? f.bytes(size) : '${f.bytes(size)} · ${f.percent(size / total)}',
                          textAlign: TextAlign.end,
                          style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    subtitle,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                  ),
                  const SizedBox(height: 6),
                  UsageBar(
                    fraction: of == 0 ? 0 : size / of,
                    height: 5,
                    // A large share is nothing to warn about here.
                    color: context.theme.colorScheme.primary,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
