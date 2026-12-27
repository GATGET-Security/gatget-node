// Runs the SMB client and the file manager's rules against real, DISPOSABLE
// Samba servers made by disposable_samba.sh.
//
//   tool/smb/disposable_samba.sh gn-smb-a /tmp/gn-smb-a
//   GN_SMB=gn-smb-a GN_SMB_DIR=/tmp/gn-smb-a flutter test tool/smb/smb_e2e_test.dart
@Timeout(Duration(minutes: 3))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/core/smb/smb.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/data/files/share_exception.dart';
import 'package:gatget_node/data/files/smb_fs.dart';

final _name = Platform.environment['GN_SMB'] ?? '';
final _dir = Platform.environment['GN_SMB_DIR'] ?? '';
late final Map<String, String> _env;

/// What a person would do on the server itself.
Future<String> _sh(String command) async {
  final p = await Process.start('docker', ['exec', '-i', _name, '/bin/bash', '-e', '-s']);
  p.stdin.add(utf8.encode('umask 022\nexport LC_ALL=C.UTF-8\n$command'));
  await p.stdin.close();
  final out = p.stdout.transform(const Utf8Decoder(allowMalformed: true)).join();
  final err = p.stderr.transform(utf8.decoder).join();
  if (await p.exitCode != 0) fail('$command\n${await out}\n${await err}');
  return (await out).trim();
}

int _port(int server) => int.parse(_env['PORT_$server']!);

Future<SmbConnection> _connect({
  int server = 4450,
  int? port,
  String user = 'tester',
  String domain = '',
  String? password,
  bool encrypted = false,
  bool guest = false,
  List<String> shares = const [],
  Duration timeout = const Duration(seconds: 15),
  Duration patience = const Duration(seconds: 30),
}) => SmbConnection.connect(
  _host(server: server, port: port, user: user, domain: domain, encrypted: encrypted, guest: guest, shares: shares),
  password ?? _env['PASSWORD']!,
  timeout: timeout,
  patience: patience,
);

ShareHost _host({
  int server = 4450,
  int? port,
  String user = 'tester',
  String domain = '',
  bool encrypted = false,
  bool guest = false,
  List<String> shares = const [],
}) => ShareHost.smb(
  id: 'test',
  name: 'test',
  host: '127.0.0.1',
  port: port ?? _port(server),
  username: user,
  domain: domain,
  encrypted: encrypted,
  guest: guest,
  shares: shares,
);

Matcher _throws(FileFailure kind, [String? detail]) => throwsA(
  isA<RemoteFsException>()
      .having((e) => e.kind, 'kind', kind)
      .having((e) => e.detail, 'detail', detail == null ? anything : contains(detail)),
);
Matcher _refuses(ShareFailure kind) => throwsA(isA<ShareException>().having((e) => e.kind, 'kind', kind));
Uint8List _bytes(String s) => Uint8List.fromList(utf8.encode(s));
Uint8List _noise(int n, [int seed = 7]) {
  final r = Random(seed);
  final out = Uint8List(n);
  final words = Uint32List.sublistView(out, 0, n & ~3);
  for (var i = 0; i < words.length; i++) {
    words[i] = r.nextInt(1 << 32);
  }
  for (var i = n & ~3; i < n; i++) {
    out[i] = r.nextInt(256);
  }
  return out;
}

Future<Uint8List> _all(RemoteFs fs, String path) async {
  final out = BytesBuilder(copy: false);
  await for (final c in fs.read(path)) {
    out.add(c);
  }
  return out.takeBytes();
}

Future<String> _content(RemoteFs fs, String path) async => utf8.decode(await _all(fs, path));

Stream<Uint8List> Function(int) _source(Uint8List content) => (offset) async* {
  for (var i = offset; i < content.length; i += 32768) {
    yield Uint8List.sublistView(content, i, min(i + 32768, content.length));
  }
};

/// The network between the app and the server, with everything that can happen
/// there.
final class _Wire {
  _Wire._(this._listener, this.target);
  final ServerSocket _listener;
  final int target;
  final _sockets = <Socket>[];
  int toServer = 0, toClient = 0;

  /// The connection breaks after so many bytes to the server.
  int? cutAfter;

  /// Nothing goes through any more, and nobody is told.
  bool silent = false;

  /// Changes what passes, with the place it begins at.
  Uint8List Function(Uint8List data, int at)? changeToServer, changeToClient;
  int get port => _listener.port;

  static Future<_Wire> to(int port) async {
    final w = _Wire._(await ServerSocket.bind('127.0.0.1', 0), port);
    w._listener.listen(w._accept);
    addTearDown(w.close);
    return w;
  }

  Future<void> _accept(Socket client) async {
    toServer = toClient = 0;
    // ignore: close_sinks
    final server = await Socket.connect('127.0.0.1', target);
    _sockets.addAll([client, server]);
    void end() {
      if (silent) return;
      client.destroy();
      server.destroy();
    }

    for (final s in [client, server]) {
      s.setOption(SocketOption.tcpNoDelay, true);
      unawaited(s.done.then((_) {}, onError: (Object _) => end()));
    }
    // What was silenced once stays silent, also when the wire is mended.
    var dead = false;
    client.listen(
      (data) {
        if (dead = dead || silent) return;
        var d = changeToServer?.call(data, toServer) ?? data;
        if (cutAfter case final most? when toServer + d.length > most) {
          d = Uint8List.sublistView(d, 0, max(0, most - toServer));
          server.add(d);
          unawaited(server.flush().then((_) => end(), onError: (Object _) {}));
          return;
        }
        toServer += d.length;
        server.add(d);
      },
      onDone: () => dead ? null : end(),
      onError: (Object _) => end(),
    );
    server.listen(
      (data) {
        if (dead = dead || silent) return;
        final d = changeToClient?.call(data, toClient) ?? data;
        toClient += d.length;
        client.add(d);
      },
      onDone: () => dead ? null : end(),
      onError: (Object _) => end(),
    );
  }

  Future<void> close() async {
    await _listener.close();
    for (final s in _sockets) {
      s.destroy();
    }
  }
}

/// Turns one bit at the place [where].
Uint8List Function(Uint8List, int) _flip(int where) =>
    (data, at) => where < at || where >= at + data.length ? data : (Uint8List.fromList(data)..[where - at] ^= 0x10);

void main() {
  if (_name.isEmpty) {
    test('skipped', () {}, skip: 'needs disposable_samba.sh');
    return;
  }
  late SmbConnection connection;
  late RemoteFs fs;
  late FileOperations ops;

  /// The same directory: as the app sees it, and on the server.
  late String base, there;
  var n = 0;

  Future<void> use(SmbConnection c) async {
    addTearDown(c.close);
    connection = c;
    fs = await c.open();
    ops = FileOperations(fs);
  }

  setUpAll(() {
    if (!_name.startsWith('gn-smb-')) throw StateError('not a disposable server: $_name');
    _env = {
      for (final l in File('$_dir/server.env').readAsLinesSync())
        if (l.contains('=')) l.substring(0, l.indexOf('=')): l.substring(l.indexOf('=') + 1),
    };
  });
  setUp(() async {
    final d = 't${n++}-${Random().nextInt(1 << 30)}';
    base = '/data/$d';
    there = '/srv/data/$d';
    await _sh('install -d -o tester $there');
  });

  Future<List<String>> names([String? dir]) async =>
      (await _sh('ls -A1 ${dir ?? there}')).split('\n').where((l) => l.isNotEmpty).toList();
  Future<String> sum(String path) async => (await _sh('sha256sum "$path"')).split(' ').first.replaceFirst(r'\', '');
  Future<TreeScan> scan(List<String> paths, {bool deletion = false}) async =>
      ops.scan([for (final p in paths) await fs.stat(p, followLinks: false)], forDeletion: deletion);

  group('versions', () {
    const servers = {
      4450: ('3.1.1', 'AES-128-GCM'),
      4451: ('2.1', 'HMAC-SHA256'),
      4452: ('3.0', 'AES-128-CCM'),
      4453: ('3.0.2', 'AES-128-CCM'),
      4454: ('3.1.1', 'AES-128-GCM'),
      4455: ('3.1.1', 'AES-128-CMAC'),
      4459: ('3.1.1', 'AES-128-CCM'),
      4460: ('3.1.1', 'AES-256-GCM'),
      4461: ('3.1.1', 'AES-256-CCM'),
      4462: ('3.0', 'AES-128-CMAC'),
    };
    // Those with a cipher; the others only sign.
    final encrypts = {for (final MapEntry(:key, :value) in servers.entries) key: RegExp('[GC]CM').hasMatch(value.$2)};

    for (final MapEntry(key: server, value: (dialect, protection)) in servers.entries) {
      test('$server: SMB $dialect with $protection, there and back', () async {
        if (server == 4455 && !(await _sh('smbd --version')).contains('4.19')) {
          // Others offer GMAC.
          await use(await _connect(server: server));
          expect(connection.protection, anyOf('AES-128-CMAC', 'AES-128-GMAC'));
        } else {
          await use(await _connect(server: server));
          expect((connection.dialect, connection.protection), (dialect, protection));
        }
        expect((connection.isEncrypted, connection.isSigned, connection.isGuest), (encrypts[server], true, false));
        // Several requests, and lengths that are no whole blocks.
        for (final size in [0, 1, 15, 16, 17, 65535, 3 * 1024 * 1024 + 5]) {
          final content = _noise(size);
          await ops.writeFile(target: '$base/$size', open: _source(content), size: size, verify: true);
          expect(await sum('$there/$size'), sha256.convert(content).toString());
        }
        expect(await fs.list(base), hasLength(7));
      });

      test('$server: encryption demanded', () async {
        if (encrypts[server]!) {
          await use(await _connect(server: server, encrypted: true));
          expect(connection.isEncrypted, isTrue);
          await fs.list('/data');
        } else {
          // Before anything about the user was sent.
          final wire = await _Wire.to(_port(server));
          await expectLater(_connect(port: wire.port, encrypted: true), _refuses(ShareFailure.notEncrypted));
          expect(wire.toServer, lessThan(300));
        }
      });
    }

    test('is found without a sign-in, one of SMB1 is not', () async {
      expect(await SocketTransport.greet('127.0.0.1', port: _port(4450)), '3.1.1');
      await expectLater(SocketTransport.greet('127.0.0.1', port: _port(4456)), throwsA(isA<SmbException>()));
    });

    test('a server of SMB1 is not spoken to', () async {
      await expectLater(_connect(server: 4456), _refuses(ShareFailure.outdated));
    });

    test('a share that wants encryption, over an old version', () async {
      final c = await SmbClient.connect(
        SmbLogin(
          host: '127.0.0.1',
          port: _port(4450),
          user: 'tester',
          password: _env['PASSWORD']!,
          dialects: const [SmbDialect.v210],
        ),
      );
      addTearDown(c.close);
      await expectLater(
        c.tree('secret'),
        throwsA(
          isA<SmbException>().having(
            (e) => e.kind,
            'kind',
            anyOf(SmbFailure.encryptionRequired, SmbFailure.accessDenied),
          ),
        ),
      );
      await use(await _connect());
      expect(await fs.list('/secret'), isNotEmpty);
    });

    test('not Samba: impacket, which only knows 2.0.2', () async {
      if (_env['IMPACKET'] == null) return markTestSkipped('impacket is not there');
      final c = await SmbClient.connect(
        SmbLogin(
          host: '127.0.0.1',
          port: _port(4470),
          user: 'tester',
          password: _env['PASSWORD']!,
          dialects: const [0x0202],
        ),
      );
      addTearDown(c.close);
      expect((await c.shares()).where((s) => s.isFolder).map((s) => s.name), ['DATA']);
      final t = await c.tree('DATA');
      final content = _noise(300000);
      const all = SmbAccess.readData | SmbAccess.writeData | SmbAccess.readAttributes | SmbAccess.delete;
      final name = 'f${Random().nextInt(1 << 30)}';
      await c.withHandle(c.open(t, name, access: all, sharing: SmbSharing.all, kind: SmbKind.file, create: true), (
        h,
      ) async {
        for (var i = 0; i < content.length; i += c.writeSize) {
          await c.write(h, i, Uint8List.sublistView(content, i, min(i + c.writeSize, content.length)));
        }
      }, changed: true);
      await c.withHandle(c.open(t, name, access: all, sharing: SmbSharing.all), (h) async {
        expect([await for (final p in c.readAll(h)) ...p], content);
        await c.delete(h);
      }, changed: true);
      expect(await _sh('ls /srv/impacket | grep -c $name || true'), '0');
    });
  });

  group('signing in', () {
    test('wrong password, unknown user, switched off account', () async {
      await expectLater(_connect(password: 'wrong'), _refuses(ShareFailure.signIn));
      await expectLater(_connect(password: ''), _refuses(ShareFailure.signIn));
      await expectLater(_connect(user: 'nobody-here'), _refuses(ShareFailure.signIn));
      await expectLater(_connect(user: 'disabled'), _refuses(ShareFailure.account));
    });

    test('with a domain, in both places; letters of any size; a password with an umlaut', () async {
      await (await _connect(user: r'WORKGROUP\tester')).close();
      await (await _connect(domain: 'WORKGROUP')).close();
      await (await _connect(user: 'TESTER')).close();
      await use(await _connect(user: 'other', password: 'Zwölf€${_env['PASSWORD']}'));
      expect(await _content(fs, '/closed/file.txt'), 'secret\n');
    });

    test('a server that takes strangers for guests is refused, unless a guest was wanted', () async {
      await expectLater(_connect(server: 4457, user: 'nobody-here'), _refuses(ShareFailure.guest));
      await use(await _connect(server: 4457));
      expect(connection.isGuest, isFalse);
      await use(await _connect(server: 4457, guest: true));
      expect((connection.isGuest, connection.isSigned, connection.protection), (true, false, 'none'));
      expect(await _content(fs, '/open/file.txt'), 'hello\n');
      await expectLater(fs.list('/data'), _throws(FileFailure.permission));
      await expectLater(_connect(server: 4457, guest: true, encrypted: true), _refuses(ShareFailure.notEncrypted));
      await expectLater(_connect(guest: true), _refuses(ShareFailure.signIn));
    });

    test('nobody there, the wrong service, silence', () async {
      final gone = await ServerSocket.bind('127.0.0.1', 0);
      final port = gone.port;
      await gone.close();
      await expectLater(_connect(port: port), _refuses(ShareFailure.unreachable));

      Future<int> says(void Function(Socket s) what) async {
        final server = await ServerSocket.bind('127.0.0.1', 0);
        addTearDown(server.close);
        server.listen((s) {
          s.listen((_) {}, onError: (Object _) {});
          what(s);
        });
        return server.port;
      }

      const soon = Duration(seconds: 1);
      final ssh = await says((s) => s.write('SSH-2.0-OpenSSH_9.6\r\n'));
      await expectLater(_connect(port: ssh, timeout: soon), _refuses(ShareFailure.wrongService));
      await expectLater(_connect(port: await says((_) {}), timeout: soon), _refuses(ShareFailure.timeout));
      final old = await says((s) => s.add([0, 0, 0, 36, 0xff, 0x53, 0x4d, 0x42, 0x72, ...List.filled(31, 0)]));
      await expectLater(_connect(port: old, timeout: soon), _refuses(ShareFailure.outdated));
    });

    test('step by step', () async {
      Future<List<String>> steps(ShareHost host, [String? password]) async => [
        await for (final s in SmbConnection.diagnose(host, password ?? _env['PASSWORD']!))
          '${s.step.name} ${s.failure?.kind.name ?? 'ok'}',
      ];
      expect(await steps(_host()), ['name ok', 'port ok', 'negotiation ok', 'signIn ok', 'shares ok']);
      expect(await steps(_host(), 'x'), ['name ok', 'port ok', 'negotiation ok', 'signIn signIn']);
      expect(await steps(_host(server: 4456)), ['name ok', 'port ok', 'negotiation outdated']);
      expect(await steps(_host(server: 4455, encrypted: true)), ['name ok', 'port ok', 'negotiation notEncrypted']);
      expect(await steps(_host(port: 1)), ['name ok', 'port unreachable']);
      expect((await steps(_host(shares: ['nope']))).last, 'shares notFound');
      expect((await steps(_host(server: 4458))).last, 'shares forbidden');
      final nowhere = ShareHost.smb(id: 'x', name: 'x', host: 'no-such-host.invalid');
      expect(await steps(nowhere), ['name unreachable']);
    });
  });

  group('somebody in between', () {
    for (final server in [4450, 4451, 4452, 4455]) {
      test('$server: one changed bit in what the server sends ends the connection', () async {
        final content = _noise(400000);
        await File('$_dir/noise').writeAsBytes(content);
        await _sh('head -c 400000 /dev/urandom >$there/f; chown tester $there/f');
        for (final place in [30, 90, 1000, 70001, 399999]) {
          final wire = await _Wire.to(_port(server));
          final c = await _connect(port: wire.port);
          addTearDown(c.close);
          final f = await c.open();
          await f.stat('$base/f');
          wire.changeToClient = _flip(wire.toClient + place);
          await expectLater(_all(f, '$base/f'), _throws(FileFailure.lost), reason: '$place');
          expect(c.isClosed, isTrue);
          expect(c.problem?.kind, isIn([ShareFailure.tampered, ShareFailure.other]), reason: '$place');
        }
      });

      test('$server: and one in what the app sends never reaches a file', () async {
        final wire = await _Wire.to(_port(server));
        final c = await _connect(port: wire.port, patience: const Duration(seconds: 3));
        addTearDown(c.close);
        final f = await c.open();
        final w = await f.create('$base/f');
        wire.changeToServer = _flip(wire.toServer + 5000);
        await expectLater(() async {
          await w.add(_noise(20000));
          await w.close();
        }(), throwsA(isA<RemoteFsException>()));
        expect(await _sh('stat -c %s $there/f'), '0');
      });
    }

    test('any changed bit while signing in is noticed', () async {
      for (final server in [4450, 4452]) {
        final measure = await _Wire.to(_port(server));
        await (await _connect(port: measure.port)).close();
        for (var i = 4; i < 700; i += 23) {
          for (final toServer in [true, false]) {
            final wire = await _Wire.to(_port(server));
            toServer ? wire.changeToServer = _flip(i) : wire.changeToClient = _flip(i);
            try {
              final c = await _connect(port: wire.port, timeout: const Duration(seconds: 3));
              // What has no meaning may differ (the clock of the server, the
              // number of a message), if everything that counts is as agreed.
              expect((c.isEncrypted, c.isSigned), (true, true), reason: '$server $toServer $i');
              expect(c.dialect, server == 4450 ? '3.1.1' : '3.0');
              await c.close();
            } on ShareException {
              // As it should be.
            }
            await wire.close();
          }
        }
      }
    });

    test('nobody talks the two into an older version or out of encryption', () async {
      Uint8List offer(Uint8List data, int at) {
        if (at != 0) return data;
        final d = Uint8List.fromList(data);
        // Four versions from 100 on; all of them become 2.1.
        for (var i = 0; i < 4; i++) {
          d.setAll(4 + 100 + 2 * i, [0x10, 0x02]);
        }
        return d;
      }

      final older = await _Wire.to(_port(4450))
        ..changeToServer = offer;
      await expectLater(
        _connect(port: older.port),
        throwsA(isA<ShareException>().having((e) => e.kind, 'kind', isIn([ShareFailure.tampered, ShareFailure.lost]))),
      );
      final plain = await _Wire.to(_port(4452))
        // "Encryption" in what the server can do.
        ..changeToClient = (data, at) => at != 0 ? data : (Uint8List.fromList(data)..[4 + 64 + 24] &= ~0x40);
      await expectLater(_connect(port: plain.port), _refuses(ShareFailure.tampered));
      final contexts = await _Wire.to(_port(4450))
        // The same for 3.1.1, where the cipher stands in a list at the end.
        ..changeToClient = (data, at) {
          if (at != 0) return data;
          final d = Uint8List.fromList(data);
          for (var i = 4 + 128; i + 12 < d.length; i += 4) {
            if (d[i] == 2 && d[i + 1] == 0 && d[i + 2] == 4 && d[i + 8] == 1) d[i + 10] = 0;
          }
          return d;
        };
      await expectLater(_connect(port: contexts.port), _refuses(ShareFailure.tampered));
    });
  });

  group('shares', () {
    test('are the directories of the top, without the hidden ones', () async {
      await use(await _connect());
      expect(await fs.home(), '/');
      final shares = await fs.list('/');
      expect([for (final s in shares) s.name]..sort(), [
        'Größe ß 日本',
        'closed',
        'data',
        'open',
        'readonly',
        'second',
        'secret',
        'small',
      ]);
      expect(shares.every((s) => s.type == RemoteFileType.directory && s.path == '/${s.name}'), isTrue);
      expect(await _content(fs, '/Größe ß 日本/file.txt'), 'hello\n');
      await use(await _connect(shares: [r'hidden$', 'DATA']));
      final more = [for (final s in await fs.list('/')) s.name];
      expect(more, contains(r'hidden$'));
      expect(more.where((s) => s.toLowerCase() == 'data'), ['data']);
      expect(await _content(fs, r'/hidden$/file.txt'), 'hello\n');
    });

    test('that nobody may list are those the user knows', () async {
      await use(await _connect(server: 4458));
      await expectLater(fs.list('/'), _throws(FileFailure.permission));
      expect(await fs.list('/open'), isNotEmpty);
      await use(await _connect(server: 4458, shares: ['data', 'open']));
      expect([for (final s in await fs.list('/')) s.name], ['data', 'open']);
    });

    test('unknown, closed, read-only', () async {
      await use(await _connect());
      for (final p in ['/nope', '/nope/x', r'/IPC$']) {
        await expectLater(fs.stat(p), _throws(FileFailure.notFound), reason: p);
      }
      await expectLater(fs.list('/closed'), _throws(FileFailure.permission));
      expect(await _content(fs, '/readonly/file.txt'), 'read me\n');
      await expectLater(fs.create('/readonly/new'), _throws(FileFailure.readOnly));
      await expectLater(fs.makeDirectory('/readonly/new'), _throws(FileFailure.readOnly));
      await expectLater(fs.removeFile('/readonly/file.txt'), _throws(FileFailure.readOnly));
      expect((await fs.fileSystem('/readonly'))!.readOnly, isTrue);
      expect((await fs.fileSystem('/data'))!.readOnly, isFalse);
      expect(await fs.fileSystem('/'), isNull);
    });

    test('cannot be created, renamed or deleted', () async {
      await use(await _connect());
      for (final f in [
        () => fs.makeDirectory('/new'),
        () => fs.removeDirectory('/data'),
        () => fs.rename('/data', '/other'),
        () => fs.rename('$base/x', '/x'),
        () => fs.create('/file'),
        () => fs.removeDirectory('/'),
      ]) {
        await expectLater(f(), throwsA(isA<RemoteFsException>()));
      }
      await expectLater(ops.scan([await fs.stat('/data')], forDeletion: true), _throws(FileFailure.protected));
    });
  });

  group('looking', () {
    test('names, sizes, times and marks', () async {
      await use(await _connect());
      final long = '${'ü' * 125}.text', emoji = '😀 日本語 ümlaut.md';
      await _sh('''
cd $there; printf hello >'with space.txt'; printf x >'\$(touch pwned);'"'"'.txt'; printf x >'-rf'
printf 1 >'$long'; printf 2 >'$emoji'; mkdir sub; printf x >.dot
touch -d '2024-02-29 12:34:56.789 UTC' 'with space.txt'; chown -R tester .
''');
      final files = {for (final f in await fs.list(base)) f.name: f};
      expect(files.keys, {'with space.txt', "\$(touch pwned);'.txt", '-rf', long, emoji, 'sub', '.dot'});
      expect(utf8.encode(long).length, 255);
      final f = files['with space.txt']!;
      expect((f.type, f.size, f.mode, f.uid, f.version), (RemoteFileType.file, 5, null, null, null));
      expect(f.modified, DateTime.utc(2024, 2, 29, 12, 34, 56));
      expect(files['sub']!.type, RemoteFileType.directory);
      expect((files['.dot']!.isHidden, files['.dot']!.isMarkedHidden), (true, true));
      expect(await _content(fs, '$base/$long'), '1');
      expect(await _content(fs, '$base/$emoji'), '2');
      // One file looks the same from every side.
      for (final f in files.values) {
        for (final other in [await fs.stat(f.path), await fs.stat(f.path, followLinks: false)]) {
          expect(FileOperations.isSame(f, other), isTrue, reason: f.name);
          expect(f.isMarkedHidden, other.isMarkedHidden);
        }
        if (f.type != RemoteFileType.file) continue;
        final open = await fs.openForAttributes(f.path);
        expect(FileOperations.isSame(f, await open.stat()), isTrue, reason: f.name);
        await open.abort();
      }
    });

    test('names Windows does not know are never opened as another file', () async {
      await use(await _connect());
      await _sh('cd $there; echo right >a; echo wrong >"a."; echo x >"b:c"; echo x >"q?"');
      final files = await fs.list(base);
      // The server makes up names for the others.
      expect(files, hasLength(4));
      for (final f in files) {
        expect(fs.traits.accepts(f.name), isTrue, reason: f.name);
        try {
          await _all(fs, f.path);
        } on RemoteFsException catch (e) {
          // Samba 4.22 does not even take its own name for "q?".
          expect(e.kind, FileFailure.unsupported);
        }
      }
      for (final bad in ['a.', 'a ', 'b:c', 'a::\$DATA', r'x\a', '*', 'a?']) {
        await expectLater(fs.stat('$base/$bad'), _throws(FileFailure.unsupported, 'name'), reason: bad);
        await expectLater(fs.create('$base/$bad'), _throws(FileFailure.unsupported, 'name'), reason: bad);
      }
      expect(await names(), hasLength(4));
    });

    test('5000 entries, and an empty directory', () async {
      await use(await _connect());
      expect(await fs.list(base), isEmpty);
      await _sh(
        'cd $there; seq -f "A file with quite a long name, number %g.txt" 1 5000 | tr "\\n" "\\0" | xargs -0 touch',
      );
      final files = await fs.list(base);
      expect({for (final f in files) f.name}, hasLength(5000));
      await _sh('cd $there; mkdir many; cd many; seq 1 2000 | xargs mkdir');
      final watch = Stopwatch()..start();
      expect(await fs.list('$base/many'), hasLength(2000));
      // ignore: avoid_print
      print('2000 directories in ${watch.elapsedMilliseconds} ms');
    });

    test('one way of writing a name, whatever the letters', () async {
      await use(await _connect());
      await _sh('mkdir -p "$there/Größe/B"; echo x >"$there/Größe/B/File.TXT"');
      expect(await fs.resolve('$base/größe/../größe/'), '$base/Größe');
      expect(await fs.resolve('/DATA${base.substring(5)}/GRÖßE/b/file.txt'), '$base/Größe/B/File.TXT');
      await expectLater(fs.resolve('$base/none'), _throws(FileFailure.notFound));
      // Without the question of 3.1.1 it is what was typed.
      await use(await _connect(server: 4451));
      expect(await fs.resolve('$base/größe'), '$base/größe');
    });

    test('what cannot be read says why', () async {
      await use(await _connect());
      await _sh(
        'cd $there; mkdir closed; chmod 700 closed; echo x >secret; chmod 600 secret; chown root closed secret',
      );
      await expectLater(fs.list('$base/closed'), _throws(FileFailure.permission));
      await expectLater(_all(fs, '$base/secret'), _throws(FileFailure.permission));
      await expectLater(fs.list('$base/none'), _throws(FileFailure.notFound));
      await expectLater(fs.list('$base/secret'), _throws(FileFailure.notFound));
      await expectLater(fs.stat('$base/secret/x'), _throws(FileFailure.notFound));
      await expectLater(_all(fs, base), _throws(FileFailure.failed, 'directory'));
    });

    test('parts of a file', () async {
      await use(await _connect());
      final content = _noise(3 * 1024 * 1024);
      await ops.createText('$base/f', content);
      for (final (offset, length) in [(0, 0), (0, 1), (5, 100), (1024 * 1024 - 1, 2), (3000000, null), (4000000, 5)]) {
        final got = [await for (final c in fs.read('$base/f', offset: offset, length: length)) ...c];
        final end = min(content.length, length == null ? content.length : offset + length);
        expect(got, offset > content.length ? isEmpty : content.sublist(offset, end), reason: '$offset $length');
      }
      // Whoever stops in the middle leaves nothing behind.
      await for (final _ in fs.read('$base/f')) {
        break;
      }
      await fs.removeFile('$base/f');
      expect(await names(), isEmpty);
    });

    test('room', () async {
      await use(await _connect());
      final small = (await fs.fileSystem('/small'))!, data = (await fs.fileSystem(base))!;
      expect(small.total, 2 * 1024 * 1024);
      expect(small.free, lessThanOrEqualTo(small.total));
      expect(small.id, isNot(data.id));
      expect((await fs.fileSystem('/data'))!.id, data.id);
    });

    test('links of the server', () async {
      await use(await _connect());
      await _sh('''
cd $there; mkdir -p tree/sub real; echo x >real/f; echo x >tree/sub/x
ln -s ../real tree/link; ln -s ../real/f tree/file; ln -s /etc tree/out; ln -s none tree/broken; chown -hR tester .
''');
      // Samba tells since 4.22 which of them is a link. Before, where they
      // lead to gives them away.
      expect((await fs.stat('$base/tree/link', followLinks: false)).type, RemoteFileType.special);
      expect((await fs.stat('$base/tree/sub', followLinks: false)).type, RemoteFileType.directory);
      expect((await fs.stat(base, followLinks: false)).type, RemoteFileType.directory);
      final files = {for (final f in await fs.list('$base/tree')) f.name: f};
      expect((files['link']!.type, files['link']!.isDirectory), (RemoteFileType.special, true));
      expect((files['sub']!.type, files['sub']!.isDirectory), (RemoteFileType.directory, true));
      expect([for (final f in await fs.list('$base/tree/link')) f.name], ['f']);
      // Out of the share they lead nowhere.
      expect(files.containsKey('out') && files['out']!.type == RemoteFileType.directory, isFalse);
      await expectLater(fs.list('$base/tree/out'), throwsA(isA<RemoteFsException>()));
      // Deleting one that leads to a file never touches that.
      await fs.removeFile('$base/tree/file');
      expect(await _sh('cat $there/real/f'), 'x');
      await _sh('rm $there/tree/out $there/tree/broken');
      final found = await scan(['$base/tree'], deletion: true);
      expect(found.entries, hasLength(4));
      final tells = int.parse(RegExp(r'Version 4\.(\d+)').firstMatch(await _sh('smbd --version'))![1]!) >= 22;
      if (tells) {
        await ops.delete(found);
        expect(await _sh('ls -A $there; cat $there/real/f'), 'real\nx');
      } else {
        // It cannot delete such a link. What it leads to stays, in any case.
        await expectLater(ops.delete(found), throwsA(isA<RemoteFsException>()));
        expect(await _sh('cat $there/real/f; readlink $there/tree/link'), 'x\n../real');
      }
    });

    test('a link to a neighbour: neither of the two is walked through', () async {
      await use(await _connect());
      await _sh('cd $there; mkdir -p v2/a v3; echo x >v2/a/f; echo y >v3/f; ln -s v2 latest; chown -hR tester .');
      final files = {for (final f in await fs.list(base)) f.name: f.type};
      expect(files['latest'], RemoteFileType.special);
      expect(files['v3'], RemoteFileType.directory);
      expect((await fs.stat('$base/latest', followLinks: false)).type, RemoteFileType.special);
      final found = await scan(['$base/latest'], deletion: true);
      expect(found.entries, hasLength(1));
      await ops.delete(found).then((_) {}, onError: (Object _) {});
      expect(await _sh('cat $there/v2/a/f'), 'x');
    });
  });

  group('changing', () {
    test('renaming replaces nothing, not even with other letters', () async {
      await use(await _connect());
      await _sh('cd $there; echo a >a; echo b >b; mkdir d1 d2; echo x >d2/x; chown -R tester .');
      for (final (from, to) in [('a', 'b'), ('a', 'B'), ('d1', 'd2'), ('a', 'd2'), ('d1', 'b')]) {
        await expectLater(ops.move('$base/$from', '$base/$to'), _throws(FileFailure.exists), reason: '$from $to');
        await expectLater(fs.rename('$base/$from', '$base/$to'), _throws(FileFailure.exists), reason: '$from $to');
      }
      expect(await _sh('cd $there; cat a b; ls'), 'a\nb\na\nb\nd1\nd2');
      await fs.rename('$base/a', '$base/A');
      await ops.move('$base/A', '$base/c');
      await ops.move('$base/d2', '$base/d1/inside');
      expect(await _sh('cd $there; cat c d1/inside/x; ls'), 'a\nx\nb\nc\nd1');
      await expectLater(fs.rename('$base/none', '$base/z'), _throws(FileFailure.notFound));
      await expectLater(fs.rename('$base/b', '$base/none/z'), _throws(FileFailure.notFound));
      await expectLater(ops.move('$base/d1', '$base/d1/inside/d1'), _throws(FileFailure.intoItself));
      await expectLater(ops.move('$base/d1', '$base/D1/INSIDE/d1'), _throws(FileFailure.intoItself));
    });

    test('another share is another disk', () async {
      await use(await _connect());
      await _sh('cd $there; echo a >a; mkdir d; chown -R tester .');
      final name = RemotePath.name(base);
      await expectLater(ops.move('$base/a', '/second/$name'), _throws(FileFailure.crossDevice));
      await expectLater(ops.move('$base/d', '/second/$name'), _throws(FileFailure.crossDevice));
      expect(await names(), ['a', 'd']);
    });

    test('creating takes no name that is there', () async {
      await use(await _connect());
      await (await fs.create('$base/File')).close();
      await expectLater(fs.create('$base/File'), _throws(FileFailure.exists));
      await expectLater(fs.create('$base/FILE'), _throws(FileFailure.exists));
      await fs.makeDirectory('$base/dir', mode: 0x1c0);
      await expectLater(fs.makeDirectory('$base/DIR'), _throws(FileFailure.exists));
      await expectLater(fs.makeDirectory('$base/File'), _throws(FileFailure.exists));
      await expectLater(fs.create('$base/dir'), _throws(FileFailure.exists));
      await expectLater(fs.create('$base/none/x'), _throws(FileFailure.notFound));
      await expectLater(fs.makeDirectory('$base/${'x' * 256}'), throwsA(isA<RemoteFsException>()));
      expect(await names(), ['File', 'dir']);
    });

    test('deleting: a file is no directory, and only an empty one goes', () async {
      await use(await _connect());
      await _sh('cd $there; echo x >f; mkdir full empty; echo x >full/x; chown -R tester .');
      await expectLater(fs.removeDirectory('$base/full'), _throws(FileFailure.failed, 'not empty'));
      await expectLater(fs.removeDirectory('$base/f'), _throws(FileFailure.failed, 'no directory'));
      await expectLater(fs.removeFile('$base/empty'), _throws(FileFailure.failed, 'directory'));
      await expectLater(fs.removeFile('$base/none'), _throws(FileFailure.notFound));
      expect(await names(), ['empty', 'f', 'full']);
      await fs.removeDirectory('$base/empty');
      await fs.removeFile('$base/f');
      expect(await names(), ['full']);
    });

    test('times, on a name and on an open file', () async {
      await use(await _connect());
      await _sh('echo x >$there/f; mkdir $there/d; chown -R tester $there');
      final at = DateTime.utc(2001, 2, 3, 4, 5, 6);
      await fs.setModified('$base/f', at);
      await fs.setModified('$base/d', at.add(const Duration(milliseconds: 700)));
      expect(await _sh('cd $there; stat -c %Y f d'), '981173106\n981173106');
      expect((await fs.stat('$base/d')).modified, at);
      final w = await fs.create('$base/new');
      await w.add(_bytes('content'));
      await w.flush();
      await w.setModified(at);
      expect((await w.stat()).modified, at);
      await w.close();
      expect((await fs.stat('$base/new')).modified, at);
      await fs.setModified('$base/f', DateTime.utc(1965));
      expect((await fs.stat('$base/f')).modified, DateTime.utc(1965));
      for (final f in [() => fs.setMode('$base/f', 0x180), () => fs.setOwner('$base/f', 0, 0)]) {
        await expectLater(f(), _throws(FileFailure.unsupported));
      }
      await expectLater(fs.makeLink('$base/l', 'f'), _throws(FileFailure.unsupported));
    });

    test('an open file: read, cut, grow, start again', () async {
      await use(await _connect());
      final w = await fs.create('$base/f');
      await w.add(_bytes('hello world'));
      expect(utf8.decode(await w.read(5)), 'hello');
      expect((await w.stat()).size, 11);
      await w.setSize(5);
      await w.restart();
      await w.add(_bytes('J'));
      await w.close();
      expect(await _sh('cat $there/f'), 'Jello');
      final again = await fs.openForWriting('$base/f', offset: 5, readable: true);
      await again.add(_bytes('!'));
      await again.flush();
      expect(utf8.decode(await again.read(100)), 'Jello!');
      await again.abort();
      await fs.removeFile('$base/f');
      await expectLater(fs.openForWriting('$base/f'), _throws(FileFailure.notFound));
    });

    test('nobody else writes into what is open here, but may read it', () async {
      await use(await _connect());
      final other = await _connect();
      addTearDown(other.close);
      final theirs = await other.open();
      final w = await fs.create('$base/f');
      await w.add(_bytes('mine'));
      await w.flush();
      expect(await _content(theirs, '$base/f'), 'mine');
      await expectLater(theirs.openForWriting('$base/f'), _throws(FileFailure.failed, SmbFs.inUse));
      await expectLater(theirs.removeFile('$base/f'), _throws(FileFailure.failed, SmbFs.inUse));
      await expectLater(theirs.rename('$base/f', '$base/g'), _throws(FileFailure.failed, SmbFs.inUse));
      await w.close();
      await theirs.removeFile('$base/f');
    });
  });

  group('the way there', () {
    test('a large transfer does not hold up the list', () async {
      final wire = await _Wire.to(_port(4450));
      await use(await _connect(port: wire.port));
      await _sh('head -c 200M /dev/zero >$there/big; chown tester $there/big');
      final second = await connection.open();
      var read = 0;
      final all = () async {
        await for (final c in second.read('$base/big')) {
          read += c.length;
        }
      }();
      // As many as fit in, however fast this computer is.
      var longest = 0, lists = 0;
      for (; read < 200 << 20; lists++) {
        final w = Stopwatch()..start();
        await fs.list(base);
        longest = max(longest, w.elapsedMilliseconds);
      }
      await all;
      expect(lists, greaterThan(5));
      expect(read, 200 << 20);
      expect(longest, lessThan(1000));
    });

    test('silence ends the connection, and everything that waits for it', () async {
      final wire = await _Wire.to(_port(4450));
      await use(await _connect(port: wire.port, patience: const Duration(seconds: 2)));
      await fs.list(base);
      wire.silent = true;
      final w = Stopwatch()..start();
      await Future.wait([for (var i = 0; i < 5; i++) expectLater(fs.stat('$base/$i'), _throws(FileFailure.lost))]);
      expect(w.elapsedMilliseconds, inInclusiveRange(1500, 4000));
      expect((connection.isClosed, fs.isClosed), (true, true));
      await expectLater(fs.list('/'), _throws(FileFailure.lost));
    });

    test('the server goes away', () async {
      await use(await _connect(server: 4453));
      await fs.list(base);
      Future<void> writeForEver() async {
        final w = await fs.create('$base/f');
        while (true) {
          await w.add(_noise(100000));
        }
      }

      final waits = expectLater(writeForEver(), _throws(FileFailure.lost));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await _sh('pkill -9 -f samba/4453/smb.conf');
      await waits;
      expect(connection.problem?.kind, ShareFailure.lost);
      await _sh('smbd -D -s /srv/samba/4453/smb.conf >/dev/null 2>&1 </dev/null; sleep 0.5');
      await use(await _connect(server: 4453));
      await fs.list(base);
    });

    test('an upload that broke off goes on, wherever it broke', () async {
      final content = _noise(4 * 1024 * 1024 + 77);
      for (final cut in [1500, 40000, 1000000, 3999999]) {
        final wire = await _Wire.to(_port(4450));
        final first = await _connect(port: wire.port);
        addTearDown(first.close);
        wire.cutAfter = wire.toServer + 2000 + cut;
        HiddenFiles? hidden;
        final target = '$base/f$cut';
        await expectLater(
          FileOperations(await first.open())
              .writeFile(target: target, open: _source(content), size: content.length, onStarted: (h) => hidden = h),
          _throws(FileFailure.lost),
        );
        await use(await _connect());
        expect(await ops.look(target), isNull);
        final kept = hidden == null
            ? null
            : HiddenFiles.fromJson(hidden!.path, (jsonDecode(jsonEncode(hidden!.toJson())) as Map).cast());
        final before = kept == null ? null : await ops.look(kept.data);
        final from = <int>[];
        await ops.writeFile(
          target: target,
          open: (offset) {
            from.add(offset);
            return _source(content)(offset);
          },
          size: content.length,
          resume: before == null ? null : kept,
        );
        // Without looking again: what was there really was the beginning.
        if (before != null) expect(from.first, before.size, reason: '$cut');
        expect(await sum('$there/f$cut'), sha256.convert(content).toString(), reason: '$cut');
      }
      expect(await names(), hasLength(4));
    });

    test('the server lets go of the files of a connection it still believes in', () async {
      final wire = await _Wire.to(_port(4450));
      final first = await _connect(port: wire.port, patience: const Duration(seconds: 2));
      addTearDown(first.close);
      final w = await (await first.open()).create('$base/f');
      await w.add(_bytes('half'));
      await w.flush();
      wire.silent = true;
      await expectLater(w.stat(), _throws(FileFailure.lost));
      // The phone is back in the network; for the server nothing happened.
      wire.silent = false;
      await use(await _connect(port: wire.port));
      final again = await fs.openForWriting('$base/f', offset: 4);
      await again.add(_bytes(' and half'));
      await again.close();
      expect(await _sh('cat $there/f'), 'half and half');
    });
  });

  group('the rules of the file manager', () {
    test('200 MB there and back', () async {
      await use(await _connect());
      final block = _noise(1024 * 1024);
      const blocks = 200;
      Stream<Uint8List> open(int offset) async* {
        for (var i = 0; i < blocks; i++) {
          block[0] = i;
          for (var k = 0; k < block.length; k += 65536) {
            yield Uint8List.fromList(Uint8List.sublistView(block, k, k + 65536));
          }
        }
      }

      final watch = Stopwatch()..start();
      await ops.writeFile(target: '$base/big', open: open, size: blocks << 20);
      final wrote = watch.elapsedMilliseconds;
      final hash = ContentHash();
      await for (final c in open(0)) {
        hash.add(c);
      }
      final want = hash.sum.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      expect(await sum('$there/big'), want);
      watch.reset();
      final back = ContentHash();
      await for (final c in fs.read('$base/big')) {
        back.add(c);
      }
      // ignore: avoid_print
      print(
        '200 MiB, ${connection.protection}: written in $wrote ms, read and hashed in ${watch.elapsedMilliseconds} ms',
      );
      expect(back.sum, hash.sum);
    });

    test('sizes around the edges of a request', () async {
      await use(await _connect());
      const m = 1024 * 1024;
      for (final size in [0, 1, 32767, 32768, 65535, 65536, 65537, 262143, 262144, 262145, m - 1, m, m + 1, 5 * m]) {
        final content = _noise(size, size);
        await ops.writeFile(target: '$base/$size', open: _source(content), size: size);
        expect(await sum('$there/$size'), sha256.convert(content).toString(), reason: '$size');
        expect(sha256.convert(await _all(fs, '$base/$size')), sha256.convert(content), reason: '$size');
      }
    });

    test('nothing appears under the real name before it is complete', () async {
      await use(await _connect());
      final seen = <String>{};
      final content = _noise(300000);
      Stream<Uint8List> open(int offset) async* {
        for (var i = 0; i < content.length; i += 100000) {
          yield Uint8List.sublistView(content, i, i + 100000);
          seen.addAll(await names());
        }
      }

      await ops.writeFile(target: '$base/new', open: open, size: content.length);
      expect(seen, isNot(contains('new')));
      expect(seen.single, contains('gatget'));
      expect(await names(), ['new']);
    });

    test('an existing file is only replaced on request, and stays the same file', () async {
      await use(await _connect());
      await _sh('echo old >$there/f; chown tester $there/f; chmod 640 $there/f');
      final inode = await _sh('stat -c "%i %a" $there/f');
      Future<void> write({required bool overwrite}) =>
          ops.writeFile(target: '$base/f', open: _source(_bytes('new')), size: 3, overwrite: overwrite);
      await expectLater(write(overwrite: false), _throws(FileFailure.exists));
      expect(await _sh('cat $there/f'), 'old');
      await write(overwrite: true);
      expect(await _sh('cat $there/f; stat -c " %i %a" $there/f'), 'new $inode');
      expect(await names(), ['f']);
    });

    test('the editor: saving, former versions, changes of others', () async {
      await use(await _connect());
      await ops.createText('$base/a.txt', _bytes('one'));
      final opened = await ops.openText('$base/a.txt');
      final saved = await ops.saveText(opened, _bytes('longer than one'));
      expect(await _content(fs, '$base/a.txt'), 'longer than one');
      expect(await _content(fs, (await ops.versions('$base/a.txt')).single.path), 'one');
      await expectLater(ops.saveText(opened, _bytes('mine')), _throws(FileFailure.changed));
      await ops.saveText(saved, _bytes('two'));
      expect(await _content(fs, '$base/a.txt'), 'two');
      expect(await ops.versions('$base/a.txt'), hasLength(2));
      final last = await ops.openText('$base/A.TXT');
      await _sh('echo theirs >$there/a.txt');
      await expectLater(ops.saveText(last, _bytes('mine')), _throws(FileFailure.changed));
      await ops.saveText(last, _bytes('mine'), force: true);
      expect(await _sh('cat $there/a.txt'), 'mine');
      expect((await names()).where((n) => n.endsWith('.tmp')), isEmpty);
    });

    test('a file others are writing into is left alone', () async {
      await use(await _connect());
      await ops.createText('$base/f', _bytes('one'));
      final opened = await ops.openText('$base/f');
      final other = await _connect();
      addTearDown(other.close);
      final w = await (await other.open()).openForWriting('$base/f');
      await expectLater(ops.saveText(opened, _bytes('two')), _throws(FileFailure.failed, SmbFs.inUse));
      await w.close();
      expect(await names(), ['f']);
      await ops.saveText(opened, _bytes('two'));
    });

    test('overwriting that breaks off at any step is finished later', () async {
      final former = _noise(700000, 1), content = _noise(500000, 2);
      var finished = 0, untouched = 0;
      for (var cut = 3000; cut < 2600000; cut += 173000) {
        await _sh('rm -rf $there; install -d -o tester $there');
        await use(await _connect());
        await ops.createText('$base/f', former);
        final wire = await _Wire.to(_port(4450));
        final c = await _connect(port: wire.port);
        addTearDown(c.close);
        final weak = await c.open();
        await weak.stat(base);
        wire.cutAfter = wire.toServer + cut;
        HiddenFiles? hidden;
        Map<String, Object?>? remembered;
        final broken = FileOperations(
          weak,
          remember: (h) async => remembered = h.toJson(),
          onHidden: (h, {required exists}) => hidden = exists ? h : null,
        );
        try {
          await broken.writeFile(target: '$base/f', open: _source(content), size: content.length, overwrite: true);
        } on RemoteFsException catch (e) {
          expect(e.kind, FileFailure.lost);
        }
        if (hidden == null) {
          finished++;
          expect(await sum('$there/f'), sha256.convert(content).toString());
          continue;
        }
        final kept = HiddenFiles.fromJson(
          hidden!.path,
          (jsonDecode(jsonEncode(remembered ?? hidden!.toJson())) as Map).cast(),
        );
        await FileOperations(fs).discard(kept);
        final now = await sum('$there/f');
        expect(now, isIn([sha256.convert(content).toString(), sha256.convert(former).toString()]), reason: '$cut');
        now == sha256.convert(former).toString() ? untouched++ : finished++;
        expect((await names()).where((n) => n.endsWith('.tmp')), isEmpty, reason: '$cut');
      }
      expect(finished, greaterThan(0));
      expect(untouched, greaterThan(0));
    });

    test('a full disk leaves the old file and nothing else', () async {
      await use(await _connect());
      final d = '/small/${RemotePath.name(base)}', on = '/srv$d';
      addTearDown(() => _sh('rm -rf $on'));
      await _sh('install -d -o tester $on; echo old >$on/f; chown tester $on/f');
      final content = _noise(3 * 1024 * 1024);
      await expectLater(
        ops.writeFile(target: '$d/new', open: _source(content), size: content.length),
        _throws(FileFailure.noSpace),
      );
      expect(await names(on), ['f']);
      await expectLater(
        ops.writeFile(target: '$d/f', open: _source(content), size: content.length, overwrite: true),
        _throws(FileFailure.noSpace),
      );
      expect(await _sh('cat $on/f; ls -A $on'), 'old\nf');
    });

    test('trees between a Linux system and the share, checked, there and back', () async {
      await use(await _connect());
      final linux = FileOperations(await DemoFiles(latency: Duration.zero, bytesPerSecond: 0).open());
      Future<TreeCopy> copy(FileOperations from, String path, FileOperations to, String target) async {
        final scan = await from.scan([await from.fs.stat(path, followLinks: false)]);
        final copy = TreeCopy(scan, target, verify: true, betweenSystems: true);
        await copy.run(from.fs, to);
        return copy;
      }

      await copy(linux, '/opt/homepage', ops, '$base/homepage');
      expect(await _content(fs, '$base/homepage/config/settings.yaml'), contains('dark'));
      final original = await linux.fs.stat('/opt/homepage/compose.yaml');
      expect((await fs.stat('$base/homepage/compose.yaml')).modified, original.modified);
      await copy(ops, '$base/homepage', linux, '/tmp/back');
      expect(await _all(linux.fs, '/tmp/back/compose.yaml'), await _all(linux.fs, '/opt/homepage/compose.yaml'));
      expect((await linux.fs.stat('/tmp/back/compose.yaml')).modified, original.modified);
      expect(await names(), ['homepage']);
      // Within the share, through this device.
      await ops.copy(await scan(['$base/homepage']), '$base/again');
      expect(await _sh('cd $there; diff -r homepage again && echo same'), 'same');
      await expectLater(ops.copy(await scan(['$base/homepage']), '$base/AGAIN'), _throws(FileFailure.exists));
      // On another share.
      final far = '/second/${RemotePath.name(base)}';
      await ops.copy(await scan(['$base/homepage']), far);
      expect(await _sh('diff -r $there/homepage /srv$far && echo same'), 'same');
    });

    test('a tree goes on after the connection broke', () async {
      await use(await _connect());
      final source = await DemoFiles(latency: Duration.zero, bytesPerSecond: 0).open();
      final from = FileOperations(source);
      await source.makeDirectory('/tmp/tree');
      await source.makeDirectory('/tmp/tree/sub');
      final contents = {for (var i = 0; i < 12; i++) 'sub/f$i': _noise(200000 * (i % 4) + i, i)};
      for (final MapEntry(:key, :value) in contents.entries) {
        await from.createText('/tmp/tree/$key', value);
      }
      final copy = TreeCopy(
        await from.scan([await source.stat('/tmp/tree')]),
        '$base/tree',
        verify: true,
        betweenSystems: true,
      );
      var broke = 0;
      for (var i = 0; ; i++) {
        final wire = await _Wire.to(_port(4450));
        final c = await _connect(port: wire.port);
        addTearDown(c.close);
        final fs = await c.open();
        await fs.stat(base);
        if (i < 6) wire.cutAfter = wire.toServer + 5000 + 160000 * i;
        try {
          await copy.run(source, FileOperations(fs));
          break;
        } on RemoteFsException catch (e) {
          expect(e.kind, FileFailure.lost);
          broke++;
        }
      }
      expect(broke, greaterThan(2));
      for (final MapEntry(:key, :value) in contents.entries) {
        expect(await sum('$there/tree/$key'), sha256.convert(value).toString(), reason: key);
      }
      expect(await names(), ['tree']);
    });

    test('a file that changes while it is copied is noticed', () async {
      await use(await _connect());
      await _sh('head -c 3000000 /dev/urandom >$there/f; chown tester $there/f; touch -d yesterday $there/f');
      final linux = FileOperations(await DemoFiles(latency: Duration.zero, bytesPerSecond: 0).open());
      final copy = TreeCopy(await scan(['$base/f']), '/tmp/f', betweenSystems: true);
      var touched = false;
      await copy.run(
        fs,
        linux,
        onProgress: (n) {
          if (touched) return;
          touched = true;
          Process.runSync('docker', ['exec', _name, 'sh', '-c', 'echo more >>$there/f']);
        },
      );
      expect(copy.changed, 1);
      // Another kind of thing under its name.
      final f = await fs.stat('$base/f');
      await _sh('rm $there/f; mkdir $there/f');
      await expectLater(fs.read('$base/f', expect: f).drain<void>(), throwsA(isA<RemoteFsException>()));
    });

    test('deletes what was looked at, and nothing that came later', () async {
      await use(await _connect());
      await _sh('cd $there; mkdir -p d/{a,b}/c etc; touch d/{a,b}/{1,2} d/a/c/x etc/passwd; chown -R tester .');
      final all = await scan(['$base/d', '$base/etc'], deletion: true);
      expect((all.files, all.directories, all.critical), (6, 6, false));
      await ops.delete(all);
      expect(await names(), isEmpty);
      await _sh('cd $there; mkdir d; touch d/1; chown -R tester .');
      final seen = await scan(['$base/d'], deletion: true);
      await _sh('touch $there/d/new');
      await expectLater(ops.delete(seen), _throws(FileFailure.failed, 'not empty'));
      expect(await names('$there/d'), ['new']);
    });

    test('searches', () async {
      await use(await _connect());
      await _sh(
        'cd $there; mkdir -p a/deep "a/Größe"; touch a/deep/Needle.txt a/needle2 "a/Größe/x needle" .needle; chown -R tester .',
      );
      final found = [await for (final f in ops.search(base, 'needle')) f.path.substring(base.length)];
      expect(found, unorderedEquals(['/a/needle2', '/a/deep/Needle.txt', '/a/Größe/x needle']));
      // From the top: shares that are closed do not end it.
      final far = [await for (final f in ops.search('/', RemotePath.name(base))) f.path];
      expect(far, contains(base));
    });

    test('there is no trash, and trying leaves nothing', () async {
      await use(await _connect());
      await ops.createText('$base/f', _bytes('x'));
      await expectLater(Trash(ops).put(await fs.stat('$base/f')), throwsA(isA<TrashException>()));
      expect(await Trash(ops).places(), isEmpty);
      expect(await names(), ['f']);
    });
  });
}
