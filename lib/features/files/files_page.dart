import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_browser.dart';
import '../../app/file_transfers.dart';
import '../../app/router.dart';
import '../../app/ssh_providers.dart';
import '../../core/files/files.dart';
import '../../data/files/sftp_fs.dart';
import '../../data/ssh/ssh_host.dart';
import '../../data/ssh/ssh_session.dart';
import '../../ui/context_ext.dart';
import '../../ui/file_labels.dart';
import '../../ui/haptics.dart';
import '../../ui/widgets/add_button.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../terminal/ssh_prompts.dart';
import 'file_actions.dart';
import 'file_editor_page.dart';
import 'file_sheets.dart';
import 'transfers.dart';

/// The files of a saved SSH host.
class FilesPage extends ConsumerStatefulWidget {
  const FilesPage({super.key, required this.hostId, this.tab = false, this.path, this.file});
  final String hostId;

  /// Shown in the tab "Files", not above the tabs.
  final bool tab;

  /// Where to start; the home directory without it.
  final String? path;

  /// Opened once the directory was read.
  final String? file;

  @override
  ConsumerState<FilesPage> createState() => _FilesPageState();
}

class _FilesPageState extends ConsumerState<FilesPage> {
  late final SshPrompter _prompter = DialogSshPrompter(() => mounted ? context : null);
  late final FileTransfers _transfers = ref.read(fileTransfersProvider.notifier);
  final _query = TextEditingController();
  final _history = <String>[];
  bool _searching = false;
  StreamSubscription<Transfer>? _arrived;

  FilesAt get _at => (host: widget.hostId, tab: widget.tab);
  FileBrowser get _browser => ref.read(fileBrowserProvider(_at).notifier);

  /// Another tab or page may cover this one for hours.
  bool _visible = false;
  DateTime? _left;

  /// Whether this page read a directory yet. The browser may still know one
  /// from a page that is just going away.
  bool _started = false;

  /// The file to begin with opens once, not again after a reconnect.
  bool _fileOpened = false;

  @override
  void initState() {
    super.initState();
    _transfers.attach(_prompter);
    _arrived = _transfers.arrived.stream.listen((t) {
      if (!mounted || t.host.id != widget.hostId) return;
      final s = ref.read(fileBrowserProvider(_at));
      if (s.path == t.place) unawaited(_browser.changed());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible == _visible) return;
    _visible = visible;
    if (!visible) {
      _left = DateTime.now();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _arrive());
  }

  @override
  void didUpdateWidget(FilesPage old) {
    super.didUpdateWidget(old);
    if (widget.path == old.path && widget.file == old.file) return;
    _fileOpened = false;
    if (widget.path != null || widget.file != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_start()));
    }
  }

  /// Reads the first directory. Coming back to the page, it reads the
  /// current one again: the terminal or someone else may have changed it.
  void _arrive() {
    if (!mounted || !_visible) return;
    final s = ref.read(fileBrowserProvider(_at));
    if (_started && s.loading) return;
    if (!_started || s.files == null && s.error == null) {
      // Also after switching the server or changing the host, which ended
      // the connection.
      unawaited(_start());
      return;
    }
    final left = _left;
    if (left == null || DateTime.now().difference(left) < const Duration(seconds: 3)) return;
    if (s.files != null && s.selected.isEmpty && !_searching) unawaited(_browser.refresh());
  }

  Future<void> _start() async {
    if (!mounted || ref.read(sshHostsProvider.notifier).byId(widget.hostId) == null) return;
    _started = true;
    _history.clear();
    _browser
      ..prompter = _prompter
      ..filter('');
    final file = _fileOpened ? null : widget.file;
    final path = widget.path;
    await _browser.open(path);
    if (file == null || !mounted) return;
    // A directory that may not be listed can still hold a readable file.
    final s = ref.read(fileBrowserProvider(_at));
    // The user went on meanwhile, and the file must not open later either.
    if (!_visible || path != null && s.path != path) {
      _fileOpened = true;
      return;
    }
    final reached = s.files != null || (s.error is RemoteFsException && !_unreachable(s.error!));
    final host = ref.read(sshHostsProvider.notifier).byId(widget.hostId);
    if (!reached || host == null) return;
    _fileOpened = true;
    await openFileEditor(context, host, file, tab: widget.tab);
  }

  static bool _unreachable(Object e) =>
      e is RemoteFsException && (e.kind == FileFailure.lost || e.detail == SftpConnection.noSftp);

  @override
  void dispose() {
    _transfers.detach(_prompter);
    unawaited(_arrived?.cancel());
    _query.dispose();
    super.dispose();
  }

  void _go(String path) {
    final from = ref.read(fileBrowserProvider(_at)).path;
    if (from != null && from != path) _history.add(from);
    _closeSearch();
    unawaited(_browser.open(path));
  }

  void _closeSearch() {
    _query.clear();
    if (_searching) setState(() => _searching = false);
  }

  /// Back undoes the latest step first and leaves at the end.
  void _back(BrowserState s) {
    if (s.selected.isNotEmpty) return _browser.clearSelection();
    if (_searching) {
      _closeSearch();
      return _browser.filter('');
    }
    if (_history.isNotEmpty) unawaited(_browser.open(_history.removeLast()));
    setState(() {});
  }

  void _tap(FileActions actions, RemoteFile f, {required bool selecting}) {
    if (selecting) {
      Haptics.selection(ref);
      return _browser.toggle(f);
    }
    if (f.isDirectory && !f.hasUnreadableName) return _go(f.path);
    if (mayBeText(f) && !f.hasUnreadableName) {
      unawaited(openFileEditor(context, actions.host, f.path, tab: widget.tab));
    } else {
      unawaited(actions.show(f));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final host = ref.watch(sshHostsProvider.select((hosts) => hosts.where((h) => h.id == widget.hostId).firstOrNull));
    if (host == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l.fmTitle)),
        body: Center(
          child: EmptyHint(icon: LucideIcons.serverOff, text: l.fmNoHost),
        ),
      );
    }
    final s = ref.watch(fileBrowserProvider(_at));
    final selecting = s.selected.isNotEmpty;
    final actions = FileActions(context, ref, host, tab: widget.tab);
    return PopScope(
      canPop: _history.isEmpty && !selecting && !_searching,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _back(s);
      },
      child: Scaffold(
        appBar: selecting ? _selectionBar(s) : _bar(host, s),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_searching) _searchField(s),
              if (s.path != null && !_searching) _Breadcrumbs(path: s.path!, onOpen: _go),
              // Not where the list would have no room, as on a phone held sideways.
              if (!_searching && !selecting && MediaQuery.sizeOf(context).height >= 480)
                _Favorites(hostId: host.id, path: s.path, onOpen: _go),
              Expanded(
                child: _FileList(
                  state: s,
                  onTap: (f) => _tap(actions, f, selecting: selecting),
                  onLongPress: (f) {
                    Haptics.selection(ref);
                    _browser.toggle(f);
                  },
                  onMore: (f) => unawaited(actions.show(f)),
                  onRetry: _browser.refresh,
                  onRefresh: _browser.refresh,
                ),
              ),
              if (selecting)
                _SelectionActions(actions: actions, browser: _browser)
              else if (s.clipboard != null)
                _ClipboardBar(clipboard: s.clipboard!, busy: s.loading, browser: _browser, onPaste: actions.paste),
              const TransferBar(),
            ],
          ),
        ),
        floatingActionButton: selecting || s.clipboard != null || s.files == null || _searching
            ? null
            : Padding(
                // Above the line of the transfers.
                padding: EdgeInsets.only(bottom: ref.watch(fileTransfersProvider.select((t) => t.isEmpty)) ? 0 : 56),
                child: AddButton(tooltip: l.fmAdd, onPressed: () => _add(actions)),
              ),
      ),
    );
  }

  PreferredSizeWidget _bar(SshHost host, BrowserState s) {
    final l = context.l10n;
    final path = s.path;
    final favorite = path != null && ref.watch(fileFavoritesProvider(host.id)).contains(path);
    return AppBar(
      // The arrow leaves; the back gesture first goes back through the
      // directories.
      leading: IconButton(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        icon: const BackButtonIcon(),
        onPressed: () => context.closePage(),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.fmTitle),
          Text(
            host.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: l.fmSearch,
          icon: const Icon(LucideIcons.search),
          onPressed: s.files == null
              ? null
              : () {
                  if (_searching) {
                    _closeSearch();
                    _browser.filter('');
                  } else {
                    setState(() => _searching = true);
                  }
                },
        ),
        IconButton(
          tooltip: favorite ? l.removeFavorite : l.addFavorite,
          icon: Icon(favorite ? Icons.star_rounded : LucideIcons.star, color: favorite ? context.colors.warning : null),
          onPressed: path == null
              ? null
              : () {
                  Haptics.selection(ref);
                  unawaited(ref.read(fileFavoritesProvider(host.id).notifier).toggle(path));
                },
        ),
        PopupMenuButton<void>(
          tooltip: l.more,
          icon: const Icon(Icons.more_vert_rounded),
          itemBuilder: (_) => [
            PopupMenuItem(onTap: () => unawaited(showFileViewSheet(context)), child: Text(l.fmView)),
            PopupMenuItem(onTap: () => unawaited(_browser.refresh()), child: Text(l.refresh)),
            PopupMenuItem(onTap: () => unawaited(_goTo()), child: Text(l.fmGoTo)),
            if (path != null)
              PopupMenuItem(
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: path));
                  if (mounted) context.showSnack(l.copied);
                },
                child: Text(l.fmCopyPath),
              ),
            PopupMenuItem(onTap: () => unawaited(showTransfersSheet(context)), child: Text(l.fmTransfers)),
            PopupMenuItem(onTap: () => context.go(Routes.sshTerminal(host.id)), child: Text(l.terminalTitle)),
          ],
        ),
      ],
    );
  }

  PreferredSizeWidget _selectionBar(BrowserState s) {
    final l = context.l10n;
    return AppBar(
      leading: IconButton(tooltip: l.close, icon: const Icon(LucideIcons.x), onPressed: _browser.clearSelection),
      title: Text(l.fmSelected(s.selected.length)),
      actions: [
        IconButton(
          tooltip: l.fmSelectAll,
          icon: const Icon(LucideIcons.listChecks),
          onPressed: () => _browser.selectAll(ref.read(fileViewProvider)),
        ),
      ],
    );
  }

  Widget _searchField(BrowserState s) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _query,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l.fmSearchHint,
              prefixIcon: const Icon(LucideIcons.search, size: 20),
              suffixIcon: s.searching
                  ? IconButton(
                      tooltip: l.cancel,
                      icon: const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.2)),
                      onPressed: _browser.stopSearch,
                    )
                  : null,
            ),
            onChanged: _browser.filter,
            onSubmitted: (_) => unawaited(_browser.searchBelow()),
          ),
          if (s.filter.trim().isNotEmpty && s.found == null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => unawaited(_browser.searchBelow()),
                icon: const Icon(LucideIcons.folderSearch, size: 18),
                label: Text(l.fmSearchBelow),
              ),
            ),
          if (s.found != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text(
                s.found!.length >= FileBrowser.maxFound ? l.fmFoundMany(s.found!.length) : l.fmFound(s.found!.length),
                style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _goTo() async {
    final l = context.l10n;
    final at = ref.read(fileBrowserProvider(_at)).path ?? RemotePath.root;
    final path = await showDialog<String>(
      context: context,
      builder: (_) => _PathDialog(title: l.fmGoTo, initial: at),
    );
    if (path != null && mounted) _go(RemotePath.normalize(path));
  }

  Future<void> _add(FileActions actions) async {
    final l = context.l10n;
    final choice = await showAppSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, (icon, label)) in [
              (LucideIcons.upload, l.fmUpload),
              (LucideIcons.folderPlus, l.fmNewFolder),
              (LucideIcons.filePlus, l.fmNewFile),
            ].indexed)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: Icon(icon),
                title: Text(label),
                onTap: () => Navigator.of(context).pop(i),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    await switch (choice) {
      0 => actions.upload(),
      1 => actions.createFolder(),
      _ => actions.createFile(),
    };
  }
}

class _PathDialog extends StatefulWidget {
  const _PathDialog({required this.title, required this.initial});
  final String title;
  final String initial;

  @override
  State<_PathDialog> createState() => _PathDialogState();
}

class _PathDialogState extends State<_PathDialog> {
  late final _path = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _path.dispose();
    super.dispose();
  }

  void _done() {
    if (_path.text.trim().startsWith('/')) Navigator.of(context).pop(_path.text.trim());
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.title),
    content: TextField(
      controller: _path,
      autofocus: true,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: TextInputType.url,
      decoration: InputDecoration(labelText: context.l10n.fmPath, hintText: '/etc'),
      onSubmitted: (_) => _done(),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.l10n.cancel)),
      FilledButton(onPressed: _done, child: Text(context.l10n.fmOpenFolder)),
    ],
  );
}

/// The path as buttons. The end, where the user is, stays in view.
class _Breadcrumbs extends StatelessWidget {
  const _Breadcrumbs({required this.path, required this.onOpen});
  final String path;
  final void Function(String) onOpen;

  @override
  Widget build(BuildContext context) {
    final parts = RemotePath.ancestors(path);
    return SizedBox(
      height: 48,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              for (final (i, p) in parts.indexed) ...[
                if (i > 1) Text('/', style: TextStyle(color: context.colors.textMuted)),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(40, 48),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    foregroundColor: p == path ? context.theme.colorScheme.onSurface : null,
                  ),
                  onPressed: () => onOpen(p),
                  child: Text(i == 0 ? '/' : shown(RemotePath.name(p))),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Favorites extends ConsumerWidget {
  const _Favorites({required this.hostId, required this.path, required this.onOpen});
  final String hostId;
  final String? path;
  final void Function(String) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(fileFavoritesProvider(hostId));
    if (favorites.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
        itemCount: favorites.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) => Center(
          child: ActionChip(
            tooltip: shown(favorites[i]),
            avatar: Icon(Icons.star_rounded, size: 16, color: context.colors.warning),
            label: Text(shown(RemotePath.name(favorites[i]))),
            onPressed: favorites[i] == path ? null : () => onOpen(favorites[i]),
          ),
        ),
      ),
    );
  }
}

class _FileList extends ConsumerStatefulWidget {
  const _FileList({
    required this.state,
    required this.onTap,
    required this.onLongPress,
    required this.onMore,
    required this.onRetry,
    required this.onRefresh,
  });

  final BrowserState state;
  final void Function(RemoteFile) onTap;
  final void Function(RemoteFile) onLongPress;
  final void Function(RemoteFile) onMore;
  final Future<void> Function() onRetry;
  final Future<void> Function() onRefresh;

  @override
  ConsumerState<_FileList> createState() => _FileListState();
}

class _FileListState extends ConsumerState<_FileList> {
  List<RemoteFile> _shown = const [];
  Object? _of;

  /// Sorting thousands of names is not repeated for every tap.
  List<RemoteFile> _visible(BrowserState s, FileView view) {
    final key = (s.files, s.found, s.filter, view);
    if (key != _of) {
      _of = key;
      _shown = s.visible(view);
    }
    return _shown;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = widget.state;
    if (s.files == null && s.error != null) {
      return Center(
        child: SingleChildScrollView(
          child: ErrorPanel(error: s.error!, onRetry: () => unawaited(widget.onRetry())),
        ),
      );
    }
    if (s.files == null) return const Center(child: LoadingPanel());
    final files = _visible(s, ref.watch(fileViewProvider));
    final hiddenOnly = files.isEmpty && s.files!.isNotEmpty && s.filter.isEmpty;
    final space = s.space;
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView.builder(
        key: PageStorageKey('files-${s.path}'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AddButton.clearance),
        itemCount: files.length + 2,
        itemBuilder: (context, i) {
          if (i == 0) {
            if (s.error != null) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: StaleBanner(error: s.error!, onRetry: () => unawaited(widget.onRetry())),
              );
            }
            if (files.isEmpty && !s.searching) {
              return EmptyHint(
                icon: s.filter.isEmpty ? LucideIcons.folderOpen : LucideIcons.searchX,
                text: s.filter.isNotEmpty
                    ? l.fmNothingFound
                    : hiddenOnly
                    ? l.fmOnlyHidden
                    : l.fmEmpty,
              );
            }
            return s.loading ? const LinearProgressIndicator(minHeight: 2) : const SizedBox.shrink();
          }
          if (i == files.length + 1) {
            return space == null || s.filter.isNotEmpty
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Text(
                      l.fmFree(context.fmt.bytes(space.free), context.fmt.bytes(space.total)),
                      textAlign: TextAlign.center,
                      style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                    ),
                  );
          }
          final f = files[i - 1];
          return _FileRow(
            file: f,
            base: s.found == null ? null : s.path,
            selecting: s.selected.isNotEmpty,
            selected: s.selected.contains(f.path),
            onTap: () => widget.onTap(f),
            onLongPress: () => widget.onLongPress(f),
            onMore: () => widget.onMore(f),
          );
        },
      ),
    );
  }
}

class _FileRow extends StatelessWidget {
  const _FileRow({
    required this.file,
    required this.base,
    required this.selecting,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    required this.onMore,
  });

  final RemoteFile file;

  /// Search results show where they are, seen from here.
  final String? base;
  final bool selecting;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = file;
    final c = context.colors;
    final muted = context.text.bodySmall?.copyWith(color: c.textMuted);
    final facts = [
      if (f.isFile) context.fmt.bytes(f.size),
      if (f.modified != null) context.fmt.dateTime(f.modified!.toLocal()),
    ].join(' · ');
    final rights = [
      if (f.permissions != null && f.type != RemoteFileType.link) f.permissions!,
      if (f.ownerLabel != null) '${f.ownerLabel}:${f.groupLabel}',
    ].join('  ');
    final below = base == null ? null : RemotePath.parent(f.path);
    return Material(
      color: selected ? context.theme.colorScheme.primary.withValues(alpha: 0.12) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 9, 4, 9),
          child: Row(
            children: [
              Icon(
                fileIcon(f),
                size: 24,
                color: f.isDirectory ? context.theme.colorScheme.primary : (f.isHidden ? c.textMuted : null),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      f.target == null ? shown(f.name) : '${shown(f.name)} → ${shown(f.target!)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                    ),
                    if (below != null) Text(shown(below), maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
                    if (facts.isNotEmpty) Text(facts, style: muted),
                    if (rights.isNotEmpty) Text(rights, style: monoStyle(context).copyWith(fontSize: 12)),
                  ],
                ),
              ),
              if (selecting)
                Checkbox(
                  value: selected,
                  semanticLabel: shown(f.name),
                  onChanged: f.hasUnreadableName ? null : (_) => onTap(),
                )
              else
                IconButton(
                  tooltip: l.fmActionsFor(shown(f.name)),
                  icon: Icon(Icons.more_vert_rounded, color: c.textMuted),
                  onPressed: onMore,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What can be done with several files, within reach of the thumb.
class _SelectionActions extends StatelessWidget {
  const _SelectionActions({required this.actions, required this.browser});
  final FileActions actions;
  final FileBrowser browser;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget action(IconData icon, String label, VoidCallback onTap, {bool danger = false}) => Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: danger ? context.colors.danger : null),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelMedium?.copyWith(color: danger ? context.colors.danger : null),
              ),
            ],
          ),
        ),
      ),
    );
    return Material(
      color: context.theme.colorScheme.surfaceContainerHigh,
      child: Row(
        children: [
          action(LucideIcons.download, l.fmDownload, () => unawaited(actions.download(browser.selection))),
          action(LucideIcons.copy, l.copy, () => browser.take(browser.selection, move: false)),
          action(LucideIcons.folderInput, l.fmMove, () => browser.take(browser.selection, move: true)),
          action(LucideIcons.trash2, l.delete, () => unawaited(actions.delete(browser.selection)), danger: true),
        ],
      ),
    );
  }
}

class _ClipboardBar extends StatelessWidget {
  const _ClipboardBar({required this.clipboard, required this.busy, required this.browser, required this.onPaste});
  final FileClipboard clipboard;
  final bool busy;
  final FileBrowser browser;
  final Future<void> Function() onPaste;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final n = clipboard.files.length;
    return Material(
      color: context.theme.colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${n == 1 ? shown(clipboard.files.single.name) : l.fmSelected(n)} – ${clipboard.move ? l.fmMoveWhere : l.fmCopyWhere}',
              style: context.text.bodyMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(onPressed: browser.dropClipboard, child: Text(l.cancel)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: busy ? null : () => unawaited(onPaste()),
                    child: Text(clipboard.move ? l.fmMoveHere : l.fmCopyHere, textAlign: TextAlign.center),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
