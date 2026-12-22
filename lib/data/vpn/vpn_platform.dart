import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// The networks of the device, as far as the connection management needs
/// them. Nothing in it identifies a place.
final class NetworkSnapshot {
  const NetworkSnapshot({
    this.online = true,
    this.near = false,
    this.key = '',
    this.otherVpn = false,
    this.otherVpnCoversApp = false,
  });

  factory NetworkSnapshot.fromMap(Map<Object?, Object?> m) => NetworkSnapshot(
    online: m['online'] as bool? ?? true,
    near: m['near'] as bool? ?? false,
    key: m['key'] as String? ?? '',
    otherVpn: m['otherVpn'] as bool? ?? false,
    otherVpnCoversApp: m['otherVpnCoversApp'] as bool? ?? false,
  );

  final bool online;

  /// Wi-Fi or cable, as opposed to mobile data.
  final bool near;

  /// Changes with every new connection, even to the same Wi-Fi.
  final String key;

  /// Another app's VPN is running. Android allows one at a time.
  final bool otherVpn;

  /// This app goes through that VPN.
  final bool otherVpnCoversApp;

  @override
  bool operator ==(Object other) =>
      other is NetworkSnapshot &&
      other.online == online &&
      other.near == near &&
      other.key == key &&
      other.otherVpn == otherVpn &&
      other.otherVpnCoversApp == otherVpnCoversApp;

  @override
  int get hashCode => Object.hash(online, near, key, otherVpn, otherVpnCoversApp);
}

enum TunnelStart {
  up,

  /// Another VPN is running. It was not touched.
  otherVpn,

  /// Android wants to ask the user first.
  consent,
  config,

  /// The name of the endpoint is unknown.
  dns,
  service;

  static TunnelStart parse(String? s) => values.asNameMap()[s] ?? service;
}

enum VpnConsent {
  granted,
  denied,
  otherVpn,
  unsupported;

  static VpnConsent parse(String? s) => values.asNameMap()[s] ?? unsupported;
}

/// Who answers at the address of a server.
enum ServerAnswer {
  /// The server, proven by its certificate.
  match,

  /// Something else.
  foreign,
  unreachable;

  static ServerAnswer parse(String? s) => values.asNameMap()[s] ?? unreachable;
}

final class TunnelStats {
  const TunnelStats({this.received = 0, this.sent = 0, this.handshake});
  final int received;
  final int sent;

  /// When the other side answered last; `null` if it never did.
  final DateTime? handshake;
}

final class PickedFile {
  const PickedFile(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}

sealed class VpnEvent {
  const VpnEvent();
}

final class NetworkEvent extends VpnEvent {
  const NetworkEvent(this.network);
  final NetworkSnapshot network;
}

/// The tunnel stopped without the app asking for it: another VPN took over,
/// or the user ended it in the settings of Android.
final class TunnelLostEvent extends VpnEvent {
  const TunnelLostEvent();
}

/// Why no file or code was read.
enum VpnInputError { noCamera, denied, unreadable, unsupported }

final class VpnInputException implements Exception {
  const VpnInputException(this.error);
  final VpnInputError error;

  @override
  String toString() => 'VpnInputException(${error.name})';
}

/// The tunnel of the operating system. Android has one implementation; an
/// iOS version would implement the same interface with a packet tunnel
/// extension (docs/adr/0024).
abstract interface class VpnPlatform {
  bool get supported;
  Stream<VpnEvent> get events;
  Future<NetworkSnapshot> network();

  /// Id the running tunnel was started with, if there is one.
  Future<String?> activeTunnel();

  /// Starts the tunnel with [config] (`wg-quick` format, with keys) for
  /// this app only. Another VPN is only replaced with [replaceOther], which
  /// takes the user's explicit decision.
  Future<TunnelStart> up(String id, String config, {bool replaceOther = false});
  Future<void> down();
  Future<TunnelStats?> stats();

  /// Asks who answers at [host] **outside** the running tunnel. Sends no
  /// request, only a TLS handshake.
  Future<ServerAnswer> probeDirect(String host, int port, {String? pin, required Duration timeout});
  Future<VpnConsent> requestConsent({bool replaceOther = false});
  Future<bool> openVpnSettings();

  /// `null` when the user picked nothing.
  Future<PickedFile?> pickFile();
  Future<String?> scanQr({required String prompt});
}

final class AndroidVpnPlatform implements VpnPlatform {
  AndroidVpnPlatform([
    this._methods = const MethodChannel('dev.gatget.node/vpn'),
    this._events = const EventChannel('dev.gatget.node/vpn/events'),
  ]);

  final MethodChannel _methods;
  final EventChannel _events;

  @override
  bool get supported => true;

  @override
  late final Stream<VpnEvent> events = _events
      .receiveBroadcastStream()
      .map((e) {
        final m = e as Map<Object?, Object?>;
        return m['event'] == 'lost' ? const TunnelLostEvent() : NetworkEvent(NetworkSnapshot.fromMap(m));
      })
      .handleError((Object _) {});

  @override
  Future<NetworkSnapshot> network() async =>
      NetworkSnapshot.fromMap(await _methods.invokeMapMethod<Object?, Object?>('network') ?? const {});

  @override
  Future<String?> activeTunnel() => _methods.invokeMethod<String>('active');

  @override
  Future<TunnelStart> up(String id, String config, {bool replaceOther = false}) async => TunnelStart.parse(
    await _methods.invokeMethod<String>('up', {'id': id, 'config': config, 'replaceOther': replaceOther}),
  );

  @override
  Future<void> down() => _methods.invokeMethod<void>('down');

  @override
  Future<TunnelStats?> stats() async {
    final m = await _methods.invokeMapMethod<String, Object?>('stats');
    if (m == null) return null;
    final handshake = m['handshake'] as int? ?? 0;
    return TunnelStats(
      received: m['rx'] as int? ?? 0,
      sent: m['tx'] as int? ?? 0,
      handshake: handshake <= 0 ? null : DateTime.fromMillisecondsSinceEpoch(handshake),
    );
  }

  @override
  Future<ServerAnswer> probeDirect(String host, int port, {String? pin, required Duration timeout}) async =>
      ServerAnswer.parse(
        await _methods.invokeMethod<String>('probeDirect', {
          'host': host,
          'port': port,
          'pin': pin,
          'timeoutMs': timeout.inMilliseconds,
        }),
      );

  @override
  Future<VpnConsent> requestConsent({bool replaceOther = false}) async =>
      VpnConsent.parse(await _methods.invokeMethod<String>('requestConsent', {'replaceOther': replaceOther}));

  @override
  Future<bool> openVpnSettings() async => await _methods.invokeMethod<bool>('openVpnSettings') ?? false;

  @override
  Future<PickedFile?> pickFile() => _input(() async {
    final m = await _methods.invokeMapMethod<String, Object?>('pickFile');
    return m == null ? null : PickedFile(m['name'] as String? ?? '', m['bytes'] as Uint8List? ?? Uint8List(0));
  });

  @override
  Future<String?> scanQr({required String prompt}) =>
      _input(() => _methods.invokeMethod<String>('scanQr', {'prompt': prompt}));

  static Future<T> _input<T>(Future<T> Function() read) async {
    try {
      return await read();
    } on PlatformException catch (e) {
      throw VpnInputException(VpnInputError.values.asNameMap()[e.code] ?? VpnInputError.unsupported);
    }
  }
}

/// Platforms without a tunnel so far, and tests that need none.
final class NoVpnPlatform implements VpnPlatform {
  const NoVpnPlatform();

  @override
  bool get supported => false;
  @override
  Stream<VpnEvent> get events => const Stream.empty();
  @override
  Future<NetworkSnapshot> network() async => const NetworkSnapshot();
  @override
  Future<String?> activeTunnel() async => null;
  @override
  Future<TunnelStart> up(String id, String config, {bool replaceOther = false}) async => TunnelStart.service;
  @override
  Future<void> down() async {}
  @override
  Future<TunnelStats?> stats() async => null;
  @override
  Future<ServerAnswer> probeDirect(String host, int port, {String? pin, required Duration timeout}) async =>
      ServerAnswer.unreachable;
  @override
  Future<VpnConsent> requestConsent({bool replaceOther = false}) async => VpnConsent.unsupported;
  @override
  Future<bool> openVpnSettings() async => false;
  @override
  Future<PickedFile?> pickFile() async => throw const VpnInputException(VpnInputError.unsupported);
  @override
  Future<String?> scanQr({required String prompt}) async => throw const VpnInputException(VpnInputError.unsupported);
}

VpnPlatform createVpnPlatform() => Platform.isAndroid ? AndroidVpnPlatform() : const NoVpnPlatform();
