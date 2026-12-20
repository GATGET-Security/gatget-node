import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Formats a SHA-256 digest like the Proxmox web UI does:
/// `AB:CD:EF:…` (upper case, colon separated).
String formatFingerprint(List<int> digest) =>
    digest.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join(':');

/// Normalizes user/pasted fingerprints for comparison.
String normalizeFingerprint(String fp) {
  final hex = fp.replaceAll(RegExp('[^0-9a-fA-F]'), '').toUpperCase();
  final pairs = <String>[];
  for (var i = 0; i + 1 < hex.length; i += 2) {
    pairs.add(hex.substring(i, i + 2));
  }
  return pairs.join(':');
}

String sha256Fingerprint(List<int> der) => formatFingerprint(sha256.convert(der).bytes);

/// Plain description of a server certificate, decoupled from dart:io so the
/// UI and tests can use it.
final class CertificateInfo {
  const CertificateInfo({
    required this.sha256,
    required this.subject,
    required this.issuer,
    required this.validFrom,
    required this.validUntil,
    this.systemTrusted = false,
  });

  factory CertificateInfo.fromX509(X509Certificate cert, {bool systemTrusted = false}) => CertificateInfo(
    sha256: sha256Fingerprint(cert.der),
    subject: cert.subject,
    issuer: cert.issuer,
    validFrom: cert.startValidity,
    validUntil: cert.endValidity,
    systemTrusted: systemTrusted,
  );

  final String sha256;
  final String subject;
  final String issuer;
  final DateTime validFrom;
  final DateTime validUntil;

  /// True if the platform trust store accepted it (e.g. Let's Encrypt).
  final bool systemTrusted;

  bool get isSelfSigned => subject == issuer;
  bool isExpired(DateTime now) => now.isAfter(validUntil);
}

/// Records the last certificate rejected by a pinning client so the UI can
/// explain *which* certificate was presented.
final class CertificateObserver {
  CertificateInfo? lastRejected;
}

/// Creates `dart:io` [HttpClient]s that trust the system store **plus** one
/// pinned certificate (trust on first use).
///
/// A certificate that fails normal validation is accepted only if its SHA-256
/// fingerprint equals [pinnedFingerprint] and it is served by the expected
/// host. Everything else is rejected – there is deliberately no "accept all"
/// switch anywhere in the app.
final class PinnedHttpClientFactory {
  PinnedHttpClientFactory({
    required this.host,
    required this.pinnedFingerprint,
    CertificateObserver? observer,
    this.connectionTimeout = const Duration(seconds: 10),
    this.userAgent = 'GATGET-Node',
  }) : observer = observer ?? CertificateObserver();

  final String host;
  final String? pinnedFingerprint;
  final CertificateObserver observer;
  final Duration connectionTimeout;
  final String userAgent;

  bool acceptCertificate(X509Certificate cert, String requestHost) {
    final info = CertificateInfo.fromX509(cert);
    final pin = pinnedFingerprint;
    final ok =
        pin != null && normalizeFingerprint(pin) == info.sha256 && requestHost.toLowerCase() == host.toLowerCase();
    if (!ok) observer.lastRejected = info;
    return ok;
  }

  HttpClient create() {
    final client = HttpClient()
      ..connectionTimeout = connectionTimeout
      ..idleTimeout = const Duration(seconds: 15)
      ..userAgent = userAgent
      ..autoUncompress = true;
    client.badCertificateCallback = (cert, requestHost, port) => acceptCertificate(cert, requestHost);
    return client;
  }
}

/// Fetches the certificate a server presents without sending any data, so the
/// user can review it before trusting it.
abstract interface class CertificateProbe {
  Future<CertificateInfo> probe(String host, int port);
}

final class SocketCertificateProbe implements CertificateProbe {
  const SocketCertificateProbe({this.timeout = const Duration(seconds: 10)});

  final Duration timeout;

  @override
  Future<CertificateInfo> probe(String host, int port) async {
    X509Certificate? rejected;
    final socket = await SecureSocket.connect(
      host,
      port,
      timeout: timeout,
      onBadCertificate: (cert) {
        rejected = cert;
        // Complete the handshake so we can close cleanly. Nothing is sent.
        return true;
      },
    );
    try {
      final r = rejected;
      if (r != null) return CertificateInfo.fromX509(r);
      final peer = socket.peerCertificate;
      if (peer == null) {
        throw const TlsException('Server presented no certificate');
      }
      return CertificateInfo.fromX509(peer, systemTrusted: true);
    } finally {
      socket.destroy();
    }
  }
}
