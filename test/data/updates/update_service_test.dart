import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/data/updates/release.dart';
import 'package:gatget_node/data/updates/update_service.dart';

/// Answers every request with [status] and [body], and notes the addresses.
final class _Client implements HttpClient {
  _Client(this.status, this.body);
  final int status;
  final String body;
  final asked = <Uri>[];

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    asked.add(url);
    return _Request(this);
  }

  @override
  dynamic noSuchMethod(Invocation i) => null;
}

final class _Request implements HttpClientRequest {
  _Request(this._client);
  final _Client _client;
  @override
  final HttpHeaders headers = _Headers();
  @override
  Future<HttpClientResponse> close() async => _Response(_client.status, _client.body);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

final class _Headers implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

final class _Response extends Stream<List<int>> implements HttpClientResponse {
  _Response(this.statusCode, this._body);
  @override
  final int statusCode;
  final String _body;
  @override
  bool get isRedirect => false;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream.value(utf8.encode(_body)).listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  Map<String, Object> release(String version, {required bool prerelease}) => {
    'tag_name': 'v$version',
    'draft': false,
    'prerelease': prerelease,
    'html_url': 'https://github.com/$releaseRepository/releases/tag/v$version',
    'assets': <Object>[],
  };
  // As GitHub lists them once 0.9.0 is published as a pre-release.
  final list = jsonEncode([release('0.9.0', prerelease: true), release('0.8.0', prerelease: false)]);

  Future<UpdateCheck> check(_Client client, String installed) =>
      UpdateService(httpClient: () => client).check(SemVer.tryParse(installed)!);

  test('finds a pre-release for users of a beta, with one anonymous request', () async {
    final client = _Client(200, list);
    final found = await check(client, '0.8.0');
    expect((found as UpdateAvailable).release.version.toString(), '0.9.0');
    expect(client.asked.map((u) => '${u.host}${u.path}'), ['api.github.com/repos/$releaseRepository/releases']);
    expect(await check(_Client(200, list), '0.9.0'), isA<UpToDate>());
  });

  test('no releases, private repository, limits and errors', () async {
    expect(await check(_Client(200, '[]'), '0.9.0'), isA<NoPublicRelease>());
    expect(await check(_Client(404, '{}'), '0.9.0'), isA<NoPublicRelease>());
    expect(await check(_Client(403, '{}'), '0.9.0'), isA<UpdateRateLimited>());
    expect(await check(_Client(500, ''), '0.9.0'), isA<UpdateCheckFailed>());
    expect(await check(_Client(200, 'no json'), '0.9.0'), isA<UpdateCheckFailed>());
  });
}
