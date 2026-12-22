import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/vpn/vpn.dart';

int crc32(List<int> data) {
  var crc = 0xffffffff;
  for (final b in data) {
    crc ^= b;
    for (var k = 0; k < 8; k++) {
      crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xedb88320 : crc >> 1;
    }
  }
  return crc ^ 0xffffffff;
}

typedef Entry = ({String name, List<int> data, bool deflate, int flags, int? claimed, int? crc});

Entry entry(String name, String text, {bool deflate = true, int flags = 0, int? claimed, int? crc}) =>
    (name: name, data: utf8.encode(text), deflate: deflate, flags: flags, claimed: claimed, crc: crc);

/// Writes an archive, also a broken one.
Uint8List zip(List<Entry> entries) {
  final out = BytesBuilder(), central = BytesBuilder();
  List<int> le(int v, int n) => [for (var i = 0; i < n; i++) (v >> (8 * i)) & 0xff];
  for (final e in entries) {
    final at = out.length;
    final packed = e.deflate ? ZLibCodec(raw: true).encode(e.data) : e.data;
    final name = utf8.encode(e.name);
    final common = [
      ...le(20, 2), ...le(e.flags, 2), ...le(e.deflate ? 8 : 0, 2), ...le(0, 4), //
      ...le(e.crc ?? crc32(e.data), 4), ...le(packed.length, 4), ...le(e.claimed ?? e.data.length, 4),
      ...le(name.length, 2), ...le(0, 2),
    ];
    out.add([0x50, 0x4b, 3, 4, ...common, ...name, ...packed]);
    central.add([0x50, 0x4b, 1, 2, ...le(20, 2), ...common, ...le(0, 10), ...le(at, 4), ...name]);
  }
  final at = out.length, size = central.length;
  out
    ..add(central.takeBytes())
    ..add([0x50, 0x4b, 5, 6, 0, 0, 0, 0, ...le(entries.length, 2), ...le(entries.length, 2)])
    ..add([...le(size, 4), ...le(at, 4), 0, 0]);
  return out.takeBytes();
}

Matcher fails(WgArchiveError e) => throwsA(isA<WgArchiveException>().having((x) => x.error, 'error', e));

void main() {
  test('reads a single file', () {
    final files = readImportFile('/storage/emulated/0/Download/wg_config.conf', utf8.encode('[Interface]'));
    expect(files.single.name, 'wg_config');
    expect(files.single.text, '[Interface]');
  });

  test('reads the configurations of an archive and nothing else', () {
    final files = readImportFile(
      'wireguard-export.zip',
      zip([
        entry('home.conf', 'first'),
        entry('readme.txt', 'no'),
        entry('../../etc/office.CONF', 'second', deflate: false),
        entry('__MACOSX/home.conf', 'no'),
      ]),
    );
    expect(files.map((f) => (f.name, f.text)), [('home', 'first'), ('office', 'second')]);
  });

  test('stops at more content than announced', () {
    final bomb = '0' * 5000000;
    expect(() => readImportFile('a.zip', zip([entry('a.conf', bomb, claimed: 100)])), fails(WgArchiveError.damaged));
    expect(() => readImportFile('a.zip', zip([entry('a.conf', bomb)])), fails(WgArchiveError.tooLarge));
  });

  test('refuses damaged, encrypted and empty archives', () {
    expect(() => readImportFile('a.zip', zip([entry('a.conf', 'x', crc: 1)])), fails(WgArchiveError.damaged));
    expect(() => readImportFile('a.zip', zip([entry('a.conf', 'x', flags: 1)])), fails(WgArchiveError.unsupported));
    expect(() => readImportFile('a.zip', zip([entry('a.txt', 'x')])), fails(WgArchiveError.empty));
    final good = zip([entry('a.conf', 'hello hello hello')]);
    for (var cut = 4; cut < good.length; cut += 7) {
      expect(() => readImportFile('a.zip', good.sublist(0, cut)), throwsA(isA<WgArchiveException>()), reason: '$cut');
    }
    // Every single byte changed: an error or the right content, never a crash.
    for (var i = 4; i < good.length; i++) {
      final bad = Uint8List.fromList(good)..[i] ^= 0xff;
      try {
        expect(readImportFile('a.zip', bad).single.text, 'hello hello hello', reason: '$i');
      } on WgArchiveException {
        // Fine.
      }
    }
  });

  test('refuses files that are too large or no text', () {
    expect(() => readImportFile('a', Uint8List(2 * 1024 * 1024)), fails(WgArchiveError.tooLarge));
    expect(() => readImportFile('a', Uint8List(100000)), throwsA(isA<WgConfigException>()));
    expect(() => readImportFile('a', Uint8List.fromList([0xff, 0xfe, 0x80])), throwsA(isA<WgConfigException>()));
  });

  test('cleans up names', () {
    expect(readImportFile('evil\u202egnp\n.conf', utf8.encode('x')).single.name, 'evilgnp');
    expect(readImportFile('${'n' * 99}.conf', utf8.encode('x')).single.name, hasLength(40));
  });
}
