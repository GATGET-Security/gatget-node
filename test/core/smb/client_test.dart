import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/smb/bytes.dart';
import 'package:gatget_node/core/smb/smb.dart';
import 'package:gatget_node/core/smb/srvsvc.dart';

/// Answers what the test says, already proven to be the server's.
final class _Fake implements SmbTransport {
  _Fake(this.answer);
  (int, List<int>) Function(int command, Uint8List body, Uint8List? data) answer;
  int asked = 0;

  @override
  SmbSession session = const SmbSession(
    id: 1,
    dialect: SmbDialect.v311,
    protection: 'AES-128-GCM',
    isEncrypted: true,
    isGuest: false,
    maxRead: 1 << 20,
    maxWrite: 1 << 20,
    maxTransact: 1 << 20,
  );
  @override
  bool isClosed = false;
  @override
  SmbException? problem;

  @override
  Future<SmbReply> send(int command, Uint8List body, {int tree = 0, Uint8List? data, int answer = 0}) async {
    asked++;
    final (status, content) = this.answer(command, body, data);
    final message = Uint8List(64 + content.length)..setAll(64, content);
    ByteData.sublistView(message).setUint32(8, status, Endian.little);
    return SmbReply(status, message, 100);
  }

  @override
  Future<void> close() async => isClosed = true;
}

const _tree = SmbTree(5, 'data', isDisk: true, isReadOnly: false);
SmbHandle _handle([int size = 0]) =>
    SmbHandle(_tree, Uint8List(16), SmbInfo(attributes: SmbAttribute.normal, size: size, written: 0));

Matcher _fails(SmbFailure kind) => throwsA(isA<SmbException>().having((e) => e.kind, 'kind', kind));

/// One entry of a directory.
Uint8List _entry(
  List<int> name, {
  bool last = false,
  int size = 1,
  int attributes = 0x80,
  int written = 0,
  int tag = 0,
}) {
  final length = 104 + name.length + 7 & ~7;
  return (ByteWriter()
        ..u32(last ? 0 : length)
        ..u32(0)
        ..zeros(16)
        ..u64(written)
        ..zeros(8)
        ..u64(size)
        ..zeros(8)
        ..u32(attributes)
        ..u32(name.length)
        ..u32(tag)
        ..zeros(36)
        ..add(name)
        ..align(8))
      .take();
}

List<int> _listing(List<int> content) => [
  ...(ByteWriter()
        ..u16(9)
        ..u16(72)
        ..u32(content.length))
      .take(),
  ...content,
];

List<int> _content(int count) => [
  ...(ByteWriter()
        ..u16(17)
        ..u16(80)
        ..u32(count)
        ..u64(0))
      .take(),
  ...List.filled(count, 1),
];

void main() {
  test('names in UTF-16, with halves of letters', () {
    expect(decodeUtf16(encodeUtf16('Größe 😀')), 'Größe 😀');
    expect(decodeUtf16(Uint8List.fromList([0x3d, 0xd8, 0x41, 0])), '\uFFFDA');
    expect(decodeUtf16(Uint8List.fromList([0, 0xde])), '\uFFFD');
    expect(decodeUtf16(Uint8List.fromList([0x3d, 0xd8])), '\uFFFD');
  });

  test('nothing outside of an answer is read', () {
    final r = ByteReader(Uint8List(8));
    for (final f in [
      () => r.u8(8),
      () => r.u16(7),
      () => r.u32(-1),
      () => r.u64(1),
      () => r.slice(4, 5),
      () => r.slice(0x7fffffffffffffff, 1),
      () => r.slice(1, 0x7fffffffffffffff),
      () => r.slice(4, -1),
    ]) {
      expect(f, _fails(SmbFailure.protocol));
    }
    expect(r.slice(8, 0), isEmpty);
  });

  test('times: whole seconds, rounded down, none for zero', () {
    SmbInfo at(int written) => SmbInfo(attributes: 0, size: 0, written: written);
    final t = DateTime.utc(2024, 2, 29, 12, 34, 56);
    expect(at(SmbInfo.ticks(t)! + 9999999).modified, t);
    expect((at(0).modified, at(-5).modified), (null, null));
    expect(at(0x7fffffffffffffff).modified, isNotNull);
    expect(SmbInfo.ticks(DateTime.utc(1500)), isNull);
  });

  group('directories', () {
    test('are read as they come', () {
      final files = SmbClient.parseDirectory(
        Uint8List.fromList([
          ..._entry(encodeUtf16('.'), attributes: 0x10),
          ..._entry(encodeUtf16('..'), attributes: 0x10),
          ..._entry(encodeUtf16('Größe 😀'), size: 5),
          ..._entry(encodeUtf16('link'), attributes: 0x410, tag: 0xa000000c),
          ..._entry(encodeUtf16('stored elsewhere'), attributes: 0x400, tag: 0x80000013),
          ..._entry(encodeUtf16('hidden'), attributes: 0x2, last: true),
        ]),
      );
      expect([for (final f in files) f.name], ['Größe 😀', 'link', 'stored elsewhere', 'hidden']);
      expect(files[0].size, 5);
      expect([for (final f in files) f.leadsAway], [false, true, false, false]);
      expect(files[3].isHidden, isTrue);
    });

    test('names that would lead somewhere else are left out', () {
      for (final bad in ['../../etc/passwd', r'..\..\x', 'a/b', 'a\u0000b', '', '..']) {
        expect(SmbClient.parseDirectory(_entry(encodeUtf16(bad), last: true)), isEmpty, reason: bad);
      }
    });

    test('with places that lie', () {
      final good = Uint8List.fromList([..._entry(encodeUtf16('one')), ..._entry(encodeUtf16('two'), last: true)]);
      void change(int at, int value) {
        final b = Uint8List.fromList(good);
        ByteData.sublistView(b).setUint32(at, value, Endian.little);
        expect(() => SmbClient.parseDirectory(b), _fails(SmbFailure.protocol), reason: '$at $value');
      }

      change(0, 1); // Into itself.
      change(0, 0xffffffff);
      change(60, 0xffffffff);
      change(60, 1000);
      for (var n = 0; n < 104; n++) {
        expect(() => SmbClient.parseDirectory(Uint8List.sublistView(good, 0, n)), _fails(SmbFailure.protocol));
      }
    });

    test('come to an end, even if the server does not', () async {
      final fake = _Fake((_, _, _) => (0, _listing(_entry(encodeUtf16('.'), last: true))));
      await expectLater(SmbClient(fake, host: 'x').list(_handle()).drain<void>(), _fails(SmbFailure.protocol));
      expect(fake.asked, lessThan(200));
      final part = [for (var i = 0; i < 2000; i++) ..._entry(encodeUtf16('$i'), last: i == 1999)];
      final names = _Fake((_, _, _) => (0, _listing(Uint8List.fromList(part))));
      await expectLater(SmbClient(names, host: 'x').list(_handle()).drain<void>(), _fails(SmbFailure.protocol));
      expect(names.asked, SmbClient.maxListed ~/ 2000 + 1);
    });

    test('a name longer than any can be', () {
      final long = encodeUtf16('a' * 600);
      expect(() => SmbClient.parseDirectory(_entry(long, last: true)), _fails(SmbFailure.protocol));
    });
  });

  group('content', () {
    test('more than was asked for is no answer', () async {
      final c = SmbClient(_Fake((_, _, _) => (0, _content(20))), host: 'x');
      await expectLater(c.read(_handle(), 0, 10), _fails(SmbFailure.protocol));
      expect(await c.read(_handle(), 0, 20), hasLength(20));
    });

    test('answers that are too short are asked for again', () async {
      // It has grown since it was opened.
      const known = 700001, size = 900001;
      final fake = _Fake((command, body, _) {
        if (command == SmbCommand.queryInfo) {
          final info = ByteWriter()
            ..zeros(40)
            ..u64(size)
            ..zeros(8);
          return (0, _listing(info.take()));
        }
        final r = ByteReader(body);
        final (length, offset) = (r.u32(4), r.u64(8));
        // Nobody asks past the end.
        expect(offset + length, lessThanOrEqualTo(size));
        return (0, _content(min(1 + length ~/ 3, size - offset)));
      });
      Future<int> count({int offset = 0, int? length}) => SmbClient(
        fake,
        host: 'x',
      ).readAll(_handle(known), offset: offset, length: length).fold(0, (n, p) => n + p.length);
      expect(await count(), size);
      expect(await count(offset: 5, length: 10), 10);
      expect(await count(offset: 800000), 100001);
      expect(await count(offset: 1000000), 0);
      expect(await count(length: 2000000), size);
    });

    test('a write the server cut short is a failure', () async {
      final answer =
          (ByteWriter()
                ..u16(17)
                ..u16(0)
                ..u32(9)
                ..zeros(9))
              .take();
      final c = SmbClient(_Fake((_, _, _) => (0, answer)), host: 'x');
      await c.write(_handle(), 0, Uint8List(9));
      await expectLater(c.write(_handle(), 0, Uint8List(10)), _fails(SmbFailure.refused));
    });

    test('a status that is neither yes nor no is no success', () async {
      final c = SmbClient(_Fake((_, _, _) => (0x00000104, List.filled(100, 0))), host: 'x');
      await expectLater(c.flush(_handle()), _fails(SmbFailure.protocol));
    });
  });

  test('refusals keep their number and say what they are', () {
    for (final (status, kind) in [
      (NtStatus.accessDenied, SmbFailure.accessDenied),
      (NtStatus.badNetworkName, SmbFailure.shareNotFound),
      (0xC000006D, SmbFailure.authFailed),
      (0xC0000072, SmbFailure.accountDisabled),
      (0xC0000234, SmbFailure.accountLocked),
      (0xC0000071, SmbFailure.passwordExpired),
      (0xC0000203, SmbFailure.lost),
      (0xC0001234, SmbFailure.refused),
    ]) {
      final e = refusal(status);
      expect((e.kind, e.status), (kind, status));
    }
  });

  group('the list of shares', () {
    Uint8List stub(List<(String, int)> shares, {int? count}) {
      final n = count ?? shares.length;
      final w = ByteWriter()
        ..u32(1)
        ..u32(1)
        ..u32(0x20000)
        ..u32(n)
        ..u32(0x20004)
        ..u32(n);
      for (final (_, type) in shares) {
        w
          ..u32(0x20008)
          ..u32(type)
          ..u32(0);
      }
      for (final (name, _) in shares) {
        final text = encodeUtf16('$name\u0000');
        w
          ..u32(text.length ~/ 2)
          ..u32(0)
          ..u32(text.length ~/ 2)
          ..add(text)
          ..align(4);
      }
      return (w
            ..u32(n)
            ..u32(0)
            ..u32(0))
          .take();
    }

    test('only folders for people', () {
      final all = Srvsvc.shares(
        stub([('Bilder', 0), ('drucker', 1), (r'IPC$', 0x80000003), (r'C$', 0x80000000), (r'mine$', 0), ('ü', 0)]),
      );
      expect(all, hasLength(6));
      expect(
        [
          for (final s in all)
            if (s.isFolder) s.name,
        ],
        ['Bilder', 'ü'],
      );
      expect(Srvsvc.shares(stub([])), isEmpty);
    });

    test('that lies about its length', () {
      for (final count in [2, 1000, 10001, 0xffffffff]) {
        expect(() => Srvsvc.shares(stub([('a', 0)], count: count)), _fails(SmbFailure.protocol));
      }
      final good = stub([('Bilder', 0), ('b', 0)]);
      for (var n = 0; n < good.length - 8; n++) {
        try {
          Srvsvc.shares(Uint8List.sublistView(good, 0, n));
        } on SmbException {
          // As it should be.
        }
      }
      final denied = Uint8List.fromList(good)..[good.length - 4] = 5;
      expect(() => Srvsvc.shares(denied), _fails(SmbFailure.accessDenied));
    });

    test('noise in every place only ever gives an error of ours', () {
      final r = Random(5);
      final good = stub([('Bilder', 0), ('b', 0)]);
      final directory = Uint8List.fromList([..._entry(encodeUtf16('one')), ..._entry(encodeUtf16('two'), last: true)]);
      for (var i = 0; i < 20000; i++) {
        for (final (bytes, parse) in [
          (good, Srvsvc.shares),
          (directory, SmbClient.parseDirectory),
          (Srvsvc.bind(), Srvsvc.checkBound),
          (Srvsvc.ask('x'), Srvsvc.content),
        ]) {
          final b = Uint8List.fromList(bytes);
          for (var k = 0; k < 1 + r.nextInt(4); k++) {
            b[r.nextInt(b.length)] = r.nextInt(256);
          }
          try {
            (parse as Function)(b);
          } on SmbException {
            // The only thing that may come out.
          }
        }
      }
    });
  });
}
