// Explains why a connected text console shows nothing.
//
// A Proxmox container console (termproxy) runs `lxc-console` (or
// `lxc-attach` in shell mode) inside a `dtach` session on the node. When the
// app attaches, nothing that was printed before is replayed. A login prompt
// (getty) printed at boot therefore stays invisible until the user presses
// Enter, while a shell with readline redraws its prompt on the window-size
// change sent at attach time. "Only a cursor" is thus usually a server-side
// property of the container, not a broken connection.

import 'json.dart';

/// `cmode` of a container (`pct set --cmode`).
enum LxcConsoleMode {
  /// Default: attaches to one of the container's ttys (tty1 first).
  tty,

  /// Attaches to `/dev/console`.
  console,

  /// Starts a shell inside the container (`lxc-attach`), no login.
  shell,
}

/// The console-related part of a container's configuration.
final class LxcConsoleSettings {
  const LxcConsoleSettings({this.mode = LxcConsoleMode.tty, this.consoleDevice = true, this.ttyCount = 2});

  /// Reads `cmode`, `console` and `tty` with the Proxmox defaults
  /// (tty, 1, 2) for missing keys.
  factory LxcConsoleSettings.fromConfig(JsonMap raw) => LxcConsoleSettings(
    mode: switch (asString(raw['cmode'])?.trim().toLowerCase()) {
      'console' => LxcConsoleMode.console,
      'shell' => LxcConsoleMode.shell,
      _ => LxcConsoleMode.tty,
    },
    consoleDevice: asBool(raw['console'], fallback: true),
    ttyCount: asInt(raw['tty']) ?? 2,
  );

  final LxcConsoleMode mode;

  /// `console`: whether `/dev/console` is attached to the container.
  final bool consoleDevice;

  /// `tty`: number of ttys available to the container.
  final int ttyCount;
}

/// Likely reasons for a connected but silent console, most likely first.
enum QuietConsoleCause {
  /// A login prompt was printed before the app attached; Enter shows it again.
  loginPromptNeedsEnter,

  /// `cmode: tty` with `tty: 0`: there is no tty to attach to.
  noTty,

  /// `cmode: console` with `console: 0`: the console device is detached.
  consoleDeviceOff,

  /// `cmode: console`: needs a getty on `/dev/console` inside the container.
  needsConsoleGetty,

  /// `cmode: tty`: needs a getty on tty1 inside the container.
  needsTtyGetty,

  /// `cmode: shell`: the shell should print a prompt; a silent one is stuck
  /// or waits for input.
  shellSilent,

  /// The server has not confirmed the console login yet (no "OK" frame):
  /// the problem is the connection, not the container.
  notConfirmed,
}

/// Ranks causes for a silent container console. [confirmed] says whether
/// the server accepted the console ticket; [settings] is `null` while the
/// container configuration is unknown.
List<QuietConsoleCause> quietConsoleCauses({required bool confirmed, LxcConsoleSettings? settings}) {
  if (!confirmed) return const [QuietConsoleCause.notConfirmed];
  if (settings == null) return const [QuietConsoleCause.loginPromptNeedsEnter];
  return switch (settings.mode) {
    LxcConsoleMode.shell => const [QuietConsoleCause.shellSilent],
    LxcConsoleMode.tty when settings.ttyCount <= 0 => const [QuietConsoleCause.noTty],
    LxcConsoleMode.tty => const [QuietConsoleCause.loginPromptNeedsEnter, QuietConsoleCause.needsTtyGetty],
    LxcConsoleMode.console when !settings.consoleDevice => const [QuietConsoleCause.consoleDeviceOff],
    LxcConsoleMode.console => const [QuietConsoleCause.loginPromptNeedsEnter, QuietConsoleCause.needsConsoleGetty],
  };
}

final _escapeSequence = RegExp(
  // CSI … final byte | OSC … BEL/ST | other escapes (ESC =, ESC 7, ESC ( B …)
  r'\x1b\[[0-?]*[ -/]*[@-~]|\x1b\][^\x07\x1b]*(?:\x07|\x1b\\)|\x1b[ -/]*[0-~]',
);
final _invisible = RegExp(r'[\x00-\x20\x7f]');

/// Whether terminal [output] contains anything a user can see, ignoring
/// escape sequences (cursor moves, modes, colors) and whitespace.
bool hasVisibleText(String output) => output.replaceAll(_escapeSequence, '').replaceAll(_invisible, '').isNotEmpty;
