import '../../core/proxmox/tls.dart';
import 'file_host.dart';
import 'share_exception.dart';

/// The way to a share, one step after the other. Each kind takes some of them.
enum ShareStep { name, port, safe, certificate, service, signIn, files }

/// How far the way to a share leads. Steps that are neither in [done] nor
/// [failed] were not tried.
final class ShareDiagnosis {
  const ShareDiagnosis(this.steps, {this.done = const {}, this.failed, this.failure, this.link});
  final List<ShareStep> steps;
  final Set<ShareStep> done;
  final ShareStep? failed;
  final ShareFailure? failure;

  /// How a server of SMB talks to the app, once that is agreed.
  final SmbLink? link;

  bool get isOver => failed != null || done.length == steps.length;

  ShareDiagnosis passed(ShareStep step, {SmbLink? link}) =>
      ShareDiagnosis(steps, done: {...done, step}, link: link ?? this.link);
  ShareDiagnosis stoppedAt(ShareStep step, ShareFailure failure) =>
      ShareDiagnosis(steps, done: done, failed: step, failure: failure, link: link);
}

/// [dialect] such as "SMB 3.1.1".
typedef SmbLink = ({String dialect, bool encrypted, bool signed});

/// What answers at an address the user typed.
final class DavSite {
  const DavSite({
    required this.host,
    required this.port,
    required this.path,
    this.nextcloud = false,
    this.untrusted,
    this.pinned,
  });
  final String host;
  final int port;

  /// Where the files begin; for a Nextcloud, where it is installed or an
  /// address in it. [ShareSetup.settle] makes the final one of it.
  final String path;
  final bool nextcloud;

  /// Nobody vouches for this certificate: nothing else was asked before the
  /// user has looked at it.
  final CertificateInfo? untrusted;

  /// The certificate the user confirmed for this.
  final String? pinned;
}

/// A sign-in the user finishes in the browser.
abstract interface class BrowserSignIn {
  /// On the server itself, over HTTPS.
  Uri get page;

  /// Name and app password. Throws [ShareException] if it took too long.
  Future<({String user, String password})> get done;
  void cancel();
}

/// What setting up a share needs besides opening it. Throws only
/// [ShareException].
abstract interface class ShareSetup {
  /// Looks what is at [address], without any sign-in. [certificate] is one
  /// the user confirmed.
  Future<DavSite> find(Uri address, {String? certificate});
  Future<BrowserSignIn> signIn(DavSite site);

  /// Signs in and fills in what only the server knows, such as where the
  /// files of the user begin.
  Future<ShareHost> settle(ShareHost host, String password);

  /// Takes back on the server the password it made for this app.
  Future<void> revoke(ShareHost host, String password);
  Stream<ShareDiagnosis> diagnose(ShareHost host, String password);
}

/// `null` if that is no address of a server the app would talk to.
/// `cloud.example`, `https://cloud.example/files/`; never `http://`.
Uri? parseDavAddress(String typed) {
  final text = typed.trim();
  final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) return null;
  if (uri.hasQuery || uri.hasFragment || uri.host.contains(RegExp(r'[\s%]'))) return null;
  return uri;
}

/// `nas`, `smb://nas/media`, `\\nas\media\films`: who is meant, and which
/// share was named with it. `null` if it is none of these.
({String host, int? port, String? share})? parseSmbAddress(String typed) {
  var text = typed.trim().replaceAll(r'\', '/');
  text = text.replaceFirst(RegExp(r'^(smb:)?//', caseSensitive: false), '');
  if (text.contains('://') || text.contains('@')) return null;
  // An IPv6 address without brackets has no port.
  final v6 =
      RegExp(r'^[0-9a-fA-F:.]+$').hasMatch(text.split('/').first) && ':'.allMatches(text.split('/').first).length > 1;
  final parts = text.split('/').where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return null;
  final uri = Uri.tryParse(v6 ? 'smb://[${parts.first}]' : 'smb://${parts.first}');
  if (uri == null || uri.host.isEmpty || uri.host.contains(RegExp(r'[\s%]'))) return null;
  final port = uri.hasPort ? uri.port : null;
  if (port != null && (port < 1 || port > 65535)) return null;
  return (host: uri.host, port: port, share: parts.length > 1 ? parts[1] : null);
}
