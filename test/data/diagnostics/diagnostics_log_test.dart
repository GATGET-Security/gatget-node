import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/data/diagnostics/diagnostics_log.dart';
import 'package:gatget_node/data/storage/stores.dart';

void main() {
  late MemoryKeyValueStore store;
  var now = DateTime.utc(2026, 12, 1, 10);
  DiagnosticsLog newLog({int capacity = 300}) => DiagnosticsLog(store, capacity: capacity, clock: () => now);

  setUp(() {
    store = MemoryKeyValueStore();
    now = DateTime.utc(2026, 12, 1, 10);
  });

  test('sanitizes, persists and reloads events', () {
    final log = newLog()
      ..info('session', 'connecting to pve.example.invalid')
      ..warning('network', 'network lost (offline)');
    expect(log.events.first.message, 'connecting to <host>');
    final reloaded = newLog();
    expect(reloaded.events.map((e) => e.message), ['connecting to <host>', 'network lost (offline)']);
    expect(reloaded.events.last.level, DiagLevel.warning);
  });

  test('folds repeats and keeps only the newest entries', () {
    final log = newLog(capacity: 3);
    for (var i = 0; i < 3; i++) {
      log.info('net', 'same');
    }
    expect(log.events, hasLength(1));
    expect(log.events.single.repeat, 3);
    expect(log.events.single.format(), contains('(×3)'));
    for (var i = 0; i < 5; i++) {
      log.info('net', 'event $i');
    }
    expect(log.events.map((e) => e.message), ['event 2', 'event 3', 'event 4']);
  });

  test('logs the error type and app stack frames, never the message', () {
    final log = newLog()..knownNames = () => ['fileserver'];
    log.error(
      'terminal',
      StateError('fileserver closed'),
      StackTrace.fromString(
        '#0 x (package:gatget_node/features/terminal/terminal_sessions.dart:42:7)\n'
        '#1 y (dart:async/zone.dart:1:1)',
      ),
    );
    final message = log.events.single.message;
    expect(message, startsWith('StateError at '));
    expect(message, isNot(contains('closed')), reason: 'error messages are never logged');
    expect(message, contains('features/terminal/terminal_sessions.dart:42'));
    expect(message, isNot(contains('zone.dart')));
  });

  test('a failing name source does not break logging', () {
    final log = newLog()..knownNames = () => throw StateError('not ready');
    log.info('app', 'started');
    expect(log.events.single.message, 'started');
  });

  test('exports a sanitized report and clears it', () {
    final log = newLog()..info('session', 'connected to server');
    final report = log.export({'App': '0.2.1 (512345)', 'Server': 'pve.example.invalid'});
    expect(report, contains('App: 0.2.1 (512345)'));
    expect(report, contains('Server: <host>'));
    expect(report, contains('2026-12-01 10:00:00 Z INFO    [session] connected to server'));
    log.clear();
    expect(log.events, isEmpty);
    expect(newLog().events, isEmpty);
  });

  test('ignores a corrupt stored log', () async {
    await store.setString(DiagnosticsLog.storageKey, 'not json');
    expect(newLog().events, isEmpty);
  });
}
