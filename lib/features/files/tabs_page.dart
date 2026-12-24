import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_browser.dart';
import '../../app/file_tabs.dart';
import '../../app/router.dart';
import '../../app/ssh_providers.dart';
import '../../core/files/files.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/host_badge.dart';
import 'files_page.dart';

/// Shows a tab that is open already.
void showFileTab(BuildContext context, WidgetRef ref, FileTab tab) {
  ref.read(fileTabsProvider.notifier).select(tab.id);
  context.go(Routes.filesOf(tab.hostId));
}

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
    if (ref.read(sshHostsProvider.notifier).byId(widget.hostId) == null) return;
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
    final hosts = [...ref.read(sshHostsProvider)]..sort((a, b) => a.id == here ? -1 : (b.id == here ? 1 : 0));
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
                title: Text(h.displayName),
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
      final known = ref.watch(sshHostsProvider).any((h) => h.id == widget.hostId);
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
            return Column(
              children: [
                if (state.all.length > 1) _TabStrip(tabs: state, onNew: () => unawaited(_newTab())),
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
                            onPointerDown: beside == null
                                ? null
                                : (_) => ref.read(fileTabsProvider.notifier).select(t.id),
                            child: DecoratedBox(
                              position: DecorationPosition.foreground,
                              decoration: BoxDecoration(
                                border: beside == null
                                    ? null
                                    : Border(
                                        top: BorderSide(
                                          width: 3,
                                          color: t == active ? context.theme.colorScheme.primary : Colors.transparent,
                                        ),
                                      ),
                              ),
                              child: FilePane(at: t.at, start: t.start, focused: t == active, menu: menu),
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
  const _TabStrip({required this.tabs, required this.onNew});
  final FileTabs tabs;
  final VoidCallback onNew;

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
    final hosts = {for (final h in ref.watch(sshHostsProvider)) h.id: h};
    _keys.removeWhere((id, _) => widget.tabs.byId(id) == null);
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              label: l.fmTabs,
              container: true,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(12, 4, 4, 0),
                child: Row(
                  children: [
                    for (final t in widget.tabs.all)
                      if (hosts[t.hostId] case final host?)
                        Padding(
                          key: _keys.putIfAbsent(t.id, GlobalKey.new),
                          padding: const EdgeInsets.only(right: 8),
                          child: Consumer(
                            builder: (context, ref, _) {
                              final title = fileTabTitle(context, ref, t);
                              return InputChip(
                                selected: t.id == widget.tabs.active || t.id == widget.tabs.beside,
                                showCheckmark: false,
                                avatar: HostBadge(host),
                                label: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 140),
                                  child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, softWrap: false),
                                ),
                                tooltip: l.fmTabOf(title, host.displayName),
                                onPressed: () {
                                  Haptics.selection(ref);
                                  tabs.select(t.id);
                                },
                                onDeleted: () => tabs.close(t.id),
                                deleteButtonTooltipMessage: l.fmCloseTab(title),
                              );
                            },
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(tooltip: l.fmNewTab, icon: const Icon(LucideIcons.plus), onPressed: widget.onNew),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}
