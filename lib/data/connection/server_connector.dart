import '../../core/proxmox/proxmox.dart';
import '../demo/demo_repository.dart';
import '../live/live_repository.dart';
import '../repository.dart';
import '../servers/server_profile.dart';

/// Creates clients and repositories for server profiles. An interface so
/// tests can connect to fakes instead of the network.
abstract interface class ServerConnector {
  Future<CertificateInfo> probeCertificate(ProxmoxEndpoint endpoint);
  ProxmoxClient createClient(ServerProfile profile);
  ProxmoxRepository createRepository(ServerProfile profile, ProxmoxClient? client);
}

final class LiveServerConnector implements ServerConnector {
  const LiveServerConnector({this.probe = const SocketCertificateProbe()});

  final CertificateProbe probe;

  static const userAgent = 'GATGET-Node/0.2';

  PinnedHttpClientFactory _factory(ServerProfile profile, [CertificateObserver? observer]) => PinnedHttpClientFactory(
    host: profile.host,
    pinnedFingerprint: profile.pinnedFingerprint,
    observer: observer,
    userAgent: userAgent,
  );

  @override
  Future<CertificateInfo> probeCertificate(ProxmoxEndpoint endpoint) => probe.probe(endpoint.host, endpoint.port);

  @override
  ProxmoxClient createClient(ServerProfile profile) {
    final observer = CertificateObserver();
    final factory = _factory(profile, observer);
    return ProxmoxClient(
      endpoint: profile.endpoint,
      httpClient: ResettableHttpClient(factory.create),
      pinnedFingerprint: profile.pinnedFingerprint,
      certificateObserver: observer,
    );
  }

  @override
  ProxmoxRepository createRepository(ServerProfile profile, ProxmoxClient? client) {
    if (profile.isDemo || client == null) return DemoProxmoxRepository();
    return LiveProxmoxRepository(
      client: client,
      httpClientFactory: _factory(profile).create,
      newClient: () => createClient(profile),
    );
  }
}
