import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/main.dart' as app;
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'demo_flows.dart';
import 'local_server_flow.dart';

/// Runs on an Android device or emulator (docs/testing.md):
///
///   flutter test integration_test/app_test.dart -d emulator-5554
///
/// It wipes the data of the app. Do not run it on a phone where the app is
/// in use.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> start(WidgetTester tester) async {
    await (await SharedPreferences.getInstance()).clear();
    await const FlutterSecureStorage().deleteAll();
    await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    await app.main();
  }

  demoFlows(start);
  localServerFlow(start);
}
