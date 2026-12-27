import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../proxmox/tls.dart';
import 'webdav_address.dart';
import 'webdav_client.dart';
import 'webdav_exception.dart';
import 'webdav_place.dart';

/// Something that may be a cloud, found at the address of a known system.
final class WebDavFind {
  const WebDavFind(this.address, {this.confirmed = false, this.nextcloud = false, this.product});

  /// By the name in the certificate if there is one: behind a reverse proxy
  /// only that leads to the cloud.
  final WebDavAddress address;

  /// Whether it answered as a cloud, with a certificate the phone trusts.
  /// Otherwise it only looks like one, and nothing was asked.
  final bool confirmed;
  final bool nextcloud;

  /// `Nextcloud 31.0.2`, if it said so.
  final String? product;
}

/// Looks for Nextcloud and WebDAV at one address, without a sign-in.
///
/// A certificate the phone does not trust ends it: nothing is sent to such a
/// server, it can at most be suggested as *not confirmed*. The names in the
/// certificate are asked for at the very same address, so a reverse proxy is
/// found, and no name that a server made up leads the app anywhere else.
final class WebDavScout {
  const WebDavScout({this.trustedContext, this.patience = const Duration(seconds: 3)});

  /// Tests bring a certificate authority of their own.
  final SecurityContext? trustedContext;
  final Duration patience;

  /// HTTPS, its usual second port, and WebDAV of Synology.
  static const ports = [443, 8443, synology];
  static const synology = 5006;
  static const _mostNames = 6;

  /// Where a Nextcloud usually is.
  static const _paths = ['', '/nextcloud'];
  static final _cloudy = RegExp('next-?cloud|own-?cloud|cloud|webdav', caseSensitive: false);

  /// `null` if nothing there looks like a cloud. [system] is what the system
  /// at [address] is called. Never throws.
  Future<WebDavFind?> look(String address, int port, {required String system}) async {
    final Set<String> names;
    final bool trusted;
    try {
      (:names, :trusted) = await _greet(address, port);
    } on Object {
      return null;
    }
    var refused = !trusted;
    if (trusted) {
      final (found, _) = await _ask(WebDavAddress(host: address, port: port), null);
      if (found != null) return found;
    }
    for (final name in _candidates(names)) {
      final (found, bad) = await _ask(WebDavAddress(host: name, port: port), address);
      if (found != null) return found;
      // Trusted, and no cloud: it is something else.
      if (!bad) refused = false;
    }
    if (!refused) return null;
    final named = names.where((n) => !n.startsWith('*') && _cloudy.hasMatch(n)).firstOrNull;
    if (named == null && port != synology && !_cloudy.hasMatch(system)) return null;
    return WebDavFind(WebDavAddress(host: named ?? address, port: port));
  }

  /// Names worth asking for, the likeliest first. For a certificate of a
  /// whole domain the two usual ones.
  static List<String> _candidates(Set<String> names) {
    final all = {
      for (final n in names)
        if (!n.startsWith('*')) n,
      for (final n in names)
        if (n.startsWith('*.')) ...['cloud${n.substring(1)}', 'nextcloud${n.substring(1)}'],
    }.toList();
    return [...all.where(_cloudy.hasMatch), ...all.where((n) => !_cloudy.hasMatch(n))].take(_mostNames).toList();
  }

  /// Only the handshake: which names the certificate has, and whether the
  /// phone trusts it for [address] itself.
  Future<({Set<String> names, bool trusted})> _greet(String address, int port) async {
    X509Certificate? shown;
    final raw = await Socket.connect(address, port, timeout: patience);
    try {
      // Destroyed below with the one it is made of.
      // ignore: close_sinks
      final socket = await SecureSocket.secure(
        raw,
        host: address,
        context: trustedContext,
        onBadCertificate: (c) {
          shown = c;
          return false;
        },
      ).timeout(patience);
      shown = socket.peerCertificate;
      return (names: shown == null ? const <String>{} : namesOf(shown!), trusted: true);
    } on TlsException catch (e) {
      if (shown == null || !isCertificateFailure(e)) rethrow;
      return (names: namesOf(shown!), trusted: false);
    } finally {
      raw.destroy();
    }
  }

  /// Asks for [address], at the address [via] if there is one. The second
  /// value tells whether only the certificate was in the way.
  Future<(WebDavFind?, bool)> _ask(WebDavAddress address, String? via) async {
    final client = WebDavClient(
      address: address,
      via: via,
      trustedContext: trustedContext,
      patience: WebDavPatience(connect: patience, silence: patience, finish: patience),
    );
    try {
      return (await _cloudOf(client, address).timeout(patience * 3), false);
    } on WebDavException catch (e) {
      return (null, e.kind == WebDavFailure.certificate);
    } on Object {
      return (null, false);
    } finally {
      client.close();
    }
  }

  static Future<WebDavFind?> _cloudOf(WebDavClient client, WebDavAddress address) async {
    for (final path in _paths) {
      try {
        final status = await WebDavFinder.readStatus(client, path);
        if (status == null) continue;
        return WebDavFind(
          address.withPath(path),
          confirmed: true,
          nextcloud: true,
          product: '${status.product} ${status.version}',
        );
      } on WebDavException catch (e) {
        // Only a Nextcloud says that it is being looked after.
        if (e.kind != WebDavFailure.maintenance) rethrow;
        return WebDavFind(address.withPath(path), confirmed: true, nextcloud: true, product: 'Nextcloud');
      }
    }
    // A demand for a password alone says nothing: half the web has one.
    final options = await client.ask('OPTIONS', '/', signIn: false);
    final speaks = options.headers.value('dav')?.contains(RegExp(r'(^|[\s,])1([\s,]|$)')) ?? false;
    return speaks ? WebDavFind(address, confirmed: true, product: 'WebDAV') : null;
  }

  /// Host names a certificate is for, lower case: those it lists (RFC 5280,
  /// 4.2.1.6), and the one in its subject. What is no name of a host in a
  /// domain is left out, addresses too. In doubt there are none.
  static Set<String> namesOf(X509Certificate certificate) => {
    ...alternativeNames(certificate.der),
    for (final m in RegExp(r'(?:^|[/,]\s*)CN\s*=\s*([^/,]+)').allMatches(certificate.subject))
      m.group(1)!.trim().toLowerCase(),
  }.where(_isDomain).toSet();

  static bool _isDomain(String name) =>
      name.length <= 253 &&
      RegExp(r'^(\*\.)?([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z][a-z0-9-]{0,61}[a-z0-9]$').hasMatch(name);

  /// The DNS names of the extension `subjectAltName`. Whatever does not fit
  /// ends the reading.
  static List<String> alternativeNames(Uint8List der) {
    const id = [0x06, 0x03, 0x55, 0x1d, 0x11];
    final names = <String>[];
    for (var at = 0; at + id.length < der.length; at++) {
      if (!Iterable<int>.generate(id.length).every((i) => der[at + i] == id[i])) continue;
      var p = at + id.length;
      // Whether it is critical.
      if (_element(der, p, der.length) case (0x01, _, final end)?) p = end;
      final outer = _element(der, p, der.length);
      if (outer == null || outer.$1 != 0x04) continue;
      final list = _element(der, outer.$2, outer.$3);
      if (list == null || list.$1 != 0x30) continue;
      for (var i = list.$2; i < list.$3 && names.length < 100;) {
        final entry = _element(der, i, list.$3);
        if (entry == null) break;
        final (tag, start, end) = entry;
        if (tag == 0x82) names.add(String.fromCharCodes(der, start, end).toLowerCase());
        i = end;
      }
      break;
    }
    return names;
  }

  /// Tag, begin and end of the content of the DER element at [at].
  static (int, int, int)? _element(Uint8List der, int at, int limit) {
    if (at + 2 > limit) return null;
    var start = at + 2, length = der[at + 1];
    if (length > 0x80) {
      final bytes = length - 0x80;
      if (bytes > 3 || start + bytes > limit) return null;
      length = 0;
      for (var i = 0; i < bytes; i++) {
        length = length << 8 | der[start + i];
      }
      start += bytes;
    } else if (length == 0x80) {
      return null;
    }
    final end = start + length;
    return end > limit ? null : (der[at], start, end);
  }
}
