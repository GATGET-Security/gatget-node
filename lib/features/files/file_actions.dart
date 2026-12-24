import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_browser.dart';
import '../../app/file_transfers.dart';
import '../../core/files/files.dart';
import '../../data/files/device_files.dart';
import '../../data/ssh/ssh_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/widgets/async_view.dart';
import '../manage/confirm_sheet.dart';
import 'file_editor_page.dart';
import 'file_sheets.dart';

/// Everything the user can do with files, each with its questions. Nothing
/// is deleted or overwritten without an answer to exactly that.
final class FileActions {
  const FileActions(this.context, this.ref, this.host, {required this.tab});
  final BuildContext context;
  final WidgetRef ref;
  final SshHost host;

  /// As in [FilesAt].
  final bool tab;
  FilesAt get _at => (host: host.id, tab: tab);

  FileBrowser get _browser => ref.read(fileBrowserProvider(_at).notifier);
  FileTransfers get _transfers => ref.read(fileTransfersProvider.notifier);
  String? get _path => ref.read(fileBrowserProvider(_at)).path;

  void _fail(Object error) {
    if (!context.mounted || error is RemoteFsException && error.kind == FileFailure.cancelled) return;
    final d = describeError(context, error);
    context.showSnack(d.hint.isEmpty ? d.title : '${d.title}: ${d.hint}', error: true);
  }

  Future<void> show(RemoteFile f) async {
    final action = await showFileSheet(context, f);
    if (action == null || !context.mounted) return;
    switch (action) {
      case FileAction.open:
        await _browser.open(f.path);
      case FileAction.edit:
        await openFileEditor(context, host, f.path, tab: tab);
      case FileAction.download:
        await download([f]);
      case FileAction.rename:
        await rename(f);
      case FileAction.copy:
        _browser.take([f], move: false);
      case FileAction.move:
        _browser.take([f], move: true);
      case FileAction.permissions:
        await permissions(f);
      case FileAction.delete:
        await delete([f]);
    }
  }

  // --- New --------------------------------------------------------------------

  Set<String> get _names => {for (final f in ref.read(fileBrowserProvider(_at)).files ?? const <RemoteFile>[]) f.name};

  Future<void> createFolder() async {
    final l = context.l10n;
    final at = _path;
    if (at == null) return;
    final name = await askFileName(context, title: l.fmNewFolder, action: l.create, taken: _names);
    if (name == null) return;
    try {
      await _browser.run((ops) => ops.fs.makeDirectory(RemotePath.join(at, name)));
    } on Object catch (e) {
      _fail(e);
    }
    await _browser.changed();
  }

  Future<void> createFile() async {
    final l = context.l10n;
    final at = _path;
    if (at == null) return;
    final name = await askFileName(context, title: l.fmNewFile, action: l.create, taken: _names);
    if (name == null) return;
    final path = RemotePath.join(at, name);
    try {
      await _browser.run((ops) => ops.createText(path, Uint8List(0)));
    } on Object catch (e) {
      _fail(e);
      return _browser.changed();
    }
    await _browser.changed();
    if (context.mounted) await openFileEditor(context, host, path, tab: tab);
  }

  Future<void> rename(RemoteFile f) async {
    final l = context.l10n;
    final name = await askFileName(
      context,
      title: l.fmRenameTitle(shown(f.name)),
      action: l.fmRename,
      initial: f.name,
      taken: RemotePath.parent(f.path) == _path ? _names.difference({f.name}) : const {},
    );
    if (name == null) return;
    try {
      await _browser.run((ops) => ops.move(f.path, RemotePath.join(RemotePath.parent(f.path), name)));
    } on Object catch (e) {
      _fail(e);
    }
    await _browser.changed();
  }

  Future<void> permissions(RemoteFile f) async {
    final bits = await showPermissionsSheet(context, f);
    if (bits == null) return;
    try {
      await _browser.run((ops) => ops.changeMode(f, bits));
    } on Object catch (e) {
      _fail(e);
    }
    await _browser.changed();
  }

  // --- Deleting ---------------------------------------------------------------

  /// More entries than this have to be confirmed by typing their number.
  static const manyEntries = 100;

  Future<void> delete(List<RemoteFile> files) async {
    final l = context.l10n;
    final TreeScan? scan;
    try {
      scan = await _progress(
        l.fmCounting,
        (cancel, report) => _browser.run(
          (ops) => ops.scan(files, forDeletion: true, cancel: cancel, onProgress: (n) => report(l.fmEntries(n))),
        ),
      );
    } on Object catch (e) {
      return _fail(e);
    }
    if (scan == null || !context.mounted) return;
    final count = scan.entries.length;
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.trash2,
      title: files.length == 1 ? l.fmDeleteTitle(shown(files.single.name)) : l.fmDeleteMany(files.length),
      body: scan.directories == 0
          ? l.fmDeleteBody
          : l.fmDeleteFolderBody(l.fmFiles(scan.files), l.fmFolders(scan.directories)),
      bullets: [
        for (final f in files.take(6)) shown(f.path),
        if (files.length > 6) l.andMore(files.length - 6),
        if (scan.mountsUnknown) l.fmMountsUnknown,
        if (scan.bytes > 0) l.fmDeleteSize(context.fmt.bytes(scan.bytes)),
      ],
      target: '${host.displayName} · ${host.address}',
      confirmLabel: l.deletePermanently,
      destructive: true,
      typeToConfirm: count > manyEntries ? '$count' : null,
    );
    if (!ok || !context.mounted) return;
    Haptics.heavy(ref);
    _browser.clearSelection();
    try {
      final done = await _progress<bool>(l.fmDeleting, (cancel, report) async {
        await _browser.run(
          (ops) => ops.delete(scan!, cancel: cancel, onProgress: (n) => report(l.fmProgressOf(n, count))),
        );
        return true;
      });
      if (done != null && context.mounted) context.showSnack(l.fmDeleted(count));
    } on Object catch (e) {
      _fail(e);
    }
    await _browser.changed();
  }

  // --- Transfers --------------------------------------------------------------

  Future<void> upload() async {
    final at = _path;
    if (at == null) return;
    final List<DeviceFile> picked;
    try {
      picked = await ref.read(deviceFilesProvider).pickFiles();
    } on Object catch (e) {
      return _fail(e);
    }
    if (picked.isEmpty || !context.mounted) return;
    final names = <String>{};
    final items = [
      for (final f in picked)
        () {
          // The phone may name files in ways no other system accepts.
          final clean = f.name.replaceAll(RegExp(r'[/\x00-\x1f\x7f]'), '_');
          final name = RemotePath.free(RemotePath.isValidName(clean) ? clean : 'upload', names.contains);
          names.add(name);
          return (file: f, name: name);
        }(),
    ];
    final placed = await _place(at, [for (final i in items) (name: i.name, isFile: true, size: i.file.size)]);
    if (placed == null) return;
    for (final (i, p) in placed.indexed) {
      if (p != null) _transfers.upload(host, items[i].file, RemotePath.join(at, p.name), overwrite: p.overwrite);
    }
  }

  Future<void> download(List<RemoteFile> files) async {
    final device = ref.read(deviceFilesProvider);
    final single = files.length == 1 && files.single.isFile;
    try {
      final place = single ? await device.pickDestination(shown(files.single.name)) : await device.pickFolder();
      if (place == null) return;
      for (final f in files) {
        _transfers.download(host, f, place, folder: !single);
      }
      _browser.clearSelection();
    } on Object catch (e) {
      _fail(e);
    }
  }

  /// Puts the files of the clipboard into the current directory.
  Future<void> paste() async {
    final l = context.l10n;
    final clip = ref.read(fileBrowserProvider(_at)).clipboard;
    final at = _path;
    if (clip == null || at == null) return;
    final files = [
      for (final f in clip.files)
        // Moving to where it is already changes nothing.
        if (!clip.move || RemotePath.parent(f.path) != at) f,
    ];
    if (files.isEmpty) return _browser.dropClipboard();
    final placed = await _place(at, [
      for (final f in files) (name: f.name, isFile: f.type == RemoteFileType.file, size: f.size),
    ], move: clip.move);
    if (placed == null || !context.mounted) return;
    if (!clip.move) {
      final copies = [
        for (final (i, p) in placed.indexed)
          if (p != null) (files[i], RemotePath.join(at, p.name), p.overwrite),
      ];
      if (await _copy(copies)) _browser.dropClipboard();
      return;
    }
    _browser.dropClipboard();
    var moved = 0;
    final elsewhere = <(RemoteFile, String, bool)>[];
    for (final (i, p) in placed.indexed) {
      if (p == null) continue;
      final to = RemotePath.join(at, p.name);
      try {
        await _browser.run((ops) => ops.move(files[i].path, to));
        moved++;
      } on RemoteFsException catch (e) {
        if (e.kind == FileFailure.crossDevice) {
          elsewhere.add((files[i], to, false));
          continue;
        }
        _fail(e);
        break;
      } on Object catch (e) {
        _fail(e);
        break;
      }
    }
    if (moved > 0) await _browser.changed();
    if (elsewhere.isEmpty || !context.mounted) return;
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.hardDrive,
      title: l.fmErrCrossDevice,
      body: l.fmMoveByCopy,
      bullets: [for (final (f, _, _) in elsewhere.take(6)) shown(f.path)],
      target: host.displayName,
      confirmLabel: l.fmMoveByCopyDo,
    );
    if (ok && context.mounted) await _copy(elsewhere);
  }

  /// Copies, after asking who may open the copies if that is a question.
  /// Returns whether they were started.
  Future<bool> _copy(List<(RemoteFile, String, bool overwrite)> files) async {
    // What nobody else may open anyway, or gets the rights of what is there.
    bool isPrivate(RemoteFile f) => f.type == RemoteFileType.file && f.mode != null && f.mode! & 0x3f == 0;
    var keepAccess = false;
    if (files.any((f) => !f.$3 && f.$1.type != RemoteFileType.link && !isPrivate(f.$1))) {
      final answer = await askCopyAccess(context);
      if (answer == null) return false;
      keepAccess = answer;
    }
    for (final (f, to, overwrite) in files) {
      _transfers.copy(host, f, to, overwrite: overwrite, keepAccess: keepAccess);
    }
    return true;
  }

  /// Names for [items] in [directory], after asking about those that exist.
  /// `null` for the whole answer: cancelled; for an entry: left out.
  Future<List<({String name, bool overwrite})?>?> _place(
    String directory,
    List<({String name, bool isFile, int? size})> items, {
    bool move = false,
  }) async {
    final Map<String, RemoteFile> there;
    try {
      there = {for (final f in await _browser.run((ops) => ops.fs.list(directory))) f.name: f};
    } on Object catch (e) {
      _fail(e);
      return null;
    }
    final conflicts = items.where((i) => there.containsKey(i.name)).toList();
    var answer = OnConflict.keepBoth;
    if (conflicts.isNotEmpty) {
      if (!context.mounted) return null;
      final asked = await askConflict(
        context,
        names: [for (final c in conflicts) shown(c.name)],
        overwrite: move
            ? Overwriting.notByMoving
            : !conflicts.every((c) => c.isFile && there[c.name]!.type == RemoteFileType.file)
            ? Overwriting.notFolders
            : conflicts.any((c) => max(c.size ?? 0, there[c.name]!.size) > FileOperations.maxOverwrite)
            ? Overwriting.tooLarge
            : Overwriting.possible,
      );
      if (asked == null) return null;
      answer = asked;
    }
    // Two of the items may have the same name, from different directories.
    // The answer was about what is there, not about one of them.
    final taken = {...there.keys, for (final i in items) i.name};
    final given = <String>{};
    ({String name, bool overwrite}) another(String name) {
      final free = RemotePath.free(name, taken.contains);
      taken.add(free);
      return (name: free, overwrite: false);
    }

    return [
      for (final i in items)
        if (!given.add(i.name))
          there.containsKey(i.name) && answer == OnConflict.skip ? null : another(i.name)
        else if (!there.containsKey(i.name))
          (name: i.name, overwrite: false)
        else
          switch (answer) {
            OnConflict.overwrite => (name: i.name, overwrite: true),
            OnConflict.skip => null,
            OnConflict.keepBoth => another(i.name),
          },
    ];
  }

  /// Runs [work] behind a dialog that can stop it. `null` if stopped.
  Future<T?> _progress<T>(
    String title,
    Future<T> Function(CancelToken cancel, void Function(String) report) work,
  ) async {
    final cancel = CancelToken();
    final text = ValueNotifier('');
    final navigator = Navigator.of(context, rootNavigator: true);
    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
              ValueListenableBuilder(valueListenable: text, builder: (_, t, _) => Text(t)),
            ],
          ),
          actions: [TextButton(onPressed: cancel.cancel, child: Text(context.l10n.cancel))],
        ),
      ),
    );
    unawaited(navigator.push(route));
    try {
      return await work(cancel, (t) => text.value = t);
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.cancelled) return null;
      rethrow;
    } finally {
      if (route.isActive) navigator.removeRoute(route);
    }
  }
}
