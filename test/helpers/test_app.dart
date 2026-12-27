import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/app.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/share_discovery.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/connection/server_connector.dart';
import 'package:gatget_node/data/demo/demo_repository.dart';
import 'package:gatget_node/data/files/share_finder.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/storage/stores.dart';
import 'package:gatget_node/features/lock/app_lock.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_shares.dart';

/// Connector that never touches the network: every profile gets a fast demo
/// repository. Real-server flows are covered by client tests with mocks.
final class FakeConnector implements ServerConnector {
  FakeConnector({this.certificate, this.client, this.demo});

  final CertificateInfo? certificate;
  final ProxmoxClient? client;

  /// Another demo server than the instant one.
  final DemoProxmoxRepository Function()? demo;
  final repositories = <DemoProxmoxRepository>[];

  @override
  Future<CertificateInfo> probeCertificate(ProxmoxEndpoint endpoint) async {
    if (lostProbes-- > 0) throw const ProxmoxConnectionException('lost');
    return certificate ?? (throw const ProxmoxConnectionException('unreachable'));
  }

  /// How many of the next attempts get no answer.
  int lostProbes = 0;

  @override
  ProxmoxClient createClient(ServerProfile profile) => client ?? (throw StateError('no fake client configured'));

  @override
  ProxmoxRepository createRepository(ServerProfile profile, ProxmoxClient? client) {
    final repo =
        demo?.call() ?? DemoProxmoxRepository(latency: Duration.zero, taskDuration: const Duration(milliseconds: 300));
    repositories.add(repo);
    return repo;
  }
}

final class FakeAuthenticator implements DeviceAuthenticator {
  FakeAuthenticator({this.supported = true, this.succeed = true});

  bool supported;
  bool succeed;
  int prompts = 0;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<bool> authenticate(String reason) async {
    prompts++;
    return succeed;
  }
}

/// Pumps the full app with in-memory stores.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  Map<String, String>? prefs,
  KeyValueStore? store,
  ServerConnector? connector,
  DeviceAuthenticator? authenticator,
  ShareFinder? finder,
  Size size = const Size(412, 915),
  List<Override> overrides = const [],
}) async {
  tester.view
    ..physicalSize = size * 2
    ..devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      keyValueStoreProvider.overrideWithValue(store ?? MemoryKeyValueStore(prefs)),
      secretStoreProvider.overrideWithValue(MemorySecretStore()),
      serverConnectorProvider.overrideWithValue(connector ?? FakeConnector()),
      deviceAuthenticatorProvider.overrideWithValue(authenticator ?? FakeAuthenticator()),
      // Never the addresses of the demo systems for real.
      shareFinderProvider.overrideWithValue(finder ?? FakeShareFinder()),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const GatgetApp()));
  await tester.pump();
  return container;
}

/// Unmounts the app so periodic refresh timers are cancelled before the
/// test ends.
Future<void> unmountApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 1));
}

/// Sends the Android system back gesture, exactly as the engine does.
Future<void> systemBack(WidgetTester tester) async {
  final message = const JSONMethodCodec().encodeMethodCall(const MethodCall('popRoute'));
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage('flutter/navigation', message, (_) {});
  await tester.pump();
}
