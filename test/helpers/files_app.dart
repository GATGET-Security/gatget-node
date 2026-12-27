import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/container_files.dart';
import 'package:gatget_node/app/file_connections.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/data/files/share_finder.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/demo/demo_maintenance.dart';
import 'package:gatget_node/data/demo/demo_repository.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../widget/backup_flows_test.dart' show settle;
import 'access_backend.dart';
import 'test_app.dart';

const homeServer = ServerProfile(id: 'home', name: 'home', host: 'home.invalid');

/// Says what a test wants to hear about whether a host is a system.
final class ProvingBackend extends FaultyBackend {
  ProvingBackend(super.inner);
  Object? error;
  Future<void>? gate;
  int checksOfHosts = 0;

  @override
  Future<void> verifyHost(MaintenanceTarget target, SshHost host, {SshPrompter? prompter}) async {
    checksOfHosts++;
    await gate;
    if (error case final e?) throw e;
  }
}

/// A server of the user instead of the demo.
Future<({ProviderContainer app, ProvingBackend backend})> realFilesApp(
  WidgetTester tester, {
  List<SshHost> hosts = const [],
  Duration latency = Duration.zero,
  String settings = '{"lang":"en","refresh":0}',
  Map<String, String> prefs = const {},
  Size size = const Size(412, 915),
  // Instead of the simulated files for every host.
  List<Override>? connections,
  ShareFinder? finder,
}) async {
  final backend = ProvingBackend(DemoMaintenanceBackend(DemoProxmoxRepository(latency: Duration.zero)));
  final app = await pumpApp(
    tester,
    size: size,
    finder: finder,
    connector: FakeConnector(
      client: ProxmoxClient(
        endpoint: homeServer.endpoint,
        httpClient: MockClient((_) async => http.Response('{"data":{"version":"9.1.2","release":"9.1"}}', 200)),
      ),
    ),
    prefs: {'settings': settings, 'ssh.hosts': SshHost.encodeList(hosts), ...prefs},
    overrides: [
      maintenanceBackendProvider.overrideWithValue(backend),
      if (connections != null)
        ...connections
      else
        fileConnectionsProvider.overrideWith((ref) {
          ref.watch(activeServerProvider.select((s) => s?.id));
          final files = DemoFiles(latency: latency, bytesPerSecond: 0);
          final all = FileConnections((_, _) async => files, (id) => ref.read(fileHostsProvider).byId(id));
          ref.onDispose(all.dispose);
          return all;
        }),
    ],
  );
  await app.read(serversProvider.notifier).save(homeServer);
  await app.read(boundSecretsProvider).write(homeServer.secretKey, homeServer.credentialBinding, 'not-a-real-token');
  await app.read(sessionProvider.notifier).reconnect();
  await settle(tester);
  return (app: app, backend: backend);
}
