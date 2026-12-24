import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';

final class _Nobody implements SshPrompter {
  @override
  dynamic noSuchMethod(Invocation i) => fail('nobody is asked before there is a host');
}

void main() {
  group('why a host is out of reach', () {
    Future<SshObstacle?> reach(int port, {Duration timeout = const Duration(seconds: 5)}) async {
      final host = SshHost(id: 'h', name: 'h', host: '127.0.0.1', port: port, username: 'u');
      try {
        await withSshClient<void>(
          host: host,
          credentials: const SshCredentials(password: 'not-a-real-password'),
          prompter: _Nobody(),
          onPin: (_) async => fail('nothing to remember'),
          timeout: timeout,
          use: (_) async => fail('nothing to use'),
        );
      } on SshUnreachableException catch (e) {
        expect(e.address, '127.0.0.1:$port');
        expect('$e', isNot(contains('127.0.0.1')), reason: 'addresses stay out of messages that are logged');
        return e.obstacle;
      }
      return null;
    }

    test('nothing listens there', () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = server.port;
      await server.close();
      expect(await reach(port), SshObstacle.refused);
    });

    test('something else than SSH answers', () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);
      server.listen((s) {
        s.write('HTTP/1.1 400 Bad Request\r\nConnection: close\r\n\r\n');
        s.close().ignore();
      });
      expect(await reach(server.port), SshObstacle.notSsh);
    });

    test('it says nothing at all', () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final open = <Socket>[];
      addTearDown(() {
        for (final s in open) {
          s.destroy();
        }
        return server.close();
      });
      server.listen(open.add);
      expect(await reach(server.port, timeout: const Duration(seconds: 1)), SshObstacle.silent);
    });

    test('the numbers of all platforms', () {
      SshObstacle? of(int code, [String message = 'Connection failed']) =>
          obstacleOf(SocketException(message, osError: OSError('', code)));
      expect([111, 61, 10061].map(of), everyElement(SshObstacle.refused));
      expect([101, 113, 51, 65, 10051, 10065].map(of), everyElement(SshObstacle.noRoute));
      expect([110, 60, 10060].map(of), everyElement(SshObstacle.silent));
      expect(of(7, "Failed host lookup: 'x.invalid'"), SshObstacle.unknownName);
      expect(of(13), isNull);
    });
  });

  group('a terminal in a directory', () {
    test('no path means anything to the shell', () async {
      final base = await Directory.systemTemp.createTemp('gn');
      addTearDown(() => base.delete(recursive: true));
      final parent = await base.resolveSymbolicLinks();
      for (final name in [
        'plain',
        'with space',
        "it's",
        "''; touch evil; '",
        r'$(touch evil)',
        '`touch evil`',
        '"; touch evil; "',
        '-rf',
        r'$HOME',
        'a & touch evil',
        '*',
        'Übung',
      ]) {
        final directory = await Directory('$parent/$name').create();
        final command = SshTerminalSession.shellIn(directory.path);
        // The shell it starts only says where it is.
        final where = File('$parent/where')..writeAsStringSync('#!/bin/sh\npwd\n');
        await Process.run('chmod', ['+x', where.path]);
        for (final shell in ['sh', 'bash']) {
          final r = await Process.run(
            shell,
            ['-c', command],
            environment: {'SHELL': where.path},
            workingDirectory: parent,
          );
          expect((r.stdout as String).trimRight(), directory.path, reason: '$shell: $name ${r.stderr}');
        }
        expect(File('$parent/evil').existsSync() || File('${directory.path}/evil').existsSync(), isFalse);
      }
    });

    test('what shells read differently even in quotes is refused', () {
      for (final path in [
        '',
        'etc',
        '~',
        '/a\nb',
        '/a\x1bb',
        r'/a\b',
        '/a!b',
        '/C:/a&b',
        '/c:',
        '/a\u0085b',
        '/a\ufffdb',
        '/${'x' * 4096}',
      ]) {
        expect(SshTarget.canStartIn(path), isFalse, reason: path);
        expect(() => SshTerminalSession.shellIn(path), throwsA(isA<SshException>()));
      }
      expect(SshTarget.canStartIn('/'), isTrue);
    });
  });
}
