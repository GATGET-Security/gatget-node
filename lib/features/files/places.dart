import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_browser.dart';
import '../../app/file_home.dart';
import '../../app/file_places.dart';
import '../../core/files/files.dart';
import '../../data/files/file_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/file_labels.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import 'file_sheets.dart';

/// The directories of [host] that are needed often, as tiles: those of the
/// user first, then the known ones it has.
class PlaceGrid extends ConsumerWidget {
  const PlaceGrid({super.key, required this.host, required this.onOpen, this.all = false});
  final FileHost host;

  /// Gets a path; `~` for the home directory.
  final void Function(String path) onOpen;

  /// Whether to show everything at once, where that is what was asked for.
  final bool all;

  /// Those needed most come first; the others wait behind "More places".
  static const _order = [
    '~',
    RemotePath.root,
    '/etc',
    '/etc/pve',
    '/var/log',
    '/volume1',
    '/share',
    '/var/lib/vz',
    '/mnt',
    '/opt',
    '/var/lib/docker/volumes',
    '/home',
    '/srv',
  ];
  static const _first = 6;
  static const _group = 'places';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final own = ref.watch(fileFavoritesProvider(host.id));
    final known = ref.watch(filePlacesProvider(host.id));
    final usual = [
      for (final p in _order)
        // A share has one beginning, and no home besides it.
        if ((p == '~' && host.traits.system || p == RemotePath.root || known.contains(p)) &&
            !own.any((o) => o.path == p))
          p,
    ];
    // One more is shorter than a line that hides it.
    final split = !all && usual.length > _first + 1;
    final open = !split || ref.watch(fileHomeProvider.select((h) => h.toggled.contains(_group)));
    _PlaceTile usualTile(String p) => _PlaceTile(
      icon: p == '~' ? LucideIcons.house : placeIcon(p),
      name: p == '~'
          ? l.fmHomeFolder
          : !host.traits.system && p == RemotePath.root
          ? (host.traits.sharesOnTop ? l.shPlaceShares : l.shPlaceRoot)
          : placeLabel(l, p) ?? p,
      path: p,
      onTap: () => onOpen(p),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Tiles(
          children: [
            for (final p in own)
              _PlaceTile(
                icon: Icons.star_rounded,
                color: context.colors.warning,
                name: shown(p.name ?? placeLabel(l, p.path) ?? RemotePath.name(p.path)),
                path: p.path,
                onTap: () => onOpen(p.path),
              ),
            for (final p in open ? usual : usual.take(_first)) usualTile(p),
          ],
        ),
        if (split)
          Semantics(
            expanded: open,
            child: TextButton.icon(
              onPressed: () => ref.read(fileHomeProvider.notifier).toggleGroup(_group),
              icon: Icon(open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 18),
              label: Text(l.fmMorePlaces(usual.length - _first)),
            ),
          ),
        if (known.isEmpty && host.traits.system)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(l.fmPlacesHint, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
          ),
      ],
    );
  }
}

/// As many columns as there is room for, two on a phone. Tiles in a row are
/// equally high.
class _Tiles extends StatelessWidget {
  const _Tiles({required this.children});
  final List<_PlaceTile> children;

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    // Large letters need more room, but only very large ones a whole line.
    final least = MediaQuery.textScalerOf(context).scale(136).clamp(136.0, 230.0);
    return LayoutBuilder(
      builder: (context, box) {
        final columns = ((box.maxWidth + _gap) / (least + _gap)).floor().clamp(1, 4);
        final width = (box.maxWidth + _gap) / columns - _gap;
        return Column(
          spacing: _gap,
          children: [
            for (var i = 0; i < children.length; i += columns)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: _gap,
                  children: [
                    for (var k = i; k < i + columns; k++)
                      Expanded(
                        child: k < children.length
                            ? _TileWidth(width: width, child: children[k])
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Tells a tile how wide it is: rows of equal height cannot be measured.
class _TileWidth extends InheritedWidget {
  const _TileWidth({required this.width, required super.child});
  final double width;

  @override
  bool updateShouldNotify(_TileWidth old) => width != old.width;
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({required this.icon, required this.name, required this.path, required this.onTap, this.color});
  final IconData icon;
  final Color? color;
  final String name;
  final String path;
  final VoidCallback onTap;

  static const _padding = 10.0, _icon = 20.0, _between = 9.0;

  /// The style of the name. A long word ("Systemkonfiguration") gets a little
  /// smaller instead of being cut.
  TextStyle _style(BuildContext context) {
    final style = (context.text.bodyMedium ?? const TextStyle()).copyWith(fontWeight: FontWeight.w500, height: 1.2);
    final width = context.dependOnInheritedWidgetOfExactType<_TileWidth>()?.width;
    if (width == null) return style;
    // The border of the card, and what rounding takes.
    final room = width - 2 * _padding - _icon - _between - 4;
    var longest = 0.0;
    for (final word in name.split(RegExp(r'[\s-]+'))) {
      final p = TextPainter(
        text: TextSpan(text: word, style: style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      if (p.width > longest) longest = p.width;
      p.dispose();
    }
    if (longest <= room || longest == 0) return style;
    return style.copyWith(fontSize: (style.fontSize ?? 14) * (room / longest).clamp(0.78, 1));
  }

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _padding, vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: _icon, color: color ?? context.theme.colorScheme.primary),
            const SizedBox(width: _between),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: _style(context)),
                  const SizedBox(height: 2),
                  Text(
                    shown(path),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: monoStyle(context).copyWith(fontSize: 11.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Quick access of the system the user is on. Returns a path, or `~`.
Future<String?> showPlacesSheet(BuildContext context, FileHost host) => showAppSheet<String>(
  context: context,
  showDragHandle: true,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 4),
            child: Row(
              children: [
                Expanded(child: Text(context.l10n.fmPlaces, style: context.text.titleLarge)),
                TextButton(onPressed: () => unawaited(showPlacesEditor(context, host)), child: Text(context.l10n.edit)),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: HostLine(host)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: PlaceGrid(host: host, all: true, onOpen: (p) => Navigator.of(context).pop(p)),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  ),
);

/// Adds, names, sorts and removes the directories of the user on [host].
Future<void> showPlacesEditor(BuildContext context, FileHost host) =>
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(builder: (_) => PlacesEditor(host: host)));

class PlacesEditor extends ConsumerWidget {
  const PlacesEditor({super.key, required this.host});
  final FileHost host;

  Future<void> _edit(BuildContext context, WidgetRef ref, [FilePlace? old]) async {
    final place = await showDialog<FilePlace>(
      context: context,
      builder: (_) => _PlaceDialog(old: old),
    );
    if (place != null) await ref.read(fileFavoritesProvider(host.id).notifier).put(place, old: old);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final own = ref.watch(fileFavoritesProvider(host.id));
    final places = ref.read(fileFavoritesProvider(host.id).notifier);
    String nameOf(FilePlace p) => shown(p.name ?? placeLabel(l, p.path) ?? RemotePath.name(p.path));
    return Scaffold(
      appBar: AppBar(title: Text(l.fmPlacesEdit)),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Text(l.fmPlacesOwn(host.displayName), style: context.text.titleMedium),
            ),
            Expanded(
              child: own.isEmpty
                  ? SingleChildScrollView(
                      child: EmptyHint(icon: LucideIcons.folderHeart, text: l.fmPlacesOwnEmpty),
                    )
                  : ReorderableListView.builder(
                      buildDefaultDragHandles: false,
                      itemCount: own.length,
                      onReorderItem: (from, to) => unawaited(places.move(from, to)),
                      itemBuilder: (context, i) {
                        final p = own[i];
                        return ListTile(
                          key: ValueKey(p.path),
                          contentPadding: const EdgeInsetsDirectional.only(start: 20, end: 4),
                          title: Text(nameOf(p), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(shown(p.path), maxLines: 2, overflow: TextOverflow.ellipsis),
                          onTap: () => unawaited(_edit(context, ref, p)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: l.fmPlaceRemove(nameOf(p)),
                                icon: const Icon(LucideIcons.x, size: 20),
                                onPressed: () => unawaited(places.toggle(p.path)),
                              ),
                              ReorderableDragStartListener(
                                index: i,
                                child: const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Icon(Icons.drag_handle_rounded),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: FilledButton.icon(
                onPressed: () => unawaited(_edit(context, ref)),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(l.fmPlaceAdd),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceDialog extends StatefulWidget {
  const _PlaceDialog({this.old});
  final FilePlace? old;

  @override
  State<_PlaceDialog> createState() => _PlaceDialogState();
}

class _PlaceDialogState extends State<_PlaceDialog> {
  late final _path = TextEditingController(text: widget.old?.path);
  late final _name = TextEditingController(text: widget.old?.name);

  @override
  void dispose() {
    _path.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _path,
    builder: (context, _) {
      final l = context.l10n;
      final path = _path.text.trim();
      final valid = path.startsWith('/') && !path.runes.any((r) => r < 0x20 || r == 0x7f);
      final old = widget.old;
      return AlertDialog(
        scrollable: true,
        title: Text(old == null ? l.fmPlaceAdd : l.fmPlaceEdit(shown(old.name ?? RemotePath.name(old.path)))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _path,
              autofocus: old == null,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: l.fmPath,
                hintText: '/srv/data',
                errorText: path.isEmpty || valid ? null : l.fmPathInvalid,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              maxLength: 40,
              decoration: InputDecoration(labelText: l.fmPlaceName, counterText: ''),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
          FilledButton(
            onPressed: !valid
                ? null
                : () {
                    final name = _name.text.trim();
                    Navigator.of(context).pop(FilePlace(RemotePath.normalize(path), name.isEmpty ? null : name));
                  },
            child: Text(l.save),
          ),
        ],
      );
    },
  );
}
