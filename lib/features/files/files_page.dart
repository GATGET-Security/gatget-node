import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/container_files.dart';
import '../../app/data_providers.dart';
import '../../app/file_browser.dart';
import '../../app/file_clipboard.dart';
import '../../app/file_home.dart';
import '../../app/file_tabs.dart';
import '../../app/file_transfers.dart';
import '../../app/providers.dart';
import '../../app/remote_access.dart';
import '../../app/router.dart';
import '../../core/files/files.dart';
import '../../data/files/container_command.dart';
import '../../data/files/sftp_fs.dart';
import '../../data/maintenance/target.dart';
import '../../data/files/file_host.dart';
import '../../data/files/share_exception.dart';
import '../../data/ssh/ssh_host.dart';
import '../../data/ssh/ssh_session.dart';
import '../../ui/context_ext.dart';
import '../../ui/file_labels.dart';
import '../../ui/haptics.dart';
import '../../ui/widgets/add_button.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/host_badge.dart';
import '../terminal/ssh_prompts.dart';
import '../vpn/vpn_actions.dart';
import 'careful.dart';
import 'container_access.dart';
import 'file_access.dart';
import 'file_actions.dart';
import 'file_editor_page.dart';
import 'file_sheets.dart';
import 'host_pages.dart';

import 'package:go_router/go_router.dart';

import 'picture_page.dart';
import 'places.dart';
import 'transfers.dart';

/// The files of a saved SSH host, above the tabs of the app.
class FilesPage extends StatelessWidget {
  const FilesPage({super.key, required this.hostId, this.path, this.file});
  final String hostId;

  /// Where to start; the home directory without it.
  final String? path;

  /// Opened once the directory was read.
  final String? file;

  @override
  Widget build(BuildContext context) => FilePane(at: (host: hostId, tab: 0), start: path, file: file);
}

/// Leaves the files. The back gesture first goes back through the
/// directories.
class FilesBackButton extends StatelessWidget {
  const FilesBackButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    icon: const BackButtonIcon(),
    onPressed: () => context.closePage(),
  );
}

/// The menu at the very top right, wherever files are shown.
class FilesMenuButton extends StatelessWidget {
  const FilesMenuButton({super.key, required this.entries});
  final List<PopupMenuEntry<void>> Function() entries;

  @override
  Widget build(BuildContext context) => PopupMenuButton<void>(
    tooltip: context.l10n.more,
    icon: const Icon(Icons.more_vert_rounded),
    itemBuilder: (_) => entries(),
  );
}

/// One directory with everything that can be done there: a page of its own,
/// or a tab of the file manager.
class FilePane extends ConsumerStatefulWidget {
  const FilePane({
    super.key,
    required this.at,
    this.start,
    this.file,
    this.focused = true,
    this.menu = const [],
    this.tabs,
    this.beside = false,
  });
  final FilesAt at;
  final String? start;
  final String? file;

  /// Whether going back is about this one.
  final bool focused;

  /// More entries at the top of the menu.
  final List<PopupMenuEntry<void>> menu;

  /// The open tabs, below the title.
  final Widget? tabs;

  /// One of two next to each other: the way back and the menu are above both.
  final bool beside;

  @override
  ConsumerState<FilePane> createState() => FilePaneState();
}

class FilePaneState extends ConsumerState<FilePane> {
  late final SshPrompter _prompter = DialogSshPrompter(() => mounted ? context : null);
  late final FileTransfers _transfers = ref.read(fileTransfersProvider.notifier);
  late final FileBrowser _browser = ref.read(fileBrowserProvider(_at).notifier);
  late final _query = TextEditingController(text: ref.read(fileBrowserProvider(_at)).filter);
  StreamSubscription<Transfer>? _arrived;

  FilesAt get _at => widget.at;
  bool get _inTab => _at.tab != 0;

  /// Another tab or page may cover this one for hours.
  bool _visible = false;
  DateTime? _left;

  /// Whether this page read a directory yet. The browser may still know one
  /// from a page that is just going away. A tab keeps its place.
  late bool _started = _inTab;

  /// The file to begin with opens once, not again after a reconnect.
  late String? _file = widget.file;

  @override
  void initState() {
    super.initState();
    // Needed when the page ends, which may be before they were used.
    _browser;
    _query;
    _transfers.attach(_prompter);
    _arrived = _transfers.arrived.stream.listen((t) {
      if (!mounted || t.host.id != _at.host) return;
      final s = ref.read(fileBrowserProvider(_at));
      if (s.path == t.place || s.path == RemotePath.parent(t.place)) unawaited(_browser.changed());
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
      _browser.sleep();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _arrive());
  }

  @override
  void didUpdateWidget(FilePane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_inTab || widget.start == oldWidget.start && widget.file == oldWidget.file) return;
    _file = widget.file;
    if (widget.start != null || widget.file != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_start()));
    }
  }

  /// Reads the first directory. Coming back to the page, it reads the
  /// current one again: the terminal or someone else may have changed it.
  void _arrive() {
    if (!mounted || !_visible) return;
    _browser.wake();
    final s = ref.read(fileBrowserProvider(_at));
    if (_started && s.loading) return;
    if (!_started || s.files == null && s.error == null) {
      // Also after switching the server or changing the host, which ended
      // the connection.
      unawaited(_start());
      return;
    }
    _browser.prompter = _prompter;
    if (_takeFile() case final file?) return unawaited(_openFile(file));
    final left = _left;
    final away = left == null ? _inTab : DateTime.now().difference(left) >= const Duration(seconds: 3);
    if (away && s.files != null && s.selected.isEmpty && !s.finding) unawaited(_browser.refresh());
  }

  String? _takeFile() {
    final file = _inTab ? ref.read(fileTabsProvider.notifier).takePending(_at.tab) : _file;
    _file = null;
    return file;
  }

  Future<void> _start() async {
    if (!mounted || ref.read(fileHostsProvider).byId(_at.host) == null) return;
    _started = true;
    _query.clear();
    _browser
      ..prompter = _prompter
      ..restart();
    final file = _inTab ? ref.read(fileTabsProvider).pending?.file : _file;
    await _browser.open(widget.start ?? (file == null ? null : RemotePath.parent(file)));
    if (mounted && file != null && _takeFile() == file) await _openFile(file);
  }

  /// Opens [file], whose directory was just read.
  Future<void> _openFile(String file) async {
    final s = ref.read(fileBrowserProvider(_at));
    // The user went on meanwhile, and the file must not open later either.
    if (!_visible || s.path != RemotePath.parent(file)) return;
    // A directory that may not be listed can still hold a readable file.
    final reached = s.files != null || (s.error is RemoteFsException && !_unreachable(s.error!));
    final host = ref.read(fileHostsProvider).byId(_at.host);
    if (reached && host != null) await openFileEditor(context, host, file, at: _at);
  }

  static bool _unreachable(Object e) =>
      e is RemoteFsException && (e.kind == FileFailure.lost || e.detail == SftpConnection.noSftp);

  @override
  void dispose() {
    _transfers.detach(_prompter);
    unawaited(_arrived?.cancel());
    if (identical(_browser.prompter, _prompter)) _browser.prompter = null;
    _browser.sleep();
    _query.dispose();
    super.dispose();
  }

  void _go(String path) {
    _query.clear();
    unawaited(_browser.go(path));
  }

  void _tap(FileActions actions, RemoteFile f, {required bool selecting}) {
    if (selecting) {
      Haptics.selection(ref);
      return _browser.toggle(f);
    }
    if (f.isDirectory && !f.hasUnreadableName) return _go(f.path);
    if (f.hasUnreadableName) return unawaited(actions.show(f));
    if (isPicture(f)) return unawaited(openPicture(context, actions.host, f, at: _at));
    if (ArchiveFormat.of(f.name) != null && f.isFile) return unawaited(actions.extract(f));
    unawaited(mayBeText(f) ? openFileEditor(context, actions.host, f.path, at: _at) : actions.show(f));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final host = ref.watch(fileHostsProvider.select((hosts) => hosts.where((h) => h.id == _at.host).firstOrNull));
    if (host == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l.fmTitle)),
        body: Center(
          child: EmptyHint(icon: LucideIcons.serverOff, text: l.fmNoHost),
        ),
      );
    }
    if (_inTab) {
      ref.listen(fileTabsProvider.select((t) => t.pending), (_, p) {
        if (p?.tab == _at.tab) WidgetsBinding.instance.addPostFrameCallback((_) => _arrive());
      });
    }
    final s = ref.watch(fileBrowserProvider(_at));
    final clip = ref.watch(fileClipboardProvider);
    final selecting = s.selected.isNotEmpty;
    final actions = FileActions(context, ref, host, at: _at);
    return PopScope(
      canPop: !widget.focused || !_browser.canGoBack,
      onPopInvokedWithResult: (popped, _) {
        if (popped || !widget.focused) return;
        if (s.selected.isEmpty) _query.clear();
        _browser.back();
      },
      child: Scaffold(
        primary: !_inTab,
        appBar: selecting ? _selectionBar(s) : _bar(host, s),
        body: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?widget.tabs,
              if (s.finding) _searchField(s),
              if (s.path != null && !s.finding)
                _PathBar(host: host, path: s.path!, onOpen: _go, onHome: () => unawaited(_browser.go('~'))),
              Expanded(
                child: _FileList(
                  // The place in one directory says nothing about another.
                  key: ValueKey((_at, s.path)),
                  browser: _browser,
                  state: s,
                  onTap: (f) => _tap(actions, f, selecting: selecting),
                  onLongPress: (f) {
                    Haptics.selection(ref);
                    _browser.toggle(f);
                  },
                  onMore: (f) => unawaited(actions.show(f)),
                  onRetry: _browser.refresh,
                  onRefresh: _browser.refresh,
                  errorActions: s.files != null || s.error == null ? const [] : _errorActions(host, s.error!),
                ),
              ),
              if (selecting)
                _SelectionActions(actions: actions, browser: _browser)
              else if (clip != null)
                _ClipboardBar(clipboard: clip, here: host, busy: s.loading || s.files == null, onPaste: actions.paste),
              if (widget.focused) const TransferBar(),
            ],
          ),
        ),
        floatingActionButton: selecting || clip != null || s.files == null || s.finding
            ? null
            : Padding(
                // Above the line of the transfers.
                padding: EdgeInsets.only(bottom: ref.watch(fileTransfersProvider.select((t) => t.isEmpty)) ? 0 : 56),
                child: AddButton(tooltip: l.fmAdd, onPressed: () => _add(actions)),
              ),
      ),
    );
  }

  /// What helps against [error], as far as the app can tell.
  List<Widget> _errorActions(FileHost host, Object error) {
    final l = context.l10n;
    // A container has no connection of its own: that is the one of its node.
    final container = host.container;
    final way = container?.nodeHost ?? host;
    Widget button(String label, VoidCallback onPressed) => OutlinedButton(onPressed: onPressed, child: Text(label));
    final edit = [
      if (!way.demo) ...[
        button(way.kind.isShare ? l.shEdit : l.sshEditHost, () => unawaited(editFileHost(context, way))),
        if (way.kind != FileHostKind.device)
          button(way.kind.isShare ? l.shDiagnose : l.dgTitle, () => unawaited(diagnoseFileHost(context, way))),
      ],
    ];
    return switch (error) {
      SshException() ||
      ShareException() => [...pathActions(context, ref, ref.watch(connectionStatusProvider).problem), ...edit],
      ContainerException(problem: ContainerProblem.stopped) => [
        button(l.ctToContainer, () => unawaited(context.push(Routes.instance(container!.vmid)))),
      ],
      ContainerException(problem: ContainerProblem.notHere || ContainerProblem.changed) => [
        button(l.ctLookAgain, () => unawaited(_reopen(host))),
      ],
      ContainerException(problem: ContainerProblem.noServer) => [
        button(l.ctOwnSsh, () => unawaited(_reopen(host, own: true))),
      ],
      MaintenanceException() when container != null => edit,
      RemoteFsException(kind: FileFailure.unsupported) when container == null => edit,
      _ => const [],
    };
  }

  /// Looks for the container of [host] again: it may have moved to another
  /// node, or be another one by now. With [own] over SSH of its own.
  Future<void> _reopen(FileHost host, {bool own = false}) async {
    final server = ref.read(activeServerProvider)?.id;
    if (server == null) return;
    if (!own) {
      try {
        final _ = await ref.refresh(overviewProvider.future);
      } on Object {
        // openContainer says what is missing.
      }
      if (!mounted) return;
    }
    final target = ref
        .read(knownSystemsProvider(server))
        .map((s) => s.target)
        .where((t) => t.vmid == host.container!.vmid && isContainer(t))
        .firstOrNull;
    if (target == null) return context.showSnack(context.l10n.ctGone, error: true);
    final next = own ? await chooseFileHost(context, ref, target) : await openContainer(context, ref, target);
    if (next == null || !mounted) return;
    if (next.id == host.id) return _browser.refresh();
    context.go(Routes.filesOf(next.id));
  }

  PreferredSizeWidget _bar(FileHost host, BrowserState s) {
    final l = context.l10n;
    return AppBar(
      automaticallyImplyLeading: false,
      leading: widget.beside ? null : const FilesBackButton(),
      titleSpacing: widget.beside ? 16 : 0,
      title: Row(
        children: [
          HostBadge(host, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  host.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleMedium?.copyWith(fontSize: 17, height: 1.25),
                ),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        switch (host.container) {
                          null => host.address,
                          final c => '${l.ctWhere(c.vmid, c.node)} · ${l.ctVia}',
                        },
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                      ),
                    ),
                    RootSign(host),
                  ],
                ),
              ],
            ),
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
                  _query.clear();
                  _browser.find(on: !s.finding);
                },
        ),
        if (!widget.beside) FilesMenuButton(entries: menu),
      ],
    );
  }

  /// Everything that can be done here besides the files themselves.
  List<PopupMenuEntry<void>> menu() {
    final l = context.l10n;
    final host = ref.read(fileHostsProvider).byId(_at.host);
    if (host == null) return const [];
    final path = ref.read(fileBrowserProvider(_at)).path;
    final actions = FileActions(context, ref, host, at: _at);
    PopupMenuItem<void> item(IconData icon, String label, VoidCallback onTap) => PopupMenuItem(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 14),
          Expanded(child: Text(label)),
        ],
      ),
    );
    return [
      ...widget.menu,
      if (widget.menu.isNotEmpty) const PopupMenuDivider(),
      item(LucideIcons.arrowUpDown, l.fmView, () => unawaited(showFileViewSheet(context))),
      item(LucideIcons.refreshCw, l.refresh, () => unawaited(_browser.refresh())),
      item(LucideIcons.cornerDownRight, l.fmGoTo, () => unawaited(_goTo())),
      if (path != null) ...[
        item(LucideIcons.clipboardCopy, l.fmCopyPath, () async {
          await Clipboard.setData(ClipboardData(text: path));
          if (mounted) context.showSnack(l.copied);
        }),
        const PopupMenuDivider(),
        if (!host.kind.isShare)
          item(
            LucideIcons.squareTerminal,
            host.container == null ? l.fmTerminalHere : l.ctConsole,
            () => actions.terminal(path),
          ),
        item(LucideIcons.chartPie, l.fmFindSpace, () => actions.space(path)),
      ],
      // Only where nobody else can look into it.
      if (host.traits.rights) item(LucideIcons.trash2, l.fmTrash, actions.trash),
      item(LucideIcons.arrowDownUp, l.fmTransfers, () => unawaited(showTransfersSheet(context))),
    ];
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

/// Quick access, and the path as buttons. The end, where the user is, stays
/// in view.
class _PathBar extends ConsumerWidget {
  const _PathBar({required this.host, required this.path, required this.onOpen, required this.onHome});
  final FileHost host;
  final String path;
  final void Function(String) onOpen;
  final VoidCallback onHome;

  Future<void> _places(BuildContext context) async {
    final place = await showPlacesSheet(context, host);
    if (place == null || !context.mounted) return;
    place == '~' ? onHome() : onOpen(place);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final parts = RemotePath.ancestors(path);
    final favorite = ref.watch(fileFavoritesProvider(host.id)).any((p) => p.path == path);
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          const SizedBox(width: 6),
          IconButton(
            tooltip: l.fmPlaces,
            icon: const Icon(LucideIcons.folderHeart, size: 21),
            onPressed: () => unawaited(_places(context)),
          ),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true,
                padding: const EdgeInsets.only(right: 8),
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
          ),
          // About the folder, so next to its name.
          IconButton(
            tooltip: favorite ? l.removeFavorite : l.addFavorite,
            icon: Icon(
              favorite ? Icons.star_rounded : LucideIcons.star,
              size: 21,
              color: favorite ? context.colors.warning : null,
            ),
            onPressed: () {
              Haptics.selection(ref);
              unawaited(ref.read(fileFavoritesProvider(host.id).notifier).toggle(path));
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

class _FileList extends ConsumerStatefulWidget {
  const _FileList({
    super.key,
    required this.browser,
    required this.state,
    required this.onTap,
    required this.onLongPress,
    required this.onMore,
    required this.onRetry,
    required this.onRefresh,
    this.errorActions = const [],
  });

  final FileBrowser browser;
  final BrowserState state;
  final void Function(RemoteFile) onTap;
  final void Function(RemoteFile) onLongPress;
  final void Function(RemoteFile) onMore;
  final Future<void> Function() onRetry;
  final Future<void> Function() onRefresh;
  final List<Widget> errorActions;

  @override
  ConsumerState<_FileList> createState() => _FileListState();
}

class _FileListState extends ConsumerState<_FileList> {
  List<RemoteFile> _shown = const [];
  Object? _of;
  late final String _path = widget.state.path ?? '';
  late final ScrollController _scroll = ScrollController(initialScrollOffset: widget.browser.offsets[_path] ?? 0)
    ..addListener(() => widget.browser.offsets[_path] = _scroll.offset);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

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
          child: ErrorPanel(error: s.error!, onRetry: () => unawaited(widget.onRetry()), actions: widget.errorActions),
        ),
      );
    }
    if (s.files == null) return const Center(child: LoadingPanel());
    final view = ref.watch(fileViewProvider);
    final files = _visible(s, view);
    final hiddenOnly = files.isEmpty && s.files!.isNotEmpty && s.filter.isEmpty;
    final space = s.space;
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView.builder(
        controller: _scroll,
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
            rights: view.rights,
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
    required this.rights,
    required this.base,
    required this.selecting,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    required this.onMore,
  });

  final RemoteFile file;

  /// Whether permissions and owner show as well.
  final bool rights;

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
    final access = [
      if (rights && f.permissions != null && f.type != RemoteFileType.link) f.permissions!,
      if (rights && f.ownerLabel != null) '${f.ownerLabel}:${f.groupLabel}',
    ].join('  ');
    final below = base == null ? null : RemotePath.parent(f.path);
    return Material(
      color: selected ? context.theme.colorScheme.primary.withValues(alpha: 0.12) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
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
                    if (access.isNotEmpty) Text(access, style: monoStyle(context).copyWith(fontSize: 12)),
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
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: context.text.labelMedium?.copyWith(color: danger ? context.colors.danger : null),
                ),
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
          action(LucideIcons.archive, l.fmCompressDo, () => unawaited(actions.compress(browser.selection))),
          action(LucideIcons.trash2, l.delete, () => unawaited(actions.delete(browser.selection)), danger: true),
        ],
      ),
    );
  }
}

class _ClipboardBar extends ConsumerWidget {
  const _ClipboardBar({required this.clipboard, required this.here, required this.busy, required this.onPaste});
  final FileClipboard clipboard;

  /// The system the button copies to.
  final FileHost here;
  final bool busy;
  final Future<void> Function() onPaste;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final n = clipboard.files.length;
    final what = n == 1 ? shown(clipboard.files.single.name) : l.fmEntries(n);
    final from = clipboard.host;
    final other = from.id != here.id;
    final hosts = ref.watch(fileHostsProvider);
    return Material(
      color: context.theme.colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                HostBadge(from, size: 24),
                if (other) ...[
                  const SizedBox(width: 4),
                  Icon(LucideIcons.arrowRight, size: 16, color: context.colors.textMuted),
                  const SizedBox(width: 4),
                  HostBadge(here, size: 24),
                ],
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        clipboard.move && !other
                            ? l.fmClipMove(from.nameAmong(hosts), what)
                            : l.fmClipCopy(from.nameAmong(hosts), what),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(l.fmClipWhere, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: ref.read(fileClipboardProvider.notifier).clear,
                    child: Text(l.cancel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: busy ? null : () => unawaited(onPaste()),
                    child: Text(
                      other
                          ? l.fmCopyHereTo(here.nameAmong(hosts))
                          : clipboard.move
                          ? l.fmMoveHere
                          : l.fmCopyHere,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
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
