@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/data/demo/demo_shell.dart';
import 'package:gatget_node/data/live/termproxy_session.dart';
import 'package:gatget_node/data/terminal_output.dart';

/// Gives pending I/O and microtasks time to run, like the asynchronous steps
/// between a session being created and the terminal subscribing to it.
Future<void> _laterSubscribe() => Future<void>.delayed(const Duration(milliseconds: 150));

void main() {
  test('output that arrives before anyone listens is kept, in order', () async {
    final out = TerminalOutput()
      ..add('login: ')
      ..add('')
      ..add('banner');
    await _laterSubscribe();
    out.close();
    expect(await out.stream.join(), 'login: banner');
  });

  test('closing before anyone listened does not hang', () async {
    final out = TerminalOutput()..close();
    expect(await out.stream.toList().timeout(const Duration(seconds: 1)), isEmpty);
  });

  test('a console that greets immediately loses nothing (termproxy)', () async {
    // Local plain WebSocket on 127.0.0.1 that answers the login with "OK",
    // a banner and a prompt right away, as a fast node does.
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((req) async {
      // Closed by the server's force close in the tear-down.
      // ignore: close_sinks
      final ws = await WebSocketTransformer.upgrade(req);
      ws.add('OK');
      ws.add('Linux pve 6.8.12 #1 SMP\r\n');
      ws.add('root@pve:~# ');
    });

    // Owned (and closed) by the session.
    // ignore: close_sinks
    final socket = await WebSocket.connect('ws://127.0.0.1:${server.port}');
    final session = TermProxySession.attach(socket);
    await _laterSubscribe();
    final received = StringBuffer();
    final sub = session.output.listen(received.write);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(received.toString(), 'Linux pve 6.8.12 #1 SMP\r\nroot@pve:~# ');
    expect(session.confirmed, isTrue);
    await session.close();
    await sub.cancel();
  });

  test('the demo shell greeting survives a late subscriber', () async {
    final shell = DemoShellSession(hostname: 'pve', isNode: true, guests: () => const []);
    await _laterSubscribe();
    final received = StringBuffer();
    final sub = shell.output.listen(received.write);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(received.toString(), contains('GATGET Node demo shell'));
    await shell.close();
    await sub.cancel();
  });

  group('termproxy login confirmation', () {
    Future<TermProxySession> serve(Future<void> Function(WebSocket ws) behave) async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((req) async => behave(await WebSocketTransformer.upgrade(req)));
      return TermProxySession.attach(await WebSocket.connect('ws://127.0.0.1:${server.port}'));
    }

    test('a console closed before "OK" is refused, not lost', () async {
      final session = await serve((ws) => ws.close(WebSocketStatus.policyViolation));
      await session.done.timeout(const Duration(seconds: 2));
      expect(session.confirmed, isFalse);
      expect(session.lostConnection, isFalse, reason: 'no automatic reconnect for a refused login');
    });

    test('other first output is shown but does not confirm the login', () async {
      final session = await serve((ws) async {
        ws.add('permission denied\r\n');
        await ws.close();
      });
      final text = await session.output.join().timeout(const Duration(seconds: 2));
      expect(text, 'permission denied\r\n');
      expect(session.confirmed, isFalse);
      expect(session.lostConnection, isFalse);
    });

    test('a confirmed console that drops is lost (and may reconnect)', () async {
      // Minimal WebSocket server on a raw socket, so the connection can be
      // cut without any close frame – like Wi-Fi dropping out.
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);
      server.listen((socket) {
        final request = StringBuffer();
        socket.listen((bytes) {
          request.write(utf8.decode(bytes, allowMalformed: true));
          if (!request.toString().contains('\r\n\r\n')) return;
          final key = RegExp(r'Sec-WebSocket-Key: (\S+)', caseSensitive: false).firstMatch('$request')![1]!;
          final accept = base64.encode(sha1.convert(utf8.encode('${key}258EAFA5-E914-47DA-95CA-C5AB0DC85B11')).bytes);
          socket
            ..write('HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n')
            ..write('Sec-WebSocket-Accept: $accept\r\n\r\n')
            ..add([0x81, 0x02, 0x4F, 0x4B]); // text frame "OK"
          Timer(const Duration(milliseconds: 50), socket.destroy);
        });
      });
      final session = TermProxySession.attach(await WebSocket.connect('ws://127.0.0.1:${server.port}'));
      final out = session.output.listen((_) {});
      addTearDown(out.cancel);
      await session.done.timeout(const Duration(seconds: 2));
      expect(session.confirmed, isTrue);
      expect(session.lostConnection, isTrue);
    });
  });
}
