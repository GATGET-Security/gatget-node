import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_browser.dart';
import '../../app/file_places.dart';
import '../../core/files/files.dart';
import '../../data/ssh/ssh_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/file_labels.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import 'file_sheets.dart';

/// The directories of [host] that are needed often: those of the user first,
/// then the known ones it has.
class PlaceList extends ConsumerWidget {
  const PlaceList({super.key, required this.host, required this.onOpen});
  final SshHost host;

  /// Gets a path; `~` for the home directory.
  final void Function(String path) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final own = ref.watch(fileFavoritesProvider(host.id));
    final known = ref.watch(filePlacesProvider(host.id));
    Widget row(IconData icon, String title, String path, {bool star = false}) => ListTile(
      dense: true,
      visualDensity: VisualDensity.compact,
      minTileHeight: 52,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: Icon(icon, size: 21, color: star ? context.colors.warning : null),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.bodyLarge),
      subtitle: Text(shown(path), maxLines: 1, overflow: TextOverflow.ellipsis, style: monoStyle(context)),
      onTap: () => onOpen(path),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final p in own)
          row(
            Icons.star_rounded,
            shown(p.name ?? placeLabel(l, p.path) ?? RemotePath.name(p.path)),
            p.path,
            star: true,
          ),
        row(LucideIcons.house, l.fmHomeFolder, '~'),
        for (final p in [RemotePath.root, ...known])
          if (!own.any((o) => o.path == p)) row(placeIcon(p), placeLabel(l, p) ?? p, p),
        if (known.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Text(l.fmPlacesHint, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
          ),
      ],
    );
  }
}

/// Quick access of the system the user is on. Returns a path, or `~`.
Future<String?> showPlacesSheet(BuildContext context, SshHost host) => showAppSheet<String>(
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
          PlaceList(host: host, onOpen: (p) => Navigator.of(context).pop(p)),
          const SizedBox(height: 8),
        ],
      ),
    ),
  ),
);

/// Adds, names, sorts and removes the directories of the user on [host].
Future<void> showPlacesEditor(BuildContext context, SshHost host) =>
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(builder: (_) => PlacesEditor(host: host)));

class PlacesEditor extends ConsumerWidget {
  const PlacesEditor({super.key, required this.host});
  final SshHost host;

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
