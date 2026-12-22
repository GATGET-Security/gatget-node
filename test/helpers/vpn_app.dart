import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/remote_access.dart';
import 'package:gatget_node/app/vpn_profiles.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/core/vpn/vpn.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/vpn/vpn_platform.dart';
import 'package:gatget_node/data/vpn/vpn_profile.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fake_vpn.dart';
import 'test_app.dart';

const homeServer = ServerProfile(
  id: 's1',
  name: 'Homeserver',
  host: '192.168.178.10',
  tokenId: 'root@pam!gatget',
  pinnedFingerprint: 'AA',
);
const otherServer = ServerProfile(id: 's2', name: 'Parents', host: '192.168.188.20', tokenId: 'root@pam!gatget');

/// The server answers only when the phone has a way to it.
FakeConnector vpnConnector(FakeVpn phone, {CertificateInfo? certificate}) => FakeConnector(
  certificate: certificate,
  client: ProxmoxClient(
    endpoint: const ProxmoxEndpoint(host: '192.168.178.10'),
    httpClient: MockClient((_) async {
      return switch (await phone.route(homeServer, Duration.zero)) {
        ServerAnswer.match => http.Response('{"data":{}}', 200),
        ServerAnswer.foreign => throw const HandshakeException('CERTIFICATE_VERIFY_FAILED'),
        ServerAnswer.unreachable => throw const SocketException('no route'),
      };
    }),
  ),
);

List<Override> vpnOverrides(FakeVpn phone) => [
  vpnPlatformProvider.overrideWithValue(phone),
  routeProbeProvider.overrideWithValue(phone.route),
  // Measured on the real clock, which stands still here; see remote_access_test.
  remoteAccessTimingProvider.overrideWithValue(const RemoteAccessTiming(otherGone: Duration.zero)),
];

Map<String, String> vpnPrefs({
  String lang = 'en',
  String theme = 'dark',
  List<ServerProfile> servers = const [homeServer, otherServer],
  List<VpnProfile> profiles = const [],
}) => {
  'settings': '{"lang":"$lang","theme":"$theme","refresh":0}',
  'servers': ServerProfile.encodeList(servers),
  'servers.active': servers.first.id,
  if (profiles.isNotEmpty) 'vpn.profiles': jsonEncode([for (final p in profiles) p.toJson()]),
};

/// Stores what the server and the profile need to connect.
Future<void> storeSecrets(ProviderContainer app, {WgKeyed? vpn}) async {
  await app.read(boundSecretsProvider).write(homeServer.secretKey, homeServer.credentialBinding, 'not-a-real-secret');
  if (vpn != null) await app.read(vpnProfileStoreProvider).writeKeys(vpn.$1, vpn.$2.secrets);
}

typedef WgKeyed = (VpnProfile, WgImport);

Future<void> settle(WidgetTester tester, [int seconds = 6]) async {
  for (var i = 0; i < seconds * 4; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}
