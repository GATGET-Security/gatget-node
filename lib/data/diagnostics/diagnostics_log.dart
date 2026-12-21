import 'dart:async';
import 'dart:convert';

import '../storage/stores.dart';
import 'error_summary.dart';
import 'sanitizer.dart';

enum DiagLevel { info, warning, error }

/// One entry of the local diagnostics log. Its text is sanitized before it
/// is stored.
final class DiagnosticEvent {
  const DiagnosticEvent({
    required this.time,
    required this.level,
    required this.category,
    required this.message,
    this.repeat = 1,
  });

  factory DiagnosticEvent.fromJson(Map<String, dynamic> j) => DiagnosticEvent(
    time: DateTime.fromMillisecondsSinceEpoch(j['t'] as int? ?? 0, isUtc: true),
    level: DiagLevel.values.asNameMap()[j['l']] ?? DiagLevel.info,
    category: j['c'] as String? ?? 'app',
    message: j['m'] as String? ?? '',
    repeat: j['r'] as int? ?? 1,
  );

  final DateTime time;
  final DiagLevel level;
  final String category;
  final String message;

  /// How often the same message arrived in a row.
  final int repeat;

  Map<String, dynamic> toJson() => {
    't': time.toUtc().millisecondsSinceEpoch,
    'l': level.name,
    'c': category,
    'm': message,
    if (repeat > 1) 'r': repeat,
  };

  DiagnosticEvent again(DateTime at) =>
      DiagnosticEvent(time: at, level: level, category: category, message: message, repeat: repeat + 1);

  String format() {
    final stamp = time.toUtc().toIso8601String().substring(0, 19).replaceFirst('T', ' ');
    final times = repeat > 1 ? ' (×$repeat)' : '';
    return '$stamp Z ${level.name.toUpperCase().padRight(7)} [$category] $message$times';
  }
}

/// Local, size-limited log of app events and errors for troubleshooting.
///
/// - Stays on the device. Nothing is sent anywhere; the user can copy or
///   share an export explicitly.
/// - Only events and structured error data are logged: never error
///   messages, terminal input or output, or credentials. Every message
///   additionally goes through [sanitize].
/// - Keeps the newest [capacity] entries in the key-value store.
class DiagnosticsLog {
  DiagnosticsLog(this._store, {this.capacity = 300, DateTime Function()? clock}) : _clock = clock ?? DateTime.now {
    _events.addAll(_load());
  }

  static const storageKey = 'diagnostics.log';

  final KeyValueStore _store;
  final int capacity;
  final DateTime Function() _clock;
  final _events = <DiagnosticEvent>[];
  final _changes = StreamController<void>.broadcast(sync: true);

  /// Names the app knows (servers, nodes, guests, SSH hosts); replaced by
  /// `<name>` in every message, so single-label host names are hidden too.
  Iterable<String> Function() knownNames = () => const [];

  List<DiagnosticEvent> get events => List.unmodifiable(_events);

  /// Fires after every change.
  Stream<void> get changes => _changes.stream;

  List<DiagnosticEvent> _load() {
    final raw = _store.getString(storageKey);
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [for (final e in list) DiagnosticEvent.fromJson(e as Map<String, dynamic>)];
    } on Object {
      return const [];
    }
  }

  void info(String category, String message) => add(DiagLevel.info, category, message);
  void warning(String category, String message) => add(DiagLevel.warning, category, message);

  /// Logs [error] as structured, allowlisted data ([describeError]: type,
  /// status code, OS error number, failure kind – never its message), plus
  /// up to five stack frames of the app's own code (file and line only).
  void error(String category, Object error, [StackTrace? stack]) {
    final frames = stack == null ? const <String>[] : appFrames(stack);
    final where = frames.isEmpty ? '' : ' at ${frames.join(' < ')}';
    add(DiagLevel.error, category, '${describeError(error)}$where');
  }

  void add(DiagLevel level, String category, String message) {
    final clean = sanitize(message, knownNames: _safeNames());
    final now = _clock();
    final last = _events.lastOrNull;
    if (last != null && last.message == clean && last.category == category && last.level == level) {
      _events[_events.length - 1] = last.again(now);
    } else {
      _events.add(DiagnosticEvent(time: now, level: level, category: category, message: clean));
      if (_events.length > capacity) _events.removeRange(0, _events.length - capacity);
    }
    _persist();
  }

  Iterable<String> _safeNames() {
    try {
      return knownNames();
    } on Object {
      return const [];
    }
  }

  void clear() {
    _events.clear();
    unawaited(_store.remove(storageKey));
    _changes.add(null);
  }

  void _persist() {
    unawaited(_store.setString(storageKey, jsonEncode([for (final e in _events) e.toJson()])));
    _changes.add(null);
  }

  /// Plain-text report: [header] lines (app version, platform …), then the
  /// events, oldest first. Already sanitized.
  String export(Map<String, String> header) {
    final b = StringBuffer()
      ..writeln('GATGET Node diagnostics')
      ..writeln('Local log, sanitized: no credentials, addresses, host names or terminal content.');
    header.forEach((k, v) => b.writeln('$k: ${sanitize(v, knownNames: _safeNames())}'));
    b
      ..writeln('Events: ${_events.length}')
      ..writeln();
    for (final e in _events) {
      b.writeln(e.format());
    }
    return b.toString();
  }
}

/// `features/terminal/terminal_page.dart:123` for the app's own frames.
List<String> appFrames(StackTrace stack, {int max = 5}) {
  final pattern = RegExp(r'package:gatget_node/([\w/]+\.dart):(\d+)');
  return [for (final m in pattern.allMatches(stack.toString()).take(max)) '${m[1]}:${m[2]}'];
}
