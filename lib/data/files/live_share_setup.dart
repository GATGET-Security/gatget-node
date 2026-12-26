import 'dart:io' show SecurityContext;

import '../../core/webdav/webdav.dart';
import 'file_host.dart';
import 'share_exception.dart';
import 'share_setup.dart';
import 'smb_fs.dart';
import 'webdav_fs.dart';

/// Sets up shares on real servers.
final class LiveShareSetup implements ShareSetup {
  const LiveShareSetup({this.trustedContext, this.finder = const WebDavFinder()});

  /// Tests bring a certificate authority of their own.
  final SecurityContext? trustedContext;
  final WebDavFinder finder;

  static Never _fail(WebDavException e) =>
      throw ShareException(shareFailureOf(e), e.location ?? e.status?.toString() ?? e.detail);

  @override
  Future<DavSite> find(Uri address, {String? certificate}) async {
    try {
      final place = await WebDavSetup.find('$address', certificate: certificate, finder: finder);
      return DavSite(
        host: place.address.host,
        port: place.address.port,
        // Where Nextcloud is installed, and the directory that was meant with
        // the address: the one its own short address for WebDAV leads to.
        path: place.nextcloud && place.inside.isNotEmpty
            ? '${place.address.path}/$_script/webdav${WebDavAddress.encodePath(place.inside)}'
            : place.address.path,
        nextcloud: place.nextcloud,
        pinned: certificate != null && place.certificate?.sha256 == certificate ? certificate : null,
      );
    } on WebDavException catch (e) {
      final cert = e.certificate;
      if (e.kind != WebDavFailure.certificate || cert == null) _fail(e);
      return DavSite(host: address.host, port: address.port, path: address.path, untrusted: cert);
    }
  }

  static const _script = 'remote.php';

  /// Where Nextcloud is installed, and the directory below the files of the
  /// user [path] is about.
  static (String base, List<String> inside) _cloud(String path) {
    final names = WebDavAddress.decodePath(path);
    final at = names.indexOf(_script);
    if (at < 0) return (WebDavAddress.encodePath(names), const []);
    return (
      WebDavAddress.encodePath(names.sublist(0, at)),
      switch (names.sublist(at + 1)) {
        ['dav', 'files', _, ...final inside] || ['webdav', ...final inside] => inside,
        _ => const [],
      },
    );
  }

  @override
  Future<BrowserSignIn> signIn(DavSite site) async {
    try {
      final (base, _) = _cloud(site.path);
      return _BrowserSignIn(
        await NextcloudLogin.start(
          WebDavAddress(host: site.host, port: site.port, path: base),
          pin: site.pinned,
          trustedContext: trustedContext,
        ),
      );
    } on WebDavException catch (e) {
      _fail(e);
    }
  }

  @override
  Future<ShareHost> settle(ShareHost host, String password) async {
    if (host.kind != FileHostKind.webdav) return host;
    try {
      final address = WebDavConnection.addressOf(host);
      final (base, inside) = host.nextcloud ? _cloud(address.path) : (address.path, const <String>[]);
      final place = await WebDavSetup.signIn(
        WebDavPlace(
          address: WebDavAddress(host: address.host, port: address.port, path: base),
          nextcloud: host.nextcloud,
          inside: inside,
        ),
        host.username,
        password,
        certificate: host.certificate,
        finder: finder,
      );
      return host.copyWith(host: place.address.host, port: place.address.port, path: place.address.path);
    } on WebDavException catch (e) {
      _fail(e);
    }
  }

  @override
  Future<void> revoke(ShareHost host, String password) async {
    try {
      await WebDavSetup.revoke(host, password, trustedContext: trustedContext);
    } on WebDavException catch (e) {
      _fail(e);
    }
  }

  @override
  Stream<ShareDiagnosis> diagnose(ShareHost host, String password) => switch (host.kind) {
    FileHostKind.smb => _smb(host, password),
    FileHostKind.webdav => _dav(host, password),
    _ => const Stream.empty(),
  };

  static Stream<ShareDiagnosis> _smb(ShareHost host, String password) async* {
    ShareStep step(SmbCheckStep s) => switch (s) {
      SmbCheckStep.name => ShareStep.name,
      SmbCheckStep.port => ShareStep.port,
      SmbCheckStep.negotiation => ShareStep.safe,
      SmbCheckStep.signIn => ShareStep.signIn,
      SmbCheckStep.shares => ShareStep.files,
    };
    var d = const ShareDiagnosis([ShareStep.name, ShareStep.port, ShareStep.safe, ShareStep.signIn, ShareStep.files]);
    yield d;
    await for (final c in SmbConnection.diagnose(host, password)) {
      if (c.failure case final e?) {
        yield d.stoppedAt(step(c.step), e.kind);
        return;
      }
      SmbLink? link;
      if (c.step == SmbCheckStep.negotiation) {
        final [dialect, protection] = c.fact.split(', ');
        final encrypted = protection.endsWith('GCM') || protection.endsWith('CCM');
        link = (dialect: 'SMB $dialect', encrypted: encrypted, signed: true);
      } else if (c.step == SmbCheckStep.signIn && c.fact == 'guest') {
        // Whatever was agreed on needs a secret both sides know.
        link = (dialect: d.link?.dialect ?? 'SMB', encrypted: false, signed: false);
      }
      yield d = d.passed(step(c.step), link: link);
    }
  }

  Stream<ShareDiagnosis> _dav(ShareHost host, String password) async* {
    ShareStep? step(WebDavStep s) => switch (s) {
      WebDavStep.name => ShareStep.name,
      WebDavStep.port => ShareStep.port,
      WebDavStep.certificate => ShareStep.certificate,
      WebDavStep.webDav => ShareStep.service,
      WebDavStep.signIn => ShareStep.signIn,
      WebDavStep.list => ShareStep.files,
      // Reading is enough for a share.
      WebDavStep.write => null,
    };
    var d = const ShareDiagnosis([
      ShareStep.name,
      ShareStep.port,
      ShareStep.certificate,
      ShareStep.service,
      ShareStep.signIn,
      ShareStep.files,
    ]);
    yield d;
    await for (final c in WebDavSetup.diagnose(host, password, trustedContext: trustedContext)) {
      final at = step(c.step);
      if (at == null) continue;
      if (c.failure case final failure?) {
        yield d.stoppedAt(at, failure);
        return;
      }
      yield d = d.passed(at);
    }
  }
}

final class _BrowserSignIn implements BrowserSignIn {
  _BrowserSignIn(this._login);
  final NextcloudLogin _login;

  @override
  Uri get page => _login.loginUrl;

  @override
  late final Future<({String user, String password})> done = _wait();

  Future<({String user, String password})> _wait() async {
    try {
      final account = await _login.wait();
      return (user: account.loginName, password: account.appPassword);
    } on WebDavException catch (e) {
      LiveShareSetup._fail(e);
    }
  }

  @override
  void cancel() => _login.cancel();
}
