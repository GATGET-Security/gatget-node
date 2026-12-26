import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'webdav_address.dart';
import 'webdav_client.dart';
import 'webdav_exception.dart';

/// What Nextcloud hands out after the user agreed in the browser: a password
/// for this app alone, which the user can take back on the server.
final class NextcloudAccount {
  const NextcloudAccount({required this.server, required this.loginName, required this.appPassword});

  /// As the server calls itself. Its host is the one that was typed.
  final Uri server;
  final String loginName;
  final String appPassword;

  @override
  String toString() => 'NextcloudAccount';
}

/// Signing in through the browser (Nextcloud Login Flow v2): the app never
/// sees the password of the user, and two-factor sign-in works.
///
/// The server tells the app two addresses. Both have to be HTTPS on the host
/// and port that were typed: the user should not end up entering a password
/// somewhere else, and the token for the account must not go there.
final class NextcloudLogin {
  NextcloudLogin._(this._client, this.loginUrl, this._poll, this._token);

  final WebDavClient _client;

  /// For the browser.
  final Uri loginUrl;
  final String _poll;
  final String _token;
  final _cancelled = Completer<void>();
  bool _asked = false;

  /// Nextcloud forgets the attempt after this time.
  static const validFor = Duration(minutes: 20);

  /// [cloud] is where Nextcloud is installed (`WebDavPlace.address`). The
  /// user sees [appName] in the list of devices on the server.
  static Future<NextcloudLogin> start(
    WebDavAddress cloud, {
    String? pin,
    String appName = 'GATGET Node',
    SecurityContext? trustedContext,
    WebDavPatience patience = const WebDavPatience(),
  }) async {
    final client = WebDavClient(
      address: cloud,
      pinnedFingerprint: pin,
      trustedContext: trustedContext,
      patience: patience,
      userAgent: appName,
    );
    try {
      final answer = await client.ask('POST', '${cloud.path}/index.php/login/v2', changes: true);
      if (answer.status != 200) throw WebDavClient.failure(answer);
      final said = _json(answer.body);
      final poll = said['poll'];
      final (login, endpoint, token) = poll is Map
          ? (said['login'], poll['endpoint'], poll['token'])
          : (null, null, null);
      if (login is! String || endpoint is! String || token is! String || token.isEmpty) throw _unclear;
      final page = _own(cloud, login);
      return NextcloudLogin._(client, page, _own(cloud, endpoint).path, token);
    } on Object {
      client.close();
      rethrow;
    }
  }

  static const _unclear = WebDavException(WebDavFailure.protocol, detail: 'login flow');

  static Map<String, Object?> _json(Uint8List body) {
    try {
      return (jsonDecode(utf8.decode(body)) as Map).cast<String, Object?>();
    } on Object {
      throw _unclear;
    }
  }

  static Uri _own(WebDavAddress cloud, String address) {
    final uri = Uri.tryParse(address);
    if (uri == null || !uri.hasAuthority || uri.userInfo.isNotEmpty) throw _unclear;
    // A server behind a proxy that was not told so (`overwriteprotocol`).
    if (uri.scheme != 'https') throw const WebDavException(WebDavFailure.notHttps, detail: 'login flow');
    if (uri.host.toLowerCase() != cloud.host.toLowerCase() || uri.port != cloud.port) {
      throw WebDavException(
        WebDavFailure.redirected,
        location: '${uri.scheme}://${uri.host}${uri.hasPort ? ':${uri.port}' : ''}',
        detail: 'login flow',
      );
    }
    return uri;
  }

  /// Asks again and again until the user has agreed. A broken connection does
  /// not end it: phones cut them while the browser is in front.
  ///
  /// The server gives the answer only once. [WebDavFailure.cancelled] after
  /// [cancel], [WebDavFailure.timeout] when the attempt is too old.
  Future<NextcloudAccount> wait({Duration every = const Duration(seconds: 2), Duration limit = validFor}) async {
    if (_asked) throw StateError('already waiting');
    _asked = true;
    final clock = Stopwatch()..start();
    try {
      while (clock.elapsed < limit) {
        if (await _pause(every)) throw const WebDavException(WebDavFailure.cancelled);
        final DavAnswer answer;
        try {
          // A form, not XML: the token is the only thing in it.
          answer = await _client.ask(
            'POST',
            _poll,
            changes: true,
            answerWithin: _client.patience.silence,
            headers: const {'content-type': 'application/x-www-form-urlencoded'},
            body: 'token=${Uri.encodeQueryComponent(_token)}',
          );
        } on WebDavException catch (e) {
          if (_cancelled.isCompleted) throw const WebDavException(WebDavFailure.cancelled);
          const passing = {WebDavFailure.lost, WebDavFailure.timeout, WebDavFailure.notReachable};
          if (passing.contains(e.kind)) continue;
          rethrow;
        }
        if (answer.status == 404) continue;
        if (answer.status != 200) throw WebDavClient.failure(answer);
        final said = _json(answer.body);
        final (server, name, password) = (said['server'], said['loginName'], said['appPassword']);
        if (server is! String || name is! String || password is! String || name.isEmpty || password.isEmpty) {
          throw _unclear;
        }
        return NextcloudAccount(server: _own(_client.address, server), loginName: name, appPassword: password);
      }
      throw const WebDavException(WebDavFailure.timeout);
    } finally {
      _client.close();
    }
  }

  /// Whether it was cancelled meanwhile.
  Future<bool> _pause(Duration time) async {
    final timer = Completer<void>();
    final t = Timer(time, timer.complete);
    await Future.any([timer.future, _cancelled.future]);
    t.cancel();
    return _cancelled.isCompleted;
  }

  void cancel() {
    if (!_cancelled.isCompleted) _cancelled.complete();
    if (!_asked) _client.close();
  }

  /// Takes back the app password this [client] signs in with, for when a
  /// connection is deleted. `false` if it is none: the password of the user
  /// is never touched by this. [base] is where Nextcloud is installed.
  static Future<bool> revoke(WebDavClient client, String base) async {
    final answer = await client.ask(
      'DELETE',
      '$base/ocs/v2.php/core/apppassword',
      headers: const {'ocs-apirequest': 'true'},
      changes: true,
      answerWithin: client.patience.silence,
    );
    if (answer.status == 403) return false;
    if (answer.status != 200) throw WebDavClient.failure(answer);
    return true;
  }
}
