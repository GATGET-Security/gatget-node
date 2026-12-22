import 'tls.dart';

/// Base type for everything the Proxmox client throws. The UI maps each
/// subtype to a localized, actionable message.
sealed class ProxmoxException implements Exception {
  const ProxmoxException(this.message);

  /// Technical detail for logs and "details" sections. Never shown as the
  /// primary user-facing message.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Host unreachable, DNS failure, timeout, connection reset …
final class ProxmoxConnectionException extends ProxmoxException {
  const ProxmoxConnectionException(super.message, {this.isTimeout = false});
  final bool isTimeout;
}

/// The TLS certificate is not trusted: either never seen before (self-signed
/// homelab default) or – more alarming – different from the pinned one.
final class ProxmoxCertificateException extends ProxmoxException {
  const ProxmoxCertificateException(super.message, {this.presented, this.pinnedFingerprint});

  /// Certificate the server presented, if it could be captured.
  final CertificateInfo? presented;

  /// Fingerprint the user trusted earlier, if any.
  final String? pinnedFingerprint;

  /// True if a pin exists and the server presented something else.
  bool get isMismatch => pinnedFingerprint != null && presented != null && presented!.sha256 != pinnedFingerprint;
}

/// 401: wrong credentials, revoked token or expired ticket.
final class ProxmoxAuthException extends ProxmoxException {
  const ProxmoxAuthException(super.message);
}

/// 403: authenticated but missing privileges for this call.
final class ProxmoxPermissionException extends ProxmoxException {
  const ProxmoxPermissionException(super.message);
}

/// Any other API error (4xx/5xx) with the server's reason text.
final class ProxmoxApiException extends ProxmoxException {
  const ProxmoxApiException(super.message, {required this.statusCode, this.fieldErrors = const {}});

  final int statusCode;

  /// Parameter validation errors (`errors` object in PVE responses).
  final Map<String, String> fieldErrors;
}

/// Response could not be understood (not JSON, missing `data`, …).
final class ProxmoxProtocolException extends ProxmoxException {
  const ProxmoxProtocolException(super.message);
}

extension UnknownOutcome on Object {
  /// Whether a failed request can have been carried out all the same: it
  /// must not be reported as "failed", nor sent again. 595–599 come from
  /// pveproxy when another cluster node did not answer, 502 and 504 from a
  /// proxy in front.
  bool get mayHaveArrived => switch (this) {
    ProxmoxConnectionException() || ProxmoxProtocolException() => true,
    ProxmoxApiException(:final statusCode) => const {502, 504, 595, 596, 597, 598, 599}.contains(statusCode),
    _ => false,
  };
}
