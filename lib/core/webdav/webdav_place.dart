import 'dart:convert';
import 'dart:io';

import '../proxmox/tls.dart';
import 'webdav_address.dart';
import 'webdav_client.dart';
import 'webdav_exception.dart';

/// What was found at an address.
final class WebDavPlace {
  const WebDavPlace({
    required this.address,
    required this.nextcloud,
    this.product,
    this.version,
    this.certificate,
    this.inside = const [],
  });

  /// Where the files begin. For Nextcloud this is where it is installed until
  /// [WebDavFinder.signIn] knows the user: every user has a path of their own.
  final WebDavAddress address;
  final bool nextcloud;

  /// `Nextcloud`, or what the server calls itself.
  final String? product;
  final String? version;

  /// What the server proved itself with. It is trusted, by the phone or
  /// because the user confirmed it: otherwise nothing is found out, and the
  /// certificate is in the [WebDavException].
  final CertificateInfo? certificate;

  /// Nextcloud: the directory below the files of the user that was typed.
  final List<String> inside;

  /// Names in front of [address], as Nextcloud arranges them.
  static const files = '/remote.php/dav/files';
}

/// Finds out what is behind an address, before anything is saved.
final class WebDavFinder {
  const WebDavFinder({this.trustedContext, this.patience = const WebDavPatience()});

  /// Tests bring a certificate authority of their own.
  final SecurityContext? trustedContext;
  final WebDavPatience patience;

  WebDavClient _client(WebDavAddress address, String? pin, {String? username, String? password}) => WebDavClient(
    address: address,
    username: username,
    password: password,
    pinnedFingerprint: pin,
    trustedContext: trustedContext,
    patience: patience,
  );

  /// Looks at what the user [typed], without a password. [pin] is the
  /// SHA-256 of a certificate the user has confirmed.
  ///
  /// [WebDavFailure.certificate] has the certificate to be compared.
  Future<WebDavPlace> find(String typed, {String? pin}) async {
    final address = WebDavAddress.parse(typed);
    final client = _client(address, pin);
    try {
      final names = WebDavAddress.decodePath(address.path);
      final script = names.indexWhere((n) => n == 'remote.php' || n == 'index.php');
      if (script >= 0) {
        final cloud = await _nextcloud(client, address, names.sublist(0, script), names.sublist(script));
        if (cloud != null) return cloud;
      }
      // Exactly there, before looking above: another service may share the
      // server with a Nextcloud.
      if (script < 0) {
        final cloud = await _nextcloud(client, address, names, const []);
        if (cloud != null) return cloud;
      }
      final (plain, why) = await _plain(client, address);
      if (plain != null) return plain;
      for (var n = names.length - 1; n >= 0 && names.length - n <= 5; n--) {
        final cloud = await _nextcloud(client, address, names.sublist(0, n), const []);
        if (cloud != null) return cloud;
      }
      throw why!;
    } finally {
      client.close();
    }
  }

  static Future<WebDavPlace?> _nextcloud(
    WebDavClient client,
    WebDavAddress address,
    List<String> root,
    List<String> rest,
  ) async {
    final base = WebDavAddress.encodePath(root);
    final status = await readStatus(client, base);
    if (status == null) return null;
    return WebDavPlace(
      address: address.withPath(base),
      nextcloud: true,
      product: status.product,
      version: status.version,
      certificate: status.certificate,
      inside: switch (rest) {
        ['remote.php', 'dav', 'files', _, ...final inside] => inside,
        ['remote.php', 'webdav', ...final inside] => inside,
        _ => const [],
      },
    );
  }

  /// What `status.php` says, or `null` if this is no Nextcloud.
  static Future<({String product, String version, CertificateInfo? certificate})?> readStatus(
    WebDavClient client,
    String base,
  ) async {
    final answer = await client.ask('GET', '$base/status.php', signIn: false);
    if (answer.status != 200) {
      final e = WebDavClient.failure(answer);
      if (e.kind == WebDavFailure.maintenance || e.kind == WebDavFailure.tooManyRequests) throw e;
      return null;
    }
    final Object? said;
    try {
      said = jsonDecode(utf8.decode(answer.body));
    } on FormatException {
      return null;
    }
    if (said is! Map || said['installed'] is! bool || said['version'] is! String) return null;
    // Has the same page, but takes large files in other ways. Its address for
    // WebDAV works like that of any other server.
    if ('${said['productname']}'.toLowerCase().contains(RegExp('owncloud|infinite scale'))) return null;
    if (said['maintenance'] == true || said['needsDbUpgrade'] == true) {
      throw const WebDavException(WebDavFailure.maintenance);
    }
    final product = said['productname'], version = said['versionstring'];
    return (
      product: product is String && product.isNotEmpty ? _short(product) : 'Nextcloud',
      version: _short(version is String ? version : said['version'] as String),
      certificate: _certificate(client, answer),
    );
  }

  static CertificateInfo? _certificate(WebDavClient client, DavAnswer answer) => answer.certificate == null
      ? null
      : CertificateInfo.fromX509(answer.certificate!, systemTrusted: client.trustsSystem);

  static String _short(String text) => text.length > 60 ? text.substring(0, 60) : text;

  /// A server that asks for a password is only known to speak WebDAV once
  /// there is one, unless it says so.
  static Future<(WebDavPlace?, WebDavException?)> _plain(WebDavClient client, WebDavAddress address) async {
    final path = address.path.isEmpty ? '/' : address.path;
    var answer = await client.ask('PROPFIND', path, headers: const {'depth': '0'}, signIn: false);
    if (WebDavClient.wantsSlash(answer.status, answer.headers, path)) {
      answer = await client.ask('PROPFIND', '$path/', headers: const {'depth': '0'}, signIn: false);
    }
    if (answer.status != 207 && answer.status != 401) {
      final web = answer.status ~/ 100 == 2 || answer.status == 405 || answer.status == 501;
      return (
        null,
        web ? WebDavException(WebDavFailure.notWebDav, status: answer.status) : WebDavClient.failure(answer),
      );
    }
    if (answer.status == 401) {
      final e = WebDavClient.failure(answer);
      if (e.kind == WebDavFailure.authUnsupported) throw e;
    }
    final server = answer.headers.value('server')?.split('/');
    return (
      WebDavPlace(
        address: address,
        nextcloud: false,
        product: server == null ? null : _short(server.first),
        version: server == null || server.length < 2 ? null : _short(server[1].split(' ').first),
        certificate: _certificate(client, answer),
      ),
      null,
    );
  }

  /// Signs in at [place] and returns it with the final address of the files.
  /// Asks for a password only once: a wrong one is [WebDavFailure.authFailed].
  Future<WebDavPlace> signIn(WebDavPlace place, String username, String password, {String? pin}) async {
    final client = _client(place.address, pin, username: username, password: password);
    try {
      var address = place.address;
      if (place.nextcloud) {
        final id = await userOf(client, address.path);
        address = address.withPath(
          '${address.path}${WebDavPlace.files}${WebDavAddress.encodePath([id, ...place.inside])}',
        );
      }
      final top = await client.find(address.path.isEmpty ? '/' : address.path);
      if (!top.self.isDirectory) throw const WebDavException(WebDavFailure.notWebDav, detail: 'a file');
      return WebDavPlace(
        address: address,
        nextcloud: place.nextcloud,
        product: place.product,
        version: place.version,
        certificate: place.certificate,
        inside: place.inside,
      );
    } finally {
      client.close();
    }
  }

  /// The user id of whoever is signed in. It can differ from the name they
  /// signed in with, as with an e-mail address.
  static Future<String> userOf(WebDavClient client, String base) async {
    final found = await client.find('$base/remote.php/dav/', properties: const ['current-user-principal']);
    final names = WebDavAddress.decodePath(found.self.principal ?? '');
    final at = names.lastIndexOf('users');
    if (at < 1 || names[at - 1] != 'principals' || at + 2 != names.length) {
      throw const WebDavException(WebDavFailure.protocol, detail: 'user');
    }
    return names.last;
  }
}
