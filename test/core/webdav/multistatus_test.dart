import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/webdav/webdav.dart';

/// Answers as real servers send them, and as hostile ones could.
void main() {
  Uint8List bytes(String s) => Uint8List.fromList(utf8.encode(s));
  List<DavEntry> parse(String xml) => parseMultistatus(bytes(xml)).toList();
  Matcher fails(WebDavFailure kind) => throwsA(isA<WebDavException>().having((e) => e.kind, 'kind', kind));
  String multi(String inside) => '<?xml version="1.0"?><d:multistatus xmlns:d="DAV:">$inside</d:multistatus>';
  String response(String href, [String prop = '']) =>
      '<d:response><d:href>$href</d:href><d:propstat><d:prop>$prop</d:prop>'
      '<d:status>HTTP/1.1 200 OK</d:status></d:propstat></d:response>';

  DavListing listing(String asked, List<String> hrefs) {
    final found = <(List<String>, DavEntry)>[];
    for (final h in hrefs) {
      final names = DavListing.namesOf(h);
      if (names != null) found.add((names, DavEntry(href: h)));
    }
    return DavListing.sort(DavListing.namesOf(asked)!, found);
  }

  group('what servers send', () {
    test('Nextcloud', () {
      final e = parse('''
<?xml version="1.0"?>
<d:multistatus xmlns:d="DAV:" xmlns:s="http://sabredav.org/ns" xmlns:oc="http://owncloud.org/ns"><d:response>
<d:href>/remote.php/dav/files/alice/a%20b.txt</d:href><d:propstat><d:prop><d:resourcetype/>
<d:getcontentlength>5</d:getcontentlength><d:getlastmodified>Thu, 29 Feb 2024 12:34:56 GMT</d:getlastmodified>
<d:getetag>&quot;1d0f&quot;</d:getetag><oc:permissions>RGDNVW</oc:permissions></d:prop><d:status>HTTP/1.1 200 OK</d:status>
</d:propstat><d:propstat><d:prop><d:quota-available-bytes/></d:prop><d:status>HTTP/1.1 404 Not Found</d:status>
</d:propstat></d:response></d:multistatus>''').single;
      expect((e.isDirectory, e.size, e.etag, e.permissions), (false, 5, '"1d0f"', 'RGDNVW'));
      expect(e.modified, DateTime.utc(2024, 2, 29, 12, 34, 56));
      expect(e.available, isNull);
      expect(e.refused, {'quota-available-bytes': 404});
    });

    test('Apache: other prefixes, a weak ETag, white space', () {
      final e = parse('''
<?xml version="1.0" encoding="utf-8"?>
<D:multistatus xmlns:D="DAV:" xmlns:ns0="DAV:">
<D:response xmlns:lp1="DAV:" xmlns:lp2="http://apache.org/dav/props/">
<D:href>/dav/</D:href>
<D:propstat>
<D:prop>
<lp1:resourcetype><D:collection/></lp1:resourcetype>
<lp1:getetag>W/"1000-6638"</lp1:getetag>
</D:prop>
<D:status>HTTP/1.1 200 OK</D:status>
</D:propstat>
</D:response>
</D:multistatus>''').single;
      expect((e.isDirectory, e.etag, e.size), (true, '"1000-6638"', null));
    });

    test('values that make no sense count as not given', () {
      final e = parse(
        multi(
          response(
            '/a',
            '<d:getcontentlength>-5</d:getcontentlength><d:getlastmodified>yesterday</d:getlastmodified>'
                '<d:getetag></d:getetag><d:quota-available-bytes>-3</d:quota-available-bytes>',
          ),
        ),
      ).single;
      expect((e.size, e.modified, e.etag, e.available), (null, null, null, -3));
    });

    test('elements of other vocabularies are not mistaken for ours', () {
      final e = parse(
        '<d:multistatus xmlns:d="DAV:" xmlns:x="urn:x"><d:response><x:href>/evil</x:href><d:href>/a</d:href>'
        '<d:propstat><d:prop><x:getetag>"no"</x:getetag></d:prop><d:status>HTTP/1.1 200 OK</d:status></d:propstat>'
        '</d:response></d:multistatus>',
      ).single;
      expect((e.href, e.etag), ('/a', null));
    });
  });

  group('hostile answers', () {
    test('a DTD is refused, whatever it declares', () {
      const bomb =
          '<?xml version="1.0"?><!DOCTYPE d [<!ENTITY a "aaaaaaaaaa"><!ENTITY b "&a;&a;&a;&a;">]>'
          '<d:multistatus xmlns:d="DAV:"><d:response><d:href>/&b;</d:href></d:response></d:multistatus>';
      expect(() => parse(bomb), fails(WebDavFailure.protocol));
      const file =
          '<!DOCTYPE d [<!ENTITY x SYSTEM "file:///etc/passwd">]>'
          '<d:multistatus xmlns:d="DAV:"><d:response><d:href>/&x;</d:href></d:response></d:multistatus>';
      expect(() => parse(file), fails(WebDavFailure.protocol));
    });

    test('an unknown entity is not expanded', () {
      expect(parse(multi(response('/&x;'))).single.href, '/&x;');
    });

    test('no XML, half of it, or another page', () {
      expect(() => parse('<html><body>Sign in</body></html>'), fails(WebDavFailure.notWebDav));
      expect(() => parse(''), fails(WebDavFailure.notWebDav));
      expect(() => parse('{"a":1}'), fails(WebDavFailure.notWebDav));
      for (final broken in [
        '<d:multistatus xmlns:d="DAV:"><d:response>',
        '<d:multistatus xmlns:d="DAV:"></d:response></d:multistatus>',
        '<d:multistatus xmlns:d="DAV:"><d:response></d:multistatus></d:response>',
        '<d:multistatus><d:response/></d:multistatus>',
      ]) {
        expect(() => parse(broken), throwsA(isA<WebDavException>()), reason: broken);
      }
      expect(() => parseMultistatus(Uint8List.fromList([0x3c, 0xff, 0xfe])).toList(), fails(WebDavFailure.protocol));
    });

    test('depth and values have limits', () {
      expect(() => parse(multi('<d:x>' * 100 + '</d:x>' * 100)), fails(WebDavFailure.protocol));
      expect(() => parse(multi(response('/${'a' * 20000}'))), fails(WebDavFailure.protocol));
    });

    test('many entries are read one after the other', () {
      final all = multi([for (var i = 0; i < 20000; i++) response('/f$i')].join());
      expect(parse(all).length, 20000);
      // The first one needs none of the others.
      expect(parseMultistatus(bytes('${all.substring(0, 300)}<')).first.href, '/f0');
    });
  });

  group('names', () {
    test('are decoded once, in whatever way they are encoded', () {
      final list = listing('/dav/a%20b/', [
        'https://other.invalid:99/dav/a%20b/',
        '/dav/a b/plain name',
        '/dav/a%20b/%C3%A4%2b%2B%25.txt',
        '/dav/a%20b/ä2',
        '/dav/a%20b/100%',
        '/dav/a%20b/%2525',
        '/dav/a%20b/what?#1',
        '/dav/a%20b/dir/',
      ]);
      expect(list.children.keys, ['plain name', 'ä++%.txt', 'ä2', '100%', '%25', 'what?#1', 'dir']);
      expect(list.odd, 0);
    });

    test('that no path can hold are shown, but lead nowhere', () {
      final list = listing('/', ['/', '/a%2Fb', '/line%0Abreak', '/bad%FFutf8', '/nul%00']);
      expect(list.children.length, 4);
      expect(list.children.keys.every((n) => n.contains('\uFFFD') && !n.contains('/')), isTrue);
    });

    test('that lead elsewhere are left out and counted', () {
      expect(DavListing.namesOf('/dav/../etc/passwd'), isNull);
      expect(DavListing.namesOf('/dav/%2e%2e/x'), isNull);
      final list = listing('/dav/x', ['/dav/x/', '/dav/x/a', '/dav/x/a/deeper', '/dav/y', '/dav/x/a', '/etc/passwd']);
      expect(list.children.keys, ['a']);
      expect(list.odd, 4);
    });

    test('a proxy may change where they begin', () {
      expect(listing('/dav/x/', ['/x/', '/x/a', '/x/b']).children.keys, ['a', 'b']);
      expect(listing('/x/', ['/srv/dav/x/', '/srv/dav/x/a']).children.keys, ['a']);
      expect(listing('/dav/', ['/', '/dav', '/other']).children.keys, ['dav', 'other']);
      expect(listing('/dav/', ['/dav/', '/dav/dav', '/dav/other']).children.keys, ['dav', 'other']);
      expect(listing('/Files/ALICE/', ['/Files/alice/', '/Files/alice/a']).children.keys, ['a']);
      expect(listing('/', ['/']).children, isEmpty);
      expect(() => listing('/dav/x/', ['/other/', '/other/a']), fails(WebDavFailure.protocol));
    });
  });
}
