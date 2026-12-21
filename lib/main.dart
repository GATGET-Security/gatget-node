import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'data/storage/stores.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw behind transparent status and navigation bars (Android 15 default).
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      // Errors are surfaced to the user with an explicit retry instead of
      // silent background retries hammering an unreachable server.
      retry: (_, _) => null,
      overrides: [keyValueStoreProvider.overrideWithValue(PrefsKeyValueStore(prefs))],
      child: const GatgetApp(),
    ),
  );
}
