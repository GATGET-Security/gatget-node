import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_browser.dart';
import '../../core/files/files.dart';
import '../../ui/context_ext.dart';
import '../../ui/file_labels.dart';
import '../../ui/widgets/app_sheet.dart';

enum FileAction { open, edit, download, rename, copy, move, permissions, delete }

/// Everything known about one file, and what can be done with it.
Future<FileAction?> showFileSheet(BuildContext context, RemoteFile f) => showAppSheet<FileAction>(
  context: context,
  showDragHandle: true,
  builder: (context) => _FileSheet(file: f),
);

class _FileSheet extends StatelessWidget {
  const _FileSheet({required this.file});
  final RemoteFile file;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = file;
    final facts = <(String, String)>[
      (l.fmPath, shown(f.path)),
      if (f.target != null)
        (l.fmTarget, f.targetType == null ? '${shown(f.target!)} (${l.fmBroken})' : shown(f.target!)),
      if (f.isFile) (l.size, context.fmt.bytes(f.size)),
      if (f.modified != null) (l.fmModified, context.fmt.dateTime(f.modified!.toLocal())),
      if (f.permissions != null && f.type != RemoteFileType.link) (l.fmPermissions, '${f.permissions}  ${f.octal}'),
      if (f.uid != null) (l.fmOwner, _who(f.owner, f.uid)),
      if (f.gid != null) (l.fmGroup, _who(f.group, f.gid)),
    ];
    Widget action(FileAction a, IconData icon, String label, {bool danger = false}) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      leading: Icon(icon, size: 21, color: danger ? context.colors.danger : null),
      title: Text(label, style: danger ? TextStyle(color: context.colors.danger) : null),
      onTap: () => Navigator.of(context).pop(a),
    );
    final usable = !f.hasUnreadableName;
    final special = f.type == RemoteFileType.special;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Row(
                children: [
                  Icon(fileIcon(f), size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(shown(f.name), style: context.text.titleLarge?.copyWith(fontSize: 19)),
                        Text(fileKind(l, f), style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            for (final (label, value) in facts)
              InkWell(
                onLongPress: () async {
                  await Clipboard.setData(ClipboardData(text: value));
                  if (context.mounted) context.showSnack(l.copied);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(label, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(flex: 4, child: Text(value, style: context.text.bodyMedium)),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            const Divider(),
            if (!usable)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                child: Text(l.fmUnreadableName, style: context.text.bodyMedium),
              )
            else ...[
              if (f.isDirectory) action(FileAction.open, LucideIcons.folderOpen, l.fmOpenFolder),
              if (mayBeText(f)) action(FileAction.edit, LucideIcons.squarePen, l.fmOpenText),
              if (f.isFile || f.isDirectory) action(FileAction.download, LucideIcons.download, l.fmDownload),
              action(FileAction.rename, LucideIcons.textCursorInput, l.fmRename),
              if (!special) action(FileAction.copy, LucideIcons.copy, l.fmCopyTo),
              action(FileAction.move, LucideIcons.folderInput, l.fmMoveTo),
              if (f.mode != null && f.type != RemoteFileType.link)
                action(FileAction.permissions, LucideIcons.keyRound, l.fmPermissionsChange),
              action(FileAction.delete, LucideIcons.trash2, l.delete, danger: true),
            ],
          ],
        ),
      ),
    );
  }

  static String _who(String? name, int? id) => name == null || name == '$id' ? '$id' : '$name ($id)';
}

/// Order of the list and hidden files.
Future<void> showFileViewSheet(BuildContext context) => showAppSheet<void>(
  context: context,
  showDragHandle: true,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      final l = context.l10n;
      final view = ref.watch(fileViewProvider);
      final set = ref.read(fileViewProvider.notifier).set;
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(l.fmView, style: context.text.titleLarge),
            ),
            for (final s in FileSort.values)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                selected: s == view.sort,
                title: Text(sortLabel(l, s)),
                trailing: s != view.sort
                    ? null
                    : Icon(
                        view.descending ? LucideIcons.arrowDown : LucideIcons.arrowUp,
                        size: 20,
                        semanticLabel: view.descending ? l.fmDescending : l.fmAscending,
                      ),
                // The chosen one again: the other way round. New and large
                // files are what people look for first.
                onTap: () => set(
                  s == view.sort
                      ? view.copyWith(descending: !view.descending)
                      : view.copyWith(sort: s, descending: s == FileSort.size || s == FileSort.modified),
                ),
              ),
            const Divider(),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(l.fmHidden),
              subtitle: Text(l.fmHiddenHint),
              value: view.hidden,
              onChanged: (v) => set(view.copyWith(hidden: v)),
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  ),
);

/// Asks for the name of a file or folder. [taken] are names that exist.
Future<String?> askFileName(
  BuildContext context, {
  required String title,
  required String action,
  String initial = '',
  Set<String> taken = const {},
}) => showDialog<String>(
  context: context,
  builder: (_) => _NameDialog(title: title, action: action, initial: initial, taken: taken),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.action, required this.initial, required this.taken});
  final String title;
  final String action;
  final String initial;
  final Set<String> taken;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.initial);

  @override
  void initState() {
    super.initState();
    // The ending usually stays.
    final dot = widget.initial.lastIndexOf('.');
    _name.selection = TextSelection(baseOffset: 0, extentOffset: dot > 0 ? dot : widget.initial.length);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _problem() {
    final l = context.l10n;
    final name = _name.text;
    if (name.isEmpty || name == widget.initial) return null;
    if (!RemotePath.isValidName(name)) return l.fmNameInvalid;
    if (widget.taken.contains(name)) return l.fmNameTaken;
    return null;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _name,
    builder: (context, _) {
      final problem = _problem();
      final name = _name.text;
      final ready = problem == null && name.isNotEmpty && name != widget.initial;
      return AlertDialog(
        scrollable: true,
        title: Text(widget.title),
        content: TextField(
          controller: _name,
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(labelText: context.l10n.name, errorText: problem, errorMaxLines: 3),
          onSubmitted: (_) => ready ? Navigator.of(context).pop(name) : null,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.l10n.cancel)),
          FilledButton(onPressed: ready ? () => Navigator.of(context).pop(name) : null, child: Text(widget.action)),
        ],
      );
    },
  );
}

/// Whether overwriting is offered, and why not.
enum Overwriting { possible, notFolders, notByMoving, tooLarge }

/// What to do with names that exist at the destination.
Future<OnConflict?> askConflict(
  BuildContext context, {
  required List<String> names,
  required Overwriting overwrite,
}) => showAppSheet<OnConflict>(
  context: context,
  showDragHandle: true,
  builder: (context) {
    final l = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.fmConflictTitle(names.length), style: context.text.titleLarge),
            const SizedBox(height: 8),
            for (final n in names.take(5)) Text('• $n', style: context.text.bodyMedium),
            if (names.length > 5) Text(l.andMore(names.length - 5), style: context.text.bodyMedium),
            const SizedBox(height: 12),
            Text(switch (overwrite) {
              Overwriting.possible => l.fmConflictHint,
              Overwriting.notFolders => l.fmConflictFolderHint,
              Overwriting.notByMoving => l.fmConflictMoveHint,
              Overwriting.tooLarge => l.fmConflictLargeHint(FileOperations.maxOverwrite ~/ (1 << 20)),
            }, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => Navigator.of(context).pop(OnConflict.keepBoth), child: Text(l.fmKeepBoth)),
            const SizedBox(height: 8),
            if (overwrite == Overwriting.possible) ...[
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: context.colors.danger, foregroundColor: Colors.white),
                onPressed: () => Navigator.of(context).pop(OnConflict.overwrite),
                child: Text(l.fmOverwrite(names.length)),
              ),
              const SizedBox(height: 8),
            ],
            OutlinedButton(onPressed: () => Navigator.of(context).pop(OnConflict.skip), child: Text(l.fmSkip)),
          ],
        ),
      ),
    );
  },
);

/// Who may open copies: `false` only their owner, `true` everyone the
/// permissions of the original name, `null` cancelled.
Future<bool?> askCopyAccess(BuildContext context) => showAppSheet<bool>(
  context: context,
  showDragHandle: true,
  builder: (context) {
    final l = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.fmCopyAccessTitle, style: context.text.titleLarge),
            const SizedBox(height: 8),
            Text(l.fmCopyAccessBody, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.fmCopyAccessPrivate)),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l.fmCopyAccessSame)),
          ],
        ),
      ),
    );
  },
);

/// The nine permission bits as switches. Returns the new bits.
Future<int?> showPermissionsSheet(BuildContext context, RemoteFile f) => showAppSheet<int>(
  context: context,
  showDragHandle: true,
  builder: (_) => _PermissionsSheet(file: f),
);

class _PermissionsSheet extends StatefulWidget {
  const _PermissionsSheet({required this.file});
  final RemoteFile file;

  @override
  State<_PermissionsSheet> createState() => _PermissionsSheetState();
}

class _PermissionsSheetState extends State<_PermissionsSheet> {
  late int _bits = widget.file.mode! & 0x1ff;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = widget.file;
    final rows = [(6, l.fmOwner, f.ownerLabel), (3, l.fmGroup, f.groupLabel), (0, l.fmOthers, null)];
    final columns = [(4, l.fmRead), (2, l.fmWrite), (1, f.isDirectory ? l.fmEnter : l.fmExecute)];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.fmPermissionsOf(shown(f.name)), style: context.text.titleLarge),
            const SizedBox(height: 4),
            Text(
              '${RemoteFile.formatMode(f.mode! & ~0x1ff | _bits)}  ${(f.mode! & ~0x1ff | _bits).toRadixString(8).padLeft(4, '0')}',
              style: monoStyle(context).copyWith(fontSize: 15),
            ),
            for (final (shift, who, name) in rows) ...[
              const SizedBox(height: 14),
              Text(name == null ? who : '$who · $name', style: context.text.titleSmall),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (bit, label) in columns)
                    FilterChip(
                      label: Text(label),
                      selected: _bits & (bit << shift) != 0,
                      onSelected: (_) => setState(() => _bits ^= bit << shift),
                    ),
                ],
              ),
            ],
            if (_bits & ~f.mode! & 0x38 != 0) ...[
              const SizedBox(height: 12),
              Text(l.fmGroupAclHint, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
            ],
            if (_bits & 2 != 0) ...[
              const SizedBox(height: 12),
              Text(l.fmWorldWritable, style: context.text.bodyMedium?.copyWith(color: context.colors.warning)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _bits == f.mode! & 0x1ff ? null : () => Navigator.of(context).pop(_bits),
              child: Text(l.save),
            ),
          ],
        ),
      ),
    );
  }
}

/// Former versions of a file, to look at one of them.
Future<RemoteFile?> showVersionsSheet(BuildContext context, String name, List<RemoteFile> versions) =>
    showAppSheet<RemoteFile>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final l = context.l10n;
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(l.fmVersionsOf(name), style: context.text.titleLarge),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: Text(
                  versions.isEmpty ? l.fmNoVersions : l.fmVersionsHint,
                  style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted),
                ),
              ),
              for (final v in versions)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  leading: const Icon(LucideIcons.history, size: 21),
                  title: Text(v.modified == null ? shown(v.name) : context.fmt.dateTime(v.modified!.toLocal())),
                  subtitle: Text(context.fmt.bytes(v.size)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).pop(v),
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
