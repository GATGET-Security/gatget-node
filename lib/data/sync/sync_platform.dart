import 'package:flutter/services.dart';

import 'sync_pair.dart';

/// What only Android knows and does: the clock that wakes the app, and what
/// the phone is connected to.
abstract interface class SyncPlatform {
  Future<String> directory();

  /// Only one run at a time in the whole app, whether it is open or was
  /// woken. `false` if there is one.
  Future<bool> acquire();
  Future<void> release();
  Future<({bool unmetered, bool charging})> conditions();

  /// From now on exactly these are due by themselves, as far as Android
  /// allows. Returns whether it can do that at all.
  Future<bool> schedule(List<SyncPair> pairs);
}

final class AndroidSyncPlatform implements SyncPlatform {
  const AndroidSyncPlatform();
  static const _channel = MethodChannel('dev.gatget.node/sync');

  @override
  Future<String> directory() async => (await _channel.invokeMethod<String>('directory'))!;

  @override
  Future<bool> acquire() async => await _channel.invokeMethod<bool>('acquire') ?? false;

  @override
  Future<void> release() => _channel.invokeMethod<void>('release');

  @override
  Future<({bool unmetered, bool charging})> conditions() async {
    try {
      final j = await _channel.invokeMapMethod<String, bool>('conditions');
      return (unmetered: j?['unmetered'] ?? false, charging: j?['charging'] ?? false);
    } on PlatformException {
      return (unmetered: false, charging: false);
    }
  }

  @override
  Future<bool> schedule(List<SyncPair> pairs) async {
    try {
      return await _channel.invokeMethod<bool>('schedule', [
            for (final p in pairs)
              if (p.schedule.every case final every?)
                {
                  'id': p.id,
                  'minutes': every.inMinutes,
                  'unmetered': p.schedule.unmetered,
                  'charging': p.schedule.charging,
                },
          ]) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// The pair the app was woken for.
  Future<String?> job() => _channel.invokeMethod<String>('job');

  /// Android may take the phone to sleep again.
  Future<void> done({required bool again}) => _channel.invokeMethod<void>('done', again);

  /// Told if the time is up before that.
  void onStop(void Function() stop) => _channel.setMethodCallHandler((call) async {
    if (call.method == 'stop') stop();
  });
}

/// Where there is no such thing: the demo and tests.
class NoSyncPlatform implements SyncPlatform {
  NoSyncPlatform();
  bool _busy = false;
  @override
  Future<String> directory() => throw UnsupportedError('directory');
  @override
  Future<bool> acquire() async => !_busy && (_busy = true);
  @override
  Future<void> release() async => _busy = false;
  @override
  Future<({bool unmetered, bool charging})> conditions() async => (unmetered: true, charging: true);
  @override
  Future<bool> schedule(List<SyncPair> pairs) async => true;
}
