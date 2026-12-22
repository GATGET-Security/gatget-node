import 'package:flutter/services.dart';

import '../updates/release.dart';

/// The few native Android functions the app needs, behind one channel
/// (implemented in `MainActivity.kt`):
///
/// - share a text with the system share sheet (diagnostics export),
/// - read the package facts (app id, versionCode, signing certificates) of
///   the installed app and of a downloaded APK,
/// - hand a verified APK to the system installer.
///
/// On other platforms and in tests the calls fail with
/// [MissingPluginException]; callers fall back (clipboard, no update).
class PlatformBridge {
  const PlatformBridge([this._channel = const MethodChannel('dev.gatget.node/platform')]);

  final MethodChannel _channel;

  /// Opens the share sheet; false when sharing is not available here.
  Future<bool> shareText(String text, {required String subject}) async {
    try {
      return await _channel.invokeMethod<bool>('shareText', {'text': text, 'subject': subject}) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// "Android 14 (SDK 34)"; no device model or other identifiers.
  Future<String?> systemInfo() async {
    try {
      final m = await _channel.invokeMapMethod<String, Object?>('systemInfo');
      return m == null ? null : 'Android ${m['release']} (SDK ${m['sdk']})';
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Time since the device started, deep sleep included; independent of the
  /// clock. `null` where it is not available.
  Future<Duration?> uptime() async {
    try {
      final ms = await _channel.invokeMethod<int>('uptime');
      return ms == null ? null : Duration(milliseconds: ms);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<PackageFacts?> installedPackage() async {
    try {
      final m = await _channel.invokeMapMethod<Object?, Object?>('installedPackage');
      return m == null ? null : PackageFacts.fromMap(m);
    } on MissingPluginException {
      return null;
    }
  }

  /// Facts of the APK at [path], or null when Android cannot parse it.
  Future<PackageFacts?> inspectApk(String path) async {
    final m = await _channel.invokeMapMethod<Object?, Object?>('inspectApk', {'path': path});
    return m == null ? null : PackageFacts.fromMap(m);
  }

  /// Private directory for downloaded updates (inside the app's cache).
  /// Hides the app's content from the recent-apps preview. Android 13+
  /// always does (screenshots stay possible); older versions only while
  /// [enabled], using FLAG_SECURE, which also blocks screenshots.
  Future<void> setPrivacyScreen({required bool enabled}) async {
    try {
      await _channel.invokeMethod<bool>('setPrivacyScreen', {'enabled': enabled});
    } on PlatformException {
      // Not fatal: the app lock still covers the content on return.
    } on MissingPluginException {
      // Tests and platforms without the channel.
    }
  }

  /// Blocks screenshots and recordings while a page with keys is open.
  Future<void> setSecretScreen({required bool enabled}) async {
    try {
      await _channel.invokeMethod<bool>('setSecretScreen', {'enabled': enabled});
    } on PlatformException {
      // The fields are obscured anyway.
    } on MissingPluginException {
      // Tests and platforms without the channel.
    }
  }

  Future<String?> updateDirectory() async {
    try {
      return await _channel.invokeMethod<String>('updateDirectory');
    } on MissingPluginException {
      return null;
    }
  }

  /// Opens the system installer for the APK at [path]. Returns
  /// `needsPermission` when the user first has to allow installs from this
  /// app (the settings page is opened), else `started`.
  Future<String> installApk(String path) async =>
      await _channel.invokeMethod<String>('installApk', {'path': path}) ?? 'failed';
}
