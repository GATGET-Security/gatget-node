import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:xterm/xterm.dart';

import '../../app/providers.dart';
import '../../data/repository.dart';

/// One open terminal tab. Mutable on purpose: the [Terminal] buffer lives as
/// long as the tab, independent of widget rebuilds.
final class TerminalTab {
  TerminalTab({required this.target, required this.title}) : terminal = Terminal(maxLines: 5000);

  final TerminalTarget target;
  final String title;
  final Terminal terminal;
  TerminalSession? session;
  StreamSubscription<String>? _subscription;
  Object? error;
  bool connecting = true;
  bool closed = false;

  /// Sticky modifiers from the extra-keys row; applied to the next key.
  bool ctrl = false;
  bool alt = false;

  String get key => target.key;

  void _detach() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    final s = session;
    session = null;
    if (s != null) unawaited(s.close());
  }
}

final class TerminalSessionsState {
  const TerminalSessionsState({this.tabs = const [], this.activeKey});

  final List<TerminalTab> tabs;
  final String? activeKey;

  TerminalTab? get active {
    for (final t in tabs) {
      if (t.key == activeKey) return t;
    }
    return tabs.isEmpty ? null : tabs.last;
  }
}

final terminalSessionsProvider = NotifierProvider<TerminalSessionsController, TerminalSessionsState>(
  TerminalSessionsController.new,
);

/// Keeps terminal sessions alive while the user switches tabs. All sessions
/// are closed when the active server changes.
class TerminalSessionsController extends Notifier<TerminalSessionsState> {
  /// Mirror of all open tabs; `state` must not be read during disposal.
  final _open = <TerminalTab>{};

  @override
  TerminalSessionsState build() {
    ref.watch(activeServerProvider);
    ref.onDispose(_closeAll);
    return const TerminalSessionsState();
  }

  void _closeAll() {
    for (final t in _open) {
      t._detach();
    }
    _open.clear();
  }

  void _emit({String? activeKey}) =>
      state = TerminalSessionsState(tabs: [...state.tabs], activeKey: activeKey ?? state.activeKey);

  Future<void> open(TerminalTarget target, String title) async {
    final existing = state.tabs.where((t) => t.key == target.key).firstOrNull;
    if (existing != null) {
      _emit(activeKey: existing.key);
      if (existing.closed || existing.error != null) await reconnect(existing.key);
      return;
    }
    final tab = TerminalTab(target: target, title: title);
    _open.add(tab);
    state = TerminalSessionsState(tabs: [...state.tabs, tab], activeKey: tab.key);
    await _connect(tab);
  }

  Future<void> _connect(TerminalTab tab) async {
    tab
      ..connecting = true
      ..error = null
      ..closed = false;
    _emit();
    try {
      final repo = ref.read(repositoryProvider);
      final session = await repo.openTerminal(tab.target);
      if (!ref.mounted || !state.tabs.contains(tab)) {
        unawaited(session.close());
        return;
      }
      tab.session = session;
      tab._subscription = session.output.listen(tab.terminal.write);
      tab.terminal.onOutput = (data) => _send(tab, data);
      tab.terminal.onResize = (w, h, _, _) => session.resize(w, h);
      session.resize(tab.terminal.viewWidth, tab.terminal.viewHeight);
      unawaited(
        session.done.then((_) {
          if (!ref.mounted) return;
          tab
            ..closed = true
            ..session = null;
          _emit();
        }),
      );
      tab.connecting = false;
      _emit();
    } on Object catch (e) {
      if (!ref.mounted) return;
      tab
        ..connecting = false
        ..error = e;
      _emit();
    }
  }

  /// Applies sticky Ctrl/Alt from the extra-keys row to soft-keyboard input.
  void _send(TerminalTab tab, String data) {
    var out = data;
    if (tab.ctrl && data.length == 1) {
      final code = data.toUpperCase().codeUnitAt(0);
      if (code >= 0x40 && code <= 0x5F) out = String.fromCharCode(code & 0x1F);
    }
    if (tab.alt && data.length == 1) out = '\x1b$out';
    if (tab.ctrl || tab.alt) {
      tab
        ..ctrl = false
        ..alt = false;
      _emit();
    }
    tab.session?.write(out);
  }

  void toggleModifier(TerminalTab tab, {bool ctrl = false, bool alt = false}) {
    if (ctrl) tab.ctrl = !tab.ctrl;
    if (alt) tab.alt = !tab.alt;
    _emit();
  }

  void sendKey(TerminalTab tab, TerminalKey key) {
    tab.terminal.keyInput(key, ctrl: tab.ctrl, alt: tab.alt);
    if (tab.ctrl || tab.alt) {
      tab
        ..ctrl = false
        ..alt = false;
      _emit();
    }
  }

  void activate(String key) => _emit(activeKey: key);

  Future<void> reconnect(String key) async {
    final tab = state.tabs.where((t) => t.key == key).firstOrNull;
    if (tab == null) return;
    tab._detach();
    tab.terminal.write('\r\n');
    await _connect(tab);
  }

  void close(String key) {
    final tab = state.tabs.where((t) => t.key == key).firstOrNull;
    if (tab == null) return;
    tab._detach();
    _open.remove(tab);
    final rest = state.tabs.where((t) => t.key != key).toList();
    state = TerminalSessionsState(
      tabs: rest,
      activeKey: state.activeKey == key ? rest.lastOrNull?.key : state.activeKey,
    );
  }
}
