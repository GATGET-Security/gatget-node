import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:xterm/xterm.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/ssh_providers.dart';
import '../../app/ui_state.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/repository.dart';
import '../../data/settings/app_settings.dart';
import '../../data/ssh/ssh_host.dart';
import '../../data/ssh/ssh_session.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/labels.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/guest_icon.dart';
import '../../ui/widgets/status.dart';
import '../session/session_gate.dart';
import 'commands_sheet.dart';
import 'quiet_console.dart';
import 'ssh_host_page.dart';
import 'terminal_sessions.dart';

/// Native terminal for node shells, LXC consoles (Proxmox termproxy) and
/// direct SSH connections. VMs use the graphical noVNC console instead.
class TerminalPage extends ConsumerStatefulWidget {
  const TerminalPage({super.key, this.target});

  /// `guest:<vmid>` or `node:<name>`; opened once, then cleared from the URL.
  final String? target;

  @override
  ConsumerState<TerminalPage> createState() => _TerminalPageState();
}

class _TerminalPageState extends ConsumerState<TerminalPage> implements SshPrompter {
  final _focus = FocusNode(debugLabel: 'terminal');
  late final TerminalSessionsController _sessions = ref.read(terminalSessionsProvider.notifier);

  @override
  void initState() {
    super.initState();
    _sessions.prompter = this;
    _handleTarget();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final l = context.l10n;
    _sessions
      ..reconnectNotice = l.terminalReconnecting
      ..newSessionNotice = l.terminalNewSessionNotice;
  }

  @override
  void didUpdateWidget(TerminalPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target != widget.target) _handleTarget();
  }

  @override
  void dispose() {
    if (identical(_sessions.prompter, this)) _sessions.prompter = null;
    _focus.dispose();
    super.dispose();
  }

  void _handleTarget() {
    final raw = widget.target;
    if (raw == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // Clear the query so the same target can be requested again later.
      context.go(Routes.terminal);
      final resolved = await _resolve(raw);
      if (resolved != null && mounted) unawaited(_open(resolved.target, resolved.title));
    });
  }

  Future<({TerminalTarget target, String title})?> _resolve(String raw) async {
    final sep = raw.indexOf(':');
    if (sep <= 0) return null;
    final kind = raw.substring(0, sep);
    final value = raw.substring(sep + 1);
    if (kind == 'node' && value.isNotEmpty) return (target: NodeShellTarget(value), title: value);
    if (kind != 'guest') return null;
    final vmid = int.tryParse(value);
    if (vmid == null) return null;
    final sub = ref.listenManual(overviewProvider.future, (_, _) {});
    try {
      final guest = (await sub.read()).value.guestById(vmid);
      if (guest == null || !supportsTextConsole(guest)) return null;
      return (target: GuestConsoleTarget(guest), title: guest.name);
    } on Object {
      return null;
    } finally {
      sub.close();
    }
  }

  Future<void> _open(TerminalTarget target, String title, {bool newSession = false}) async {
    await _sessions.open(target, title, newSession: newSession);
    if (mounted) _focus.requestFocus();
  }

  void _toggleKeyboard() {
    if (_focus.hasFocus) {
      _focus.unfocus();
    } else {
      _focus.requestFocus();
      unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.show'));
    }
  }

  // --- SshPrompter -----------------------------------------------------------

  @override
  Future<bool> confirmHostKey(SshHost host, SshHostKey key) async {
    if (!mounted) return false;
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(LucideIcons.keyRound),
        title: Text(l.sshNewHostKeyTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.sshNewHostKeyBody(host.address)),
              const SizedBox(height: 12),
              Text(key.type, style: context.text.labelLarge),
              const SizedBox(height: 4),
              SelectableText(key.fingerprint, style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
              const SizedBox(height: 12),
              Text(l.sshNewHostKeyHint, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l.sshTrustAndConnect)),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Future<String?> askPassword(SshHost host) =>
      _askSecret(context.l10n.sshPasswordFor(host.address), context.l10n.password);

  @override
  Future<String?> askPassphrase(SshHost host) =>
      _askSecret(context.l10n.sshPassphraseFor(host.displayName), context.l10n.sshPassphrase);

  Future<String?> _askSecret(String title, String label) async {
    if (!mounted) return null;
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(labelText: label),
          onSubmitted: (v) => Navigator.of(context).pop(v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text(context.l10n.sshConnect),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = ref.watch(terminalSessionsProvider);
    final fullscreen = ref.watch(terminalFullscreenProvider);
    final fontSize = ref.watch(settingsProvider.select((s) => s.terminalFontSize));
    final active = state.active;
    if (active == null && fullscreen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(terminalFullscreenProvider.notifier).set(false));
    }
    final body = SessionGate(
      child: active == null
          ? _EmptyTerminal(onOpen: _open, onAddSsh: () => openSshHostPage(context))
          : Column(
              children: [
                if (!fullscreen) _SessionChips(state: state, onAdd: () => _pickTarget(context)),
                Expanded(
                  child: _TerminalSurface(tab: active, focus: _focus, fontSize: fontSize, fullscreen: fullscreen),
                ),
                _ExtraKeys(tab: active, onKeyboard: _toggleKeyboard, fullscreen: fullscreen),
              ],
            ),
    );
    return Scaffold(
      appBar: fullscreen
          ? null
          : AppBar(
              title: Text(l.terminalTitle),
              actions: [
                IconButton(
                  tooltip: l.terminalNewSession,
                  icon: const Icon(LucideIcons.plus),
                  onPressed: () => _pickTarget(context),
                ),
                if (active != null)
                  IconButton(
                    tooltip: l.terminalFullscreen,
                    icon: const Icon(LucideIcons.maximize2),
                    onPressed: () {
                      Haptics.selection(ref);
                      ref.read(terminalFullscreenProvider.notifier).set(true);
                    },
                  ),
                if (active != null)
                  PopupMenuButton<String>(
                    tooltip: l.more,
                    icon: const Icon(Icons.more_vert_rounded),
                    onSelected: (v) {
                      switch (v) {
                        case 'reconnect':
                          unawaited(_sessions.reconnect(active.key));
                        case 'duplicate':
                          unawaited(_sessions.duplicate(active.key));
                        case 'font':
                          unawaited(showFontSizeSheet(context));
                        case 'close':
                          _sessions.close(active.key);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'reconnect', child: Text(l.terminalReconnect)),
                      PopupMenuItem(value: 'duplicate', child: Text(l.terminalDuplicate)),
                      PopupMenuItem(value: 'font', child: Text(l.terminalFontSize)),
                      PopupMenuItem(value: 'close', child: Text(l.terminalCloseSession)),
                    ],
                  ),
              ],
            ),
      body: fullscreen ? SafeArea(bottom: false, child: body) : body,
    );
  }

  Future<void> _pickTarget(BuildContext context) async {
    final picked = await showModalBottomSheet<({TerminalTarget target, String title})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _TargetPickerSheet(),
    );
    if (picked != null && mounted) unawaited(_open(picked.target, picked.title));
  }
}

/// Horizontal session bar: one tap switches sessions. The active chip is
/// scrolled into view whenever it changes, long names are shortened (the full
/// name shows on long press), and "New" stays pinned on the right so it is
/// reachable with many sessions.
class _SessionChips extends ConsumerStatefulWidget {
  const _SessionChips({required this.state, required this.onAdd});

  final TerminalSessionsState state;
  final VoidCallback onAdd;

  @override
  ConsumerState<_SessionChips> createState() => _SessionChipsState();
}

class _SessionChipsState extends ConsumerState<_SessionChips> {
  final _scroll = ScrollController();
  final _keys = <String, GlobalKey>{};
  String? _shown;

  /// Longest chip label; beyond it the name is ellipsized.
  static const double _maxLabelWidth = 150;

  @override
  void initState() {
    super.initState();
    _revealActive();
  }

  @override
  void didUpdateWidget(_SessionChips old) {
    super.didUpdateWidget(old);
    _revealActive();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _revealActive() {
    final key = widget.state.active?.key;
    if (key == null || key == _shown) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chip = _keys[key]?.currentContext;
      if (!mounted || chip == null) return;
      _shown = key;
      unawaited(
        Scrollable.ensureVisible(
          chip,
          alignment: 0.5,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = ref.read(terminalSessionsProvider.notifier);
    final state = widget.state;
    final active = state.active;
    final l = context.l10n;
    final c = context.colors;
    _keys.removeWhere((k, _) => !state.tabs.any((t) => t.key == k));
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              label: l.terminalSessionCount(state.tabs.length),
              container: true,
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(12, 2, 4, 6),
                child: Row(
                  children: [
                    for (final tab in state.tabs)
                      Padding(
                        key: _keys.putIfAbsent(tab.key, GlobalKey.new),
                        padding: const EdgeInsets.only(right: 8),
                        child: InputChip(
                          selected: tab == active,
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          avatar: tab.target is SshTarget
                              ? Icon(LucideIcons.keyRound, size: 15, color: _statusColor(c, tab))
                              : StatusDot(color: _statusColor(c, tab)),
                          label: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: _maxLabelWidth),
                            child: Text(tab.title, maxLines: 1, overflow: TextOverflow.ellipsis, softWrap: false),
                          ),
                          tooltip: tab.interrupted ? l.terminalWaitingForNetwork : tab.title,
                          onPressed: () {
                            Haptics.selection(ref);
                            ctrl.activate(tab.key);
                          },
                          onDeleted: () => ctrl.close(tab.key),
                          deleteButtonTooltipMessage: l.terminalCloseSession,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 2, 12, 6),
            child: ActionChip(
              visualDensity: VisualDensity.compact,
              avatar: const Icon(LucideIcons.plus, size: 16),
              label: Text(l.terminalNewSessionShort),
              tooltip: l.terminalNewSession,
              onPressed: widget.onAdd,
            ),
          ),
        ],
      ),
    );
  }

  static Color _statusColor(GatgetColors c, TerminalTab tab) {
    if (tab.error != null || tab.closed) return c.danger;
    if (tab.connecting || tab.interrupted) return c.warning;
    return c.success;
  }
}

TerminalTheme _terminalTheme(GatgetColors c) => TerminalTheme(
  cursor: const Color(0xFF4DA3FF),
  selection: const Color(0x664DA3FF),
  foreground: c.terminalForeground,
  background: c.terminalBackground,
  black: const Color(0xFF1B2430),
  red: const Color(0xFFFF6B6B),
  green: const Color(0xFF3DD668),
  yellow: const Color(0xFFF5B544),
  blue: const Color(0xFF4DA3FF),
  magenta: const Color(0xFFC792EA),
  cyan: const Color(0xFF56D4DD),
  white: const Color(0xFFD7DEE6),
  brightBlack: const Color(0xFF5C6B7C),
  brightRed: const Color(0xFFFF8A8A),
  brightGreen: const Color(0xFF6BE88E),
  brightYellow: const Color(0xFFFFCF6E),
  brightBlue: const Color(0xFF7DBBFF),
  brightMagenta: const Color(0xFFDDB2F5),
  brightCyan: const Color(0xFF86E6EC),
  brightWhite: const Color(0xFFFFFFFF),
  searchHitBackground: const Color(0xFFF5B544),
  searchHitBackgroundCurrent: const Color(0xFF3DD668),
  searchHitForeground: const Color(0xFF0A0F16),
);

class _TerminalSurface extends ConsumerWidget {
  const _TerminalSurface({required this.tab, required this.focus, required this.fontSize, required this.fullscreen});

  final TerminalTab tab;
  final FocusNode focus;
  final double fontSize;
  final bool fullscreen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final l = context.l10n;
    final ctrl = ref.read(terminalSessionsProvider.notifier);
    final error = tab.error;

    Widget? overlay;
    if (error != null) {
      overlay = ErrorPanel(error: error, onRetry: () => ctrl.reconnect(tab.key));
    } else if (tab.connecting) {
      overlay = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(l.terminalConnecting(tab.title), style: TextStyle(color: c.terminalForeground)),
        ],
      );
    }

    return Padding(
      padding: fullscreen ? EdgeInsets.zero : const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(fullscreen ? 0 : 16),
        child: ColoredBox(
          color: c.terminalBackground,
          child: Stack(
            children: [
              Positioned.fill(
                child: TerminalView(
                  key: ValueKey(tab.key),
                  tab.terminal,
                  controller: tab.selection,
                  focusNode: focus,
                  autofocus: true,
                  theme: _terminalTheme(c),
                  textStyle: TerminalStyle(fontSize: fontSize),
                  padding: const EdgeInsets.all(10),
                  keyboardType: TextInputType.visiblePassword,
                  deleteDetection: true,
                  readOnly: tab.session == null,
                ),
              ),
              if (overlay != null)
                Positioned.fill(
                  child: ColoredBox(
                    color: c.terminalBackground.withValues(alpha: 0.92),
                    child: Center(
                      child: Theme(data: AppTheme.dark(), child: overlay),
                    ),
                  ),
                ),
              if (tab.quiet && error == null && !tab.connecting && !tab.closed && !tab.interrupted)
                Positioned(
                  left: 12,
                  right: 12,
                  top: 12,
                  bottom: 12,
                  // Align passes taps above the hint through to the terminal.
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: QuietConsoleHint(tab: tab),
                  ),
                ),
              if ((tab.closed || tab.interrupted) && error == null && !tab.connecting)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Material(
                    color: c.card,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                      child: Row(
                        children: [
                          if (tab.interrupted) ...[
                            const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: Text(
                              tab.interrupted
                                  ? l.terminalWaitingForNetwork
                                  : tab.gaveUp
                                  ? l.terminalGaveUp
                                  : l.terminalClosed,
                            ),
                          ),
                          TextButton(
                            onPressed: () => ctrl.reconnect(tab.key),
                            child: Text(tab.interrupted ? l.terminalRetryNow : l.terminalReconnect),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Keys that soft keyboards lack, plus copy, paste and saved commands.
/// Ctrl/Alt are sticky for one keystroke.
class _ExtraKeys extends ConsumerWidget {
  const _ExtraKeys({required this.tab, required this.onKeyboard, required this.fullscreen});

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

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(8, fullscreen ? 4 : 0, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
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
                      onTap: () => _copy(context),
                    )
                  : KeyButton(
                      label: const Icon(LucideIcons.clipboardPaste, size: 18),
                      tooltip: l.paste,
                      onTap: enabled ? () => unawaited(_paste(context, ref)) : null,
                    ),
            ),
            if (fullscreen)
              KeyButton(
                label: const Icon(LucideIcons.minimize2, size: 18),
                tooltip: l.terminalExitFullscreen,
                onTap: () => ref.read(terminalFullscreenProvider.notifier).set(false),
              ),
          ],
        ),
      ),
    );
  }

  void _copy(BuildContext context) {
    final range = tab.selection.selection;
    if (range == null) return;
    final text = tab.terminal.buffer.getText(range).trimRight();
    tab.selection.clearSelection();
    if (text.isEmpty) return;
    unawaited(Clipboard.setData(ClipboardData(text: text)));
    context.showSnack(context.l10n.copied);
  }

  Future<void> _paste(BuildContext context, WidgetRef ref) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    if (text.isEmpty || !context.mounted) return;
    final ctrl = ref.read(terminalSessionsProvider.notifier);
    final lines = text.trimRight().split(RegExp(r'\r?\n|\r'));
    if (lines.length > 1) {
      // Each line break would run a command: show what will be pasted.
      final l = context.l10n;
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          icon: Icon(LucideIcons.triangleAlert, color: context.colors.warning),
          title: Text(l.pasteMultilineTitle(lines.length)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.pasteMultilineBody),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: context.colors.terminalBackground,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    lines.take(8).join('\n') + (lines.length > 8 ? '\n…' : ''),
                    style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: context.colors.terminalForeground),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.cancel)),
            FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l.paste)),
          ],
        ),
      );
      if (ok != true) return;
    }
    ctrl.paste(tab, text);
  }
}

class KeyButton extends StatelessWidget {
  const KeyButton({super.key, required this.label, this.onTap, this.selected = false, this.tooltip});

  final Widget label;
  final VoidCallback? onTap;
  final bool selected;
  final String? tooltip;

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
              padding: const EdgeInsets.symmetric(horizontal: 11),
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

/// Font size of the terminal, stored in the settings.
Future<void> showFontSizeSheet(BuildContext context) =>
    showModalBottomSheet<void>(context: context, useSafeArea: true, builder: (_) => const _FontSizeSheet());

class _FontSizeSheet extends ConsumerWidget {
  const _FontSizeSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final size = ref.watch(settingsProvider.select((s) => s.terminalFontSize));
    final c = context.colors;
    void set(double v) => ref.read(settingsProvider.notifier).update((s) => s.copyWith(terminalFontSize: v));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.terminalFontSize, style: context.text.titleLarge),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: c.terminalBackground, borderRadius: BorderRadius.circular(12)),
              child: Text(
                'root@pve:~# pct list',
                style: TextStyle(fontFamily: 'monospace', fontSize: size, color: c.terminalForeground),
              ),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: l.terminalFontSmaller,
                  onPressed: size <= AppSettings.minTerminalFontSize ? null : () => set(size - 1),
                  icon: const Icon(LucideIcons.aArrowDown),
                ),
                Expanded(
                  child: Slider(
                    value: size,
                    min: AppSettings.minTerminalFontSize,
                    max: AppSettings.maxTerminalFontSize,
                    divisions: (AppSettings.maxTerminalFontSize - AppSettings.minTerminalFontSize).round(),
                    label: size.round().toString(),
                    onChanged: set,
                  ),
                ),
                IconButton(
                  tooltip: l.terminalFontBigger,
                  onPressed: size >= AppSettings.maxTerminalFontSize ? null : () => set(size + 1),
                  icon: const Icon(LucideIcons.aArrowUp),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown when no session is open: one tap to the most likely targets.
class _EmptyTerminal extends ConsumerWidget {
  const _EmptyTerminal({required this.onOpen, required this.onAddSsh});

  final Future<void> Function(TerminalTarget target, String title) onOpen;
  final VoidCallback onAddSsh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return AsyncView(
      value: ref.watch(overviewProvider),
      onRetry: () => ref.invalidate(overviewProvider),
      builder: (context, data, banner) => ListView(
        key: const PageStorageKey('terminal-targets'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          ?banner,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Text(l.terminalIntro, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: _TargetList(overview: data.value, onPick: onOpen),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text('SSH', style: context.text.titleSmall),
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: _SshList(onPick: onOpen),
          ),
        ],
      ),
    );
  }
}

class _TargetPickerSheet extends ConsumerWidget {
  const _TargetPickerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(overviewProvider).value?.value;
    Future<void> pick(TerminalTarget target, String title) async =>
        Navigator.of(context).pop((target: target, title: title));
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(context.l10n.terminalNewSession, style: context.text.titleLarge),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    if (overview == null)
                      const Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())
                    else
                      _TargetList(overview: overview, onPick: pick),
                    const Divider(),
                    _SshList(onPick: pick),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TargetList extends ConsumerWidget {
  const _TargetList({required this.overview, required this.onPick});

  final ClusterOverview overview;
  final Future<void> Function(TerminalTarget target, String title) onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final repo = ref.watch(repositoryProvider);
    final guests = overview.realGuests.toList()..sort((a, b) => a.vmid.compareTo(b.vmid));
    final consoles = guests.where(supportsTextConsole).toList();
    final vms = guests.where((g) => g.type == GuestType.qemu && g.isRunning).toList();

    final tiles = <Widget>[
      for (final node in overview.onlineNodes)
        ListTile(
          leading: const Icon(LucideIcons.server),
          title: Text(l.terminalNodeShell(node.name)),
          subtitle: Text(l.terminalNodeShellHint),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => onPick(NodeShellTarget(node.name), node.name),
        ),
      for (final g in consoles)
        ListTile(
          leading: GuestIcon(g),
          title: Text(g.name),
          subtitle: Text(context.guestCode(g)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => onPick(GuestConsoleTarget(g), g.name),
        ),
      for (final g in vms)
        ListTile(
          leading: GuestIcon(g),
          title: Text(g.name),
          subtitle: Text(l.terminalVmHint),
          trailing: const Icon(LucideIcons.externalLink, size: 18),
          onTap: () {
            final uri = repo.webUiUri(guest: g.ref);
            if (uri == null) {
              context.showSnack(l.vmConsoleDemo);
            } else {
              unawaited(launchUrl(uri, mode: LaunchMode.externalApplication));
            }
          },
        ),
    ];
    if (tiles.isEmpty) return EmptyHint(icon: LucideIcons.squareTerminal, text: l.terminalNoTargets);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < tiles.length; i++) ...[if (i > 0) const Divider(indent: 16, endIndent: 16), tiles[i]],
      ],
    );
  }
}

/// Saved SSH hosts plus "add".
class _SshList extends ConsumerWidget {
  const _SshList({required this.onPick});
  final Future<void> Function(TerminalTarget target, String title) onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final hosts = ref.watch(sshHostsProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final h in hosts) ...[
          ListTile(
            leading: Icon(h.demo ? LucideIcons.flaskConical : LucideIcons.keyRound),
            title: Text(h.displayName),
            subtitle: Text([h.address, if (h.hostKeyFingerprint == null) l.sshHostKeyUnknown].join(' · ')),
            trailing: h.demo
                ? null
                : IconButton(
                    tooltip: l.edit,
                    icon: const Icon(LucideIcons.pencil, size: 18),
                    onPressed: () => openSshHostPage(context, host: h),
                  ),
            onTap: () => onPick(SshTarget(h), h.displayName),
          ),
          const Divider(indent: 16, endIndent: 16),
        ],
        ListTile(
          leading: const Icon(LucideIcons.plus),
          title: Text(l.sshAddHost),
          subtitle: Text(l.sshAddHostHint),
          onTap: () => openSshHostPage(context),
        ),
      ],
    );
  }
}
