import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_browser.dart';
import '../../app/recent_files.dart';
import '../../core/files/files.dart';
import '../../data/ssh/ssh_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/file_labels.dart';
import '../../ui/widgets/async_view.dart';
import '../manage/confirm_sheet.dart';
import 'file_sheets.dart';

Future<void> openFileEditor(BuildContext context, SshHost host, String path, {bool tab = false}) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => FileEditorPage(host: host, path: path, tab: tab),
      ),
    );

/// Shows a text file and lets the user change it. The text stays in the
/// memory of the app until it is saved; what lies behind saving is in
/// [FileOperations.saveText].
class FileEditorPage extends ConsumerStatefulWidget {
  const FileEditorPage({super.key, required this.host, required this.path, this.tab = false});
  final SshHost host;
  final String path;

  /// Which file manager it belongs to, as in [FilesAt].
  final bool tab;

  @override
  ConsumerState<FileEditorPage> createState() => _FileEditorPageState();
}

class _FileEditorPageState extends ConsumerState<FileEditorPage> {
  final _text = TextEditingController();
  final _undo = UndoHistoryController();
  OpenedText? _opened;
  TextFile? _format;
  String _saved = '';

  /// The end of a file that is too large to edit.
  String? _tail;
  bool _loading = true;
  bool _saving = false;
  Object? _error;

  bool get _dirty => _opened != null && _text.text != _saved;

  FilesAt get _at => (host: widget.host.id, tab: widget.tab);
  FileBrowser get _browser => ref.read(fileBrowserProvider(_at).notifier);

  /// It could be read and shown.
  void _remember() => unawaited(ref.read(recentFilesProvider.notifier).opened(widget.host.id, widget.path));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  @override
  void dispose() {
    _text.dispose();
    _undo.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final opened = await _browser.run((ops) => ops.openText(widget.path));
      final format = TextFile.decode(opened.bytes);
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (format == null) {
          _error = const _NotText();
        } else {
          _remember();
          _take(opened, format);
          _text.text = _saved;
          _text.selection = const TextSelection.collapsed(offset: 0);
        }
      });
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.tooMany) return _loadTail();
      if (mounted) setState(() => (_loading = false, _error = e));
    } on Object catch (e) {
      if (mounted) setState(() => (_loading = false, _error = e));
    }
  }

  Future<void> _loadTail() async {
    try {
      final tail = await _browser.run((ops) async => ops.readTail(await ops.fs.resolve(widget.path)));
      if (!mounted) return;
      setState(() => (_loading = false, _tail = tail));
      _remember();
    } on Object catch (e) {
      final binary = e is RemoteFsException && e.kind == FileFailure.unsupported;
      if (mounted) setState(() => (_loading = false, _error = binary ? const _NotText() : e));
    }
  }

  void _take(OpenedText opened, TextFile format) {
    _opened = opened;
    _format = format;
    _saved = format.text;
  }

  Future<void> _save({bool force = false, bool backup = true}) async {
    final opened = _opened;
    if (opened == null || _saving) return;
    final l = context.l10n;
    final edited = _text.text;
    final content = _format!.encode(edited);
    if (content.length > TextFile.maxSize) {
      return context.showSnack(l.fmTooLargeToSave(context.fmt.bytes(TextFile.maxSize)), error: true);
    }
    setState(() => _saving = true);
    Object? error;
    try {
      final now = await _browser.run((ops) => ops.saveText(opened, content, force: force, backup: backup));
      if (!mounted) return;
      _opened = now;
      _saved = edited;
      context.showSnack(backup ? l.fmSaved : l.fmSavedNoBackup);
      unawaited(_browser.changed());
    } on Object catch (e) {
      error = e;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (error == null || !mounted) return;
    if (error is RemoteFsException && error.kind == FileFailure.changed) {
      return _resolveChange(deleted: error.detail == 'deleted', backup: backup);
    }
    if (error is RemoteFsException && error.kind == FileFailure.attributes && error.detail == 'directory' && backup) {
      final ok = await showConfirmSheet(
        context,
        icon: LucideIcons.triangleAlert,
        title: l.fmInPlaceTitle,
        body: l.fmInPlaceNoBackup,
        target: '${widget.host.displayName} · ${shown(opened.realPath)}',
        confirmLabel: l.fmInPlaceDo,
        destructive: true,
      );
      if (ok) await _save(force: force, backup: false);
      return;
    }
    if (error is RemoteFsException && error.kind == FileFailure.lost) {
      return context.showSnack(l.fmSaveUnknown, error: true);
    }
    final d = describeError(context, error);
    context.showSnack('${d.title}: ${d.hint}', error: true);
  }

  Future<void> _resolveChange({required bool deleted, required bool backup}) async {
    final l = context.l10n;
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        icon: const Icon(LucideIcons.gitCompareArrows),
        title: Text(l.fmErrChanged),
        content: Text(deleted ? l.fmChangedDeleted : l.fmChangedBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
          if (!deleted) TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.fmChangedLoad)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l.fmChangedOverwrite)),
        ],
      ),
    );
    if (answer == null || !mounted) return;
    await (answer ? _save(force: true, backup: backup) : _load());
  }

  Future<void> _versions() async {
    final l = context.l10n;
    try {
      final versions = await _browser.run((ops) => ops.versions(widget.path));
      if (!mounted) return;
      final picked = await showVersionsSheet(context, shown(RemotePath.name(widget.path)), versions);
      if (picked == null || !mounted) return;
      final file = TextFile.decode((await _browser.run((ops) => ops.openText(picked.path, chosen: picked))).bytes);
      if (!mounted) return;
      if (file == null) return context.showSnack(l.fmNotText, error: true);
      // Only into the editor: saving it is up to the user, and undo works.
      _text.value = TextEditingValue(text: file.text, selection: const TextSelection.collapsed(offset: 0));
      context.showSnack(l.fmVersionLoaded);
    } on Object catch (e) {
      if (!mounted) return;
      final d = describeError(context, e);
      context.showSnack('${d.title}: ${d.hint}', error: true);
    }
  }

  Future<void> _leave() async {
    final l = context.l10n;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.fmUnsavedTitle),
        content: Text(l.fmUnsavedBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l.fmDiscard)),
          FilledButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.fmKeepEditing)),
        ],
      ),
    );
    if ((discard ?? false) && mounted) context.closePage();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // Keeps the connection while the editor is open.
    ref.watch(fileBrowserProvider(_at).select((s) => s.path));
    final ready = _opened != null && !_loading;
    return ListenableBuilder(
      listenable: _text,
      builder: (context, _) => PopScope(
        canPop: !_dirty && !_saving,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && !_saving) unawaited(_leave());
        },
        child: Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(shown(RemotePath.name(widget.path)), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  _dirty ? l.fmUnsaved : widget.host.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall?.copyWith(
                    color: _dirty ? context.colors.warning : context.colors.textMuted,
                  ),
                ),
              ],
            ),
            actions: [
              if (ready) ...[
                ValueListenableBuilder(
                  valueListenable: _undo,
                  builder: (context, u, _) => IconButton(
                    tooltip: l.fmUndo,
                    icon: const Icon(LucideIcons.undo2),
                    onPressed: u.canUndo && !_saving ? _undo.undo : null,
                  ),
                ),
                if (_saving)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4)),
                  )
                else
                  IconButton(
                    tooltip: l.save,
                    icon: const Icon(LucideIcons.save),
                    onPressed: _dirty ? () => unawaited(_save()) : null,
                  ),
                PopupMenuButton<void>(
                  tooltip: l.more,
                  icon: const Icon(Icons.more_vert_rounded),
                  itemBuilder: (_) => [
                    PopupMenuItem(onTap: () => unawaited(_undoable(_undo.redo)), child: Text(l.fmRedo)),
                    PopupMenuItem(onTap: () => unawaited(_versions()), child: Text(l.fmVersions)),
                  ],
                ),
              ],
            ],
          ),
          body: SafeArea(child: _body(context)),
        ),
      ),
    );
  }

  Future<void> _undoable(VoidCallback action) async => action();

  Widget _body(BuildContext context) {
    final l = context.l10n;
    final style = TextStyle(
      fontFamily: 'monospace',
      fontSize: 14,
      height: 1.4,
      color: context.colors.terminalForeground,
    );
    if (_loading) return const Center(child: LoadingPanel());
    if (_error case final error?) {
      return Center(
        child: SingleChildScrollView(
          child: error is _NotText
              ? EmptyHint(icon: LucideIcons.fileQuestionMark, text: l.fmNotText)
              : ErrorPanel(error: error, onRetry: () => unawaited(_load())),
        ),
      );
    }
    final tail = _tail;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text(
            tail != null ? l.fmTailHint(context.fmt.bytes(TextFile.maxSize)) : _facts(context),
            style: tail != null ? context.text.bodySmall : monoStyle(context),
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: context.colors.terminalBackground,
            child: tail != null
                ? SingleChildScrollView(
                    reverse: true,
                    padding: const EdgeInsets.all(14),
                    child: SelectableText(tail, style: style),
                  )
                : TextField(
                    controller: _text,
                    undoController: _undo,
                    readOnly: _saving,
                    expands: true,
                    maxLines: null,
                    textAlignVertical: TextAlignVertical.top,
                    keyboardType: TextInputType.multiline,
                    // A keyboard that corrects breaks configuration files, and
                    // it must not learn what is in them.
                    autocorrect: false,
                    enableSuggestions: false,
                    enableIMEPersonalizedLearning: false,
                    smartDashesType: SmartDashesType.disabled,
                    smartQuotesType: SmartQuotesType.disabled,
                    style: style,
                    decoration: const InputDecoration(
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.all(14),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  String _facts(BuildContext context) {
    final f = _opened!.file;
    return [
      if (f.permissions != null) f.permissions!,
      if (f.uid != null) '${f.ownerLabel}:${f.groupLabel}',
      context.fmt.bytes(f.size),
      if (_format!.crlf) 'CRLF',
    ].join(' · ');
  }
}

final class _NotText {
  const _NotText();
}
