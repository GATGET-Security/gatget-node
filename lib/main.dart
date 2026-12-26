import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/diagnostics.dart';
import 'app/licenses.dart';
import 'app/providers.dart';
import 'app/sync_background.dart';
import 'data/storage/stores.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw behind transparent status and navigation bars (Android 15 default).
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  registerNativeLicenses();
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    // Errors are surfaced to the user with an explicit retry instead of
    // silent background retries hammering an unreachable server.
    retry: (_, _) => null,
    overrides: [keyValueStoreProvider.overrideWithValue(PrefsKeyValueStore(prefs))],
  );
  // Uncaught errors also go to the local, sanitized diagnostics log.
  installErrorHooks(container.read(diagnosticsLogProvider));
  runApp(UncontrolledProviderScope(container: container, child: const GatgetApp()));
}

/// Started by Android for a scheduled synchronisation, without a screen.
@pragma('vm:entry-point')
Future<void> syncInBackground() async {
  WidgetsFlutterBinding.ensureInitialized();
  await runScheduledSync(PrefsKeyValueStore(await SharedPreferences.getInstance()));
}
