import 'dart:async';

import 'package:gatget_node/core/vpn/vpn.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/vpn/vpn_platform.dart';
import 'package:gatget_node/data/vpn/vpn_profile.dart';

/// Who has the address of the server on a network.
enum Behind { server, stranger, nobody }

/// A phone in a simulated world: networks, other VPNs, Android's consent
/// and a home network behind a WireGuard router.
///
/// It behaves like Android where that matters: only one VPN at a time, and
/// asking for the consent throws out another one.
final class FakeVpn implements VpnPlatform {
  final _events = StreamController<VpnEvent>.broadcast();

  NetworkSnapshot _net = const NetworkSnapshot(near: true, key: 'home');
  Behind here = Behind.server;

  /// What answers inside the tunnel.
  Behind home = Behind.server;
  bool wireguardAnswers = true;

  /// The other VPN also leads to the server.
  bool otherLeadsHome = false;
  bool consented = true;
  bool consentAnswer = true;
  bool dnsWorks = true;

  String? tunnel;
  String? config;
  int starts = 0, consentDialogs = 0, probes = 0;

  /// Set when the app disconnected a VPN that is not its own.
  bool displacedOther = false;
  bool settingsOpened = false;
  PickedFile? file;
  String? qr;
  VpnInputError? inputError;

  void _change(NetworkSnapshot net) {
    _net = net;
    _events.add(NetworkEvent(net));
  }

  // --- The world -------------------------------------------------------------

  void goHome({Behind behind = Behind.server, String key = 'home'}) {
    here = behind;
    _change(NetworkSnapshot(near: true, key: key, otherVpn: _net.otherVpn, otherVpnCoversApp: _net.otherVpnCoversApp));
  }

  void goMobile() {
    here = Behind.nobody;
    _change(NetworkSnapshot(key: 'cell', otherVpn: _net.otherVpn, otherVpnCoversApp: _net.otherVpnCoversApp));
  }

  void goForeignWifi({Behind behind = Behind.nobody}) => goHome(behind: behind, key: 'hotel');

  void goOffline() {
    here = Behind.nobody;
    _change(const NetworkSnapshot(online: false));
  }

  /// The user turns on another VPN app.
  void startOther({bool leadsHome = false, bool coversApp = true, bool revokesConsent = false}) {
    otherLeadsHome = leadsHome;
    if (revokesConsent) consented = false;
    final had = tunnel != null;
    tunnel = null;
    if (had) _events.add(const TunnelLostEvent());
    _change(NetworkSnapshot(near: _net.near, key: _net.key, otherVpn: true, otherVpnCoversApp: coversApp));
  }

  void stopOther({bool silent = false}) {
    final net = NetworkSnapshot(near: _net.near, key: _net.key);
    silent ? _net = net : _change(net);
  }

  /// The user disconnects in the settings of Android.
  void stopInSettings() {
    tunnel = null;
    _events.add(const TunnelLostEvent());
    // The app sees other networks without its VPN.
    _change(NetworkSnapshot(near: _net.near, key: '${_net.key}, no VPN'));
  }

  ServerAnswer _answer(Behind b) => switch (b) {
    Behind.server => ServerAnswer.match,
    Behind.stranger => ServerAnswer.foreign,
    Behind.nobody => ServerAnswer.unreachable,
  };

  /// The current route of the app, as `routeProbeProvider`.
  Future<ServerAnswer> route(ServerProfile server, Duration timeout) async {
    probes++;
    if (tunnel != null) return wireguardAnswers ? _answer(home) : ServerAnswer.unreachable;
    if (_net.otherVpn && _net.otherVpnCoversApp) return otherLeadsHome ? ServerAnswer.match : ServerAnswer.unreachable;
    return _answer(here);
  }

  // --- The platform ------------------------------------------------------------

  @override
  bool get supported => true;
  @override
  Stream<VpnEvent> get events => _events.stream;
  @override
  Future<NetworkSnapshot> network() async => _net;
  @override
  Future<String?> activeTunnel() async => tunnel;

  @override
  Future<TunnelStart> up(String id, String config, {bool replaceOther = false}) async {
    parseWgConfig(config); // As strict as the real one.
    if (!dnsWorks) return TunnelStart.dns;
    if (_net.otherVpn && !replaceOther) return TunnelStart.otherVpn;
    if (!consented) return TunnelStart.consent;
    _replace();
    starts++;
    tunnel = id;
    this.config = config;
    return TunnelStart.up;
  }

  void _replace() {
    if (!_net.otherVpn) return;
    displacedOther = true;
    _change(NetworkSnapshot(near: _net.near, key: _net.key));
  }

  @override
  Future<void> down() async => tunnel = null;

  @override
  Future<TunnelStats?> stats() async => tunnel == null
      ? null
      : TunnelStats(received: 2048, sent: 1024, handshake: wireguardAnswers ? DateTime.now() : null);

  @override
  Future<ServerAnswer> probeDirect(String host, int port, {String? pin, required Duration timeout}) async =>
      _answer(here);

  @override
  Future<VpnConsent> requestConsent({bool replaceOther = false}) async {
    if (_net.otherVpn && !replaceOther) return VpnConsent.otherVpn;
    if (!consented) {
      consentDialogs++;
      if (!consentAnswer) return VpnConsent.denied;
      consented = true;
    }
    _replace();
    return VpnConsent.granted;
  }

  @override
  Future<bool> openVpnSettings() async => settingsOpened = true;

  @override
  Future<PickedFile?> pickFile() async => inputError == null ? file : throw VpnInputException(inputError!);

  @override
  Future<String?> scanQr({required String prompt}) async =>
      inputError == null ? qr : throw VpnInputException(inputError!);
}

/// A configuration with keys made for this run.
WgImport sampleConfig({String allowed = '192.168.178.0/24', String endpoint = 'home.example:51820'}) =>
    parseWgConfig(sampleConfigText(allowed: allowed, endpoint: endpoint));

String sampleConfigText({
  String allowed = '192.168.178.0/24',
  String endpoint = 'home.example:51820',
  String address = '192.168.178.202/24',
}) {
  final peer = WgKeys.publicOf(WgKeys.generatePrivate())!;
  return '[Interface]\nPrivateKey = ${WgKeys.generatePrivate()}\nAddress = $address\nDNS = 192.168.178.1\n'
      '[Peer]\nPublicKey = $peer\nPresharedKey = ${WgKeys.generatePreshared()}\nAllowedIPs = $allowed\n'
      'Endpoint = $endpoint\nPersistentKeepalive = 25\n';
}

VpnProfile sampleProfile(WgImport import, {String id = 'vpn1', Set<String> servers = const {'s1'}, bool auto = true}) =>
    VpnProfile(id: id, name: 'Home', config: import.config, serverIds: servers, auto: auto);
