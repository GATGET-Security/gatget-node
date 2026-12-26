import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_browser.dart';
import '../../app/file_editor_options.dart';
import '../../app/recent_files.dart';
import '../../core/files/files.dart';
import '../../data/files/file_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/file_labels.dart';
import '../../ui/widgets/async_view.dart';
import '../manage/confirm_sheet.dart';
import 'careful.dart';
import 'code_field.dart';
import 'diff_page.dart';
import 'file_sheets.dart';

Future<void> openFileEditor(BuildContext context, FileHost host, String path, {required FilesAt at}) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => FileEditorPage(host: host, path: path, at: at),
      ),
    );

/// Shows a text file and lets the user change it. The text stays in the
/// memory of the app until it is saved; what lies behind saving is in
/// [FileOperations.saveText].
class FileEditorPage extends ConsumerStatefulWidget {
  const FileEditorPage({super.key, required this.host, required this.path, required this.at});
  final FileHost host;
  final String path;

  /// The browser whose connection it uses.
  final FilesAt at;

  @override
  ConsumerState<FileEditorPage> createState() => _FileEditorPageState();
}

class _FileEditorPageState extends ConsumerState<FileEditorPage> {
  final _text = CodeController();
  final _scroll = ScrollController();
  final _focus = FocusNode(debugLabel: 'editor');
  final _find = TextEditingController();
  final _replace = TextEditingController();
  late final _life = AppLifecycleListener(onResume: () => unawaited(_look()));
  final _undo = UndoHistoryController();
  OpenedText? _opened;
  TextFile? _format;
  String _saved = '';

  /// A part of a file that is too large to edit.
  ({String text, int start, int end, int size})? _part;

  /// Someone else changed the file while it was open.
  bool _outdated = false;

  bool _finding = false;
  bool _matchCase = false;
  List<TextRange> _matches = const [];
  int _match = -1;

  /// So many are marked; more would only slow down typing.
  static const _maxMatches = 5000;

  bool _loading = true;
  bool _saving = false;
  Object? _error;

  bool get _dirty => _opened != null && _text.text != _saved;

  FilesAt get _at => widget.at;
  FileBrowser get _browser => ref.read(fileBrowserProvider(_at).notifier);

  /// It could be read and shown.
  void _remember() => unawaited(ref.read(recentFilesProvider.notifier).opened(widget.host.id, widget.path));

  @override
  void initState() {
    super.initState();
    _life;
    _text.addListener(_edited);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  @override
  void dispose() {
    _life.dispose();
    _text.dispose();
    _undo.dispose();
    _scroll.dispose();
    _focus.dispose();
    _find.dispose();
    _replace.dispose();
    super.dispose();
  }

  /// Whether the file still is what was opened. Only over a connection that
  /// is there: coming back to the app asks for no password.
  Future<void> _look() async {
    final opened = _opened;
    if (opened == null || _saving || _loading || !_browser.connected) return;
    try {
      final now = await _browser.run((ops) => ops.look(opened.realPath));
      if (!mounted || opened != _opened || _saving) return;
      setState(() => _outdated = now == null || !FileOperations.isSame(now, opened.file));
    } on Object {
      // Saving finds out anyway.
    }
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _outdated = false;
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
      if (e.kind == FileFailure.tooMany) return _loadPart(null);
      if (mounted) setState(() => (_loading = false, _error = e));
    } on Object catch (e) {
      if (mounted) setState(() => (_loading = false, _error = e));
    }
  }

  static const _partSize = 96 * 1024;

  /// The part from [offset] on, or the end: that is where logs go on.
  Future<void> _loadPart(int? offset) async {
    setState(() => _loading = _part == null);
    try {
      final part = await _browser.run((ops) async {
        final path = await ops.fs.resolve(widget.path);
        final from = offset ?? (await ops.fs.stat(path)).size - _partSize;
        return ops.readPart(path, math.max(0, from), length: _partSize);
      });
      if (!mounted) return;
      setState(() {
        _loading = false;
        _part = part;
        // Grown too large since it was opened: nothing to save any more.
        _opened = null;
      });
      if (_scroll.hasClients) _scroll.jumpTo(0);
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
    final end = _saved.indexOf('\n');
    _text.syntax = Syntax.of(RemotePath.name(opened.realPath), end < 0 ? _saved : _saved.substring(0, end));
  }

  // --- Searching ---------------------------------------------------------------

  String _searched = '';

  /// The text changed, and with it where the matches are.
  void _edited() {
    if (_finding && _text.text != _searched) _search(keep: true);
  }

  RegExp _pattern(String query) => RegExp(RegExp.escape(query), caseSensitive: _matchCase, unicode: true);

  void _search({bool keep = false}) {
    final text = _searched = _text.text;
    final query = _find.text;
    final found = [
      if (query.isNotEmpty)
        for (final m in _pattern(query).allMatches(text).take(_maxMatches)) TextRange(start: m.start, end: m.end),
    ];
    final from = _text.selection.isValid ? _text.selection.start : 0;
    final next = found.indexWhere((m) => m.start >= from);
    setState(() {
      _matches = found;
      _match = found.isEmpty ? -1 : math.max(0, next);
    });
    _text.mark(found, _match);
    if (!keep) _reveal();
  }

  void _step(int by) {
    if (_matches.isEmpty) return;
    setState(() => _match = (_match + by) % _matches.length);
    _text.mark(_matches, _match);
    _reveal();
  }

  /// Scrolls to the match. The keyboard stays with the search.
  void _reveal() {
    if (_match < 0) return;
    final m = _matches[_match];
    _text.selection = TextSelection(baseOffset: m.start, extentOffset: m.end);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _field.currentState?.show(m.start);
    });
  }

  final _field = GlobalKey<CodeFieldState>();

  void _toggleFind() {
    setState(() => _finding = !_finding);
    if (_finding) {
      _search();
    } else {
      _matches = const [];
      _match = -1;
      _text.mark(const [], -1);
    }
  }

  void _replaceOne() {
    if (_match < 0) return;
    final m = _matches[_match];
    final text = _text.text.replaceRange(m.start, m.end, _replace.text);
    _text.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: m.start + _replace.text.length),
    );
    _reveal();
  }

  void _replaceAll() {
    if (_matches.isEmpty) return;
    // Everywhere, not only where [_maxMatches] are marked.
    final text = _text.text.replaceAllMapped(_pattern(_find.text), (_) => _replace.text);
    _text.value = TextEditingValue(text: text, selection: const TextSelection.collapsed(offset: 0));
  }

  /// The user knows that the system depends on this file.
  bool _agreed = false;

  // --- Saving ------------------------------------------------------------------

  Future<bool> _review({bool save = true}) => showDiffPage(
    context,
    title: context.l10n.fmReview,
    subtitle: '${widget.host.displayName} · ${shown(_opened!.realPath)}',
    before: _saved,
    after: _text.text,
    action: save ? context.l10n.save : null,
  );

  Future<void> _askAndSave() async {
    if (!_dirty || _saving) return;
    if (ref.read(editorOptionsProvider).review && !await _review()) return;
    if (mounted) await _save();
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
    // Once for each time the file is opened: whoever works on it knows then.
    if (!_agreed && CriticalPath.matches(opened.realPath)) {
      final PathConcern concern;
      try {
        concern = await _browser.run((ops) => ops.concerns(opened.realPath));
      } on Object catch (e) {
        if (!mounted) return;
        final d = describeError(context, e);
        return context.showSnack('${d.title}: ${d.hint}', error: true);
      }
      if (!mounted) return;
      final ok = await confirmCritical(
        context,
        widget.host,
        [concern],
        title: l.fmCriticalSave(shown(RemotePath.name(opened.realPath))),
        confirmLabel: l.save,
      );
      if (!ok || !mounted || _saving) return;
      _agreed = true;
    }
    setState(() => _saving = true);
    Object? error;
    try {
      final now = await _browser.run((ops) => ops.saveText(opened, content, force: force, backup: backup));
      if (!mounted) return;
      _opened = now;
      _saved = edited;
      _outdated = false;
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
      final load = await showDiffPage(
        context,
        title: l.fmCompareTitle,
        subtitle: picked.modified == null ? shown(picked.name) : context.fmt.dateTime(picked.modified!.toLocal()),
        before: file.text,
        after: _text.text,
        action: file.text == _text.text ? null : l.fmVersionLoad,
      );
      if (!load || !mounted) return;
      // Only into the editor: saving it is up to the user, and undo works.
      _text.value = TextEditingValue(text: file.text, selection: const TextSelection.collapsed(offset: 0));
      context.showSnack(l.fmVersionLoaded);
    } on Object catch (e) {
      if (!mounted) return;
      final d = describeError(context, e);
      context.showSnack('${d.title}: ${d.hint}', error: true);
    }
  }

  Future<bool> _discard() async {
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
    return discard ?? false;
  }

  Future<void> _leave() async {
    if (await _discard() && mounted) context.closePage();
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
                // On narrow displays the menu has it.
                if (MediaQuery.sizeOf(context).width >= 380)
                  IconButton(tooltip: l.fmFind, icon: const Icon(LucideIcons.search), onPressed: _toggleFind),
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
                    onPressed: _dirty ? () => unawaited(_askAndSave()) : null,
                  ),
                _menu(),
              ],
            ],
          ),
          body: SafeArea(child: _body(context)),
        ),
      ),
    );
  }

  Widget _menu() {
    final l = context.l10n;
    final o = ref.watch(editorOptionsProvider);
    final options = ref.read(editorOptionsProvider.notifier);
    return PopupMenuButton<void>(
      tooltip: l.more,
      icon: const Icon(Icons.more_vert_rounded),
      itemBuilder: (_) => [
        PopupMenuItem(enabled: _undo.value.canRedo, onTap: _undo.redo, child: Text(l.fmRedo)),
        PopupMenuItem(onTap: _toggleFind, child: Text('${l.fmFind} / ${l.fmReplace}')),
        PopupMenuItem(enabled: _dirty, onTap: () => unawaited(_review(save: false)), child: Text(l.fmReviewShow)),
        PopupMenuItem(onTap: () => unawaited(_versions()), child: Text(l.fmVersions)),
        const PopupMenuDivider(),
        CheckedPopupMenuItem(
          checked: o.numbers,
          onTap: () => options.set(numbers: !o.numbers),
          child: Text(l.fmLineNumbers),
        ),
        CheckedPopupMenuItem(
          checked: o.wrap,
          onTap: () => options.set(wrap: !o.wrap),
          child: Text(l.fmWrapLines),
        ),
        CheckedPopupMenuItem(
          checked: o.review,
          onTap: () => options.set(review: !o.review),
          child: Text(l.fmReviewFirst),
        ),
      ],
    );
  }

  Widget _findBar(BuildContext context) {
    final l = context.l10n;
    InputDecoration field(String label) => InputDecoration(labelText: label, isDense: true);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 4, 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _find,
                  autofocus: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.search,
                  decoration: field(l.fmFind)
                      .copyWith(suffixText: _find.text.isEmpty ? null : l.fmMatchOf(_match + 1, _matches.length)),
                  onChanged: (_) => _search(),
                  onSubmitted: (_) => _step(1),
                ),
              ),
              IconButton(
                tooltip: l.fmMatchCase,
                isSelected: _matchCase,
                icon: Icon(LucideIcons.caseSensitive, color: _matchCase ? context.theme.colorScheme.primary : null),
                onPressed: () {
                  _matchCase = !_matchCase;
                  _search();
                },
              ),
              IconButton(
                tooltip: l.fmPrevious,
                icon: const Icon(LucideIcons.chevronUp),
                onPressed: _matches.isEmpty ? null : () => _step(-1),
              ),
              IconButton(
                tooltip: l.fmNext,
                icon: const Icon(LucideIcons.chevronDown),
                onPressed: _matches.isEmpty ? null : () => _step(1),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _replace,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: field(l.fmReplaceWith),
                ),
              ),
              TextButton(onPressed: _matches.isEmpty ? null : _replaceOne, child: Text(l.fmReplace)),
              IconButton(
                tooltip: l.fmReplaceAll,
                icon: const Icon(LucideIcons.replaceAll),
                onPressed: _matches.isEmpty ? null : _replaceAll,
              ),
              IconButton(tooltip: l.close, icon: const Icon(LucideIcons.x), onPressed: _toggleFind),
            ],
          ),
        ],
      ),
    );
  }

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
    if (_part case final part?) return _partView(context, part, style);
    final o = ref.watch(editorOptionsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text(_facts(context), style: monoStyle(context)),
        ),
        if (_outdated)
          ColoredBox(
            color: context.colors.warning.withValues(alpha: 0.14),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
              child: Row(
                children: [
                  Expanded(child: Text(l.fmChangedOutside, style: context.text.bodySmall)),
                  TextButton(onPressed: () => unawaited(_reload()), child: Text(l.fmChangedLoad)),
                ],
              ),
            ),
          ),
        if (_finding) _findBar(context),
        Expanded(
          child: ColoredBox(
            color: context.colors.terminalBackground,
            child: CodeField(
              key: _field,
              controller: _text,
              undo: _undo,
              scroll: _scroll,
              focus: _focus,
              style: style,
              readOnly: _saving,
              numbers: o.numbers,
              wrap: o.wrap,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _reload() async {
    if (_dirty && !await _discard()) return;
    if (mounted) await _load();
  }

  Widget _partView(BuildContext context, ({String text, int start, int end, int size}) part, TextStyle style) {
    final l = context.l10n;
    final f = context.fmt;
    Widget button(IconData icon, String label, VoidCallback? onPressed) =>
        IconButton(tooltip: label, icon: Icon(icon), onPressed: onPressed);
    final first = part.start == 0, last = part.end >= part.size;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text(l.fmPartHint(f.bytes(TextFile.maxSize)), style: context.text.bodySmall),
        ),
        Expanded(
          child: ColoredBox(
            color: context.colors.terminalBackground,
            child: SingleChildScrollView(
              // The end of the end is what one wants to see of a log.
              key: ValueKey(part.start),
              reverse: last,
              padding: const EdgeInsets.all(14),
              child: SelectableText(part.text, style: style),
            ),
          ),
        ),
        Row(
          children: [
            button(LucideIcons.chevronsLeft, l.fmPartStart, first ? null : () => unawaited(_loadPart(0))),
            button(
              LucideIcons.chevronLeft,
              l.fmPrevious,
              first ? null : () => unawaited(_loadPart(math.max(0, part.start - _partSize))),
            ),
            Expanded(
              child: Text(
                l.fmPartOf(f.bytes(part.start), f.bytes(part.size), f.bytes(part.end)),
                textAlign: TextAlign.center,
                style: context.text.bodySmall,
              ),
            ),
            button(LucideIcons.chevronRight, l.fmNext, last ? null : () => unawaited(_loadPart(part.end))),
            // Also at the end: a log goes on.
            button(LucideIcons.chevronsRight, l.fmPartEnd, () => unawaited(_loadPart(null))),
          ],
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
