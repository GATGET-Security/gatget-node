import '../proxmox/tls.dart';

enum WebDavFailure {
  /// What was typed is no address.
  address,

  /// `http://`, or a server that leads there. The password would be readable.
  notHttps,

  /// The name is unknown or nothing answers at that port.
  notReachable,
  timeout,

  /// Not trusted, or not the pinned one: see [WebDavException.certificate].
  certificate,

  /// Name or password are wrong. Never tried again on its own: Nextcloud
  /// slows down and then locks out whoever guesses.
  authFailed,

  /// The server only knows ways to sign in that this client does not speak.
  authUnsupported,
  forbidden,
  notFound,

  /// Something answers, but it is no WebDAV.
  notWebDav,

  /// To somewhere else: see [WebDavException.location]. Not followed.
  redirected,
  tooManyRequests,
  maintenance,

  /// The state of the file is not the one that was asked for (412).
  precondition,

  /// There is something else in the way, or nothing above (405, 409).
  conflict,
  locked,

  /// No room left, or larger than the server takes.
  quota,

  /// The connection broke. What a change did is unknown.
  lost,

  /// The answer makes no sense or is too large.
  protocol,

  /// Another answer: see [WebDavException.status].
  server,
  cancelled,
}

/// Never carries a name, a password or the address of a file.
final class WebDavException implements Exception {
  const WebDavException(this.kind, {this.status, this.certificate, this.location, this.detail});

  final WebDavFailure kind;
  final int? status;

  /// The certificate that was refused, so that the user can compare it.
  final CertificateInfo? certificate;

  /// Where the server wanted to lead: scheme, host and path only.
  final String? location;

  /// Technical and short.
  final String? detail;

  @override
  String toString() =>
      'WebDavException(${kind.name}${status == null ? '' : ', $status'}${detail == null ? '' : ', $detail'})';
}
