import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:xterm/xterm.dart';

import '../../app/providers.dart';
import '../../app/ssh_providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/repository.dart';
import '../../data/ssh/ssh_host.dart';
import '../../data/ssh/ssh_session.dart';

/// Ctrl+Shift combinations the app handles itself, as terminals on a desktop
/// do: Ctrl+A, C and V alone belong to the shell.
enum TerminalShortcut {
  selectAll('A'),
  copy('C'),
  paste('V');

  const TerminalShortcut(this.letter);
  final String letter;
}

/// One open terminal tab. Mutable on purpose: the [Terminal] buffer lives as
/// long as the tab, independent of widget rebuilds.
final class TerminalTab {
  TerminalTab({required this.id, required this.target, required this.title})
    : terminal = Terminal(maxLines: 5000),
      selection = TerminalController();

  /// Unique per tab; several tabs may share a [target].
  final String id;
  final TerminalTarget target;
  final String title;
  final Terminal terminal;

  /// Selection state of the view (long press selects, then copy).
  final TerminalController selection;
  TerminalSession? session;
  StreamSubscription<String>? _subscription;
  Object? error;
  bool connecting = true;
  bool closed = false;

  /// Waiting to reconnect after the connection broke.
  bool interrupted = false;
  int _attempt = 0;
  Timer? _retry;

  /// Automatic reconnects ran out while the network was gone. The next
  /// network change or app resume tries again; nothing runs until then.
  bool gaveUp = false;

  /// Increases with every connect attempt; a slower, older attempt that
  /// finishes late closes its session instead of replacing a newer one.
  int _generation = 0;

  /// Connected, but nothing visible arrived within [quietConsoleDelay]. Not an
  /// error: many consoles only show their login prompt after Enter.
  bool quiet = false;

  /// Whether the current session printed anything visible yet.
  bool _seenOutput = false;
  Timer? _quietTimer;

  /// Sticky modifiers from the extra-keys row; applied to the next key.
  bool ctrl = false;
  bool shift = false;
  bool alt = false;

  String get key => id;

  void _detach() {
    _retry?.cancel();
    _retry = null;
    _quietTimer?.cancel();
    _quietTimer = null;
    quiet = false;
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

/// How long a freshly connected session may stay silent before the terminal
/// explains why (see [TerminalTab.quiet]).
const quietConsoleDelay = Duration(seconds: 4);

/// Delays between automatic reconnect attempts after a broken connection.
const reconnectBackoff = [
  Duration(seconds: 1),
  Duration(seconds: 3),
  Duration(seconds: 8),
  Duration(seconds: 15),
  Duration(seconds: 30),
  Duration(seconds: 60),
];

/// Keeps terminal sessions alive while the user switches tabs. All sessions
/// are closed when the active server changes.
///
/// When a connection breaks (network change, VPN reconnect), the tab
/// reconnects on its own with a back-off, and right away once the network is
/// back. Each reconnect is a *new* shell session: the old shell's state is
/// gone, and the terminal says so instead of pretending otherwise.
class TerminalSessionsController extends Notifier<TerminalSessionsState> {
  /// Mirror of all open tabs; `state` must not be read during disposal.
  final _open = <TerminalTab>{};
  int _counter = 0;

  /// Set by the visible terminal page; `null` while it is not shown. SSH
  /// connects that need the user (new host key, password) fail without it.
  SshPrompter? prompter;

  /// Notices written into the terminal; set by the UI so they are localized.
  String Function(int attempt) reconnectNotice = (_) => 'Connection lost. Reconnecting (new session)…';
  String newSessionNotice = 'New session.';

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

  /// Opens [target], or switches to its existing tab unless [newSession].
  Future<void> open(TerminalTarget target, String title, {bool newSession = false}) async {
    if (!newSession) {
      final existing = state.tabs.where((t) => t.target.key == target.key).firstOrNull;
      if (existing != null) {
        _emit(activeKey: existing.key);
        if (existing.closed || existing.error != null) await reconnect(existing.key);
        return;
      }
    }
    final same = state.tabs.where((t) => t.target.key == target.key).length;
    final tab = TerminalTab(
      id: '${target.key}#${_counter++}',
      target: target,
      title: same == 0 ? title : '$title (${same + 1})',
    );
    _open.add(tab);
    state = TerminalSessionsState(tabs: [...state.tabs, tab], activeKey: tab.key);
    await _connect(tab);
  }

  /// Opens a second, independent session to the same target.
  Future<void> duplicate(String key) async {
    final tab = state.tabs.where((t) => t.key == key).firstOrNull;
    if (tab == null) return;
    final base = tab.title.replaceFirst(RegExp(r' \(\d+\)$'), '');
    await open(tab.target, base, newSession: true);
  }

  Future<TerminalSession> _openSession(TerminalTab tab) {
    final target = tab.target;
    if (target is SshTarget) {
      return ref
          .read(sshConnectorProvider)
          .open(
            target.host,
            prompter: prompter,
            cols: tab.terminal.viewWidth,
            rows: tab.terminal.viewHeight,
            directory: target.directory,
          );
    }
    return ref.read(repositoryProvider).openTerminal(target);
  }

  Future<void> _connect(TerminalTab tab) async {
    final generation = ++tab._generation;
    tab
      ..connecting = true
      ..error = null
      ..closed = false
      ..gaveUp = false;
    _emit();
    try {
      final session = await _openSession(tab);
      if (!ref.mounted || !state.tabs.contains(tab) || generation != tab._generation) {
        unawaited(session.close());
        return;
      }
      if (tab.interrupted) tab.terminal.write('\r\n\x1b[2m$newSessionNotice\x1b[0m\r\n');
      tab
        ..session = session
        ..interrupted = false
        .._attempt = 0
        ..quiet = false
        .._seenOutput = false
        .._subscription = session.output.listen((data) => _onOutput(tab, data));
      tab._quietTimer?.cancel();
      tab._quietTimer = Timer(quietConsoleDelay, () {
        if (!ref.mounted || tab.session != session || tab._seenOutput) return;
        tab.quiet = true;
        _emit();
      });
      tab.terminal.onOutput = (data) => _send(tab, data);
      tab.terminal.onResize = (w, h, _, _) => session.resize(w, h);
      session.resize(tab.terminal.viewWidth, tab.terminal.viewHeight);
      unawaited(session.done.then((_) => _onEnded(tab, session)));
      tab.connecting = false;
      _emit();
    } on Object catch (e) {
      if (!ref.mounted || !state.tabs.contains(tab) || generation != tab._generation) return;
      tab.connecting = false;
      if (tab.interrupted && isTransientTerminalError(e)) {
        _scheduleRetry(tab);
      } else {
        tab
          ..interrupted = false
          ..error = e;
      }
      _emit();
    }
  }

  void _onOutput(TerminalTab tab, String data) {
    tab.terminal.write(data);
    if (tab._seenOutput || !hasVisibleText(data)) return;
    tab
      .._seenOutput = true
      .._quietTimer?.cancel()
      .._quietTimer = null;
    if (tab.quiet) {
      tab.quiet = false;
      if (ref.mounted) _emit();
    }
  }

  /// Sends Enter to a silent console, which makes a waiting login prompt
  /// (getty) print itself again. Only on the user's request: an Enter could
  /// also confirm a question that is still open in the console.
  void sendEnter(TerminalTab tab) {
    if (tab.session == null) return;
    tab.session!.write('\r');
    tab.quiet = false;
    _emit();
  }

  /// Hides the silent-console hint without sending anything.
  void dismissQuiet(TerminalTab tab) {
    tab.quiet = false;
    _emit();
  }

  void _onEnded(TerminalTab tab, TerminalSession session) {
    if (!ref.mounted || tab.session != session) return;
    unawaited(tab._subscription?.cancel());
    tab._quietTimer?.cancel();
    tab
      ..session = null
      .._subscription = null
      .._quietTimer = null
      ..quiet = false;
    if (session.lostConnection) {
      tab.interrupted = true;
      _scheduleRetry(tab);
    } else if (!session.confirmed) {
      // Ended before the server confirmed the login (ticket refused, no
      // console permission): an error the user can retry, never retried
      // automatically.
      tab
        ..interrupted = false
        ..error = const ProxmoxAuthException('console login not confirmed');
    } else {
      tab.closed = true;
    }
    _emit();
  }

  void _scheduleRetry(TerminalTab tab) {
    tab._retry?.cancel();
    if (tab._attempt >= reconnectBackoff.length) {
      tab
        ..interrupted = false
        ..closed = true
        ..gaveUp = true;
      return;
    }
    final delay = reconnectBackoff[tab._attempt++];
    tab.terminal.write('\r\n\x1b[33m${reconnectNotice(tab._attempt)}\x1b[0m\r\n');
    tab._retry = Timer(delay, () {
      if (ref.mounted && state.tabs.contains(tab) && tab.session == null) unawaited(_connect(tab));
    });
  }

  /// Network changed or the app came back: probe live sessions, retry
  /// waiting ones right away, and give tabs that ran out of automatic
  /// reconnects a fresh start.
  void onNetworkChanged({required bool online}) {
    for (final tab in state.tabs) {
      tab.session?.checkAlive();
      if (!online || tab.connecting || tab.session != null) continue;
      if (tab.interrupted) {
        tab._retry?.cancel();
        unawaited(_connect(tab));
      } else if (tab.gaveUp) {
        tab
          .._attempt = 0
          ..interrupted = true;
        unawaited(_connect(tab));
      }
    }
  }

  /// Asks before several lines at once; set by the visible terminal page.
  void Function(TerminalTab tab, String text)? pasteGuard;
  bool _pasting = false;

  /// Does what Ctrl+Shift+A, C and V stand for; set by the visible terminal
  /// page. These never reach the shell.
  void Function(TerminalTab tab, TerminalShortcut shortcut)? localShortcut;

  void _releaseModifiers(TerminalTab tab) {
    if (!tab.ctrl && !tab.shift && !tab.alt) return;
    tab
      ..ctrl = false
      ..shift = false
      ..alt = false;
    _emit();
  }

  /// Applies sticky Ctrl/Shift/Alt from the extra-keys row to soft-keyboard input.
  void _send(TerminalTab tab, String data) {
    // Keyboards have a clipboard of their own, which arrives as typed text.
    // Return itself is a single character.
    if (!_pasting && data.length > 1 && data.contains(RegExp(r'[\r\n]'))) {
      pasteGuard?.call(tab, data);
      return;
    }
    // A paste is text, not the next key.
    if (_pasting) {
      tab.session?.write(data);
      return;
    }
    if (tab.ctrl && tab.shift && !tab.alt) {
      final local = TerminalShortcut.values.where((s) => s.letter == data.toUpperCase()).firstOrNull;
      if (local != null) {
        _releaseModifiers(tab);
        localShortcut?.call(tab, local);
        return;
      }
    }
    var out = data;
    if (tab.shift && data.length == 1) {
      final upper = data.toUpperCase();
      // Some letters have no single capital.
      if (upper.length == 1) out = upper;
    }
    if (tab.ctrl && data.length == 1) {
      final code = data.toUpperCase().codeUnitAt(0);
      if (code >= 0x40 && code <= 0x5F) out = String.fromCharCode(code & 0x1F);
    }
    if (tab.alt && data.length == 1) out = '\x1b$out';
    _releaseModifiers(tab);
    tab.session?.write(out);
  }

  void toggleModifier(TerminalTab tab, {bool ctrl = false, bool shift = false, bool alt = false}) {
    if (ctrl) tab.ctrl = !tab.ctrl;
    if (shift) tab.shift = !tab.shift;
    if (alt) tab.alt = !tab.alt;
    _emit();
  }

  void sendKey(TerminalTab tab, TerminalKey key) {
    final (ctrl, shift, alt) = (tab.ctrl, tab.shift, tab.alt);
    // Not every key has a form with Shift; then it is the plain one.
    if (!tab.terminal.keyInput(key, ctrl: ctrl, shift: shift, alt: alt) && shift) {
      tab.terminal.keyInput(key, ctrl: ctrl, alt: alt);
    }
    _releaseModifiers(tab);
  }

  /// Types [text] at the prompt. Never adds Enter: the user runs it.
  void insert(TerminalTab tab, String text) {
    if (tab.session == null) return;
    tab.terminal.textInput(text.replaceAll(RegExp(r'[\r\n]'), ' '));
  }

  /// Pastes [text] (bracketed paste when the shell supports it).
  void paste(TerminalTab tab, String text) {
    if (tab.session == null || text.isEmpty) return;
    _pasting = true;
    try {
      tab.terminal.paste(text);
    } finally {
      _pasting = false;
    }
  }

  void activate(String key) => _emit(activeKey: key);

  Future<void> reconnect(String key) async {
    final tab = state.tabs.where((t) => t.key == key).firstOrNull;
    if (tab == null) return;
    tab
      .._detach()
      .._attempt = 0
      ..interrupted = false
      ..gaveUp = false;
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

/// Connection problems worth retrying; authentication and host key
/// problems are not.
bool isTransientTerminalError(Object e) => switch (e) {
  SshException(kind: SshFailure.connection || SshFailure.timeout) => true,
  SshException() => false,
  ProxmoxConnectionException() => true,
  TimeoutException() => true,
  _ => false,
};
