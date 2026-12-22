import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Runs commands over a root shell that Proxmox itself opened in a terminal
/// (`termproxy` for `root@pam`), without typing blindly:
///
/// 1. [probe] prints a random word. Only a shell answers with that word on
///    a line of its own; the echo of the typed line never does. Until the
///    answer arrives nothing else is sent, and the probe has no effect.
/// 2. [loader] replaces the interactive shell (`exec`) with a small program
///    that switches echo and line editing off and reports for duty.
/// 3. From then on no interactive shell is involved. Each command travels
///    with its length and SHA-256; an incomplete or altered one is not run.
///    Every line of the answer carries the random word and its number, so
///    messages other programs write to the terminal are told apart, and an
///    answer with a missing line is an error instead of a shorter answer.
///
/// Commands run in a session of their own, without this terminal and without
/// the random word: `pct exec` would otherwise hand both to the container,
/// and whatever runs there could type into the root shell of the node.
///
/// A connection that ends takes the program with it, never a detached
/// update job. Quoting: both lines contain no single quote besides the
/// outer ones, no `!` and no backslash before a quote, so every common
/// login shell reads them the same way.
final class ConsoleProtocol {
  ConsoleProtocol(this.word) {
    if (!RegExp(r'^[0-9a-f]{16}$').hasMatch(word)) throw ArgumentError.value(word, 'word');
  }

  /// Random, new for every connection.
  final String word;

  /// Typed as one line. The word is split, so its echo cannot be mistaken
  /// for the answer.
  String get probe => " printf '\\n%s%s\\n' '${word.substring(0, 8)}' '${word.substring(8)}'\r";

  bool answersProbe(String line) => plain(line) == word;

  static const _program =
      r'w=$W; unset W; stty raw -echo || exit 1; exec 3>&1; printf "\n%s r\n" "$w"; '
      r'while read -r n s; do [ "${n:-0}" -gt 0 ] 2>/dev/null || exit 0; '
      r'p=$(head -c "$n"); '
      r'if [ "$(printf %s "$p" | sha256sum | cut -d" " -f1)" = "$s" ]; then '
      r'c=$(printf %s "$p" | base64 -d | head -n 1); '
      r'e=$({ { printf %s "$p" | base64 -d | tail -n +2 | setsid -w /bin/sh -c "$c" 3>&- 4>&-; printf "\n%s" "$?"; } 2>&4 '
      r'| { base64; echo .; } | cat -n | while IFS= read -r l; do printf "%s o %s\n" "$w" "$l"; done >&3; } 4>&1 | tail -c 6000 | base64 | tr -d "\n"); '
      r'printf "%s e %s\n%s z\n" "$w" "$e" "$w" >&3; '
      r'else printf "%s x\n" "$w" >&3; exit 1; fi; done';

  /// Typed as one line after the probe was answered.
  String get loader => ' exec env W=$word /bin/sh -c \'$_program\'\r';

  bool isReady(String line) => plain(line) == '$word r';

  /// One command with its standard input. [command] must be a constant, or
  /// built from checked values only – like a command for SSH.
  String request(String command, String input) {
    if (command.contains('\n')) throw ArgumentError.value(command, 'command');
    final body = base64.encode(utf8.encode('$command\n$input'));
    return '${body.length} ${sha256.convert(ascii.encode(body))}\n$body';
  }

  static const end = '0 0\n';

  /// Removes what an interactive shell adds around output.
  static String plain(String line) =>
      line.replaceAll(RegExp(r'\x1b\[[0-9;?]*[ -/]*[@-~]'), '').replaceAll('\r', '').trim();
}

/// Collects the answer of one [ConsoleProtocol.request], line by line.
final class ConsoleAnswer {
  ConsoleAnswer(this.protocol);
  final ConsoleProtocol protocol;

  final _out = StringBuffer();
  String? _err;
  bool _complete = false;

  /// Lines of output so far, and whether its end marker arrived.
  int _lines = 0;
  bool _ended = false;
  bool _short = false;
  static final _numbered = RegExp(r'^\s*(\d+)\s(.*)$');
  static final _base64 = RegExp(r'^[A-Za-z0-9+/]*={0,2}$');

  bool get isComplete => _complete;
  int get length => _out.length;

  /// Throws a [FormatException] when the request arrived damaged (it was
  /// not run) or the answer is damaged.
  void add(String line) {
    final l = line.endsWith('\r') ? line.substring(0, line.length - 1) : line;
    // Only our program knows the word. What stands before it was written by
    // another one that did not finish its line; lines without the word are
    // e.g. broadcast messages of the system.
    final at = l.indexOf('${protocol.word} ');
    if (at < 0) return;
    final rest = l.substring(at + protocol.word.length + 1);
    if (rest == 'x') throw const ConsoleRequestDamaged();
    if (rest == 'z') {
      if (!_ended || _err == null) throw _damaged;
      _complete = true;
      return;
    }
    final data = rest.length > 2 ? rest.substring(2) : '';
    if (rest.startsWith('o ')) {
      final line = _numbered.firstMatch(data);
      if (line == null || int.parse(line[1]!) != ++_lines || _ended) throw _damaged;
      if (line[2] == '.') {
        _ended = true;
        return;
      }
      // `base64` fills every line but the last.
      if (_short || !_base64.hasMatch(line[2]!) || line[2]!.length > _width) throw _damaged;
      _short = line[2]!.length < _width;
      _out.write(line[2]);
    } else if (rest.startsWith('e')) {
      if (!_base64.hasMatch(data)) throw _damaged;
      _err = data;
    } else {
      throw _damaged;
    }
  }

  static const _width = 76;
  static const _damaged = FormatException('damaged console answer');

  ({String stdout, String stderr, int? exitCode}) get result {
    final text = utf8.decode(base64.decode(_out.toString()), allowMalformed: true);
    final cut = text.lastIndexOf('\n');
    final exitCode = cut < 0 ? null : int.tryParse(text.substring(cut + 1));
    if (exitCode == null) throw _damaged;
    return (
      stdout: text.substring(0, cut),
      stderr: utf8.decode(base64.decode(_err ?? ''), allowMalformed: true),
      exitCode: exitCode,
    );
  }
}

/// The request did not arrive as sent and was therefore not run.
final class ConsoleRequestDamaged extends FormatException {
  const ConsoleRequestDamaged() : super('console request damaged');
}
