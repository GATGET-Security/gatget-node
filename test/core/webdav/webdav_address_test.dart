import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/webdav/webdav.dart';

void main() {
  Matcher fails(WebDavFailure kind) => throwsA(isA<WebDavException>().having((e) => e.kind, 'kind', kind));

  test('reads what people type', () {
    String read(String typed) => WebDavAddress.parse(typed).toString();
    expect(read('cloud.example'), 'https://cloud.example');
    expect(read('  HTTPS://Cloud.Example/ '), 'https://cloud.example');
    expect(read('https://cloud.example/nextcloud/'), 'https://cloud.example/nextcloud');
    expect(read('cloud.example:8443/dav'), 'https://cloud.example:8443/dav');
    expect(read('davs://cloud.example/dav'), 'https://cloud.example/dav');
    expect(read('<https://cloud.example/dav>'), 'https://cloud.example/dav');
    expect(
      read('https://cloud.example/remote.php/dav/files/alice/'),
      'https://cloud.example/remote.php/dav/files/alice',
    );
    expect(
      read('https://cloud.example/index.php/apps/files/?dir=/a&view=files#x'),
      'https://cloud.example/index.php/apps/files',
    );
    expect(read('cloud.example/with space/ä/%C3%A4'), 'https://cloud.example/with%20space/%C3%A4/%C3%A4');
    expect(read('192.0.2.1/dav'), 'https://192.0.2.1/dav');
    expect(read('https://[2001:db8::1]:8443/dav'), 'https://[2001:db8::1]:8443/dav');
    expect(read('cloud.example/a/../b/./c'), 'https://cloud.example/a/b/c');
  });

  test('a password in the address is thrown away', () {
    final a = WebDavAddress.parse('https://alice%40example:secret@cloud.example/dav');
    expect((a.username, a.host), ('alice@example', 'cloud.example'));
    expect(a.toString(), isNot(contains('secret')));
    expect(a.toString(), isNot(contains('alice')));
  });

  test('refuses what is not encrypted, and what is no address', () {
    for (final typed in ['http://cloud.example', 'HTTP://cloud.example/dav', 'dav://cloud.example']) {
      expect(() => WebDavAddress.parse(typed), fails(WebDavFailure.notHttps), reason: typed);
    }
    for (final typed in [
      '',
      '   ',
      'https://',
      'ftp://a.example',
      'https:///dav',
      'a b.example',
      'cloud.example:port',
      'a\nb',
      'https://cloud.example:0/',
    ]) {
      expect(() => WebDavAddress.parse(typed), fails(WebDavFailure.address), reason: typed);
    }
  });

  test('names survive the way into an address and back', () {
    for (final name in [
      'a b',
      '100%',
      '%25',
      'a#b?c',
      'ä日🚀',
      "it's",
      'a+b',
      'a&b=c;d',
      '~tilde',
      '..x',
      '%2F',
      '[1]',
      '"',
    ]) {
      final encoded = WebDavAddress.encodeSegment(name);
      expect(encoded, matches(RegExp(r'^[A-Za-z0-9._~%-]+$')));
      expect(WebDavAddress.decodeSegment(encoded), name);
      expect(const WebDavAddress(host: 'cloud.example').at('/$encoded').toString(), 'https://cloud.example/$encoded');
    }
  });

  test('nothing secret in what is written down', () {
    const e = WebDavException(WebDavFailure.redirected, status: 302, location: 'https://other.example/x');
    expect(e.toString(), 'WebDavException(redirected, 302)');
    expect(
      NextcloudAccount(
        server: Uri.parse('https://cloud.example'),
        loginName: 'alice',
        appPassword: 'secret',
      ).toString(),
      isNot(anyOf(contains('alice'), contains('secret'))),
    );
  });
}
