// Runs the WebDAV client and the rules of the file manager against real,
// DISPOSABLE servers made by disposable_webdav.sh: Nextcloud in two versions,
// Apache, nginx, rclone and SFTPGo.
//
//   tool/webdav/disposable_webdav.sh gn-dav-a /tmp/gn-dav-a
//   GN_DAV=gn-dav-a GN_DAV_DIR=/tmp/gn-dav-a flutter test tool/webdav/webdav_e2e_test.dart
@Timeout(Duration(minutes: 5))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/core/webdav/webdav.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/data/files/share_exception.dart';
import 'package:gatget_node/data/files/webdav_fs.dart';

final _name = Platform.environment['GN_DAV'] ?? '';
final _dir = Platform.environment['GN_DAV_DIR'] ?? '';
late final Map<String, String> _env;
late final SecurityContext _trust;

/// What a person would do on the server itself.
Future<String> _sh(String server, String command, {bool web = false}) async {
  final p = await Process.start('docker', [
    'exec',
    '-i',
    if (web) ...['-u', 'www-data'],
    '$_name-$server',
    '/bin/sh',
    '-es',
  ]);
  p.stdin.add(utf8.encode(command));
  await p.stdin.close();
  final out = p.stdout.transform(const Utf8Decoder(allowMalformed: true)).join();
  final err = p.stderr.transform(utf8.decoder).join();
  if (await p.exitCode != 0) fail('$command\n${await out}\n${await err}');
  return (await out).trim();
}

/// A connection in the middle that can break or fall silent.
final class _Wire {
  _Wire._(this._server, this._to);
  final ServerSocket _server;
  final int _to;
  int get port => _server.port;

  /// Bytes until the next connections break; counts one direction.
  int? cutUp;
  int? cutDown;

  /// Bytes from the server after which nothing comes any more.
  int? silentAfter;

  /// Lets nothing through any more, without breaking.
  bool silent = false;
  bool down = false;
  final _open = <Socket>{};

  static Future<_Wire> to(int port) async {
    final w = _Wire._(await ServerSocket.bind(InternetAddress.loopbackIPv4, 0), port);
    w._server.listen(w._join);
    addTearDown(w.close);
    return w;
  }

  Future<void> _join(Socket a) async {
    if (down) return a.destroy();
    final b = await Socket.connect(InternetAddress.loopbackIPv4, _to);
    _open.addAll([a, b]);
    void end() {
      a.destroy();
      b.destroy();
      _open.removeAll([a, b]);
    }

    void pipe(Socket from, Socket to, int? Function() left, void Function(int) set) {
      unawaited(to.done.then((_) {}, onError: (_) {}));
      // Ends with the socket.
      // ignore: cancel_subscriptions
      late final StreamSubscription<Uint8List> s;
      s = from.listen(
        (d) async {
          if (silent) return;
          final n = left();
          if (n != null && d.length >= n) {
            cutUp = cutDown = null;
            down = true;
            for (final x in [..._open]) {
              x.destroy();
            }
            return end();
          }
          if (n != null) set(n - d.length);
          // One piece can be megabytes: only the first part of it goes on.
          if (silentAfter case final left? when from == b) {
            silent = d.length > left;
            if (silent) d = Uint8List.sublistView(d, 0, left);
            silentAfter = left - d.length;
          }
          s.pause();
          try {
            to.add(d);
            await to.flush();
          } on Object {
            return end();
          }
          s.resume();
        },
        onError: (_) => end(),
        onDone: end,
      );
    }

    pipe(a, b, () => cutUp, (n) => cutUp = n);
    pipe(b, a, () => cutDown, (n) => cutDown = n);
  }

  Future<void> close() async {
    for (final s in [..._open]) {
      s.destroy();
    }
    await _server.close();
  }
}

Matcher _fails(FileFailure kind, [String? detail]) => throwsA(
  isA<RemoteFsException>()
      .having((e) => e.kind, 'kind', kind)
      .having((e) => detail == null ? null : e.detail, 'detail', detail),
);
Matcher _refuses(WebDavFailure kind) => throwsA(isA<WebDavException>().having((e) => e.kind, 'kind', kind));
Matcher _closed(ShareFailure kind) => throwsA(isA<ShareException>().having((e) => e.kind, 'kind', kind));
Uint8List _bytes(String s) => Uint8List.fromList(utf8.encode(s));
Future<String> _text(RemoteFs fs, String path) async => utf8.decode([await for (final c in fs.read(path)) ...c]);
Future<List<String>> _names(RemoteFs fs, String path) async => [for (final f in await fs.list(path)) f.name]..sort();

/// Content that is the same whenever it is asked for, and not all zeros.
Stream<Uint8List> _content(int size, [int offset = 0, int seed = 1]) async* {
  const step = 64 * 1024;
  for (var at = offset; at < size;) {
    final n = min(step - at % step, size - at);
    final out = Uint8List(n);
    for (var i = 0; i < n; i++) {
      final p = at + i;
      out[i] = (p * 31 + (p >> 8) * 7 + (p >> 16) * seed) & 0xff;
    }
    yield out;
    at += n;
  }
}

Future<String> _sum(Stream<Uint8List> content) async => (await sha256.bind(content).single).toString();

final class _Server {
  const _Server(this.name, this.port, this.path, {this.user = 'tester', this.cloud = false});
  final String name;
  final String port;
  final String path;
  final String user;
  final bool cloud;

  ShareHost host({int? port, String? user, String? path, String? certificate, String host = 'localhost'}) => ShareHost(
    id: 'x',
    kind: FileHostKind.webdav,
    name: name,
    host: host,
    port: port ?? int.parse(_env[this.port]!),
    username: user ?? this.user,
    path: path ?? this.path,
    nextcloud: cloud,
    certificate: certificate,
  );

  Future<WebDavConnection> connect({
    int? port,
    String? user,
    String? password,
    String? path,
    WebDavPatience? patience,
  }) async {
    final c = await WebDavConnection.connect(
      host(port: port, user: user, path: path),
      password ?? _env['PASSWORD']!,
      trustedContext: _trust,
      patience: patience,
    );
    addTearDown(c.close);
    return c;
  }
}

void main() {
  if (_name.isEmpty) {
    test('skipped', () {}, skip: 'needs disposable_webdav.sh');
    return;
  }
  if (!_name.startsWith('gn-dav-')) throw StateError('not disposable servers: $_name');
  _env = {
    for (final l in File('$_dir/server.env').readAsLinesSync())
      if (l.contains('=')) l.substring(0, l.indexOf('=')): l.substring(l.indexOf('=') + 1),
  };
  _trust = SecurityContext(withTrustedRoots: false)..setTrustedCertificates('$_dir/tls/ca.pem');
  final finder = WebDavFinder(trustedContext: _trust);
  String key(String tag) => tag.toUpperCase().replaceAll(RegExp('[.-]'), '_');
  final clouds = [
    for (final t in _env['NEXTCLOUDS']!.split(' '))
      _Server('nc$t', 'PORT_NC_${key(t)}', '/remote.php/dav/files/alice', user: 'alice', cloud: true),
  ];
  const apache = _Server('apache', 'PORT_APACHE', '/dav');
  const rclone = _Server('rclone', 'PORT_RCLONE', '');
  const sftpgo = _Server('sftpgo', 'PORT_SFTPGO', '');
  final plain = [apache, rclone, sftpgo];
  final random = Random();
  Future<String> base(RemoteFs fs) async {
    final path = '/t-${random.nextInt(1 << 32)}';
    await fs.makeDirectory(path);
    return path;
  }

  for (final server in [...plain, ...clouds]) {
    group(server.name, () {
      late RemoteFs fs;
      late FileOperations ops;
      late String at;
      setUp(() async {
        fs = await (await server.connect()).open();
        ops = FileOperations(fs);
        at = await base(fs);
      });
      tearDown(() async {
        final clean = await (await server.connect()).open();
        final o = FileOperations(clean);
        if (await o.look(at) case final top?) await o.delete(await o.scan([top], forDeletion: true));
      });

      test('odd names are listed, read, renamed and deleted as they are', () async {
        // Nextcloud takes 250 bytes, the others 255.
        final long = server.cloud ? 'ä' * 124 : 'ä' * 127;
        final names = [
          'ümlaut 日本.md', 'with space.txt', 'a#b.txt', '50%.txt', '100%25.txt', 'a+b.txt', 'what?.txt', "it's.txt", //
          'say "hi".txt',
          'a&b<c>.txt',
          'semi;colon=1,2.txt',
          '~tilde!\$().txt',
          'colon:.txt',
          '🚀.txt',
          '$long.',
          '..x',
          'x%2Fy',
        ];
        for (final n in names) {
          await ops.createText('$at/$n', _bytes('content of $n'));
        }
        await fs.makeDirectory('$at/dir #1 100%');
        await ops.createText('$at/dir #1 100%/in+side?.txt', _bytes('inside'));
        expect(await _names(fs, at), [...names, 'dir #1 100%']..sort());
        final listed = {for (final f in await fs.list(at)) f.name: f};
        for (final n in names) {
          final f = await fs.stat('$at/$n');
          expect(
            (f.name, f.size, f.version, f.modified),
            (n, utf8.encode('content of $n').length, listed[n]!.version, listed[n]!.modified),
          );
          expect(await _text(fs, '$at/$n'), 'content of $n');
          expect(f.version, isNotNull);
          expect(f.modified!.isUtc && f.modified!.millisecond == 0, isTrue);
        }
        expect(await _text(fs, '$at/dir #1 100%/in+side?.txt'), 'inside');
        await fs.rename('$at/dir #1 100%', '$at/dir%20two');
        expect(await _names(fs, '$at/dir%20two'), ['in+side?.txt']);
        await fs.rename('$at/a#b.txt', '$at/a%23b.txt');
        expect(await _text(fs, '$at/a%23b.txt'), 'content of a#b.txt');
        for (final n in names.where((n) => n != 'a#b.txt')) {
          await fs.removeFile('$at/$n');
        }
        expect(await _names(fs, at), ['a%23b.txt', 'dir%20two']);
      });

      test('says why something is not possible', () async {
        await fs.makeDirectory('$at/full');
        await ops.createText('$at/full/a', _bytes('a'));
        await ops.createText('$at/b', _bytes('b'));
        await expectLater(fs.stat('$at/none'), _fails(FileFailure.notFound));
        await expectLater(fs.list('$at/none'), _fails(FileFailure.notFound));
        await expectLater(fs.list('$at/b'), _fails(FileFailure.failed, 'not a directory'));
        await expectLater(fs.read('$at/none').drain<void>(), _fails(FileFailure.notFound));
        await expectLater(fs.read('$at/full').drain<void>(), _fails(FileFailure.unsupported));
        await expectLater(fs.makeDirectory('$at/full'), _fails(FileFailure.exists));
        await expectLater(fs.makeDirectory('$at/none/x'), _fails(FileFailure.notFound));
        await expectLater(fs.create('$at/b'), _fails(FileFailure.exists));
        await expectLater(fs.create('$at/full'), _fails(FileFailure.exists));
        await expectLater(ops.createText('$at/none/x', _bytes('x')), _fails(FileFailure.notFound));
        await expectLater(fs.rename('$at/b', '$at/full/a'), _fails(FileFailure.exists));
        await expectLater(fs.rename('$at/b', '$at/full'), _fails(FileFailure.exists));
        await expectLater(fs.rename('$at/full', '$at/b'), _fails(FileFailure.exists));
        await expectLater(fs.rename('$at/b', '$at/none/b'), _fails(FileFailure.notFound));
        await expectLater(fs.rename('$at/none', '$at/c'), _fails(FileFailure.notFound));
        await expectLater(fs.rename('$at/full', '$at/full/x'), _fails(FileFailure.intoItself));
        await expectLater((fs as WholeFileFs).copyFile('$at/b', '$at/full/a'), _fails(FileFailure.exists));
        await expectLater((fs as WholeFileFs).copyFile('$at/full', '$at/c'), _fails(FileFailure.unsupported));
        await expectLater(fs.removeDirectory('$at/full'), _fails(FileFailure.failed, 'not empty'));
        await expectLater(fs.removeDirectory('$at/b'), _fails(FileFailure.failed, 'not a directory'));
        await expectLater(fs.removeFile('$at/full'), _fails(FileFailure.failed, 'directory'));
        await expectLater(fs.removeDirectory('/'), _fails(FileFailure.protected));
        await expectLater(fs.create('$at/a\\b'), _fails(FileFailure.failed, 'name'));
        expect(await _text(fs, '$at/full/a'), 'a');
        expect(await _text(fs, '$at/b'), 'b');
        await fs.removeFile('$at/full/a');
        await fs.removeDirectory('$at/full');
        expect(await _names(fs, at), ['b']);
      });

      test('two thousand files', () async {
        final many = await base(fs);
        final to = switch (server.name) {
          'apache' => '/srv/dav$many',
          'rclone' => '/data$many',
          'sftpgo' => '/srv/sftpgo/data/tester$many',
          _ => '/var/www/html/data/alice/files$many',
        };
        await _sh(
          server.name,
          'cd $to && i=0; while [ \$i -lt 2000 ]; do echo \$i > "file \$i.txt"; i=\$((i+1)); done',
          web: server.cloud,
        );
        if (server.cloud) await _sh(server.name, 'php occ files:scan --path=/alice/files$many -q', web: true);
        final clock = Stopwatch()..start();
        final files = await fs.list(many);
        printOnFailure('${clock.elapsedMilliseconds} ms');
        expect(files.length, 2000);
        expect(files.map((f) => f.name).toSet().length, 2000);
        expect(files.firstWhere((f) => f.name == 'file 1234.txt').size, 5);
        final o = FileOperations(fs);
        expect((await o.search(many, '1999').toList()).single.name, 'file 1999.txt');
        final scan = await o.scan([await fs.stat(many)], forDeletion: true);
        expect(scan.files, 2000);
        if (server.cloud) {
          // Two requests for each: the way is the same as for the others.
          await _sh(
            server.name,
            'php occ files:delete --force /alice/files$many -n -q || rm -rf $to; php occ files:scan --path=/alice/files -q',
            web: true,
          );
        } else {
          await o.delete(scan);
          expect(await o.look(many), isNull);
        }
      });

      test('files of every size arrive as they were sent', () async {
        for (final size in [0, 1, 65535, 65536, 3 * 1024 * 1024 + 7]) {
          for (final known in [true, false]) {
            final path = '$at/$size-$known';
            await ops.writeFile(target: path, open: (o) => _content(size, o), size: known ? size : null, verify: true);
            expect((await fs.stat(path)).size, size);
            expect(await _sum(fs.read(path)), await _sum(_content(size)));
          }
        }
        // Parts of one.
        const size = 3 * 1024 * 1024 + 7;
        final path = '$at/$size-true';
        final f = await fs.stat(path);
        for (final (from, length) in [
          (0, 10),
          (100000, 200000),
          (size - 5, null),
          (size - 5, 5),
          (size, null),
          (7, 0),
          (1, null),
        ]) {
          final want = BytesBuilder();
          await for (final c in _content(length == null ? size : from + length, from)) {
            want.add(c);
          }
          expect([
            await for (final c in fs.read(path, offset: from, length: length, expect: f)) ...c,
          ], want.takeBytes());
        }
        expect((await _names(fs, at)).where((n) => n.contains('gatget')), isEmpty);
      });

      test('200 MB there and back', () async {
        if (server.name == 'sftpgo') return markTestSkipped('has a quota of 10 MB');
        const size = 200 * 1000 * 1000 + 13;
        final sum = await _sum(_content(size));
        final before = ProcessInfo.currentRss;
        await ops.writeFile(target: '$at/big', open: (o) => _content(size, o), size: size);
        expect((await fs.stat('$at/big')).size, size);
        expect(await _sum(fs.read('$at/big')), sum);
        // Not in memory as a whole, on neither way.
        expect(ProcessInfo.currentRss - before, lessThan(150 * 1000 * 1000));
        expect(await _names(fs, at), ['big']);
        if (server.cloud) {
          await ops.writeFile(target: '$at/unknown', open: (o) => _content(30000001, o), size: null, verify: true);
          expect((await fs.stat('$at/unknown')).size, 30000001);
        }
      }, timeout: const Timeout(Duration(minutes: 10)));

      test('content of a size nobody knew, larger than the buffer', () async {
        const size = 9 * 1024 * 1024;
        await ops.writeFile(target: '$at/f', open: (o) => _content(size, o), size: null, verify: true);
        expect(await _sum(fs.read('$at/f')), await _sum(_content(size)));
      });

      test('existing content is exchanged as a whole, and only if nobody changed it', () async {
        final whole = fs as WholeFileFs;
        await ops.createText('$at/a', _bytes('one'));
        final was = await fs.stat('$at/a');
        var now = await whole.replaceContent('$at/a', () => Stream.value(_bytes('two!')), 4, was: was);
        expect((await _text(fs, '$at/a'), now.size, now.version != was.version), ('two!', 4, true));
        expect(now.version, (await fs.stat('$at/a')).version);
        await expectLater(
          whole.replaceContent('$at/a', () => Stream.value(_bytes('three')), 5, was: was),
          _fails(FileFailure.changed),
        );
        await expectLater(
          whole.replaceContent('$at/a', () => Stream.value(_bytes('thr')), 5, was: now),
          _fails(FileFailure.incomplete),
        );
        await expectLater(
          whole.replaceContent('$at/a', () => Stream.value(_bytes('threeeee')), 5, was: now),
          _fails(FileFailure.incomplete),
        );
        // Not only what the server says about it: Nextcloud can be wrong.
        await Future<void>.delayed(const Duration(seconds: 1));
        expect(await _text(fs, '$at/a'), 'two!');
        final empty = await whole.replaceContent('$at/a', () => const Stream.empty(), 0, was: now);
        expect((empty.size, await _text(fs, '$at/a')), (0, ''));
        now = await whole.replaceContent('$at/a', () => Stream.value(_bytes('four')), 4, was: empty);
        // While it is on its way.
        await expectLater(
          whole.replaceContent(
            '$at/a',
            () async* {
              yield _bytes('thr');
              final other = await (await server.connect()).open() as WholeFileFs;
              await other.replaceContent('$at/a', () => Stream.value(_bytes('theirs')), 6, was: now);
              yield _bytes('ee');
            },
            5,
            was: now,
          ),
          _fails(FileFailure.changed),
        );
        expect(await _text(fs, '$at/a'), 'theirs');
        await fs.removeFile('$at/a');
        await expectLater(
          whole.replaceContent('$at/a', () => Stream.value(_bytes('x')), 1, was: now),
          _fails(FileFailure.changed),
        );
        expect(await _names(fs, at), isEmpty);
      });

      test('a file that changed is not read as the one that was seen', () async {
        await ops.createText('$at/a', Uint8List(1000));
        final was = await fs.stat('$at/a');
        expect(await fs.read('$at/a', offset: 500, expect: was).fold<int>(0, (n, c) => n + c.length), 500);
        await (fs as WholeFileFs).replaceContent(
          '$at/a',
          () => Stream.value(Uint8List(1000)..[999] = 1),
          1000,
          was: was,
        );
        for (final (offset, length) in [(0, null), (500, null), (500, 10), (1000, null), (0, 0)]) {
          await expectLater(
            fs.read('$at/a', offset: offset, length: length, expect: was).drain<void>(),
            _fails(FileFailure.changed),
          );
        }
      });

      test('the rules of the file manager', () async {
        await ops.createText('$at/a.txt', _bytes('one'));
        Future<void> write({required bool overwrite}) =>
            ops.writeFile(target: '$at/a.txt', open: (o) => Stream.value(_bytes('two')), size: 3, overwrite: overwrite);
        await expectLater(write(overwrite: false), _fails(FileFailure.exists));
        expect(await _text(fs, '$at/a.txt'), 'one');
        await write(overwrite: true);
        expect(await _text(fs, '$at/a.txt'), 'two');

        final opened = await ops.openText('$at/a.txt');
        final saved = await ops.saveText(opened, _bytes('longer than two'));
        final versions = await ops.versions('$at/a.txt');
        expect(await _text(fs, versions.single.path), 'two');
        await expectLater(ops.saveText(opened, _bytes('mine')), _fails(FileFailure.changed));
        await ops.saveText(saved, _bytes('three'));
        expect(await _text(fs, '$at/a.txt'), 'three');

        await fs.makeDirectory('$at/etc');
        await ops.createText('$at/etc/passwd', _bytes('x'));
        final scan = await ops.scan([await fs.stat('$at/etc')], forDeletion: true);
        // Someone adds something after the user has agreed.
        await ops.createText('$at/etc/new', _bytes('new'));
        await expectLater(ops.delete(scan), _fails(FileFailure.failed, 'not empty'));
        expect(await _names(fs, '$at/etc'), ['new']);
        await ops.delete(await ops.scan([await fs.stat('$at/etc')], forDeletion: true));
        expect(await ops.look('$at/etc'), isNull);
        await expectLater(ops.scan([await fs.stat('/')], forDeletion: true), _fails(FileFailure.protected));

        final copied = await ops.scan([await fs.stat('$at/a.txt')]);
        await ops.copy(copied, '$at/b.txt');
        expect(await _text(fs, '$at/b.txt'), 'three');
        await expectLater(ops.copy(copied, '$at/b.txt'), _fails(FileFailure.exists));
        await ops.move('$at/b.txt', '$at/c.txt');
        await expectLater(ops.changeMode(await fs.stat('$at/c.txt'), 0x180), _fails(FileFailure.unsupported));
        await expectLater(Trash(ops).put(await fs.stat('$at/c.txt')), throwsA(isA<TrashException>()));
        expect((await _names(fs, at)).where((n) => n.endsWith('.tmp')), isEmpty);
      });

      test('folders are copied there and back', () async {
        final linux = FileOperations(await DemoFiles(latency: Duration.zero, bytesPerSecond: 0).open());
        Future<void> copy(FileOperations from, String path, FileOperations to, String target, {bool two = true}) async {
          final scan = await from.scan([await from.fs.stat(path, followLinks: false)]);
          await TreeCopy(scan, target, verify: true, betweenSystems: two).run(from.fs, to);
        }

        await copy(linux, '/opt/homepage', ops, '$at/homepage');
        expect(await _text(fs, '$at/homepage/config/settings.yaml'), contains('dark'));
        await copy(ops, '$at/homepage', ops, '$at/again', two: false);
        await copy(ops, '$at/again', linux, '/tmp/back');
        expect(await _text(linux.fs, '/tmp/back/compose.yaml'), contains('services'));
        expect(await _names(fs, at), ['again', 'homepage']);
        final hit = await ops.search(at, 'SETTINGS').toList();
        expect(hit.length, 2);
      });

      test('a cut upload leaves nothing half, and is finished by the next connection', () async {
        final wire = await _Wire.to(int.parse(_env[server.port]!));
        final broken = FileOperations(await (await server.connect(port: wire.port)).open());
        const size = 5 * 1000 * 1000;
        HiddenFiles? hidden;
        wire.cutUp = 2 * 1000 * 1000;
        await expectLater(
          broken.writeFile(target: '$at/f', open: (o) => _content(size, o), size: size, onStarted: (h) => hidden = h),
          _fails(FileFailure.lost),
        );
        await Future<void>.delayed(const Duration(seconds: 1));
        expect(await ops.look('$at/f'), isNull);
        final kept = HiddenFiles.fromJson(
          hidden!.path,
          (jsonDecode(jsonEncode(hidden!.toJson())) as Map).cast<String, Object?>(),
        );
        await ops.writeFile(target: '$at/f', open: (o) => _content(size, o), size: size, resume: kept, verify: true);
        expect(await _names(fs, at), ['f']);

        // The same connection finds its way again once the network is back.
        wire.down = false;
        expect(await _names(broken.fs, at), ['f']);
      });

      test('a cut while exchanging leaves the old content', () async {
        final wire = await _Wire.to(int.parse(_env[server.port]!));
        final broken = await (await server.connect(port: wire.port)).open() as WholeFileFs;
        await ops.createText('$at/a', _bytes('old content'));
        final was = await fs.stat('$at/a');
        wire.cutUp = 1000 * 1000;
        await expectLater(
          broken.replaceContent('$at/a', () => _content(3000000), 3000000, was: was),
          _fails(FileFailure.lost),
        );
        await Future<void>.delayed(const Duration(seconds: 1));
        expect(await _text(fs, '$at/a'), 'old content');
        wire.down = false;
        await broken.replaceContent('$at/a', () => _content(3000000), 3000000, was: was);
        expect(await _sum(fs.read('$at/a')), await _sum(_content(3000000)));
        expect(await _names(fs, at), ['a']);
      });

      test('giving up in the middle leaves nothing', () async {
        final writer = await fs.create('$at/f', size: 5000000);
        await for (final c in _content(2000000)) {
          await writer.add(c);
        }
        await writer.abort();
        await Future<void>.delayed(const Duration(seconds: 3));
        expect(await _names(fs, at), isEmpty);
        final cancel = CancelToken();
        await expectLater(
          ops.writeFile(
            target: '$at/g',
            open: (o) => _content(5000000, o),
            size: 5000000,
            cancel: cancel,
            onProgress: (n) {
              if (n > 2000000) cancel.cancel();
            },
          ),
          _fails(FileFailure.cancelled),
        );
        await Future<void>.delayed(const Duration(seconds: 3));
        expect(await _names(fs, at), isEmpty);
      });

      test('a cut or silent download says so', () async {
        await ops.writeFile(target: '$at/f', open: (o) => _content(5000000, o), size: 5000000);
        final wire = await _Wire.to(int.parse(_env[server.port]!));
        final patience = const WebDavPatience(silence: Duration(seconds: 2));
        final broken = await (await server.connect(port: wire.port, patience: patience)).open();
        wire.cutDown = 2000000;
        await expectLater(broken.read('$at/f').drain<void>(), _fails(FileFailure.lost));
        wire.down = false;
        wire.silentAfter = 1000000;
        final clock = Stopwatch()..start();
        await expectLater(broken.read('$at/f').drain<void>(), _fails(FileFailure.lost, 'timeout'));
        expect(clock.elapsed, lessThan(const Duration(seconds: 10)));
        wire.silentAfter = null;
        wire.silent = false;
        expect(await _sum(broken.read('$at/f')), await _sum(_content(5000000)));
      });

      test('a large transfer does not hold up the list', () async {
        final c = await server.connect();
        final (a, b) = (await c.open(), await c.open());
        final writer = await a.create('$at/f', size: 4000000);
        await writer.add(Uint8List(1000000));
        expect(await _names(b, at), isNot(contains('g')));
        await b.close();
        await expectLater(b.list(at), _fails(FileFailure.lost));
        await writer.add(Uint8List(3000000));
        await writer.flush();
        expect((await fs.stat('$at/f')).size, 4000000);
      });

      test('a wrong password is asked once and said', () async {
        await expectLater(server.connect(password: 'wrong'), _closed(ShareFailure.signIn));
        await expectLater(server.connect(path: '${server.path}/none-such'), _closed(ShareFailure.notFound));
        if (server.cloud) await _sh(server.name, 'php occ security:bruteforce:reset 10.213.7.1 || true', web: true);
      });
    });
  }

  int port(_Server s) => int.parse(_env[s.port]!);
  Future<Object?> failure(Future<Object?> f) => f.then<Object?>((_) => null, onError: (Object e) => e);

  group('setting up', () {
    test('plain servers are found and signed in to', () async {
      for (final (typed, server, path) in [
        ('localhost:${port(apache)}/dav', apache, '/dav'),
        ('https://localhost:${port(apache)}/dav/', apache, '/dav'),
        ('localhost:${port(rclone)}', rclone, ''),
        ('localhost:${port(sftpgo)}/', sftpgo, ''),
      ]) {
        final place = await finder.find(typed);
        expect((place.nextcloud, place.address.path), (false, path), reason: typed);
        final in_ = await finder.signIn(place, server.user, _env['PASSWORD']!);
        expect(in_.address.path, path);
        await expectLater(finder.signIn(place, server.user, 'wrong'), _refuses(WebDavFailure.authFailed));
      }
    });

    test('what is no WebDAV, elsewhere or not encrypted', () async {
      for (final (typed, kind) in [
        ('localhost:${port(apache)}/html/', WebDavFailure.notWebDav),
        ('localhost:${port(apache)}/digest/', WebDavFailure.authUnsupported),
        ('localhost:${port(apache)}/to-http', WebDavFailure.redirected),
        ('localhost:${port(apache)}/to-other', WebDavFailure.redirected),
        ('localhost:${port(apache)}/to-dav', WebDavFailure.redirected),
        ('localhost:${port(apache)}/nothing-here', WebDavFailure.notWebDav),
        ('http://localhost:${port(apache)}/dav', WebDavFailure.notHttps),
        ('localhost:1/dav', WebDavFailure.notReachable),
      ]) {
        final e = await failure(finder.find(typed));
        expect((e as WebDavException?)?.kind, kind, reason: typed);
        if (kind == WebDavFailure.redirected) expect(e!.location, isNotNull);
      }
    });

    test('nginx asks for the password first, and only then shows that it is no WebDAV', () async {
      final place = await finder.find('localhost:${_env['PORT_NGINX']}/');
      await expectLater(finder.signIn(place, 'tester', _env['PASSWORD']!), _refuses(WebDavFailure.notWebDav));
    });

    test('a certificate nobody knows, confirmed and wrong', () async {
      final typed = 'localhost:${port(apache)}/dav';
      const strict = WebDavFinder();
      final e = await failure(strict.find(typed));
      expect((e! as WebDavException).kind, WebDavFailure.certificate);
      final shown = (e as WebDavException).certificate!;
      expect(shown.sha256, _env['FINGERPRINT']);
      final place = await strict.find(typed, pin: shown.sha256);
      expect(place.certificate!.sha256, shown.sha256);
      final c = await WebDavConnection.connect(apache.host(certificate: shown.sha256), _env['PASSWORD']!);
      expect(await (await c.open()).list('/'), isA<List<RemoteFile>>());
      await c.close();
      final other = shown.sha256.replaceRange(0, 2, shown.sha256.startsWith('00') ? '01' : '00');
      await expectLater(
        WebDavConnection.connect(apache.host(certificate: other), _env['PASSWORD']!),
        _closed(ShareFailure.certificate),
      );
    });

    test('a diagnosis of every server', () async {
      for (final server in [...plain, ...clouds]) {
        final steps = await WebDavSetup.diagnose(server.host(), _env['PASSWORD']!, trustedContext: _trust).toList();
        expect(steps.map((s) => (s.step, s.failure)), [for (final s in WebDavStep.values) (s, null)]);
        expect(steps.last.known, server.cloud);
      }
      final wrong = await WebDavSetup.diagnose(sftpgo.host(), 'wrong', trustedContext: _trust).last;
      expect((wrong.step, wrong.failure), (WebDavStep.signIn, ShareFailure.signIn));
      final nobody = await WebDavSetup.diagnose(apache.host(host: 'nobody.invalid'), 'x', trustedContext: _trust).last;
      expect((nobody.step, nobody.failure), (WebDavStep.name, ShareFailure.unreachable));
      final web = await WebDavSetup.diagnose(
        apache.host(path: '/html'),
        _env['PASSWORD']!,
        trustedContext: _trust,
      ).last;
      expect((web.step, web.failure), (WebDavStep.webDav, ShareFailure.wrongService));
    });
  });

  group('Apache', () {
    test('a place where nothing may be changed', () async {
      final fs = await (await apache.connect(path: '/ro')).open();
      expect(await fs.list('/'), isA<List<RemoteFile>>());
      await expectLater(fs.makeDirectory('/x'), _fails(FileFailure.permission));
      await expectLater(FileOperations(fs).createText('/x', _bytes('x')), _fails(FileFailure.permission));
    });
  });

  // Servers in Go answer 405 to everything that could not be written, and
  // tell nothing about space.
  test('SFTPGo: no space fails without a reason, and leaves nothing', () async {
    final fs = await (await sftpgo.connect()).open();
    final at = await base(fs);
    final ops = FileOperations(fs);
    await expectLater(
      ops.writeFile(target: '$at/f', open: (o) => _content(15000000, o), size: 15000000),
      _fails(FileFailure.failed, '405'),
    );
    expect(await _names(fs, at), isEmpty);
    await fs.removeDirectory(at);
  });

  for (final server in clouds) {
    group('${server.name} only', () {
      final port = int.parse(_env[server.port]!);
      final where = 'localhost:$port';
      final password = _env['PASSWORD']!;

      test('is recognised at its address, by the name in its certificate', () async {
        final found = await WebDavScout(trustedContext: _trust).look('localhost', port, system: 'x');
        expect((found?.confirmed, found?.nextcloud), (true, true));
        expect(found?.product, matches(RegExp(r'^Nextcloud \d+\.\d+\.\d+')));
        const strict = WebDavScout();
        final maybe = await strict.look('localhost', port, system: 'nextcloud');
        expect((maybe?.confirmed, maybe?.nextcloud), (false, false));
      });

      test('is found, also by e-mail and in a path of its own', () async {
        for (final (typed, root, user, files) in [
          (where, '', 'alice', '/remote.php/dav/files/alice'),
          ('https://$where/index.php/apps/files/', '', 'alice@example.invalid', '/remote.php/dav/files/alice'),
          ('$where/remote.php/webdav/', '', 'alice', '/remote.php/dav/files/alice'),
          ('$where/remote.php/dav/files/alice/shared', '', 'alice', '/remote.php/dav/files/alice/shared'),
          ('$where/nextcloud', '/nextcloud', 'alice', '/nextcloud/remote.php/dav/files/alice'),
        ]) {
          final place = await finder.find(typed);
          expect((place.nextcloud, place.product, place.address.path), (true, 'Nextcloud', root), reason: typed);
          expect(place.version, matches(RegExp(r'^\d+\.\d+\.\d+')));
          final in_ = await finder.signIn(place, user, password);
          expect(in_.address.path, files, reason: typed);
          final fs = await (await server.connect(user: user, path: files)).open();
          expect(await fs.list('/'), isA<List<RemoteFile>>());
        }
      });

      test('an app password, taken back afterwards', () async {
        final secret = _env['APP_PASSWORD_${key(server.name.substring(2))}']!;
        final c = await server.connect(password: secret);
        expect(await (await c.open()).list('/'), isNotEmpty);
        // The password of the user is no app password.
        expect(await WebDavSetup.revoke(server.host(), password, trustedContext: _trust), isFalse);
        await server.connect();
      });

      test('signing in through the browser', () async {
        final place = await finder.find(where);
        final login = await NextcloudLogin.start(place.address, trustedContext: _trust);
        final waiting = login.wait(every: const Duration(milliseconds: 500));
        await _agree(login.loginUrl, 'alice', password);
        final account = await waiting;
        expect((account.loginName, account.server.host), ('alice', 'localhost'));
        expect(account.appPassword.length, greaterThan(40));
        final in_ = await finder.signIn(place, account.loginName, account.appPassword);
        expect(in_.address.path, '/remote.php/dav/files/alice');
        expect(await WebDavSetup.revoke(server.host(), account.appPassword, trustedContext: _trust), isTrue);
        await expectLater(server.connect(password: account.appPassword), _closed(ShareFailure.signIn));
      });

      test('what others share read-only stays as it is', () async {
        final fs = await (await server.connect()).open();
        final ops = FileOperations(fs);
        final note = await fs.stat('/readonly/note.txt');
        await expectLater(ops.createText('/readonly/x', _bytes('x')), _fails(FileFailure.permission));
        await expectLater(fs.makeDirectory('/readonly/x'), _fails(FileFailure.permission));
        await expectLater(fs.removeFile('/readonly/note.txt'), _fails(FileFailure.permission));
        await expectLater(fs.rename('/readonly/note.txt', '/readonly/b'), _fails(FileFailure.permission));
        await expectLater(
          (fs as WholeFileFs).replaceContent('/readonly/note.txt', () => Stream.value(_bytes('x')), 1, was: note),
          _fails(FileFailure.permission),
        );
        expect(await _names(fs, '/readonly'), ['note.txt']);
        final shared = await ops.openText('/shared/note.txt');
        final saved = await ops.saveText(shared, _bytes('changed'));
        expect(await _text(fs, '/shared/note.txt'), 'changed');
        await ops.saveText(saved, shared.bytes);
      });

      test('no space', () async {
        final c = await server.connect(user: 'quinn', path: '/remote.php/dav/files/quinn');
        final fs = await c.open();
        final info = (await fs.fileSystem('/'))!;
        expect(info.free, lessThan(6 << 20));
        final ops = FileOperations(fs);
        final before = await _names(fs, '/');
        for (final size in [8000000, 30000000]) {
          await expectLater(
            ops.writeFile(target: '/f', open: (o) => _content(size, o), size: size),
            _fails(FileFailure.noSpace),
            reason: '$size',
          );
        }
        await ops.createText('/small', _bytes('small'));
        final was = await fs.stat('/small');
        await expectLater(
          (fs as WholeFileFs).replaceContent('/small', () => _content(8000000), 8000000, was: was),
          _fails(FileFailure.noSpace),
        );
        expect(await _text(fs, '/small'), 'small');
        await fs.removeFile('/small');
        expect(await _names(fs, '/'), before);
      });

      test('dates are kept', () async {
        final fs = await (await server.connect()).open();
        final at = await base(fs);
        final then = DateTime.utc(2019, 5, 6, 7, 8, 9);
        final writer = await fs.create('$at/f', size: 3);
        await writer.add(_bytes('abc'));
        await writer.flush();
        await writer.setModified(then);
        await writer.close();
        await fs.makeDirectory('$at/d');
        await (fs as WebDavFs).setModified('$at/d', then);
        expect([for (final f in await fs.list(at)) f.modified], [then, then]);
        await FileOperations(fs).delete(await FileOperations(fs).scan([await fs.stat(at)], forDeletion: true));
      });

      test('a large file goes on where it broke off, after the app was started again', () async {
        // Someone else may have left something there.
        Future<Set<String>> uploads() async =>
            (await _sh(server.name, 'ls data/alice/uploads 2>/dev/null || true', web: true)).split('\n').toSet();
        final before = await uploads();
        const size = 65 * 1000 * 1000;
        final sum = await _sum(_content(size));
        final fs = await (await server.connect()).open();
        final ops = FileOperations(fs);
        final at = await base(fs);
        final wire = await _Wire.to(int.parse(_env[server.port]!));
        var first = await server.connect(port: wire.port);
        HiddenFiles? hidden;
        wire.cutUp = 35 * 1000 * 1000;
        await expectLater(
          FileOperations(await first.open())
              .writeFile(target: '$at/big', open: (o) => _content(size, o), size: size, onStarted: (h) => hidden = h),
          _fails(FileFailure.lost),
        );
        await first.close();
        expect(await _names(fs, at), isEmpty);
        final kept = HiddenFiles.fromJson(
          hidden!.path,
          (jsonDecode(jsonEncode(hidden!.toJson())) as Map).cast<String, Object?>(),
        );
        // Bytes that were there already are not sent again.
        wire.down = false;
        var from = -1;
        first = await server.connect();
        await FileOperations(await first.open()).writeFile(
          target: '$at/big',
          open: (o) {
            from = from < 0 ? o : from;
            return _content(size, o);
          },
          size: size,
          resume: kept,
        );
        expect(from, 30 * 1024 * 1024);
        expect(await _sum(fs.read('$at/big')), sum);
        expect(await _names(fs, at), ['big']);

        // Given up: nothing of it stays on the server.
        final again = await fs.create('$at/.x', size: size);
        await for (final c in _content(25 * 1000 * 1000)) {
          await again.add(c);
        }
        await again.abort();
        final found = await (fs as WholeFileFs).resumeCreate('$at/.x', size: size);
        expect(found!.offset, 20 * 1024 * 1024);
        await found.writer.abort();
        await fs.dropCreate('$at/.x');
        expect(await fs.resumeCreate('$at/.x', size: size), isNull);
        expect(await fs.resumeCreate('$at/.x', size: size + 1), isNull);
        await ops.delete(await ops.scan([await fs.stat(at)], forDeletion: true));
        expect((await uploads()).difference(before), isEmpty);
      }, timeout: const Timeout(Duration(minutes: 6)));

      test('the answer to the last step gets lost, but the file is there', () async {
        const size = 25 * 1000 * 1000;
        final fs = await (await server.connect()).open();
        final at = await base(fs);
        final wire = await _Wire.to(int.parse(_env[server.port]!));
        final other = await (await server.connect(port: wire.port)).open();
        final writer = await other.create('$at/big', size: size);
        await for (final c in _content(size)) {
          await writer.add(c);
        }
        // The question goes through, the answer breaks; then all is well again.
        await Future<void>.delayed(const Duration(seconds: 2));
        final done = writer.flush();
        Timer(const Duration(milliseconds: 100), () {
          wire.cutDown = 1;
          Timer.periodic(const Duration(milliseconds: 50), (t) {
            if (wire.down) t.cancel();
            wire.down = false;
          });
        });
        await done.then((_) {}, onError: (Object e) => printOnFailure('$e'));
        expect((await fs.stat('$at/big')).size, size);
        expect(await _sum(fs.read('$at/big')), await _sum(_content(size)));
        await fs.removeFile('$at/big');
        await fs.removeDirectory(at);
      });

      test('a server that is being maintained', () async {
        final c = await server.connect();
        final fs = await c.open();
        await _sh(server.name, 'php occ maintenance:mode --on', web: true);
        try {
          // The setting is read again after a moment.
          await Future<void>.delayed(const Duration(seconds: 3));
          await expectLater(finder.find(where), _refuses(WebDavFailure.maintenance));
          await expectLater(server.connect(), _closed(ShareFailure.maintenance));
          final steps = await WebDavSetup.diagnose(server.host(), password, trustedContext: _trust).last;
          expect((steps.step, steps.failure), (WebDavStep.webDav, ShareFailure.maintenance));
          await expectLater(fs.list('/'), _fails(FileFailure.failed, 'maintenance'));
          await expectLater(fs.read('/note.txt').drain<void>(), _fails(FileFailure.failed, 'maintenance'));
        } finally {
          await _sh(server.name, 'php occ maintenance:mode --off', web: true);
        }
        await Future<void>.delayed(const Duration(seconds: 3));
        expect(await fs.list('/'), isNotEmpty);
      });
    });
  }
}

/// The part of the user in the browser: sign in, and allow the app.
Future<void> _agree(Uri page, String user, String password) async {
  final http = HttpClient(context: _trust);
  final cookies = <String, Cookie>{};
  Future<String> go(Uri to, [Map<String, String>? form]) async {
    for (var n = 0; n < 6; n++) {
      final r = await http.openUrl(form == null ? 'GET' : 'POST', to);
      r
        ..followRedirects = false
        ..headers.set('user-agent', 'Mozilla/5.0')
        ..headers.set('origin', page.origin)
        ..cookies.addAll(cookies.values);
      if (form != null) {
        r.headers.contentType = ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8');
        r.write(Uri(queryParameters: form).query);
      }
      final a = await r.close();
      for (final c in a.cookies) {
        cookies[c.name] = c;
      }
      final text = await utf8.decodeStream(a);
      if (!a.isRedirect && a.statusCode != 303) {
        if (a.statusCode >= 400) fail('${a.statusCode} for ${to.path}');
        return text;
      }
      to = to.resolve(a.headers.value('location')!);
      form = null;
    }
    fail('too many redirects');
  }

  String request(String html) =>
      RegExp('data-requesttoken="([^"]*)"').firstMatch(html)![1]!.replaceAll('&#43;', '+').replaceAll('&#x2B;', '+');
  // In the page itself, or packed into its initial state.
  String state(String html) {
    final all = [
      html,
      for (final m in RegExp('value="([A-Za-z0-9+/]{40,}={0,2})"').allMatches(html))
        if (m[1]!.length % 4 == 0) utf8.decode(base64.decode(m[1]!), allowMalformed: true),
    ].join('\n');
    return RegExp('stateToken(?:=|":"|" value=")([A-Za-z0-9]{40,})').firstMatch(all)![1]!;
  }

  final first = await go(page);
  final grant = page.resolve('/login/v2/grant?stateToken=${state(first)}');
  await go(page.resolve('/login'), {
    'user': user,
    'password': password,
    'requesttoken': request(first),
    'timezone': 'UTC',
    'timezone_offset': '0',
  });
  final ask = await go(grant);
  await go(page.resolve('/login/v2/grant'), {'stateToken': state(ask), 'requesttoken': request(ask)});
  http.close(force: true);
}
