import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xterm/xterm.dart';

import '../../ui/context_ext.dart';
import 'terminal_sessions.dart';

/// Text from the clipboard as it goes into the terminal.
final class PastedText {
  /// Keeps only what can be shown: control characters would act like keys
  /// (some run the line), and invisible ones hide what the text really is.
  /// The line break after a single line goes too, so that copying a whole
  /// line does not run it.
  factory PastedText(String raw) {
    final clean = raw
        .replaceAll(RegExp(r'\x1b\[20[01]~'), '')
        .replaceAll(RegExp(r'\r\n?'), '\n')
        .replaceAll(_hidden, '');
    final body = clean.replaceAll(RegExp(r'^\n+|\n+$'), '');
    final lines = body.split('\n');
    return PastedText._(lines, lines.length > 1 && clean.endsWith('\n'));
  }

  const PastedText._(this.lines, this._endsWithBreak);

  static final _hidden = RegExp('[\\x00-\\x08\\x0b-\\x1f\\x7f-\\x9f\u200b-\u200f\u2028-\u202e\u2060-\u2069\ufeff]');

  final List<String> lines;
  final bool _endsWithBreak;

  bool get isEmpty => lines.length == 1 && lines.single.isEmpty;

  /// Each line break can run a command.
  bool get needsConfirmation => lines.length > 1;

  /// A terminal sends Return, not a line feed.
  String get keys => lines.join('\r') + (_endsWithBreak ? '\r' : '');
}

/// Ctrl+V of a hardware keyboard: the same way as the paste button, not the
/// terminal's own one, which would send the text unseen.
final class TerminalPasteIntent extends Intent {
  const TerminalPasteIntent();
}

/// Ctrl+Shift+A of a hardware keyboard: everything, also what scrolled away.
final class TerminalSelectAllIntent extends Intent {
  const TerminalSelectAllIntent();
}

final Map<ShortcutActivator, Intent> terminalShortcuts = {
  const SingleActivator(LogicalKeyboardKey.keyA, control: true, shift: true): const TerminalSelectAllIntent(),
  const SingleActivator(LogicalKeyboardKey.keyC, control: true, shift: true): CopySelectionTextIntent.copy,
  const SingleActivator(LogicalKeyboardKey.keyV, control: true, shift: true): const TerminalPasteIntent(),
  for (final e in defaultTerminalShortcuts.entries)
    e.key: e.value is PasteTextIntent ? const TerminalPasteIntent() : e.value,
};

/// Selects the whole output of [tab]. Copying stays a step of its own.
void selectAllIn(TerminalTab tab) {
  final buffer = tab.terminal.buffer;
  tab.selection.setSelection(
    buffer.createAnchor(0, 0),
    buffer.createAnchor(tab.terminal.viewWidth, buffer.height - 1),
    mode: SelectionMode.line,
  );
}

/// Copies what is selected in [tab] and ends the selection. Without one
/// nothing happens.
void copySelection(BuildContext context, TerminalTab tab) {
  final range = tab.selection.selection;
  if (range == null) return;
  final text = tab.terminal.buffer.getText(range).trimRight();
  tab.selection.clearSelection();
  if (text.isEmpty) return;
  unawaited(Clipboard.setData(ClipboardData(text: text)));
  context.showSnack(context.l10n.copied);
}

Future<void> pasteFromClipboard(BuildContext context, WidgetRef ref, TerminalTab tab) async {
  final data = await Clipboard.getData(Clipboard.kTextPlain);
  if (context.mounted) await pasteIntoTerminal(context, ref, tab, data?.text ?? '');
}

/// Pastes [raw] into [tab]; several lines only after a look at all of them.
Future<void> pasteIntoTerminal(BuildContext context, WidgetRef ref, TerminalTab tab, String raw) async {
  final text = PastedText(raw);
  if (text.isEmpty) return;
  final ctrl = ref.read(terminalSessionsProvider.notifier);
  final session = tab.session;
  if (text.needsConfirmation) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => _PasteDialog(lines: text.lines),
    );
    // The shell the user looked at must still be the one that gets it.
    if (ok != true || tab.session != session) return;
  }
  ctrl.paste(tab, text.keys);
}

class _PasteDialog extends StatelessWidget {
  const _PasteDialog({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    return AlertDialog(
      icon: Icon(LucideIcons.triangleAlert, color: c.warning),
      title: Text(l.pasteMultilineTitle(lines.length)),
      content: SizedBox(
        width: double.maxFinite,
        // Everything can be scrolled to; only visible lines are built.
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: lines.length + 1,
          itemBuilder: (context, i) => i == 0
              ? Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(l.pasteMultilineBody))
              : ColoredBox(
                  color: c.terminalBackground,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(10, i == 1 ? 10 : 0, 10, i == lines.length ? 10 : 0),
                    child: Text(
                      lines[i - 1],
                      style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: c.terminalForeground),
                    ),
                  ),
                ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.cancel)),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l.paste)),
      ],
    );
  }
}
