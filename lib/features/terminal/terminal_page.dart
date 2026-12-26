import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xterm/xterm.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/ssh_providers.dart';
import '../../app/ui_state.dart';
import '../../core/files/files.dart' show RemotePath, shown;
import '../../core/proxmox/proxmox.dart';
import '../../data/repository.dart';
import '../../data/settings/app_settings.dart';
import '../../data/ssh/ssh_host.dart';
import '../../data/ssh/ssh_session.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/labels.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/add_button.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/guest_icon.dart';
import '../../ui/widgets/status.dart';
import '../session/session_gate.dart';
import '../settings/settings_button.dart';
import '../vm_console/open_web_ui.dart';
import 'console_guide.dart';
import 'extra_keys.dart';
import 'paste.dart';
import 'quiet_console.dart';
import 'ssh_diagnosis_page.dart';
import 'ssh_host_list.dart';
import 'ssh_prompts.dart';
import 'terminal_sessions.dart';

/// Native terminal for node shells, LXC consoles (Proxmox termproxy) and
/// direct SSH connections. VMs use the graphical noVNC console instead.
class TerminalPage extends ConsumerStatefulWidget {
  const TerminalPage({super.key, this.target});

  /// `guest:<vmid>`, `node:<name>` or `ssh:<host>[/directory]`; opened once, then cleared from the URL.
  final String? target;

  @override
  ConsumerState<TerminalPage> createState() => _TerminalPageState();
}

class _TerminalPageState extends ConsumerState<TerminalPage> {
  final _focus = FocusNode(debugLabel: 'terminal');
  final _scroll = ScrollController();
  CellAnchor? _place;
  Timer? _placeEnd;
  late final TerminalSessionsController _sessions = ref.read(terminalSessionsProvider.notifier);
  late final SshPrompter _prompter = DialogSshPrompter(() => mounted ? context : null);

  @override
  void initState() {
    super.initState();
    _sessions
      ..prompter = _prompter
      ..pasteGuard = _guard
      ..localShortcut = _shortcut;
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
    if (identical(_sessions.prompter, _prompter)) {
      _sessions
        ..prompter = null
        ..pasteGuard = null
        ..localShortcut = null;
    }
    _releasePlace();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _guard(TerminalTab tab, String text) {
    if (mounted) unawaited(pasteIntoTerminal(context, ref, tab, text));
  }

  void _shortcut(TerminalTab tab, TerminalShortcut shortcut) {
    if (!mounted) return;
    switch (shortcut) {
      case TerminalShortcut.selectAll:
        selectAllIn(tab);
      case TerminalShortcut.copy:
        copySelection(context, tab);
      case TerminalShortcut.paste:
        unawaited(pasteFromClipboard(context, ref, tab));
    }
  }

  void _handleTarget() {
    final raw = widget.target;
    if (raw == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // Clear the query so the same target can be requested again later.
      context.go(Routes.terminal);
      final resolved = await _resolve(raw);
      if (resolved != null && mounted) {
        // The shell that started in this directory may be anywhere by now.
        final fresh = resolved.target is SshTarget && (resolved.target as SshTarget).directory != null;
        unawaited(_open(resolved.target, resolved.title, newSession: fresh));
      }
    });
  }

  Future<({TerminalTarget target, String title})?> _resolve(String raw) async {
    final sep = raw.indexOf(':');
    if (sep <= 0) return null;
    final kind = raw.substring(0, sep);
    final value = raw.substring(sep + 1);
    if (kind == 'node' && value.isNotEmpty) return (target: NodeShellTarget(value), title: value);
    if (kind == 'upgrade' && value.isNotEmpty) {
      return (target: NodeUpgradeTarget(value), title: context.l10n.mntConsoleTab(value));
    }
    if (kind == 'ssh') {
      final slash = value.indexOf('/');
      final directory = slash < 0 ? null : value.substring(slash);
      final host = ref.read(sshHostsProvider.notifier).byId(slash < 0 ? value : value.substring(0, slash));
      if (host == null || directory != null && !SshTarget.canStartIn(directory)) return null;
      return (
        target: SshTarget(host, directory: directory),
        title: directory == null ? host.displayName : '${host.displayName} · ${shown(RemotePath.name(directory))}',
      );
    }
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

  /// Keeps the line at the top of the screen where it is while the terminal
  /// changes its size: other line lengths move everything after them. At the
  /// end of the output the terminal stays there by itself.
  void _keepPlace() {
    _releasePlace();
    final terminal = ref.read(terminalSessionsProvider).active?.terminal;
    if (terminal == null || _scroll.positions.length != 1) return;
    final position = _scroll.position;
    final buffer = terminal.buffer;
    final above = buffer.height - terminal.viewHeight;
    if (above <= 0 || position.pixels >= position.maxScrollExtent) return;
    double lineHeight() => position.maxScrollExtent / (buffer.height - terminal.viewHeight);
    final line = (position.pixels / lineHeight()).round().clamp(0, buffer.height - 1);
    final place = _place = buffer.createAnchor(0, line);
    void restore(Duration _) {
      if (!mounted || _place != place || !place.attached || _scroll.positions.length != 1) return;
      if (_scroll.position != position || position.isScrollingNotifier.value) return _releasePlace();
      if (buffer.height > terminal.viewHeight) {
        final to = (place.y * lineHeight()).clamp(0.0, position.maxScrollExtent);
        if ((to - position.pixels).abs() > 1) position.jumpTo(to);
      }
      WidgetsBinding.instance.addPostFrameCallback(restore);
    }

    WidgetsBinding.instance.addPostFrameCallback(restore);
    // The bars of the system and of the app take a moment to go.
    _placeEnd = Timer(const Duration(milliseconds: 700), _releasePlace);
  }

  void _releasePlace() {
    _placeEnd?.cancel();
    _placeEnd = null;
    _place?.dispose();
    _place = null;
  }

  void _toggleKeyboard() {
    if (_focus.hasFocus) {
      _focus.unfocus();
    } else {
      _focus.requestFocus();
      unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.show'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = ref.watch(terminalSessionsProvider);
    final fullscreen = ref.watch(terminalFullscreenProvider);
    final fontSize = ref.watch(settingsProvider.select((s) => s.terminalFontSize));
    final active = state.active;
    ref.listen(terminalFullscreenProvider, (_, _) => _keepPlace());
    if (active == null && fullscreen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(terminalFullscreenProvider.notifier).set(false));
    }
    // SSH needs no server: it may be all there is, or the only thing that
    // still answers.
    final Widget body;
    if (active == null) {
      body = _EmptyTerminal(onOpen: _open);
    } else {
      final session = Column(
        children: [
          if (!fullscreen) _SessionChips(state: state),
          Expanded(
            child: _TerminalSurface(
              tab: active,
              focus: _focus,
              scroll: _scroll,
              fontSize: fontSize,
              fullscreen: fullscreen,
            ),
          ),
          ConsoleGuideBar(tab: active),
          ExtraKeys(tab: active, onKeyboard: _toggleKeyboard, fullscreen: fullscreen),
        ],
      );
      body = active.target is SshTarget ? session : SessionGate(child: session);
    }
    return Scaffold(
      appBar: fullscreen
          ? null
          : AppBar(
              title: Text(l.terminalTitle),
              actions: [
                // Next to an open session + opens another one; the overview
                // has the button below and the settings of the app here.
                if (active == null) ...[
                  IconButton(
                    tooltip: l.terminalHelp,
                    icon: Icon(LucideIcons.circleQuestionMark, size: 20, color: context.colors.textMuted),
                    onPressed: () => unawaited(_showHelp(context)),
                  ),
                  const SettingsButton(),
                ] else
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
                        case 'files':
                          if (active.target case SshTarget(:final host, :final directory)) {
                            openFilesAbove(context, host, path: directory);
                          }
                        case 'font':
                          unawaited(showFontSizeSheet(context));
                        case 'close':
                          _sessions.close(active.key);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'reconnect', child: Text(l.terminalReconnect)),
                      PopupMenuItem(value: 'duplicate', child: Text(l.terminalDuplicate)),
                      if (active.target is SshTarget) PopupMenuItem(value: 'files', child: Text(l.fmTitle)),
                      PopupMenuItem(value: 'font', child: Text(l.terminalFontSize)),
                      PopupMenuItem(value: 'close', child: Text(l.terminalCloseSession)),
                    ],
                  ),
              ],
            ),
      floatingActionButton: active == null
          ? AddButton(tooltip: l.terminalNewSession, onPressed: () => _pickTarget(context))
          : null,
      // The same tree in both modes, or the terminal would start over at
      // the bottom of its output.
      body: SafeArea(top: fullscreen, left: fullscreen, right: fullscreen, bottom: false, child: body),
    );
  }

  Future<void> _pickTarget(BuildContext context) async {
    final picked = await showAppSheet<({TerminalTarget target, String title})>(
      context: context,
      showDragHandle: true,
      builder: (_) => const _TargetPickerSheet(),
    );
    if (picked != null && mounted) unawaited(_open(picked.target, picked.title));
  }
}

/// Horizontal session bar: one tap switches sessions. The active chip is
/// scrolled into view whenever it changes, and long names are shortened (the
/// full name shows on long press). The whole width belongs to the sessions;
/// new sessions are opened with the + button in the app bar.
class _SessionChips extends ConsumerStatefulWidget {
  const _SessionChips({required this.state});

  final TerminalSessionsState state;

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
  const _TerminalSurface({
    required this.tab,
    required this.focus,
    required this.scroll,
    required this.fontSize,
    required this.fullscreen,
  });

  final TerminalTab tab;
  final FocusNode focus;
  final ScrollController scroll;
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
      overlay = ErrorPanel(
        error: error,
        onRetry: () => ctrl.reconnect(tab.key),
        actions: [
          if (tab.target case SshTarget(:final host) when error is SshException && !host.demo)
            OutlinedButton(onPressed: () => unawaited(openSshDiagnosis(context, host)), child: Text(l.dgTitle)),
        ],
      );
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
                child: Actions(
                  actions: {
                    TerminalPasteIntent: CallbackAction<TerminalPasteIntent>(
                      onInvoke: (_) => unawaited(pasteFromClipboard(context, ref, tab)),
                    ),
                    TerminalSelectAllIntent: CallbackAction<TerminalSelectAllIntent>(onInvoke: (_) => selectAllIn(tab)),
                  },
                  child: TerminalView(
                    key: ValueKey(tab.key),
                    tab.terminal,
                    controller: tab.selection,
                    focusNode: focus,
                    scrollController: scroll,
                    autofocus: true,
                    theme: _terminalTheme(c),
                    textStyle: TerminalStyle(fontSize: fontSize),
                    padding: const EdgeInsets.all(10),
                    keyboardType: TextInputType.visiblePassword,
                    deleteDetection: true,
                    readOnly: tab.session == null,
                    shortcuts: terminalShortcuts,
                  ),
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

/// Font size of the terminal, stored in the settings.
Future<void> showFontSizeSheet(BuildContext context) =>
    showAppSheet<void>(context: context, isScrollControlled: false, builder: (_) => const _FontSizeSheet());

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

/// What the terminal opens, for those who ask.
Future<void> _showHelp(BuildContext context) => showAppSheet<void>(
  context: context,
  showDragHandle: true,
  builder: (context) {
    final l = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Text(l.terminalHelp, style: context.text.titleLarge),
            Text(l.terminalIntro, style: context.text.bodyLarge),
            Text(l.terminalIntroSessions, style: context.text.bodyLarge),
          ],
        ),
      ),
    );
  },
);

/// Shown when no session is open: one tap to the most likely targets.
class _EmptyTerminal extends ConsumerWidget {
  const _EmptyTerminal({required this.onOpen});

  final Future<void> Function(TerminalTarget target, String title) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ssh = Card(
      clipBehavior: Clip.antiAlias,
      child: SshHostList(onOpen: (h) => unawaited(onOpen(SshTarget(h), h.displayName))),
    );
    Widget list(List<Widget> children) => ListView(
      key: const PageStorageKey('terminal-targets'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, AddButton.clearance),
      children: children,
    );
    if (ref.watch(noServerProvider)) return list([ssh]);
    if (!ref.watch(sessionConnectedProvider)) {
      // SSH may still work, and comes first where Proxmox does not answer.
      return list([
        const SectionHeading('SSH', dense: true),
        ssh,
        const SectionHeading('Proxmox VE'),
        const SessionGate(inline: true, child: SizedBox.shrink()),
      ]);
    }
    return AsyncView(
      value: ref.watch(overviewProvider),
      onRetry: () => ref.invalidate(overviewProvider),
      builder: (context, data, banner) => list([
        ?banner,
        Card(
          clipBehavior: Clip.antiAlias,
          child: _TargetList(overview: data.value, onPick: onOpen),
        ),
        const SectionHeading('SSH'),
        ssh,
      ]),
    );
  }
}

class _TargetPickerSheet extends ConsumerWidget {
  const _TargetPickerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final proxmox = ref.watch(sessionConnectedProvider);
    final overview = proxmox ? ref.watch(overviewProvider).value?.value : null;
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
                    if (proxmox && overview == null)
                      const Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()),
                    if (overview != null) _TargetList(overview: overview, onPick: pick),
                    if (proxmox) const Divider(),
                    SshHostList(onOpen: (h) => unawaited(pick(SshTarget(h), h.displayName))),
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
    final guests = overview.realGuests.toList()..sort((a, b) => a.vmid.compareTo(b.vmid));
    final consoles = guests.where(supportsTextConsole).toList();
    final vms = guests.where((g) => g.type == GuestType.qemu && g.isRunning).toList();

    final tiles = <Widget>[
      for (final node in overview.onlineNodes)
        NavRow(
          leading: const Icon(LucideIcons.server, size: 23),
          title: l.terminalNodeShell(node.name),
          subtitle: l.terminalNodeShellHint,
          onTap: () => onPick(NodeShellTarget(node.name), node.name),
        ),
      for (final g in consoles)
        NavRow(
          leading: GuestIcon(g),
          title: g.name,
          subtitle: context.guestCode(g),
          onTap: () => onPick(GuestConsoleTarget(g), g.name),
        ),
      for (final g in vms)
        NavRow(
          leading: GuestIcon(g),
          title: g.name,
          subtitle: '${context.guestCode(g)} · ${l.terminalGraphical}',
          onTap: () => openVmConsole(context, ref, g),
        ),
    ];
    if (tiles.isEmpty) return EmptyHint(icon: LucideIcons.squareTerminal, text: l.terminalNoTargets);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < tiles.length; i++) ...[if (i > 0) const Divider(indent: 14, endIndent: 14), tiles[i]],
      ],
    );
  }
}
