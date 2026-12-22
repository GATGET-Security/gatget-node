import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/data/demo/demo_maintenance.dart';
import 'package:gatget_node/data/demo/demo_repository.dart';

import '../../integration_test/demo_flows.dart';
import '../helpers/test_app.dart';

/// The flows of the emulator run (integration_test/) without Android, on a
/// small screen with large text.
void main() => demoFlows((tester) async {
  tester.platformDispatcher.textScaleFactorTestValue = 1.3;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  // The device has a clipboard of its own.
  Object? clipboard;
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') clipboard = call.arguments;
    return call.method == 'Clipboard.getData' ? clipboard : null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
  await pumpApp(
    tester,
    size: const Size(360, 640),
    overrides: [
      maintenanceBackendProvider.overrideWith(
        (ref) =>
            DemoMaintenanceBackend(ref.watch(repositoryProvider) as DemoProxmoxRepository, jobDuration: Duration.zero),
      ),
    ],
  );
});
