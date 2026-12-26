import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_browser.dart';
import '../../app/file_clipboard.dart';
import '../../core/files/files.dart';
import '../../data/files/file_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/file_labels.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/host_badge.dart';
import 'careful.dart';

enum FileAction {
  open,
  tab,
  edit,
  picture,
  extract,
  download,
  rename,
  copy,
  move,
  compress,
  permissions,
  owner,
  space,
  terminal,
  delete,
}

/// Everything known about one file, and what can be done with it.
Future<FileAction?> showFileSheet(BuildContext context, RemoteFile f, {required bool tabs, bool terminal = true}) =>
    showAppSheet<FileAction>(
      context: context,
      showDragHandle: true,
      builder: (context) => _FileSheet(file: f, tabs: tabs, terminal: terminal),
    );

class _FileSheet extends StatelessWidget {
  const _FileSheet({required this.file, required this.tabs, required this.terminal});
  final RemoteFile file;

  /// Whether a directory can be opened in a tab from here.
  final bool tabs;

  /// Whether a shell can start in a directory.
  final bool terminal;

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
                      SizedBox(
                        // Grows with the letters, so that no word breaks.
                        width: MediaQuery.textScalerOf(context).scale(112).clamp(112, 160),
                        child: Text(label, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(value, style: context.text.bodyMedium)),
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
              if (f.isDirectory && tabs) action(FileAction.tab, LucideIcons.squarePlus, l.fmOpenInTab),
              if (isPicture(f)) action(FileAction.picture, LucideIcons.image, l.fmShowPicture),
              if (f.isFile && ArchiveFormat.of(f.name) != null)
                action(FileAction.extract, LucideIcons.packageOpen, l.fmExtract),
              if (mayBeText(f)) action(FileAction.edit, LucideIcons.squarePen, l.fmOpenText),
              if (f.isFile || f.isDirectory) action(FileAction.download, LucideIcons.download, l.fmDownload),
              action(FileAction.rename, LucideIcons.textCursorInput, l.fmRename),
              if (!special) action(FileAction.copy, LucideIcons.copy, l.fmCopyTo),
              action(FileAction.move, LucideIcons.folderInput, l.fmMoveTo),
              if (f.isFile || f.isDirectory) action(FileAction.compress, LucideIcons.archive, l.fmCompress),
              if (f.isDirectory) ...[
                action(FileAction.space, LucideIcons.chartPie, l.fmFindSpace),
                if (terminal) action(FileAction.terminal, LucideIcons.squareTerminal, l.fmTerminalHere),
              ],
              if (f.mode != null && f.type != RemoteFileType.link)
                action(FileAction.permissions, LucideIcons.keyRound, l.fmPermissionsChange),
              if (f.uid != null &&
                  f.gid != null &&
                  (f.type == RemoteFileType.file || f.type == RemoteFileType.directory))
                action(FileAction.owner, LucideIcons.userCog, l.fmOwnerChange),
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
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(l.fmShowRights),
              value: view.rights,
              onChanged: (v) => set(view.copyWith(rights: v)),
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
  FileTraits traits = FileTraits.unix,
}) => showDialog<String>(
  context: context,
  builder: (_) => _NameDialog(title: title, action: action, initial: initial, taken: taken, traits: traits),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.action,
    required this.initial,
    required this.taken,
    required this.traits,
  });
  final String title;
  final String action;
  final String initial;
  final Set<String> taken;
  final FileTraits traits;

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
    final traits = widget.traits;
    if (!traits.accepts(name)) return l.shNameNotHere(traits.forbidden.split('').join(' '));
    final same = traits.caseSensitive
        ? widget.taken.contains(name)
        : widget.taken.any((t) => t.toLowerCase() == name.toLowerCase());
    if (same) return l.fmNameTaken;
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
  required FileHost host,
  required String directory,
  required List<String> names,
  required Overwriting overwrite,
  Mount? storage,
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
            const SizedBox(height: 12),
            HostLine(host, path: directory),
            const SizedBox(height: 12),
            for (final n in names.take(5)) Text('• $n', style: context.text.bodyMedium),
            if (names.length > 5) Text(l.andMore(names.length - 5), style: context.text.bodyMedium),
            const SizedBox(height: 12),
            if (storage != null) ...[
              Text(storageHint(context, storage), style: context.text.bodyMedium),
              const SizedBox(height: 12),
            ],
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

/// Whether to delete for good, or into the trash. `null` for neither.
Future<bool?> askDelete(BuildContext context, String title, FileHost host) => showAppSheet<bool>(
  context: context,
  showDragHandle: true,
  builder: (context) {
    final l = context.l10n;
    Widget choice(IconData icon, String title, String hint, {required bool forever}) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      leading: Icon(icon, color: forever ? context.colors.danger : null),
      title: Text(title, style: forever ? TextStyle(color: context.colors.danger) : null),
      subtitle: Text(hint),
      onTap: () => Navigator.of(context).pop(forever),
    );
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: Text(title, style: context.text.titleLarge),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 8), child: HostLine(host)),
            if (host.traits.rights)
              choice(LucideIcons.archiveRestore, l.fmToTrash, l.fmToTrashHint, forever: false)
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
                child: Text(
                  host.kind == FileHostKind.device ? l.shNoTrash : '${l.shNoTrash} ${l.shNoTrashCloud}',
                  style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted),
                ),
              ),
            choice(LucideIcons.trash2, l.deletePermanently, l.fmForeverHint, forever: true),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  },
);

/// Which system something is about.
class HostLine extends StatelessWidget {
  const HostLine(this.host, {super.key, this.path});
  final FileHost host;
  final String? path;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      HostBadge(host),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(host.displayName, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
            Text(
              path == null ? host.address : '${host.address}\n${shown(path!)}',
              style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
            ),
          ],
        ),
      ),
    ],
  );
}

/// How to copy from one system to another, with both of them in view.
Future<({bool keepAccess, bool verify})?> askCrossCopy(
  BuildContext context,
  FileClipboard clip,
  FileHost to,
  String directory,
) => showAppSheet(
  context: context,
  showDragHandle: true,
  builder: (_) => _CrossCopySheet(clip: clip, to: to, directory: directory),
);

class _CrossCopySheet extends StatefulWidget {
  const _CrossCopySheet({required this.clip, required this.to, required this.directory});
  final FileClipboard clip;
  final FileHost to;
  final String directory;

  @override
  State<_CrossCopySheet> createState() => _CrossCopySheetState();
}

class _CrossCopySheetState extends State<_CrossCopySheet> {
  bool _private = true;
  bool _verify = true;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final muted = context.text.bodyMedium?.copyWith(color: context.colors.textMuted);
    final files = widget.clip.files;
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l.fmCrossTitle, style: context.text.titleLarge),
                  const SizedBox(height: 12),
                  Text(l.fmCrossFrom, style: context.text.labelLarge),
                  const SizedBox(height: 6),
                  HostLine(widget.clip.host, path: RemotePath.parent(files.first.path)),
                  Padding(
                    padding: const EdgeInsets.only(left: 32, top: 4, bottom: 10),
                    child: Text(
                      [
                        for (final f in files.take(3)) shown(f.name),
                        if (files.length > 3) l.andMore(files.length - 3),
                      ].join('\n'),
                    ),
                  ),
                  Text(l.fmCrossTo, style: context.text.labelLarge),
                  const SizedBox(height: 6),
                  HostLine(widget.to, path: widget.directory),
                  const SizedBox(height: 14),
                  Text(l.fmCrossHint, style: muted),
                  if (widget.clip.move) ...[
                    const SizedBox(height: 10),
                    Text(l.fmCrossMoveHint, style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(l.fmCrossVerify),
              subtitle: Text(l.fmCrossVerifyHint),
              value: _verify,
              onChanged: (v) => setState(() => _verify = v),
            ),
            // Elsewhere the server decides who may read a file.
            if (widget.to.traits.rights)
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: Text(l.fmCrossPrivate),
                subtitle: Text(l.fmCrossPrivateHint),
                value: _private,
                onChanged: (v) => setState(() => _private = v),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop((keepAccess: !_private, verify: _verify)),
                child: Text(l.fmCopyHereTo(widget.to.nameAmong([widget.clip.host]))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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

/// Asks for the new owner and group of [f]. The numbers count, names are a
/// help: those of a network directory are not in the lists of the system.
Future<({int uid, int gid})?> showOwnerSheet(
  BuildContext context,
  RemoteFile f,
  FileHost host, {
  required Accounts users,
  required Accounts groups,
}) => showAppSheet<({int uid, int gid})>(
  context: context,
  showDragHandle: true,
  builder: (_) => _OwnerSheet(file: f, host: host, users: users, groups: groups),
);

class _OwnerSheet extends StatefulWidget {
  const _OwnerSheet({required this.file, required this.host, required this.users, required this.groups});
  final RemoteFile file;
  final FileHost host;
  final Accounts users;
  final Accounts groups;

  @override
  State<_OwnerSheet> createState() => _OwnerSheetState();
}

class _OwnerSheetState extends State<_OwnerSheet> {
  late String _user = widget.users.names[widget.file.uid] ?? '${widget.file.uid}';
  late String _group = widget.groups.names[widget.file.gid] ?? '${widget.file.gid}';

  late final _userBefore = _user, _groupBefore = _group;

  /// What was not touched stays, also if several share the name.
  int? get _uid => _user == _userBefore ? widget.file.uid : widget.users.find(_user);
  int? get _gid => _group == _groupBefore ? widget.file.gid : widget.groups.find(_group);

  Widget _field(String label, String now, int? id, Accounts accounts, void Function(String) onChanged) {
    return LayoutBuilder(
      builder: (context, box) => Autocomplete<String>(
        initialValue: TextEditingValue(text: now),
        optionsBuilder: (v) {
          final typed = v.text.trim().toLowerCase();
          return accounts.names.values.where((n) => typed.isEmpty || n.toLowerCase().contains(typed)).take(50);
        },
        onSelected: onChanged,
        optionsViewBuilder: (context, onSelected, options) => Align(
          alignment: AlignmentDirectional.topStart,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: 200, maxWidth: box.maxWidth),
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: [
                  for (final o in options)
                    ListTile(
                      dense: true,
                      title: Text(shown(o)),
                      trailing: Text('${accounts.find(o)}'),
                      onTap: () => onSelected(o),
                    ),
                ],
              ),
            ),
          ),
        ),
        fieldViewBuilder: (context, controller, focus, _) => TextField(
          controller: controller,
          focusNode: focus,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: onChanged,
          onTap: () => controller.selection = TextSelection(baseOffset: 0, extentOffset: controller.text.length),
          decoration: InputDecoration(
            labelText: label,
            helperText: switch (accounts.names[id]) {
              null => null,
              final name => '${shown(name)} ($id)',
            },
            errorText: id == null ? context.l10n.fmOwnerUnknown : null,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = widget.file;
    final muted = context.text.bodyMedium?.copyWith(color: context.colors.textMuted);
    final uid = _uid, gid = _gid;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.fmOwnerOf(shown(f.name)), style: context.text.titleLarge),
              const SizedBox(height: 12),
              HostLine(widget.host, path: f.path),
              const SizedBox(height: 16),
              _field(l.fmOwner, _user, uid, widget.users, (v) => setState(() => _user = v)),
              const SizedBox(height: 12),
              _field(l.fmGroup, _group, gid, widget.groups, (v) => setState(() => _group = v)),
              const SizedBox(height: 12),
              if (f.isDirectory) Text(l.fmOwnerFolder, style: muted),
              if (!f.isDirectory) Text(l.fmOwnerSpecialBits, style: muted),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: uid == null || gid == null || uid == f.uid && gid == f.gid
                    ? null
                    : () => Navigator.of(context).pop((uid: uid, gid: gid)),
                child: Text(l.save),
              ),
            ],
          ),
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
