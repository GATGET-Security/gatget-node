import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/container_files.dart';
import '../../app/file_browser.dart';
import '../../app/file_tabs.dart';
import '../../app/router.dart';
import '../../core/files/files.dart';
import '../../data/files/file_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/host_badge.dart';
import 'files_page.dart';

/// What a tab is called: the folder it shows.
String fileTabTitle(BuildContext context, WidgetRef ref, FileTab tab) {
  final path = ref.watch(fileBrowserProvider(tab.at).select((s) => s.path)) ?? tab.start;
  return path == null || path == '~' ? context.l10n.fmHomeFolder : shown(RemotePath.name(path));
}

/// The open directories of the file manager. The address names what to open;
/// after that the tabs decide what is shown.
class FileTabsPage extends ConsumerStatefulWidget {
  const FileTabsPage({super.key, required this.hostId, this.path, this.file});
  final String hostId;
  final String? path;
  final String? file;

  /// From here on two directories fit next to each other.
  static const twoPanes = 720.0;

  @override
  ConsumerState<FileTabsPage> createState() => _FileTabsPageState();
}

class _FileTabsPageState extends ConsumerState<FileTabsPage> {
  bool _opened = false;

  /// Moves with the active tab, and keeps how far it was scrolled.
  final _strip = GlobalKey();
  final _panes = <int, GlobalKey<FilePaneState>>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void didUpdateWidget(FileTabsPage old) {
    super.didUpdateWidget(old);
    if (widget.hostId == old.hostId && widget.path == old.path && widget.file == old.file) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  void _open() {
    if (!mounted) return;
    setState(() => _opened = true);
    if (ref.read(fileHostsProvider).byId(widget.hostId) == null) return;
    final file = widget.file;
    ref
        .read(fileTabsProvider.notifier)
        .open(widget.hostId, path: widget.path ?? (file == null ? null : RemotePath.parent(file)), file: file);
  }

  /// The last tab was closed, or the server was switched.
  void _leaveEmpty() {
    if (mounted && ref.read(fileTabsProvider).all.isEmpty) context.go(Routes.files);
  }

  Future<void> _newTab() async {
    final l = context.l10n;
    final here = ref.read(fileTabsProvider).current?.hostId;
    final all = ref.read(fileHostsProvider);
    final hosts = [...all]..sort((a, b) => a.id == here ? -1 : (b.id == here ? 1 : 0));
    final picked = await showAppSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(l.fmNewTab, style: context.text.titleLarge),
            ),
            for (final h in hosts)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: HostBadge(h, size: 28),
                title: Text(h.nameAmong(all)),
                subtitle: Text(h.address),
                onTap: () => Navigator.of(context).pop(h.id),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null && mounted) ref.read(fileTabsProvider.notifier).open(picked, fresh: true);
  }

  void _beside() {
    final tabs = ref.read(fileTabsProvider.notifier);
    final state = ref.read(fileTabsProvider);
    if (state.beside != null) return tabs.besides(null);
    final active = state.current;
    if (active == null) return;
    // Next to it the one before, or the same directory once more.
    final other = state.all.where((t) => t.id != active.id).lastOrNull;
    if (other != null) return tabs.besides(other.id);
    final second = tabs.open(active.hostId, path: tabs.pathOf(active), fresh: true);
    tabs
      ..select(active.id)
      ..besides(second.id);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = ref.watch(fileTabsProvider);
    final active = state.current;
    if (active == null) {
      final known = ref.watch(fileHostsProvider).any((h) => h.id == widget.hostId);
      if (_opened && known && TickerMode.valuesOf(context).enabled) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _leaveEmpty());
      }
      return Scaffold(
        appBar: AppBar(title: Text(l.fmTitle)),
        body: _opened && !known
            ? Center(
                child: EmptyHint(icon: LucideIcons.serverOff, text: l.fmNoHost),
              )
            : const SizedBox.shrink(),
      );
    }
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
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= FileTabsPage.twoPanes;
            final beside = wide ? state.byId(state.beside) : null;
            // Each keeps its side when the focus moves.
            final shownTabs = [
              for (final t in state.all)
                if (t == active || t == beside) t,
            ];
            final menu = [
              item(LucideIcons.squarePlus, l.fmNewTab, () => unawaited(_newTab())),
              if (wide)
                item(
                  beside == null ? LucideIcons.columns2 : LucideIcons.square,
                  beside == null ? l.fmTwoPanes : l.fmOnePane,
                  _beside,
                ),
            ];
            _panes.removeWhere((id, _) => state.byId(id) == null);
            for (final t in shownTabs) {
              _panes.putIfAbsent(t.id, GlobalKey.new);
            }
            final strip = state.all.length > 1 ? _TabStrip(key: _strip, tabs: state) : null;
            if (beside == null) {
              return FilePane(key: _panes[active.id], at: active.at, start: active.start, menu: menu, tabs: strip);
            }
            // What is there once for both stays where it is with one.
            return Column(
              children: [
                Row(
                  children: [
                    const SizedBox(width: 4),
                    const FilesBackButton(),
                    Expanded(child: strip!),
                    FilesMenuButton(entries: () => _panes[active.id]?.currentState?.menu() ?? const []),
                  ],
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, t) in shownTabs.indexed) ...[
                        if (i > 0) const VerticalDivider(width: 1),
                        Expanded(
                          key: ValueKey(t.id),
                          child: Listener(
                            behavior: HitTestBehavior.translucent,
                            onPointerDown: (_) => ref.read(fileTabsProvider.notifier).select(t.id),
                            child: DecoratedBox(
                              position: DecorationPosition.foreground,
                              decoration: BoxDecoration(
                                border: Border(
                                  top: BorderSide(
                                    width: 3,
                                    color: t == active ? context.theme.colorScheme.primary : Colors.transparent,
                                  ),
                                ),
                              ),
                              child: FilePane(
                                key: _panes[t.id],
                                at: t.at,
                                start: t.start,
                                focused: t == active,
                                menu: menu,
                                beside: true,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TabStrip extends ConsumerStatefulWidget {
  const _TabStrip({super.key, required this.tabs});
  final FileTabs tabs;

  @override
  ConsumerState<_TabStrip> createState() => _TabStripState();
}

class _TabStripState extends ConsumerState<_TabStrip> {
  final _keys = <int, GlobalKey>{};
  int? _shown;

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(_TabStrip old) {
    super.didUpdateWidget(old);
    _reveal();
  }

  void _reveal() {
    final id = widget.tabs.active;
    if (id == _shown) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final at = _keys[id]?.currentContext;
      if (!mounted || at == null) return;
      _shown = id;
      unawaited(Scrollable.ensureVisible(at, alignment: 0.5, duration: const Duration(milliseconds: 200)));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tabs = ref.read(fileTabsProvider.notifier);
    final all = ref.watch(fileHostsProvider);
    final hosts = {for (final h in all) h.id: h};
    _keys.removeWhere((id, _) => widget.tabs.byId(id) == null);
    return Semantics(
      label: l.fmTabs,
      container: true,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          spacing: 6,
          children: [
            for (final t in widget.tabs.all)
              if (hosts[t.hostId] case final host?)
                Consumer(
                  key: _keys.putIfAbsent(t.id, GlobalKey.new),
                  builder: (context, ref, _) {
                    final title = fileTabTitle(context, ref, t);
                    return _Tab(
                      host: host,
                      hostName: host.nameAmong(all),
                      title: title,
                      active: t.id == widget.tabs.active,
                      onTap: () {
                        Haptics.selection(ref);
                        tabs.select(t.id);
                      },
                      onClose: () => tabs.close(t.id),
                    );
                  },
                ),
          ],
        ),
      ),
    );
  }
}

/// A folder, and below it the system it is on.
class _Tab extends StatelessWidget {
  const _Tab({
    required this.host,
    required this.hostName,
    required this.title,
    required this.active,
    required this.onTap,
    required this.onClose,
  });
  final FileHost host;
  final String hostName;
  final String title;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = context.theme.colorScheme;
    return Material(
      color: active ? scheme.primaryContainer : scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: active ? scheme.primary : Colors.transparent, width: 1.4),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: l.fmTabOf(title, hostName),
            child: Semantics(
              selected: active,
              button: true,
              // The tooltip names it already.
              excludeSemantics: true,
              onTap: onTap,
              child: InkWell(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 9),
                    child: Row(
                      children: [
                        HostBadge(host),
                        const SizedBox(width: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 124, minWidth: 40),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.labelLarge?.copyWith(
                                  height: 1.2,
                                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                ),
                              ),
                              Text(
                                hostName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.labelSmall?.copyWith(
                                  height: 1.2,
                                  fontWeight: FontWeight.w400,
                                  color: context.colors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Tooltip(
            message: l.fmCloseTab(title),
            child: InkWell(
              onTap: onClose,
              child: const SizedBox(width: 38, height: 44, child: Icon(LucideIcons.x, size: 16)),
            ),
          ),
        ],
      ),
    );
  }
}
