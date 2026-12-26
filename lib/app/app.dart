import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/settings/app_settings.dart';
import '../features/lock/app_lock.dart';
import '../l10n/generated/app_localizations.dart';
import '../ui/theme.dart';
import 'diagnostics.dart';
import 'file_home.dart';
import 'file_transfers.dart';
import 'network_watch.dart';
import 'sync_clock.dart';
import 'providers.dart';
import 'router.dart';
import 'ui_state.dart';
import 'updates.dart';

class GatgetApp extends ConsumerWidget {
  const GatgetApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final router = ref.watch(routerProvider);
    // Records connection, network and terminal state changes locally.
    ref.watch(diagnosticsRecorderProvider);
    // The optional update check, only when the user turned it on.
    ref.watch(autoUpdateCheckProvider);
    // Without a listener it would not notice that the server was switched.
    ref.listen(fileTransfersProvider, (_, _) {});
    ref.listen(systemInventoryProvider, (_, _) {});
    ref.listen(terminalFullscreenProvider, (_, fullscreen) {
      // Immersive: system bars slide in on a swipe from the edge and hide again.
      SystemChrome.setEnabledSystemUIMode(fullscreen ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
    });
    final lang = settings.languageCode;
    return MaterialApp.router(
      title: 'GATGET Node',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: switch (settings.themeMode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      },
      locale: lang == null ? null : Locale(lang),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.overlayStyle(Theme.of(context).brightness),
        child: AppLockGate(
          child: NetworkWatcher(child: SyncClock(child: child ?? const SizedBox.shrink())),
        ),
      ),
    );
  }
}
