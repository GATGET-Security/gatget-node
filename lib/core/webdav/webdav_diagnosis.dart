import 'dart:async';
import 'dart:io';

import '../proxmox/tls.dart';
import 'webdav_address.dart';
import 'webdav_client.dart';
import 'webdav_exception.dart';
import 'webdav_place.dart';

enum WebDavStep {
  /// The name leads to an address.
  name,

  /// Something answers at the port.
  port,
  certificate,

  /// It speaks WebDAV.
  webDav,
  signIn,

  /// The files are listed.
  list,

  /// Something may be added there. Only what the server says; nothing is
  /// written to find out.
  write,
}

/// One step of a diagnosis: done, or why not.
final class WebDavCheck {
  const WebDavCheck(this.step, {this.failure, this.detail, this.known = true});
  final WebDavStep step;
  final WebDavException? failure;

  /// Such as product and version, or how many entries there are.
  final String? detail;

  /// `false` if the server does not tell.
  final bool known;
  bool get ok => failure == null;
}

/// Goes from the name of the server to the list of files, and ends at the
/// first step that fails. Signs in once.
Stream<WebDavCheck> diagnoseWebDav({
  required WebDavAddress address,
  required String username,
  required String password,
  bool nextcloud = false,
  String? pin,
  SecurityContext? trustedContext,
  WebDavPatience patience = const WebDavPatience(),
}) async* {
  WebDavException reason(Object e, WebDavFailure usual) => switch (e) {
    WebDavException() => e,
    TimeoutException() => const WebDavException(WebDavFailure.timeout),
    SocketException(:final message) when message.contains('timed out') => const WebDavException(WebDavFailure.timeout),
    _ => WebDavException(usual),
  };

  try {
    final found = await InternetAddress.lookup(address.host).timeout(patience.connect);
    yield WebDavCheck(WebDavStep.name, detail: found.firstOrNull?.address);
  } on Object catch (e) {
    yield WebDavCheck(WebDavStep.name, failure: reason(e, WebDavFailure.notReachable));
    return;
  }
  try {
    final socket = await Socket.connect(address.host, address.port, timeout: patience.connect);
    socket.destroy();
    yield const WebDavCheck(WebDavStep.port);
  } on Object catch (e) {
    yield WebDavCheck(WebDavStep.port, failure: reason(e, WebDavFailure.notReachable));
    return;
  }

  final tls = PinnedHttpClientFactory(host: address.host, pinnedFingerprint: pin, trustedContext: trustedContext);
  try {
    final socket = await SecureSocket.connect(
      address.host,
      address.port,
      context: tls.securityContext,
      timeout: patience.connect,
      onBadCertificate: (c) => tls.acceptCertificate(c, address.host),
    );
    final until = socket.peerCertificate?.endValidity;
    socket.destroy();
    yield WebDavCheck(WebDavStep.certificate, detail: until?.toUtc().toIso8601String().substring(0, 10));
  } on Object catch (e) {
    final refused = e is TlsException && isCertificateFailure(e);
    yield WebDavCheck(
      WebDavStep.certificate,
      failure: refused
          ? WebDavException(WebDavFailure.certificate, certificate: tls.observer.lastRejected)
          : e is TlsException
          ? const WebDavException(WebDavFailure.notWebDav, detail: 'tls')
          : reason(e, WebDavFailure.lost),
    );
    return;
  }

  final client = WebDavClient(
    address: address,
    username: username,
    password: password,
    pinnedFingerprint: pin,
    trustedContext: trustedContext,
    patience: patience,
  );
  final path = address.path.isEmpty ? '/' : address.path;
  var step = WebDavStep.webDav;
  try {
    String? product;
    if (nextcloud) {
      final at = path.indexOf('/remote.php/');
      final status = await WebDavFinder.readStatus(client, at < 0 ? address.path : path.substring(0, at));
      if (status == null) throw const WebDavException(WebDavFailure.notWebDav, detail: 'status.php');
      product = '${status.product} ${status.version}';
    } else {
      try {
        await client.find(path, signIn: false);
      } on WebDavException catch (e) {
        // It wants to know who is asking: that is the next step.
        if (e.kind != WebDavFailure.authFailed) rethrow;
      }
    }
    yield WebDavCheck(step, detail: product);
    step = WebDavStep.signIn;
    final top = await client.find(path, permissions: nextcloud);
    yield WebDavCheck(step);
    step = WebDavStep.list;
    if (!top.self.isDirectory) throw const WebDavException(WebDavFailure.notWebDav, detail: 'a file');
    final all = await client.find(path, children: true);
    yield WebDavCheck(step, detail: '${all.children.length}');
    step = WebDavStep.write;
    final permissions = top.self.permissions;
    yield WebDavCheck(
      step,
      known: permissions != null,
      // C: create files, K: create directories.
      failure: permissions == null || permissions.contains('C')
          ? null
          : const WebDavException(WebDavFailure.forbidden, detail: 'read-only'),
    );
  } on WebDavException catch (e) {
    yield WebDavCheck(step, failure: e);
  } finally {
    client.close();
  }
}
