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
import '../../core/proxmox/proxmox.dart';
import '../../data/repository.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/guest_icon.dart';
import '../../ui/widgets/status.dart';
import '../session/session_gate.dart';
import 'terminal_sessions.dart';

/// Native terminal (xterm.js-compatible termproxy) for node shells and LXC
/// consoles. VMs use the graphical noVNC console in the browser instead.
class TerminalPage extends ConsumerStatefulWidget {
  const TerminalPage({super.key, this.target});

  /// `guest:<vmid>` or `node:<name>`; opened once, then cleared from the URL.
  final String? target;

  @override
  ConsumerState<TerminalPage> createState() => _TerminalPageState();
}

class _TerminalPageState extends ConsumerState<TerminalPage> {
  final _focus = FocusNode(debugLabel: 'terminal');
  double _fontSize = 13;

  @override
  void initState() {
    super.initState();
    _handleTarget();
  }

  @override
  void didUpdateWidget(TerminalPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target != widget.target) _handleTarget();
  }

  @override
  void dispose() {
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

  Future<void> _open(TerminalTarget target, String title) async {
    await ref.read(terminalSessionsProvider.notifier).open(target, title);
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

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = ref.watch(terminalSessionsProvider);
    final active = state.active;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.terminalTitle),
        actions: [
          IconButton(
            tooltip: l.terminalNewSession,
            icon: const Icon(LucideIcons.plus),
            onPressed: () => _pickTarget(context),
          ),
          if (active != null)
            PopupMenuButton<String>(
              tooltip: l.more,
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (v) {
                final ctrl = ref.read(terminalSessionsProvider.notifier);
                switch (v) {
                  case 'reconnect':
                    unawaited(ctrl.reconnect(active.key));
                  case 'bigger':
                    setState(() => _fontSize = (_fontSize + 1).clamp(9, 22));
                  case 'smaller':
                    setState(() => _fontSize = (_fontSize - 1).clamp(9, 22));
                  case 'close':
                    ctrl.close(active.key);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'reconnect', child: Text(l.terminalReconnect)),
                PopupMenuItem(value: 'bigger', child: Text(l.terminalFontBigger)),
                PopupMenuItem(value: 'smaller', child: Text(l.terminalFontSmaller)),
                PopupMenuItem(value: 'close', child: Text(l.terminalCloseSession)),
              ],
            ),
        ],
      ),
      body: SessionGate(
        child: active == null
            ? _EmptyTerminal(onOpen: _open)
            : Column(
                children: [
                  if (state.tabs.length > 1 || active.error != null || active.closed) _SessionChips(state: state),
                  Expanded(
                    child: _TerminalSurface(tab: active, focus: _focus, fontSize: _fontSize),
                  ),
                  _ExtraKeys(tab: active, onKeyboard: _toggleKeyboard),
                ],
              ),
      ),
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

class _SessionChips extends ConsumerWidget {
  const _SessionChips({required this.state});

  final TerminalSessionsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(terminalSessionsProvider.notifier);
    final active = state.active;
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        children: [
          for (final tab in state.tabs)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InputChip(
                selected: tab == active,
                showCheckmark: false,
                avatar: StatusDot(
                  color: tab.error != null || tab.closed
                      ? context.colors.danger
                      : tab.connecting
                      ? context.colors.warning
                      : context.colors.success,
                ),
                label: Text(tab.title),
                onPressed: () => ctrl.activate(tab.key),
                onDeleted: () => ctrl.close(tab.key),
                deleteButtonTooltipMessage: context.l10n.terminalCloseSession,
              ),
            ),
        ],
      ),
    );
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
  const _TerminalSurface({required this.tab, required this.focus, required this.fontSize});

  final TerminalTab tab;
  final FocusNode focus;
  final double fontSize;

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
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ColoredBox(
          color: c.terminalBackground,
          child: Stack(
            children: [
              Positioned.fill(
                child: TerminalView(
                  key: ValueKey(tab.key),
                  tab.terminal,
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
              if (tab.closed && error == null)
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
                          Expanded(child: Text(l.terminalClosed)),
                          TextButton(onPressed: () => ctrl.reconnect(tab.key), child: Text(l.terminalReconnect)),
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

/// Keys that soft keyboards lack. Ctrl/Alt are sticky for one keystroke.
class _ExtraKeys extends ConsumerWidget {
  const _ExtraKeys({required this.tab, required this.onKeyboard});

  final TerminalTab tab;
  final VoidCallback onKeyboard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(terminalSessionsProvider.notifier);
    final l = context.l10n;
    final enabled = tab.session != null;

    Widget key(String label, VoidCallback onTap, {bool selected = false, String? tooltip}) =>
        _KeyButton(label: Text(label), selected: selected, tooltip: tooltip, onTap: enabled ? onTap : null);
    Widget icon(IconData icon, TerminalKey k, String tooltip) =>
        _KeyButton(label: Icon(icon, size: 18), tooltip: tooltip, onTap: enabled ? () => ctrl.sendKey(tab, k) : null);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              key('Esc', () => ctrl.sendKey(tab, TerminalKey.escape)),
              key('Tab', () => ctrl.sendKey(tab, TerminalKey.tab)),
              key('Ctrl', () => ctrl.toggleModifier(tab, ctrl: true), selected: tab.ctrl, tooltip: l.terminalCtrlHint),
              key('Alt', () => ctrl.toggleModifier(tab, alt: true), selected: tab.alt),
              icon(LucideIcons.arrowLeft, TerminalKey.arrowLeft, l.terminalKeyLeft),
              icon(LucideIcons.arrowUp, TerminalKey.arrowUp, l.terminalKeyUp),
              icon(LucideIcons.arrowDown, TerminalKey.arrowDown, l.terminalKeyDown),
              icon(LucideIcons.arrowRight, TerminalKey.arrowRight, l.terminalKeyRight),
              key('^C', () => tab.terminal.keyInput(TerminalKey.keyC, ctrl: true), tooltip: l.terminalInterrupt),
              key('|', () => tab.terminal.textInput('|')),
              key('/', () => tab.terminal.textInput('/')),
              key('~', () => tab.terminal.textInput('~')),
              _KeyButton(
                label: const Icon(LucideIcons.keyboard, size: 18),
                tooltip: l.terminalKeyboard,
                onTap: onKeyboard,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({required this.label, this.onTap, this.selected = false, this.tooltip});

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
            constraints: const BoxConstraints(minWidth: 48, minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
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

/// Shown when no session is open: one tap to the most likely targets.
class _EmptyTerminal extends ConsumerWidget {
  const _EmptyTerminal({required this.onOpen});

  final Future<void> Function(TerminalTarget target, String title) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return AsyncView(
      value: ref.watch(overviewProvider),
      onRetry: () => ref.invalidate(overviewProvider),
      builder: (context, data, banner) => ListView(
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
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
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
            if (overview == null)
              const Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())
            else
              Flexible(
                child: SingleChildScrollView(
                  child: _TargetList(
                    overview: overview,
                    onPick: (target, title) async => Navigator.of(context).pop((target: target, title: title)),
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
