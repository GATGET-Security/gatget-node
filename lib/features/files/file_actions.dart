import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_browser.dart';
import '../../app/file_clipboard.dart';
import '../../app/file_tabs.dart';
import '../../app/file_transfers.dart';
import '../../app/router.dart';
import '../../core/files/files.dart';
import '../../data/files/device_files.dart';
import '../../data/repository.dart';
import '../../data/files/file_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/widgets/async_view.dart';
import '../manage/confirm_sheet.dart';
import 'archive_sheets.dart';
import 'careful.dart';
import 'file_editor_page.dart';
import 'file_progress.dart';
import 'file_sheets.dart';
import 'picture_page.dart';
import 'space_page.dart';
import 'trash_page.dart';

/// Everything the user can do with files, each with its questions. Nothing
/// is deleted or overwritten without an answer to exactly that.
final class FileActions {
  const FileActions(this.context, this.ref, this.host, {required this.at});
  final BuildContext context;
  final WidgetRef ref;
  final FileHost host;

  /// The place these actions are about.
  final FilesAt at;
  FilesAt get _at => at;

  FileBrowser get _browser => ref.read(fileBrowserProvider(_at).notifier);
  FileTransfers get _transfers => ref.read(fileTransfersProvider.notifier);
  String? get _path => ref.read(fileBrowserProvider(_at)).path;

  void _fail(Object error) {
    if (!context.mounted || error is RemoteFsException && error.kind == FileFailure.cancelled) return;
    final d = describeError(context, error);
    context.showSnack(d.hint.isEmpty ? d.title : '${d.title}: ${d.hint}', error: true);
  }

  Future<void> show(RemoteFile f) async {
    final action = await showFileSheet(context, f, tabs: at.tab != 0, terminal: host.container == null);
    if (action == null || !context.mounted) return;
    switch (action) {
      case FileAction.open:
        await _browser.go(f.path);
      case FileAction.tab:
        ref.read(fileTabsProvider.notifier).open(host.id, path: f.path, fresh: true);
      case FileAction.edit:
        await openFileEditor(context, host, f.path, at: _at);
      case FileAction.picture:
        await openPicture(context, host, f, at: _at);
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
      case FileAction.owner:
        await owner(f);
      case FileAction.delete:
        await delete([f]);
      case FileAction.extract:
        await extract(f);
      case FileAction.compress:
        await compress([f]);
      case FileAction.space:
        await space(f.path);
      case FileAction.terminal:
        terminal(f.path);
    }
  }

  /// Asks once more before [paths] are changed if the system needs one of
  /// them. `false` as well if that could not be found out.
  Future<bool> _careful(List<String> paths, {required String title, required String confirmLabel}) async {
    final List<PathConcern> concerns;
    try {
      concerns = await _browser.run((ops) => ops.concernsOf(paths));
    } on Object catch (e) {
      _fail(e);
      return false;
    }
    return context.mounted &&
        await confirmCritical(context, host, concerns, title: title, confirmLabel: confirmLabel) &&
        context.mounted;
  }

  // --- Elsewhere --------------------------------------------------------------

  /// A shell that starts in [path].
  void terminal(String path) {
    // Proxmox has a console for each container; it starts where it was left.
    if (host.container case final c?) return context.go(Routes.guestConsole(c.vmid));
    if (SshTarget.canStartIn(path)) return context.go(Routes.sshTerminal(host.id, directory: path));
    context.showSnack(context.l10n.fmTerminalHereNot, error: true);
  }

  Future<void> space(String path) async {
    final to = await openSpacePage(context, host, path);
    if (to != null && context.mounted) unawaited(_browser.go(to));
  }

  Future<void> trash() async {
    await openTrashPage(context, host);
    if (context.mounted) await _browser.changed();
  }

  // --- Archives ---------------------------------------------------------------

  Future<void> compress(List<RemoteFile> files) async {
    final at = _path;
    if (at == null || files.isEmpty) return;
    final wish = await showCompressSheet(context, files, taken: _names);
    if (wish == null || !context.mounted) return;
    final to = RemotePath.join(at, wish.name);
    if (!await _careful([to], title: context.l10n.fmCriticalAdd, confirmLabel: context.l10n.fmCompress)) return;
    _transfers.compress(host, files, wish.format, to);
    _browser.clearSelection();
  }

  Future<void> extract(RemoteFile f) async {
    final l = context.l10n;
    final at = RemotePath.parent(f.path);
    try {
      // What a link leads to: only that is an archive.
      final (file, format) = await _browser.run((ops) async {
        final real = f.type == RemoteFileType.link ? await ops.fs.stat(await ops.fs.resolve(f.path)) : f;
        return (real, ArchiveFormat.of(real.name) ?? ArchiveFormat.of(f.name));
      });
      if (format == null || !context.mounted) return;
      final listing = await _progress(
        l.fmArchiveReading,
        (cancel, report) => _browser.run(
          (ops) => ArchiveReader(
            ops.fs,
            file,
            format,
          ).list(cancel: cancel, onProgress: (n) => report(context.mounted ? context.fmt.bytesOf(n, file.size) : '')),
        ),
      );
      if (listing == null || !context.mounted) return;
      final names = at == _path ? _names : const <String>{};
      final wish = await showExtractPage(
        context,
        shown(f.name),
        listing,
        directory: at,
        folder: RemotePath.free(ArchiveFormat.folderFor(f.name), names.contains),
        host: host,
      );
      if (wish == null || !context.mounted) return;
      if (!await _careful([wish.to], title: l.fmCriticalAdd, confirmLabel: l.fmExtract)) return;
      _transfers.extract(host, file, format, wish.to, keepAccess: wish.keepAccess);
    } on Object catch (e) {
      _fail(e);
    }
  }

  // --- New --------------------------------------------------------------------

  Set<String> get _names => {for (final f in ref.read(fileBrowserProvider(_at)).files ?? const <RemoteFile>[]) f.name};

  Future<void> createFolder() async {
    final l = context.l10n;
    final at = _path;
    if (at == null) return;
    final name = await askFileName(context, title: l.fmNewFolder, action: l.create, taken: _names);
    if (name == null || !context.mounted) return;
    if (!await _careful([RemotePath.join(at, name)], title: l.fmCriticalAdd, confirmLabel: l.create)) return;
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
    if (name == null || !context.mounted) return;
    final path = RemotePath.join(at, name);
    if (!await _careful([path], title: l.fmCriticalAdd, confirmLabel: l.create)) return;
    try {
      await _browser.run((ops) => ops.createText(path, Uint8List(0)));
    } on Object catch (e) {
      _fail(e);
      return _browser.changed();
    }
    await _browser.changed();
    if (context.mounted) await openFileEditor(context, host, path, at: _at);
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
    if (name == null || !context.mounted) return;
    final to = RemotePath.join(RemotePath.parent(f.path), name);
    if (!await _careful([f.path, to], title: l.fmRenameTitle(shown(f.name)), confirmLabel: l.fmRename)) return;
    try {
      await _browser.run((ops) => ops.move(f.path, to));
    } on Object catch (e) {
      _fail(e);
    }
    await _browser.changed();
  }

  Future<void> permissions(RemoteFile f) async {
    final bits = await showPermissionsSheet(context, f);
    if (bits == null || !context.mounted) return;
    final l = context.l10n;
    if (!await _careful([f.path], title: l.fmPermissionsOf(shown(f.name)), confirmLabel: l.fmPermissionsChange)) return;
    try {
      await _browser.run((ops) => ops.changeMode(f, bits));
    } on Object catch (e) {
      _fail(e);
    }
    await _browser.changed();
  }

  Future<void> owner(RemoteFile f) async {
    final l = context.l10n;
    final Accounts users, groups;
    try {
      (users, groups) = await _browser.run(
        (ops) async => (await Accounts.read(ops.fs, '/etc/passwd'), await Accounts.read(ops.fs, '/etc/group')),
      );
    } on Object catch (e) {
      return _fail(e);
    }
    if (!context.mounted) return;
    final wish = await showOwnerSheet(context, f, host, users: users, groups: groups);
    if (wish == null || !context.mounted) return;
    if (!await _careful([f.path], title: l.fmOwnerOf(shown(f.name)), confirmLabel: l.fmOwnerChange)) return;
    try {
      await _browser.run((ops) => ops.changeOwner(f, wish.uid, wish.gid));
    } on Object catch (e) {
      _fail(e);
    }
    await _browser.changed();
  }

  // --- Deleting ---------------------------------------------------------------

  /// More entries than this have to be confirmed by typing the name.
  static const manyEntries = 100;

  Future<void> delete(List<RemoteFile> files) async {
    if (files.isEmpty) return;
    final l = context.l10n;
    // What the system needs is refused before any question. Everything is
    // checked once more when it goes.
    final near = [
      for (final f in files)
        if (f.path.split('/').length <= 4) f.path,
    ];
    if (near.isNotEmpty) {
      try {
        await _browser.run((ops) async {
          for (final path in near) {
            await ops.checkRemovable(path);
          }
        });
      } on Object catch (e) {
        return _fail(e);
      }
      if (!context.mounted) return;
    }
    final forever = await askDelete(
      context,
      files.length == 1 ? l.fmDeleteTitle(shown(files.single.name)) : l.fmDeleteMany(files.length),
      host,
    );
    if (forever == null || !context.mounted) return;
    if (!forever) {
      if (!await _careful([for (final f in files) f.path], title: l.fmToTrash, confirmLabel: l.fmToTrash)) return;
      return _putInTrash(files);
    }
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
        if (scan.critical) l.fmCriticalDelete,
        if (scan.storage case final m?) storageHint(context, m),
        if (scan.mountsUnknown) l.fmMountsUnknown,
        if (scan.bytes > 0) l.fmDeleteSize(context.fmt.bytes(scan.bytes)),
      ],
      target: hostLabel(host),
      confirmLabel: l.deletePermanently,
      destructive: true,
      typeToConfirm: scan.critical || count > manyEntries ? typedFor(files, count) : null,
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

  Future<void> _putInTrash(List<RemoteFile> files) async {
    final l = context.l10n;
    Haptics.heavy(ref);
    _browser.clearSelection();
    var done = 0;
    try {
      await _progress<bool>(l.fmToTrash, (cancel, report) async {
        await _browser.run((ops) async {
          final trash = Trash(ops);
          for (final f in files) {
            cancel.check();
            report(l.fmProgressOf(done, files.length));
            await trash.put(f);
            done++;
          }
        });
        return true;
      });
      if (context.mounted && done > 0) context.showSnack(l.fmTrashed(done));
    } on TrashException catch (e) {
      if (context.mounted) await showTrashProblem(context, e);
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
    final placed = await _place(at, [
      for (final i in items) (name: i.name, isFile: true, size: i.file.size),
    ], action: context.l10n.fmUpload);
    if (placed == null || !context.mounted) return;
    for (final (i, p) in placed.indexed) {
      if (p != null) _transfers.upload(host, items[i].file, RemotePath.join(at, p.name), overwrite: p.overwrite);
    }
  }

  Future<void> download(List<RemoteFile> files) async {
    final device = ref.read(deviceFilesProvider);
    final transfers = _transfers;
    final single = files.length == 1 && files.single.isFile;
    try {
      final place = single ? await device.pickDestination(shown(files.single.name)) : await device.pickFolder();
      if (place == null) return;
      for (final f in files) {
        transfers.download(host, f, place, folder: !single);
      }
      if (context.mounted) _browser.clearSelection();
    } on Object catch (e) {
      _fail(e);
    }
  }

  /// Puts the files of the clipboard into the current directory.
  Future<void> paste() async {
    final l = context.l10n;
    final clip = ref.read(fileClipboardProvider);
    final at = _path;
    if (clip == null || at == null) return;
    if (clip.host.id != host.id) return _pasteFromOther(clip, at);
    final files = [
      for (final f in clip.files)
        // Moving to where it is already changes nothing.
        if (!clip.move || RemotePath.parent(f.path) != at) f,
    ];
    if (files.isEmpty) return _dropClipboard();
    final placed = await _place(
      at,
      [for (final f in files) (name: f.name, isFile: f.type == RemoteFileType.file, size: f.size)],
      action: clip.move ? l.fmMoveHere : l.fmCopyHere,
      moving: clip.move ? [for (final f in files) f.path] : null,
    );
    if (placed == null || !context.mounted) return;
    if (!clip.move) {
      final copies = [
        for (final (i, p) in placed.indexed)
          if (p != null) (files[i], RemotePath.join(at, p.name), p.overwrite),
      ];
      if (await _copy(copies)) _dropClipboard();
      return;
    }
    // Behind a dialog: nobody leaves halfway without noticing.
    final browser = _browser;
    final wanted = [
      for (final (i, p) in placed.indexed)
        if (p != null) (files[i], RemotePath.join(at, p.name), false),
    ];
    final elsewhere = <(RemoteFile, String, bool)>[];
    var done = 0;
    var stopped = true;
    try {
      stopped =
          await _progress<bool>(l.fmMoving, (cancel, report) async {
            for (final item in wanted) {
              cancel.check();
              report(l.fmProgressOf(done, wanted.length));
              try {
                await browser.run((ops) => ops.move(item.$1.path, item.$2));
              } on RemoteFsException catch (e) {
                if (e.kind != FileFailure.crossDevice) rethrow;
                elsewhere.add(item);
              }
              done++;
            }
            return true;
          }) ==
          null;
    } on Object catch (e) {
      _fail(e);
    }
    if (!context.mounted) return;
    // What was not reached can still be put somewhere.
    if (stopped && done < wanted.length) {
      browser.take([for (final w in wanted.skip(done)) w.$1], move: true);
    } else {
      _dropClipboard();
    }
    if (done > elsewhere.length) await browser.changed();
    if (elsewhere.isEmpty || !context.mounted) return;
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.hardDrive,
      title: l.fmErrCrossDevice,
      body: l.fmMoveByCopy,
      bullets: [for (final (f, _, _) in elsewhere.take(6)) shown(f.path)],
      target: hostLabel(host),
      confirmLabel: l.fmMoveByCopyDo,
    );
    if (ok && context.mounted) await _copy(elsewhere);
  }

  void _dropClipboard() => ref.read(fileClipboardProvider.notifier).clear();

  /// From another system. The original stays, whatever was asked for: that
  /// everything arrived is no proof that nothing was left out.
  Future<void> _pasteFromOther(FileClipboard clip, String at) async {
    final placed = await _place(at, [
      for (final f in clip.files) (name: f.name, isFile: f.isFile, size: f.size),
    ], action: context.l10n.fmCopyHere);
    if (placed == null || !context.mounted || placed.every((p) => p == null)) return;
    final wish = await askCrossCopy(context, clip, host, at);
    if (wish == null || !context.mounted) return;
    for (final (i, p) in placed.indexed) {
      if (p == null) continue;
      _transfers.copy(
        host,
        clip.files[i],
        RemotePath.join(at, p.name),
        source: clip.host,
        overwrite: p.overwrite,
        keepAccess: wish.keepAccess,
        verify: wish.verify,
      );
    }
    _dropClipboard();
  }

  /// Copies, after asking who may open the copies if that is a question.
  /// Returns whether they were started.
  Future<bool> _copy(List<(RemoteFile, String, bool overwrite)> files) async {
    // What nobody else may open anyway, or gets the rights of what is there.
    bool isPrivate(RemoteFile f) => f.type == RemoteFileType.file && f.mode != null && f.mode! & 0x3f == 0;
    var keepAccess = false;
    if (files.any((f) => !f.$3 && f.$1.type != RemoteFileType.link && !isPrivate(f.$1))) {
      final answer = await askCopyAccess(context);
      if (answer == null || !context.mounted) return false;
      keepAccess = answer;
    }
    for (final (f, to, overwrite) in files) {
      _transfers.copy(host, f, to, overwrite: overwrite, keepAccess: keepAccess);
    }
    return true;
  }

  /// Names for [items] in [directory], after asking about those that exist.
  /// `null` for the whole answer: cancelled; for an entry: left out. Asks as
  /// well if the system needs one of those places, or one of [moving].
  Future<List<({String name, bool overwrite})?>?> _place(
    String directory,
    List<({String name, bool isFile, int? size})> items, {
    required String action,
    List<String>? moving,
  }) async {
    final Map<String, RemoteFile> there;
    Mount? storage;
    try {
      there = {for (final f in await _browser.run((ops) => ops.fs.list(directory))) f.name: f};
    } on Object catch (e) {
      _fail(e);
      return null;
    }
    final conflicts = items.where((i) => there.containsKey(i.name)).toList();
    var answer = OnConflict.keepBoth;
    if (conflicts.isNotEmpty) {
      try {
        storage = (await _browser.run((ops) => ops.concerns(RemotePath.join(directory, conflicts.first.name)))).storage;
      } on Object catch (e) {
        _fail(e);
        return null;
      }
      if (!context.mounted) return null;
      final asked = await askConflict(
        context,
        host: host,
        directory: directory,
        storage: storage,
        names: [for (final c in conflicts) shown(c.name)],
        overwrite: moving != null
            ? Overwriting.notByMoving
            : !conflicts.every((c) => c.isFile && there[c.name]!.type == RemoteFileType.file)
            ? Overwriting.notFolders
            : conflicts.any((c) => max(c.size ?? 0, there[c.name]!.size) > FileOperations.maxOverwrite)
            ? Overwriting.tooLarge
            : Overwriting.possible,
      );
      if (asked == null) return null;
      answer = asked;
      if (!context.mounted) return null;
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

    final placed = [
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
    if (!context.mounted) return null;
    final l = context.l10n;
    final over = answer == OnConflict.overwrite && conflicts.isNotEmpty;
    final ok = await _careful(
      [
        for (final (i, p) in placed.indexed)
          if (p != null) ...[?moving?[i], RemotePath.join(directory, p.name)],
      ],
      title: over
          ? l.fmConflictTitle(conflicts.length)
          : moving != null
          ? l.fmMoveTo
          : l.fmCriticalAdd,
      confirmLabel: over ? l.fmOverwrite(conflicts.length) : action,
    );
    return ok ? placed : null;
  }

  Future<T?> _progress<T>(String title, Future<T> Function(CancelToken cancel, void Function(String) report) work) =>
      runWithProgress(context, title, work);
}
