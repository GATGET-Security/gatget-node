import 'dart:io';
import 'dart:math';

import 'ip_network.dart';
import 'wg_keys.dart';

enum WgError {
  /// Empty, or not a WireGuard configuration at all.
  notAConfig,
  tooLarge,
  syntax,
  privateKey,
  publicKey,
  presharedKey,
  address,
  dns,
  endpoint,
  allowedIps,
  port,
  mtu,
  keepalive,

  /// No peer, or none with an endpoint and networks: nothing to connect to.
  noPeer,
  duplicatePeer,

  /// The peer has the public key of this device: keys were mixed up.
  ownKeyAsPeer,
}

/// Why a configuration cannot be used. Names the field and, where it helps,
/// the line; never a value, which could be a key.
final class WgConfigException implements Exception {
  const WgConfigException(this.error, {this.line});
  final WgError error;
  final int? line;

  @override
  String toString() => 'WgConfigException(${error.name}${line == null ? '' : ', line $line'})';
}

final class WgEndpoint {
  const WgEndpoint(this.host, this.port);

  final String host;
  final int port;

  /// `host:port` or `[IPv6]:port`.
  static WgEndpoint? tryParse(String input) {
    final s = input.trim();
    final m =
        RegExp(r'^\[([0-9A-Fa-f:.]+)\]:(\d{1,5})$').firstMatch(s) ??
        RegExp(r'^([^\s:/?#\[\]@]+):(\d{1,5})$').firstMatch(s);
    if (m == null) return null;
    final host = m[1]!, port = int.parse(m[2]!);
    if (port < 1 || port > 65535) return null;
    if (s.startsWith('[')) return parseIp(host)?.type == InternetAddressType.IPv6 ? WgEndpoint(host, port) : null;
    return parseIp(host) != null || isHostName(host) ? WgEndpoint(host, port) : null;
  }

  static bool isHostName(String s) =>
      s.length <= 253 &&
      s.split('.').every((p) => RegExp(r'^[A-Za-z0-9_]([A-Za-z0-9_-]{0,61}[A-Za-z0-9_])?$').hasMatch(p)) &&
      // 300.1.2.3 is a mistyped address, not a name.
      !RegExp(r'^[\d.]+$').hasMatch(s);

  @override
  String toString() => host.contains(':') ? '[$host]:$port' : '$host:$port';

  @override
  bool operator ==(Object other) => other is WgEndpoint && other.host == host && other.port == port;

  @override
  int get hashCode => Object.hash(host, port);
}

final class WgPeer {
  const WgPeer({
    required this.publicKey,
    this.endpoint,
    this.allowedIps = const [],
    this.keepalive = 0,
    this.hasPresharedKey = false,
  });

  final String publicKey;
  final WgEndpoint? endpoint;

  /// Networks behind this peer, without host bits.
  final List<IpNetwork> allowedIps;

  /// Seconds; 0 is off.
  final int keepalive;
  final bool hasPresharedKey;

  WgPeer copyWith({List<IpNetwork>? allowedIps}) => WgPeer(
    publicKey: publicKey,
    endpoint: endpoint,
    allowedIps: allowedIps ?? this.allowedIps,
    keepalive: keepalive,
    hasPresharedKey: hasPresharedKey,
  );
}

/// The keys of a configuration: kept apart, because they may only be stored
/// in the secure store.
final class WgSecrets {
  const WgSecrets({required this.privateKey, this.preshared = const {}});

  final String privateKey;

  /// Pre-shared keys by the public key of their peer.
  final Map<String, String> preshared;

  @override
  String toString() => 'WgSecrets(<redacted>)';
}

/// A WireGuard configuration **without its secrets**.
final class WgConfig {
  const WgConfig({
    required this.addresses,
    this.dns = const [],
    this.searchDomains = const [],
    this.listenPort,
    this.mtu,
    required this.peers,
  });

  /// Addresses of this device inside the tunnel.
  final List<IpNetwork> addresses;
  final List<InternetAddress> dns;
  final List<String> searchDomains;
  final int? listenPort;
  final int? mtu;
  final List<WgPeer> peers;

  static const maxPeers = 16;
  static const maxNetworks = 128;
  static const maxAddresses = 16;

  Iterable<IpNetwork> get allowedIps => peers.expand((p) => p.allowedIps);

  /// Whether some peer takes the traffic to the whole internet.
  bool get routesInternet => allowedIps.any((n) => n.isInternet);

  /// Whether traffic to [address] goes into the tunnel.
  bool covers(InternetAddress address) => allowedIps.any((n) => n.contains(address));

  /// DNS servers with a private address outside the tunnel: they would be
  /// asked in whatever network the phone is in.
  Iterable<InternetAddress> get strayDns => dns.where((d) => isPrivateIp(d) && !covers(d));

  /// Throws a [WgConfigException] if this cannot work.
  void validate(WgSecrets secrets) {
    Never fail(WgError e) => throw WgConfigException(e);
    final own = WgKeys.publicOf(secrets.privateKey) ?? fail(WgError.privateKey);
    if (addresses.isEmpty || !addresses.every((a) => _usable(a.address))) fail(WgError.address);
    if (!dns.every(_usable)) fail(WgError.dns);
    if (searchDomains.any((d) => !WgEndpoint.isHostName(d))) fail(WgError.dns);
    final port = listenPort, size = mtu;
    if (port != null && (port < 0 || port > 65535)) fail(WgError.port);
    final minMtu = addresses.any((a) => a.isIPv6) ? 1280 : 576;
    if (size != null && (size < minMtu || size > 1500)) fail(WgError.mtu);
    if (peers.isEmpty || peers.length > maxPeers) fail(WgError.noPeer);
    if (allowedIps.length > maxNetworks || max(addresses.length, dns.length) > maxAddresses) fail(WgError.tooLarge);
    if ({for (final p in peers) p.publicKey}.length != peers.length) fail(WgError.duplicatePeer);
    for (final p in peers) {
      if (!WgKeys.isValid(p.publicKey)) fail(WgError.publicKey);
      if (p.publicKey == own) fail(WgError.ownKeyAsPeer);
      if (p.keepalive < 0 || p.keepalive > 65535) fail(WgError.keepalive);
      final psk = secrets.preshared[p.publicKey];
      if (p.hasPresharedKey != (psk != null) || (psk != null && !_isKey(psk))) fail(WgError.presharedKey);
      if (p.allowedIps.any((n) => n != n.network || n.address.isMulticast || (n.address.isLoopback))) {
        fail(WgError.allowedIps);
      }
    }
    if (!peers.any((p) => p.endpoint != null && p.allowedIps.isNotEmpty)) fail(WgError.noPeer);
  }

  static bool _isKey(String s) => WgKeys.isValid(s);

  static bool _usable(InternetAddress a) =>
      !a.isLoopback && !a.isMulticast && a.rawAddress.any((b) => b != 0) && a.rawAddress.any((b) => b != 255);

  /// This without the routes to the internet, so that only the home network
  /// goes through the tunnel.
  ///
  /// If nothing else is left, the network is taken from the address of this
  /// device (`192.168.178.202/24`, as routers like the FRITZ!Box write it)
  /// and from [servers]. If there is no hint at all, `null`: the caller has
  /// to ask, or to leave the configuration as it is.
  WgConfig? homeOnly({Iterable<InternetAddress> servers = const []}) {
    if (!routesInternet) return this;
    final kept = [for (final p in peers) p.copyWith(allowedIps: p.allowedIps.where((n) => !n.isInternet).toList())];
    if (kept.every((p) => p.allowedIps.isEmpty)) {
      final gateway = peers.indexWhere((p) => p.allowedIps.any((n) => n.isInternet));
      final found = <IpNetwork>{
        for (final a in addresses)
          if (!a.isSingleAddress && isPrivateIp(a.address)) a.network,
      };
      for (final s in servers) {
        if (isPrivateIp(s) && !s.isLinkLocal && !found.any((n) => n.contains(s))) {
          found.add(IpNetwork(s, s.type == InternetAddressType.IPv6 ? 64 : 24).network);
        }
      }
      if (found.isEmpty) return null;
      // Home DNS servers stay reachable as well.
      for (final d in dns) {
        if (isPrivateIp(d) && !found.any((n) => n.contains(d))) found.add(IpNetwork(d, d.rawAddress.length * 8));
      }
      kept[gateway] = kept[gateway].copyWith(allowedIps: found.toList());
    }
    return withPeers(kept);
  }

  WgConfig withPeers(List<WgPeer> peers) => WgConfig(
    addresses: addresses,
    dns: dns,
    searchDomains: searchDomains,
    listenPort: listenPort,
    mtu: mtu,
    peers: peers,
  );

  /// The configuration in the format of `wg-quick`, with its keys: only for
  /// the tunnel itself, never to be stored, shown or logged.
  String toWgQuick(WgSecrets secrets) {
    final b = StringBuffer()
      ..writeln('[Interface]')
      ..writeln('PrivateKey = ${secrets.privateKey}')
      ..writeln('Address = ${addresses.join(', ')}');
    if (dns.isNotEmpty || searchDomains.isNotEmpty) {
      b.writeln('DNS = ${[for (final d in dns) d.address, ...searchDomains].join(', ')}');
    }
    if (listenPort != null) b.writeln('ListenPort = $listenPort');
    if (mtu != null) b.writeln('MTU = $mtu');
    for (final p in peers) {
      b
        ..writeln('[Peer]')
        ..writeln('PublicKey = ${p.publicKey}');
      final psk = secrets.preshared[p.publicKey];
      if (psk != null) b.writeln('PresharedKey = $psk');
      if (p.allowedIps.isNotEmpty) b.writeln('AllowedIPs = ${p.allowedIps.join(', ')}');
      if (p.endpoint != null) b.writeln('Endpoint = ${p.endpoint}');
      if (p.keepalive > 0) b.writeln('PersistentKeepalive = ${p.keepalive}');
    }
    return b.toString();
  }

  Map<String, dynamic> toJson() => {
    'addresses': [for (final a in addresses) '$a'],
    if (dns.isNotEmpty) 'dns': [for (final d in dns) d.address],
    if (searchDomains.isNotEmpty) 'search': searchDomains,
    'listenPort': ?listenPort,
    'mtu': ?mtu,
    'peers': [
      for (final p in peers)
        {
          'publicKey': p.publicKey,
          if (p.endpoint != null) 'endpoint': '${p.endpoint}',
          'allowedIps': [for (final n in p.allowedIps) '$n'],
          if (p.keepalive > 0) 'keepalive': p.keepalive,
          if (p.hasPresharedKey) 'psk': true,
        },
    ],
  };

  factory WgConfig.fromJson(Map<String, dynamic> j) {
    List<String> strings(Object? v) => (v as List<dynamic>? ?? const []).cast<String>();
    return WgConfig(
      addresses: [for (final s in strings(j['addresses'])) ?IpNetwork.tryParse(s)],
      dns: [for (final s in strings(j['dns'])) ?parseIp(s)],
      searchDomains: strings(j['search']),
      listenPort: j['listenPort'] as int?,
      mtu: j['mtu'] as int?,
      peers: [
        for (final p in (j['peers'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>())
          WgPeer(
            publicKey: p['publicKey'] as String,
            endpoint: p['endpoint'] == null ? null : WgEndpoint.tryParse(p['endpoint'] as String),
            allowedIps: [for (final s in strings(p['allowedIps'])) ?IpNetwork.tryParse(s)],
            keepalive: p['keepalive'] as int? ?? 0,
            hasPresharedKey: p['psk'] as bool? ?? false,
          ),
      ],
    );
  }
}

/// A configuration that was read from a file or QR code.
final class WgImport {
  const WgImport({required this.config, required this.secrets, this.ignored = const []});

  final WgConfig config;
  final WgSecrets secrets;

  /// Settings that mean nothing here and were left out: commands of
  /// `wg-quick`, routing tables, lists of other apps.
  final List<String> ignored;

  @override
  String toString() => 'WgImport(<redacted>)';
}

const _maxConfigLength = 64 * 1024;

const _ignorable = {
  'preup', 'postup', 'predown', 'postdown', 'table', 'saveconfig', 'fwmark', //
  'includedapplications', 'excludedapplications',
};

/// Reads the format of `wg-quick`. Nothing in it is ever executed.
WgImport parseWgConfig(String text) {
  if (text.length > _maxConfigLength) throw const WgConfigException(WgError.tooLarge);
  final addresses = <IpNetwork>[];
  final dns = <InternetAddress>[];
  final search = <String>[];
  final ignored = <String>{};
  final peers = <WgPeer>[];
  final preshared = <String, String>{};
  String? privateKey;
  int? listenPort, mtu;

  // The peer being read.
  String? publicKey, psk;
  WgEndpoint? endpoint;
  var allowed = <IpNetwork>[];
  var keepalive = 0;
  String? section;
  var line = 0;

  Never fail(WgError e) => throw WgConfigException(e, line: line);
  int number(String v, WgError e) => RegExp(r'^\d{1,5}$').hasMatch(v) ? int.parse(v) : fail(e);
  Iterable<String> list(String v) => v.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty);

  void closePeer() {
    if (section != 'peer') return;
    final key = publicKey ?? fail(WgError.publicKey);
    peers.add(
      WgPeer(
        publicKey: key,
        endpoint: endpoint,
        allowedIps: allowed.toSet().toList(),
        keepalive: keepalive,
        hasPresharedKey: psk != null,
      ),
    );
    if (psk != null) preshared[key] = psk!;
    publicKey = psk = endpoint = null;
    allowed = [];
    keepalive = 0;
  }

  for (final raw in text.replaceFirst('\uFEFF', '').split(RegExp(r'\r\n|\r|\n'))) {
    line++;
    final hash = raw.indexOf('#');
    final s = (hash < 0 ? raw : raw.substring(0, hash)).trim();
    if (s.isEmpty) continue;
    if (s.startsWith('[')) {
      closePeer();
      section = switch (s.toLowerCase()) {
        '[interface]' => 'interface',
        '[peer]' => 'peer',
        _ => fail(section == null ? WgError.notAConfig : WgError.syntax),
      };
      continue;
    }
    if (section == null) fail(WgError.notAConfig);
    final eq = s.indexOf('=');
    if (eq <= 0) fail(WgError.syntax);
    final key = s.substring(0, eq).trim(), name = key.toLowerCase();
    final value = s.substring(eq + 1).trim();
    if (_ignorable.contains(name)) {
      ignored.add(key);
      continue;
    }
    // `DNS =` and the like: an empty setting is no setting.
    if (value.isEmpty) continue;
    switch ((section, name)) {
      case ('interface', 'privatekey'):
        privateKey = WgKeys.isValid(value) ? value : fail(WgError.privateKey);
      case ('interface', 'address'):
        for (final a in list(value)) {
          addresses.add(IpNetwork.tryParse(a) ?? fail(WgError.address));
        }
      case ('interface', 'dns'):
        for (final d in list(value)) {
          final ip = parseIp(d);
          if (ip != null) {
            dns.add(ip);
          } else if (WgEndpoint.isHostName(d)) {
            search.add(d);
          } else {
            fail(WgError.dns);
          }
        }
      case ('interface', 'listenport'):
        listenPort = number(value, WgError.port);
      case ('interface', 'mtu'):
        mtu = number(value, WgError.mtu);
      case ('peer', 'publickey'):
        publicKey = WgKeys.isValid(value) ? value : fail(WgError.publicKey);
      case ('peer', 'presharedkey'):
        psk = WgKeys.isValid(value) ? value : fail(WgError.presharedKey);
      case ('peer', 'endpoint'):
        endpoint = WgEndpoint.tryParse(value) ?? fail(WgError.endpoint);
      case ('peer', 'allowedips'):
        for (final a in list(value)) {
          allowed.add((IpNetwork.tryParse(a) ?? fail(WgError.allowedIps)).network);
        }
      case ('peer', 'persistentkeepalive'):
        keepalive = value.toLowerCase() == 'off' ? 0 : number(value, WgError.keepalive);
      default:
        fail(WgError.syntax);
    }
  }
  if (section == null) throw const WgConfigException(WgError.notAConfig);
  closePeer();
  final import = WgImport(
    config: WgConfig(
      addresses: addresses,
      dns: dns,
      searchDomains: search,
      listenPort: listenPort == 0 ? null : listenPort,
      mtu: mtu == 0 ? null : mtu,
      peers: peers,
    ),
    secrets: WgSecrets(privateKey: privateKey ?? '', preshared: preshared),
    ignored: ignored.toList(),
  );
  import.config.validate(import.secrets);
  return import;
}
