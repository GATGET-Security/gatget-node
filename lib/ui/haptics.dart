import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';

/// Short, subtle vibrations. Off when the user disabled them in settings.
/// The platform also skips them when system haptics are turned off.
abstract final class Haptics {
  static bool _on(WidgetRef ref) => ref.read(settingsProvider).haptics;

  /// Switching tabs, chips, toggles.
  static void selection(WidgetRef ref) {
    if (_on(ref)) HapticFeedback.selectionClick();
  }

  /// Starting an action or confirming a dialog.
  static void tap(WidgetRef ref) {
    if (_on(ref)) HapticFeedback.lightImpact();
  }

  /// A destructive action was confirmed, or a task failed.
  static void heavy(WidgetRef ref) {
    if (_on(ref)) HapticFeedback.mediumImpact();
  }

  /// Same as the methods above, for code that only has a container.
  static void taskFinished(ProviderContainer container, {required bool ok}) {
    if (!container.read(settingsProvider).haptics) return;
    if (ok) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.heavyImpact();
    }
  }
}
