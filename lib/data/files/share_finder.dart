import 'dart:async';
import 'dart:io';

import '../../core/smb/smb.dart';
import '../../core/vpn/ip_network.dart';
import '../../core/webdav/webdav.dart';
import 'file_host.dart';

/// A server of SMB or WebDAV that answered at the address of a known system.
final class FoundShare {
  const FoundShare({
    required this.system,
    required this.kind,
    required this.host,
    required this.port,
    this.path = '',
    this.product = '',
    this.confirmed = true,
  });

  /// What Proxmox calls the system.
  final String system;
  final FileHostKind kind;
  final String host;
  final int port;
  final String path;

  /// `SMB 3.1.1`, `Nextcloud 31.0.2`; empty if it did not say.
  final String product;

  /// Whether it answered as what it is suggested as. Otherwise it only looks
  /// like it, because its certificate has to be looked at first.
  final bool confirmed;

  /// As the user would type it.
  String get address {
    final name = host.contains(':') ? '[$host]' : host;
    final at = port == ShareHost.defaultPorts[kind] ? name : '$name:$port';
    return kind == FileHostKind.webdav ? 'https://$at$path' : at;
  }

  /// What to call the connection. Behind a reverse proxy the name of the
  /// system would be that of the proxy.
  String get name => kind == FileHostKind.webdav && parseIp(host) == null
      ? (product.isEmpty ? host : product.split(' ').first)
      : system;
}

/// Looks at addresses Proxmox reported whether a share can be opened there.
/// Never signs in, and never throws.
abstract interface class ShareFinder {
  /// Whether the server [host] is reached at a private address. Otherwise the
  /// phone is probably somewhere else, and the private addresses behind that
  /// server would belong to strangers here.
  Future<bool> isNear(String host);

  /// What [system] offers at one of its [addresses].
  Future<List<FoundShare>> look(FileHostKind kind, String system, List<String> addresses);
}

final class LiveShareFinder implements ShareFinder {
  const LiveShareFinder({this.patience = const Duration(seconds: 3)});
  final Duration patience;

  /// Containers of a Docker host and the like report many.
  static const _mostAddresses = 3;

  @override
  Future<bool> isNear(String host) async {
    final literal = parseIp(host);
    if (literal != null) return isPrivateIp(literal);
    try {
      final found = await InternetAddress.lookup(host).timeout(patience);
      return found.isNotEmpty && found.every(isPrivateIp);
    } on Object {
      return false;
    }
  }

  /// Private ones only: nobody shares files with SMB on the internet, and no
  /// system may send the app to the server of somebody else.
  static List<String> worthAsking(List<String> addresses) => [
    for (final a in addresses)
      if (parseIp(a) case final ip? when isPrivateIp(ip) && !ip.isLinkLocal && !ip.isLoopback) a,
  ].take(_mostAddresses).toList();

  @override
  Future<List<FoundShare>> look(FileHostKind kind, String system, List<String> addresses) async {
    final all = await Future.wait([
      for (final a in worthAsking(addresses))
        if (kind == FileHostKind.smb) _smb(system, a) else for (final port in WebDavScout.ports) _dav(system, a, port),
    ]);
    final found = all.nonNulls.toList();
    // The same server at its second address is no other one.
    if (kind == FileHostKind.smb) return found.take(1).toList();
    final sure = found.where((f) => f.confirmed);
    final seen = <String>{};
    return [
      for (final f in sure.isEmpty ? found.take(1) : sure)
        if (seen.add('${parseIp(f.host) == null ? f.host : ''}:${f.port}')) f,
    ];
  }

  Future<FoundShare?> _smb(String system, String address) async {
    try {
      final version = await SocketTransport.greet(address, timeout: patience);
      return FoundShare(
        system: system,
        kind: FileHostKind.smb,
        host: address,
        port: ShareHost.defaultPorts[FileHostKind.smb]!,
        product: 'SMB $version',
      );
    } on SmbException {
      // Nothing there, or nothing this app could use.
      return null;
    }
  }

  Future<FoundShare?> _dav(String system, String address, int port) async {
    final f = await WebDavScout(patience: patience).look(address, port, system: system);
    if (f == null) return null;
    return FoundShare(
      system: system,
      kind: FileHostKind.webdav,
      host: f.address.host,
      port: f.address.port,
      path: f.address.path,
      product: f.product ?? '',
      confirmed: f.confirmed,
    );
  }
}
