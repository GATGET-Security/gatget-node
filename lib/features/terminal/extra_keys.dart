import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xterm/xterm.dart';

import '../../app/ui_state.dart';
import '../../ui/context_ext.dart';
import 'commands_sheet.dart';
import 'paste.dart';
import 'terminal_sessions.dart';

/// Keys that soft keyboards lack, plus copy, paste and saved commands.
/// Ctrl, Shift and Alt are sticky for one keystroke and go together.
class ExtraKeys extends ConsumerWidget {
  const ExtraKeys({super.key, required this.tab, required this.onKeyboard, required this.fullscreen});

  final TerminalTab tab;
  final VoidCallback onKeyboard;
  final bool fullscreen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(terminalSessionsProvider.notifier);
    final l = context.l10n;
    final enabled = tab.session != null;

    Widget key(String label, VoidCallback onTap, {bool selected = false, String? tooltip}) =>
        KeyButton(label: Text(label), selected: selected, tooltip: tooltip, onTap: enabled ? onTap : null);
    Widget icon(IconData icon, TerminalKey k, String tooltip) =>
        KeyButton(label: Icon(icon, size: 18), tooltip: tooltip, onTap: enabled ? () => ctrl.sendKey(tab, k) : null);
    Widget text(String t) => key(t, () => tab.terminal.textInput(t));

    if (fullscreen) return _FullscreenKeys(tab: tab, onKeyboard: onKeyboard);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: _ScrollHints(
                child: Row(
                  children: [
                    KeyButton(
                      label: const Icon(LucideIcons.keyboard, size: 18),
                      tooltip: l.terminalKeyboard,
                      onTap: onKeyboard,
                    ),
                    key('Esc', () => ctrl.sendKey(tab, TerminalKey.escape)),
                    key('Tab', () => ctrl.sendKey(tab, TerminalKey.tab)),
                    key(
                      'Ctrl',
                      () => ctrl.toggleModifier(tab, ctrl: true),
                      selected: tab.ctrl,
                      tooltip: l.terminalCtrlHint,
                    ),
                    KeyButton(
                      label: const Text('Shift'),
                      // As little wider than Alt as possible: it is meant to
                      // be in full view on a narrow phone as well.
                      dense: true,
                      selected: tab.shift,
                      onTap: enabled ? () => ctrl.toggleModifier(tab, shift: true) : null,
                    ),
                    key('Alt', () => ctrl.toggleModifier(tab, alt: true), selected: tab.alt),
                    icon(LucideIcons.arrowLeft, TerminalKey.arrowLeft, l.terminalKeyLeft),
                    icon(LucideIcons.arrowUp, TerminalKey.arrowUp, l.terminalKeyUp),
                    icon(LucideIcons.arrowDown, TerminalKey.arrowDown, l.terminalKeyDown),
                    icon(LucideIcons.arrowRight, TerminalKey.arrowRight, l.terminalKeyRight),
                    key('^C', () => tab.terminal.keyInput(TerminalKey.keyC, ctrl: true), tooltip: l.terminalInterrupt),
                    text('|'),
                    text('/'),
                    text('-'),
                    text('~'),
                    icon(LucideIcons.chevronsLeft, TerminalKey.home, 'Home'),
                    icon(LucideIcons.chevronsRight, TerminalKey.end, 'End'),
                    key('PgUp', () => ctrl.sendKey(tab, TerminalKey.pageUp)),
                    key('PgDn', () => ctrl.sendKey(tab, TerminalKey.pageDown)),
                  ],
                ),
              ),
            ),
            // Always reachable, whatever the scroll position of the keys.
            const SizedBox(width: 4),
            KeyButton(
              label: const Icon(LucideIcons.bookmark, size: 18),
              tooltip: l.savedCommands,
              onTap: enabled ? () => unawaited(showSavedCommands(context, tab)) : null,
            ),
            // One slot: copy while text is selected, otherwise paste.
            ListenableBuilder(
              listenable: tab.selection,
              builder: (context, _) => tab.selection.selection != null
                  ? KeyButton(
                      label: const Icon(LucideIcons.copy, size: 18),
                      tooltip: l.copy,
                      selected: true,
                      onTap: () => copySelection(context, tab),
                    )
                  : KeyButton(
                      label: const Icon(LucideIcons.clipboardPaste, size: 18),
                      tooltip: l.paste,
                      onTap: enabled ? () => unawaited(pasteFromClipboard(context, ref, tab)) : null,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full screen has no other bars: two compact rows hold everything, with the
/// arrow keys as on a keyboard. What is used most is always in view on the
/// right; the last keys come into view by scrolling on a narrow phone.
class _FullscreenKeys extends ConsumerWidget {
  const _FullscreenKeys({required this.tab, required this.onKeyboard});

  final TerminalTab tab;
  final VoidCallback onKeyboard;

  static const _height = 40.0;
  static const _minWidth = 38.0;
  static const _maxWidth = 64.0;

  /// Columns that are in view without scrolling.
  static const _firstColumns = 7;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(terminalSessionsProvider.notifier);
    final l = context.l10n;
    final enabled = tab.session != null;

    _CompactKey key(String label, VoidCallback onTap, {bool selected = false, String? tooltip}) =>
        _CompactKey(label: Text(label), selected: selected, tooltip: tooltip, onTap: enabled ? onTap : null);
    _CompactKey send(String label, TerminalKey k) => key(label, () => ctrl.sendKey(tab, k));
    _CompactKey icon(IconData icon, TerminalKey k, String tooltip) =>
        _CompactKey(label: Icon(icon, size: 18), tooltip: tooltip, onTap: enabled ? () => ctrl.sendKey(tab, k) : null);
    _CompactKey text(String t) => key(t, () => tab.terminal.textInput(t));

    final top = <Widget>[
      _CompactKey(label: const Icon(LucideIcons.keyboard, size: 18), tooltip: l.terminalKeyboard, onTap: onKeyboard),
      send('Esc', TerminalKey.escape),
      send('Tab', TerminalKey.tab),
      send('Home', TerminalKey.home),
      icon(LucideIcons.arrowUp, TerminalKey.arrowUp, l.terminalKeyUp),
      send('End', TerminalKey.end),
      send('PgUp', TerminalKey.pageUp),
      key('^C', () => tab.terminal.keyInput(TerminalKey.keyC, ctrl: true), tooltip: l.terminalInterrupt),
      text('/'),
      text('~'),
    ];
    final bottom = <Widget>[
      key('Ctrl', () => ctrl.toggleModifier(tab, ctrl: true), selected: tab.ctrl, tooltip: l.terminalCtrlHint),
      key('Shift', () => ctrl.toggleModifier(tab, shift: true), selected: tab.shift),
      key('Alt', () => ctrl.toggleModifier(tab, alt: true), selected: tab.alt),
      icon(LucideIcons.arrowLeft, TerminalKey.arrowLeft, l.terminalKeyLeft),
      icon(LucideIcons.arrowDown, TerminalKey.arrowDown, l.terminalKeyDown),
      icon(LucideIcons.arrowRight, TerminalKey.arrowRight, l.terminalKeyRight),
      send('PgDn', TerminalKey.pageDown),
      text('|'),
      text('-'),
      const SizedBox.shrink(),
    ];

    Widget row(List<Widget> keys, double width) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [for (final k in keys) SizedBox(width: width, height: _height, child: k)],
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
        child: LayoutBuilder(
          builder: (context, box) {
            const gap = 4.0;
            // With two more on the right that stay in place.
            final all = (box.maxWidth - gap) / (top.length + 2);
            // The arrow at the edge covers none of the first keys.
            final width = (all >= _minWidth ? all : (box.maxWidth - gap - 16) / (_firstColumns + 2)).clamp(
              _minWidth,
              _maxWidth,
            );
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: _ScrollHints(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [row(top, width), row(bottom, width)]),
                  ),
                ),
                const SizedBox(width: gap),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    row([
                      _CompactKey(
                        label: const Icon(LucideIcons.bookmark, size: 18),
                        tooltip: l.savedCommands,
                        onTap: enabled ? () => unawaited(showSavedCommands(context, tab)) : null,
                      ),
                      _CompactKey(
                        label: const Icon(LucideIcons.minimize2, size: 18),
                        tooltip: l.terminalExitFullscreen,
                        onTap: () => ref.read(terminalFullscreenProvider.notifier).set(false),
                      ),
                    ], width),
                    row([
                      ListenableBuilder(
                        listenable: tab.selection,
                        builder: (context, _) {
                          final some = tab.selection.selection != null;
                          return _CompactKey(
                            label: const Icon(LucideIcons.copy, size: 18),
                            tooltip: l.copy,
                            selected: some,
                            onTap: some ? () => copySelection(context, tab) : null,
                          );
                        },
                      ),
                      _CompactKey(
                        label: const Icon(LucideIcons.clipboardPaste, size: 18),
                        tooltip: l.paste,
                        onTap: enabled ? () => unawaited(pasteFromClipboard(context, ref, tab)) : null,
                      ),
                    ], width),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A key that fills its cell with its touch area and looks a little smaller.
class _CompactKey extends StatelessWidget {
  const _CompactKey({required this.label, this.onTap, this.selected = false, this.tooltip});

  final Widget label;
  final VoidCallback? onTap;
  final bool selected;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final scheme = context.theme.colorScheme;
    final color = selected ? scheme.onPrimary : (onTap == null ? c.textMuted : null);
    final button = Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        // The gaps between the keys belong to them.
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null ? null : _tap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 2),
          child: Material(
            color: selected ? scheme.primary : c.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: selected ? scheme.primary : c.cardBorder),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onTap == null ? null : _tap,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: DefaultTextStyle.merge(
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: color),
                      child: IconTheme.merge(
                        data: IconThemeData(color: color),
                        child: label,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }

  void _tap() {
    unawaited(HapticFeedback.selectionClick());
    onTap!();
  }
}

/// Scrolls [child] sideways. A small arrow at an edge tells that there is more
/// on that side; it takes no room and no taps.
class _ScrollHints extends StatefulWidget {
  const _ScrollHints({required this.child});
  final Widget child;

  @override
  State<_ScrollHints> createState() => _ScrollHintsState();
}

class _ScrollHintsState extends State<_ScrollHints> {
  bool _before = false;
  bool _after = false;

  bool _look(ScrollMetrics m) {
    final before = m.extentBefore > 1, after = m.extentAfter > 1;
    if (before != _before || after != _after) {
      setState(() {
        _before = before;
        _after = after;
      });
    }
    return false;
  }

  Widget _hint({required bool left, required bool visible}) {
    final color = context.theme.scaffoldBackgroundColor;
    return Positioned(
      left: left ? 0 : null,
      right: left ? null : 0,
      top: 0,
      bottom: 0,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: const Duration(milliseconds: 150),
            child: Container(
              key: Key(left ? 'keys-more-left' : 'keys-more-right'),
              width: 14,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: left ? Alignment.centerRight : Alignment.centerLeft,
                  end: left ? Alignment.centerLeft : Alignment.centerRight,
                  colors: [color.withValues(alpha: 0), color],
                  stops: const [0, 0.6],
                ),
              ),
              child: OverflowBox(
                maxWidth: 14,
                child: Icon(
                  left ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
                  size: 14,
                  color: context.colors.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollMetricsNotification>(
    onNotification: (n) => _look(n.metrics),
    child: NotificationListener<ScrollUpdateNotification>(
      onNotification: (n) => _look(n.metrics),
      child: Stack(
        children: [
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: widget.child),
          _hint(left: true, visible: _before),
          _hint(left: false, visible: _after),
        ],
      ),
    ),
  );
}

class KeyButton extends StatelessWidget {
  const KeyButton({
    super.key,
    required this.label,
    this.onTap,
    this.selected = false,
    this.tooltip,
    this.dense = false,
  });

  final Widget label;
  final VoidCallback? onTap;
  final bool selected;
  final String? tooltip;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final scheme = context.theme.colorScheme;
    final button = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Material(
        color: selected ? scheme.primary : c.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: selected ? scheme.primary : c.cardBorder),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap == null
              ? null
              : () {
                  unawaited(HapticFeedback.selectionClick());
                  onTap!();
                },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 46, minHeight: 44),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: dense ? 5 : 11),
              child: Center(
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: selected ? scheme.onPrimary : (onTap == null ? c.textMuted : null),
                  ),
                  child: IconTheme.merge(
                    data: IconThemeData(color: selected ? scheme.onPrimary : (onTap == null ? c.textMuted : null)),
                    child: label,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}
