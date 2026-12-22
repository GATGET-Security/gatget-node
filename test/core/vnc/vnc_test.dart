import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/vnc/vnc.dart';
import 'package:gatget_node/core/vnc/vnc_auth.dart';

import '../../helpers/fake_rfb.dart';

void main() {
  (int, int, int) at(RfbClient c, int x, int y) {
    final i = (y * c.screen.width + x) * 4;
    final p = c.screen.pixels;
    expect(p[i + 3], 255);
    return (p[i], p[i + 1], p[i + 2]);
  }

  Future<(FakeRfb, RfbClient)> connect([FakeRfb? server]) async {
    final s = server ?? FakeRfb();
    final c = s.client;
    addTearDown(c.close);
    await c.ready;
    await c.nextFrame(changes: false);
    return (s, c);
  }

  test('answers the challenge like other VNC clients', () {
    // From the DES test vectors: key 0123456789ABCDEF encrypts
    // 4E6F772069732074 to 3FA40E8A984D4815. VNC reverses the bits of keys.
    int reverse(int b) => [for (var i = 0; i < 8; i++) (b >> i & 1) << (7 - i)].fold(0, (a, b) => a | b);
    final key = [0x01, 0x23, 0x45, 0x67].map(reverse).toList();
    expect(key.every((b) => b < 0x100), isTrue);
    final plain = Uint8List.fromList([0x4e, 0x6f, 0x77, 0x20, 0x69, 0x73, 0x20, 0x74]);
    // Only passwords of ASCII characters are possible; compare the known
    // vector of an empty one (key of zeros) instead: DES(0, 0) = 8CA64DE9C1B123A7.
    expect(vncResponse(Uint8List(8), ''), [0x8c, 0xa6, 0x4d, 0xe9, 0xc1, 0xb1, 0x23, 0xa7]);
    expect(vncResponse(plain, 'a'), isNot(vncResponse(plain, 'b')));
    // Only the first eight characters count.
    expect(vncResponse(plain, 'abcdefgh'), vncResponse(plain, 'abcdefghij'));
  });

  test('signs in and shows the picture', () async {
    final (s, c) = await connect();
    expect((c.screen.width, c.screen.height, c.name), (200, 100, 'VM'));
    expect(at(c, 0, 0), (10, 20, 30));
    expect(at(c, 199, 99), (10, 20, 30));
    final next = c.nextFrame();
    // Raw, then a copy of it.
    s.update([
      FakeRfb.rect(10, 10, 2, 1, 0, [1, 2, 3, 0, 4, 5, 6, 0]),
      FakeRfb.rect(100, 50, 2, 1, 1, [...FakeRfb.u16(10), ...FakeRfb.u16(10)]),
    ]);
    await next;
    expect(at(c, 11, 10), (4, 5, 6));
    expect(at(c, 100, 50), (1, 2, 3));
  });

  test('a wrong password is an error, not a hang', () async {
    final s = FakeRfb(typed: 'wrong');
    await expectLater(s.client.ready, throwsA(isA<VncAuthException>()));
    expect(s.closed, isTrue);
  });

  test('all kinds of ZRLE tiles', () async {
    final (s, c) = await connect();
    var next = c.nextFrame();
    s.update([
      // Raw tile 2×2.
      s.zrle(0, 0, 2, 2, [0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4]),
      // Palette of two: 1 bit each, rows padded to bytes.
      s.zrle(10, 0, 3, 2, [2, 9, 9, 9, 7, 7, 7, 0x40, 0xa0]),
      // Palette of five: 4 bits each.
      s.zrle(20, 0, 2, 1, [5, 1, 0, 0, 2, 0, 0, 3, 0, 0, 4, 0, 0, 5, 0, 0, 0x42]),
      // Runs across rows, 260 pixels.
      s.zrle(0, 20, 20, 13, [128, 8, 8, 8, 255, 4]),
      // Palette with runs: one single, one run of 3.
      s.zrle(40, 0, 2, 2, [130, 6, 6, 6, 5, 5, 5, 0, 0x81, 2]),
      // Two tiles side by side, 70 wide.
      s.zrle(100, 0, 70, 1, [1, 50, 50, 50, 1, 60, 60, 60]),
    ]);
    await next;
    expect([at(c, 0, 0).$1, at(c, 1, 0).$1, at(c, 0, 1).$1, at(c, 1, 1).$1], [1, 2, 3, 4]);
    expect([for (var x = 10; x < 13; x++) at(c, x, 0).$1], [9, 7, 9]);
    expect([for (var x = 10; x < 13; x++) at(c, x, 1).$1], [7, 9, 7]);
    expect([at(c, 20, 0).$1, at(c, 21, 0).$1], [5, 3]);
    expect([at(c, 0, 20).$1, at(c, 19, 32).$1, at(c, 20, 20).$1], [8, 8, 10]);
    expect([at(c, 40, 0).$1, at(c, 41, 0).$1, at(c, 41, 1).$1], [6, 5, 5]);
    expect([at(c, 163, 0).$1, at(c, 164, 0).$1, at(c, 170, 0).$1], [50, 60, 10]);

    // Another resolution.
    next = c.nextFrame();
    s.update([FakeRfb.rect(0, 0, 64, 32, -223, const [])]);
    await next;
    expect((c.screen.width, c.screen.height), (64, 32));
  });

  test('a hostile picture ends the connection, and nothing else', () async {
    final random = Random(1);
    final bad = <List<List<int>> Function(FakeRfb)>[
      (s) => [FakeRfb.rect(190, 0, 20, 1, 0, const [])],
      (s) => [
        FakeRfb.rect(0, 0, 10, 10, 1, [...FakeRfb.u16(195), ...FakeRfb.u16(0)]),
      ],
      (s) => [FakeRfb.rect(0, 0, 65535, 65535, -223, const [])],
      (s) => [FakeRfb.rect(0, 0, 10, 10, 16, FakeRfb.u32(0x7fffffff))],
      // A small packet that unpacks to 50 MB.
      (s) => [s.zrle(0, 0, 8, 8, List.filled(50 << 20, 0))],
      (s) => [
        s.zrle(0, 0, 2, 2, [128, 1, 1, 1, 200]),
      ],
      (s) => [
        s.zrle(0, 0, 2, 2, [130, 1, 1, 1, 2, 2, 2, 5]),
      ],
      (s) => [
        s.zrle(0, 0, 2, 2, [77]),
      ],
      (s) => [
        FakeRfb.rect(0, 0, 2, 2, 16, [...FakeRfb.u32(20), for (var i = 0; i < 20; i++) random.nextInt(256)]),
      ],
      (s) => [FakeRfb.rect(0, 0, 1, 1, 99, const [])],
    ];
    for (final (i, make) in bad.indexed) {
      final (s, c) = await connect();
      final next = c.nextFrame();
      final end = expectLater(c.done, throwsA(isA<VncProtocolException>()), reason: 'case $i');
      s.update(make(s));
      await end;
      await next;
      expect(s.closed, isTrue);
    }
  });

  test('a lost connection ends quietly', () async {
    final (s, c) = await connect();
    s.drop();
    await c.done;
    expect(c.closed, isTrue);
    c.key(scancode: 1, down: true); // Nothing to send to.
    expect(s.keys, isEmpty);
  });

  test('keys and mouse', () async {
    final (s, c) = await connect();
    c
      ..key(scancode: VncKey.delete.scancode, keysym: VncKey.delete.keysym, down: true)
      ..pointer(500, -3, buttons: 1);
    expect(s.keys, [(0xd3, true)]);
    expect(s.pointers, [(199, 0, 1)]);
    final (old, c2) = await connect(FakeRfb(extendedKeys: false));
    c2.key(scancode: VncKey.enter.scancode, keysym: VncKey.enter.keysym, down: false);
    expect(old.keys, [(0xff0d, false)]);
  });

  test('characters become keys of the layout of the VM', () {
    (int, bool, bool)? press(VncLayout l, String c) {
      final s = l.strokeFor(c);
      return s == null ? null : (s.key.scancode, s.shift, s.altGr);
    }

    expect(press(VncLayout.us, 'z'), (0x2c, false, false));
    expect(press(VncLayout.de, 'z'), (0x15, false, false));
    expect(press(VncLayout.us, '/'), (0x35, false, false));
    expect(press(VncLayout.de, '/'), (0x08, true, false));
    expect(press(VncLayout.de, '@'), (0x10, false, true));
    expect(press(VncLayout.de, '|'), (0x56, false, true));
    expect(press(VncLayout.de, '~'), (0x1b, false, true));
    expect(press(VncLayout.fr, 'a'), (0x10, false, false));
    expect(press(VncLayout.fr, '1'), (0x02, true, false));
    expect(press(VncLayout.fr, '@'), (0x0b, false, true));
    expect(press(VncLayout.fr, 'm'), (0x27, false, false));
    expect(press(VncLayout.us, 'ä'), isNull);
    expect(press(VncLayout.us, '\u0000'), isNull);
    expect(VncLayout.de.strokeFor('^')!.dead, isTrue);
    // Everything one needs in a shell.
    for (final layout in VncLayout.values) {
      for (var i = 0x20; i < 0x7f; i++) {
        expect(layout.strokeFor(String.fromCharCode(i)), isNotNull, reason: '${layout.name} ${String.fromCharCode(i)}');
      }
    }
  });

  test('keys of a connected keyboard', () {
    expect(VncKey.ofUsb(0x70004)!.scancode, 0x1e); // A
    expect(VncKey.ofUsb(0x7001d)!.scancode, 0x2c); // Z
    expect(VncKey.ofUsb(0x70028)!.scancode, 0x1c); // Enter
    expect(VncKey.ofUsb(0x70045)!.scancode, 0x58); // F12
    expect(VncKey.ofUsb(0x70052)!.scancode, 0xc8); // Up
    expect(VncKey.ofUsb(0x70064)!.scancode, 0x56); // < >
    expect(VncKey.ofUsb(0x700e6)!.scancode, 0xb8); // AltGr
    expect(VncKey.ofUsb(0x70048), isNull); // Pause
    expect(VncKey.ofUsb(0xc00e9), isNull); // Volume
  });

  group('a flood', () {
    /// Turns of the event loop while [work] runs.
    Future<int> turnsDuring(Future<void> work) async {
      var turns = 0;
      final t = Timer.periodic(Duration.zero, (_) => turns++);
      await work;
      t.cancel();
      return turns;
    }

    test('of small rectangles leaves the app its turn, and has an end', () async {
      final s = FakeRfb(width: 2000, height: 1000);
      await s.client.ready;
      await s.client.nextFrame();
      final copy = FakeRfb.rect(0, 0, 2000, 1000, 1, [0, 0, 0, 0]);
      final frame = s.client.nextFrame();
      s.update([for (var i = 0; i < 30; i++) copy]);
      expect(await turnsDuring(frame), greaterThan(5));
      s.update([for (var i = 0; i < 200; i++) copy]);
      await expectLater(s.client.done, throwsA(isA<VncProtocolException>()));
    });

    test('ends when the console is closed', () async {
      final s = FakeRfb(width: 2000, height: 1000);
      await s.client.ready;
      await s.client.nextFrame();
      final before = s.client.revision;
      for (var i = 0; i < 100; i++) {
        s.update([
          FakeRfb.rect(0, 0, 2000, 1000, 1, [0, 0, 0, 0]),
        ]);
      }
      await Future<void>.delayed(Duration.zero);
      await s.client.close();
      await s.client.done;
      expect(s.client.revision - before, lessThan(50));
    });

    test('of single bytes is no more work than the same bytes at once', () async {
      final s = FakeRfb(width: 200, height: 200);
      await s.client.ready;
      await s.client.nextFrame();
      final frame = s.client.nextFrame();
      s.send([0, 0, 0, 1, ...FakeRfb.rect(0, 0, 200, 200, 0, List.filled(160000, 7))], chunk: 1);
      final watch = Stopwatch()..start();
      await frame;
      // It was half a minute when every byte moved all others.
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
      expect(s.client.screen.pixels[0], 7);
    });
  });

  test('a name for the keys of a connected keyboard', () {
    final a = VncKey.ofUsb(0x70004)!;
    expect(a.named('A').keysym, 0x41);
    expect(a.named('ж').keysym, 0x1000436);
    expect(a.named('Shift Left').keysym, 0);
    expect(a.named('\u0001').keysym, 0);
    expect(VncKey.enter.named('\r'), VncKey.enter);
  });
}
