import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/updates.dart' show platformBridgeProvider;
import '../../ui/context_ext.dart';

/// Biometric / device-credential check. Abstracted for tests.
abstract interface class DeviceAuthenticator {
  Future<bool> isSupported();
  Future<bool> authenticate(String reason);
}

final class LocalDeviceAuthenticator implements DeviceAuthenticator {
  LocalDeviceAuthenticator();

  final _auth = LocalAuthentication();

  @override
  Future<bool> isSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      // Device PIN/pattern is accepted as fallback, so users without
      // enrolled biometrics are never locked out.
      return await _auth.authenticate(localizedReason: reason, persistAcrossBackgrounding: true);
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

final deviceAuthenticatorProvider = Provider<DeviceAuthenticator>((_) => LocalDeviceAuthenticator());

/// `true` while the app is locked.
final appLockProvider = NotifierProvider<AppLockController, bool>(AppLockController.new);

/// Replaced in tests.
@visibleForTesting
DateTime Function() lockClock = DateTime.now;

class AppLockController extends Notifier<bool> {
  DateTime? _backgroundedAt;

  /// Time since the device started, which nobody can set back.
  Future<Duration?>? _uptimeThen;
  bool _authenticating = false;

  @override
  bool build() {
    ref.listen(settingsProvider.select((s) => s.appLock), (_, enabled) {
      if (!enabled) state = false;
    });
    return ref.read(settingsProvider).appLock;
  }

  void backgrounded() {
    if (_authenticating || _backgroundedAt != null) return;
    _backgroundedAt = lockClock();
    _uptimeThen = ref.read(platformBridgeProvider).uptime();
  }

  void resumed() {
    final since = _backgroundedAt;
    _backgroundedAt = null;
    if (since == null || _authenticating) return;
    final settings = ref.read(settingsProvider);
    if (!settings.appLock) return;
    final away = lockClock().difference(since);
    // A clock that was set back proves nothing.
    if (settings.lockAfterSeconds == 0 || away.isNegative || away.inSeconds >= settings.lockAfterSeconds) {
      state = true;
    } else {
      unawaited(_checkUptime(_uptimeThen, settings.lockAfterSeconds));
    }
  }

  Future<void> _checkUptime(Future<Duration?>? before, int limit) async {
    final then = await before;
    final now = await ref.read(platformBridgeProvider).uptime();
    if (then == null || now == null || !ref.mounted) return;
    if (now < then || (now - then).inSeconds >= limit) state = true;
  }

  Future<bool> unlock(String reason) async {
    if (_authenticating) return false;
    _authenticating = true;
    try {
      final ok = await ref.read(deviceAuthenticatorProvider).authenticate(reason);
      if (ok && ref.mounted) state = false;
      return ok;
    } finally {
      _authenticating = false;
      _backgroundedAt = null;
    }
  }
}

/// Covers the whole app while locked and re-locks after backgrounding.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate> with WidgetsBindingObserver {
  /// Covers the content while the app is not in front (app switcher), so
  /// no snapshot shows it; only with the app lock on.
  bool _obscured = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.listenManual(
      settingsProvider.select((s) => s.appLock),
      (_, enabled) => unawaited(ref.read(platformBridgeProvider).setPrivacyScreen(enabled: enabled)),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ctrl = ref.read(appLockProvider.notifier);
    final lockOn = ref.read(settingsProvider).appLock;
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        ctrl.backgrounded();
        if (lockOn && !_obscured) setState(() => _obscured = true);
      case AppLifecycleState.resumed:
        ctrl.resumed();
        if (_obscured) setState(() => _obscured = false);
      case AppLifecycleState.inactive:
        if (lockOn && !_obscured) setState(() => _obscured = true);
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = ref.watch(appLockProvider);
    return Stack(
      children: [
        ExcludeSemantics(
          excluding: locked,
          child: ExcludeFocus(
            excluding: locked,
            child: TickerMode(enabled: !locked, child: widget.child),
          ),
        ),
        if (locked) const Positioned.fill(child: _LockScreen()),
        if (_obscured && !locked) Positioned.fill(child: ColoredBox(color: context.colors.background)),
      ],
    );
  }
}

class _LockScreen extends ConsumerStatefulWidget {
  const _LockScreen();

  @override
  ConsumerState<_LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<_LockScreen> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  Future<void> _unlock() async {
    if (!mounted) return;
    final ok = await ref.read(appLockProvider.notifier).unlock(context.l10n.lockReason);
    if (mounted && !ok) setState(() => _failed = true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    return Material(
      color: c.background,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: context.theme.colorScheme.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(LucideIcons.lockKeyhole, size: 40, color: context.theme.colorScheme.primary),
                ),
                const SizedBox(height: 24),
                Text(l.lockTitle, style: context.text.headlineSmall, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(
                  _failed ? l.lockFailed : l.lockSubtitle,
                  style: context.text.bodyMedium?.copyWith(color: c.textMuted),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                FilledButton.icon(
                  onPressed: _unlock,
                  icon: const Icon(LucideIcons.fingerprint),
                  label: Text(l.lockUnlock),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
