// Runs the file manager's code against real, DISPOSABLE SSH servers made by
// disposable_ssh.sh: OpenSSH, Dropbear, one without SFTP and one with
// nothing but SFTP in a locked directory.
//
//   tool/sftp/disposable_ssh.sh gn-ssh-a /tmp/gn-ssh-a
//   GN_SSH=gn-ssh-a GN_SSH_DIR=/tmp/gn-ssh-a flutter test tool/sftp/sftp_e2e_test.dart
@Timeout(Duration(minutes: 2))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/data/files/container_command.dart';
import 'package:gatget_node/data/files/sftp_fs.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';

final _name = Platform.environment['GN_SSH'] ?? '';
final _dir = Platform.environment['GN_SSH_DIR'] ?? '';

late final Map<String, String> _env;

/// What a person would do on the system itself.
Future<String> _sh(String command) async {
  final p = await Process.start('docker', ['exec', '-i', _name, '/bin/bash', '-e', '-s']);
  p.stdin.add(utf8.encode('umask 022\n$command'));
  await p.stdin.close();
  final out = p.stdout.transform(const Utf8Decoder(allowMalformed: true)).join();
  final err = p.stderr.transform(utf8.decoder).join();
  if (await p.exitCode != 0) fail('$command\n${await out}\n${await err}');
  return (await out).trim();
}

final class _Prompter implements SshPrompter {
  _Prompter({this.trust = true});
  final bool trust;
  final asked = <String>[];

  @override
  Future<bool> confirmHostKey(SshHost host, SshHostKey key) async {
    asked.add(key.fingerprint);
    return trust;
  }

  @override
  Future<String?> askPassphrase(SshHost host) async => null;
  @override
  Future<String?> askPassword(FileHost host) async => null;
}

Future<SftpConnection> _connect({bool root = false, int server = 2222, String? pin, int? port, _Prompter? prompter}) =>
    SftpConnection.connect(
      host: SshHost(
        id: 'test',
        name: 'test',
        host: '127.0.0.1',
        port: port ?? int.parse(_env['PORT_$server']!),
        username: root ? 'root' : 'tester',
        auth: root ? SshAuthMethod.key : SshAuthMethod.password,
        rememberPassword: false,
        hostKeyFingerprint: pin,
      ),
      credentials: root
          ? SshCredentials(privateKey: File('$_dir/client.key').readAsStringSync())
          : SshCredentials(password: _env['PASSWORD']),
      prompter: prompter ?? _Prompter(),
      onPin: (_) async {},
    );

Matcher _throws(FileFailure kind) => throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', kind));
Uint8List _bytes(String s) => Uint8List.fromList(utf8.encode(s));

Future<String> _content(RemoteFs fs, String path) async => utf8.decode([await for (final c in fs.read(path)) ...c]);

void main() {
  if (_name.isEmpty) {
    test('skipped', () {}, skip: 'needs disposable_ssh.sh');
    return;
  }
  late RemoteFs fs;
  late FileOperations ops;
  late String base;
  final temporary = <HiddenFiles>{};
  var n = 0;

  Future<void> use(SftpConnection c) async {
    addTearDown(c.close);
    fs = await c.open();
    temporary.clear();
    ops = FileOperations(fs, onHidden: (h, {required exists}) => exists ? temporary.add(h) : temporary.remove(h));
  }

  Future<void> asUser({int server = 2222}) async => use(await _connect(server: server));
  Future<void> asRoot({int server = 2222}) async => use(await _connect(root: true, server: server));

  setUpAll(() {
    if (!_name.startsWith('gn-ssh-')) throw StateError('not a disposable server: $_name');
    _env = {
      for (final l in File('$_dir/server.env').readAsLinesSync())
        if (l.contains('=')) l.substring(0, l.indexOf('=')): l.substring(l.indexOf('=') + 1),
    };
  });
  setUp(() async {
    base = '/home/tester/t${n++}-${Random().nextInt(1 << 30)}';
    await _sh('install -d -o tester -g tester $base');
  });

  Future<List<String>> names([String? dir]) async =>
      (await _sh('ls -A1 ${dir ?? base}')).split('\n').where((l) => l.isNotEmpty).toList();
  Future<TreeScan> scan(List<String> paths, {bool deletion = false}) async =>
      ops.scan([for (final p in paths) await fs.stat(p, followLinks: false)], forDeletion: deletion);

  group('signing in', () {
    test('a new host key is asked for, a changed one is refused', () async {
      final asked = _Prompter();
      final c = await _connect(prompter: asked);
      await c.close();
      expect(asked.asked, [_env['FINGERPRINT']]);
      final pinned = _Prompter();
      await (await _connect(prompter: pinned, pin: _env['FINGERPRINT'])).close();
      expect(pinned.asked, isEmpty);
      await expectLater(
        _connect(prompter: pinned, pin: 'SHA256:other'),
        throwsA(isA<SshException>().having((e) => e.kind, 'kind', SshFailure.hostKeyMismatch)),
      );
      expect(pinned.asked, isEmpty);
      await expectLater(
        _connect(prompter: _Prompter(trust: false)),
        throwsA(isA<SshException>().having((e) => e.kind, 'kind', SshFailure.hostKeyRejected)),
      );
    });

    test('what the server takes is known after a refusal', () async {
      Set<String>? methods;
      await expectLater(
        SftpConnection.connect(
          host: SshHost(id: 'x', name: 'x', host: '127.0.0.1', port: int.parse(_env['PORT_2222']!), username: 'tester'),
          credentials: const SshCredentials(password: 'wrong'),
          prompter: _Prompter(),
          onPin: (_) async {},
          onMethods: (m) => methods = m,
        ),
        throwsA(isA<SshException>()),
      );
      expect(methods, containsAll(['publickey', 'password']));
    });

    test('a server without SFTP says so', () async {
      final c = await _connect(server: 2224);
      addTearDown(c.close);
      await expectLater(
        c.open(),
        throwsA(isA<RemoteFsException>().having((e) => e.detail, 'detail', SftpConnection.noSftp)),
      );
    });

    test('two sessions share one connection', () async {
      final c = await _connect();
      addTearDown(c.close);
      final a = await c.open(), b = await c.open();
      expect(await a.home(), '/home/tester');
      await a.close();
      expect(await b.home(), '/home/tester');
      await expectLater(a.home(), _throws(FileFailure.lost));
    });
  });

  group('looking', () {
    test('lists names, owners, permissions, times and links', () async {
      await asUser();
      await _sh('''
cd $base; printf hello >'with space.txt'; printf x >'\$(touch pwned);"'"'"'.txt'; printf x >"-rf"; printf x >'ümlaut 日本.md'
mkdir sub; ln -s sub to-dir; ln -s nowhere broken; ln -s 'with space.txt' to-file; mkfifo pipe
chmod 4750 -- '-rf'; chown other:team 'with space.txt'; touch -d '2024-02-29 12:34:56 UTC' 'with space.txt'
''');
      final files = {for (final f in await fs.list(base)) f.name: f};
      expect(files.length, 9);
      final f = files['with space.txt']!;
      expect((f.size, f.owner, f.group, f.uid, f.gid, f.permissions), (5, 'other', 'team', 3001, 2000, 'rw-r--r--'));
      expect(f.modified, DateTime.utc(2024, 2, 29, 12, 34, 56));
      expect(files['-rf']!.permissions, 'rwsr-x---');
      expect(files['pipe']!.type, RemoteFileType.special);
      expect((files['to-dir']!.isDirectory, files['to-dir']!.target), (true, 'sub'));
      expect((files['to-file']!.isFile, files['to-file']!.size), (true, 5));
      expect((files['broken']!.targetType, files['broken']!.isFile), (null, false));
      expect(files.keys, contains('ümlaut 日本.md'));
      expect(await _content(fs, '$base/\$(touch pwned);"\'.txt'), 'x');
    });

    test('names that are not UTF-8 are shown and left alone', () async {
      await asUser();
      await _sh("cd $base; touch \"\$(printf 'a\\377b')\"");
      final f = (await fs.list(base)).single;
      expect(f.hasUnreadableName, isTrue);
      await expectLater(ops.scan([f], forDeletion: true), _throws(FileFailure.unsupported));
      expect(await names(), hasLength(1));
    });

    test('a large directory', () async {
      await asUser();
      await _sh('cd $base; seq 1 5000 | xargs touch');
      expect(await fs.list(base), hasLength(5000));
    });

    test('says why something cannot be read', () async {
      await asUser();
      await _sh('install -d -m 700 /root/closed');
      await expectLater(fs.list('/root'), _throws(FileFailure.permission));
      await expectLater(fs.list('$base/none'), _throws(FileFailure.notFound));
      await expectLater(ops.openText('/etc/shadow'), _throws(FileFailure.permission));
    });

    test('files without a size, like those of the kernel', () async {
      await asUser();
      expect(utf8.decode((await ops.openText('/proc/version')).bytes), contains('Linux'));
    });
  });

  group('names', () {
    test('renaming never overwrites, whatever the server offers', () async {
      for (final server in [2222, 2223]) {
        await asUser(server: server);
        final d = '$base/$server';
        await _sh('install -d -o tester $d; cd $d; echo a >a; echo b >b; mkdir -p d1 d2; chown -R tester .');
        await expectLater(ops.move('$d/a', '$d/b'), _throws(FileFailure.exists), reason: '$server');
        await expectLater(ops.move('$d/d1', '$d/d2'), _throws(FileFailure.exists), reason: '$server');
        await expectLater(ops.move('$d/a', '$d/d2'), _throws(FileFailure.exists), reason: '$server');
        expect(await _sh('cd $d; cat a b; ls'), 'a\nb\na\nb\nd1\nd2');
        await ops.move('$d/a', '$d/c');
        await ops.move('$d/d1', '$d/d2/inside');
        expect(await _sh('cd $d; cat c; ls; ls d2'), 'a\nb\nc\nd2\ninside');
      }
    });

    test('not into itself, not even through a link', () async {
      await asUser();
      await _sh('cd $base; mkdir -p a/b; ln -s a/b link; chown -R tester .');
      await expectLater(ops.move('$base/a', '$base/a/b/a'), _throws(FileFailure.intoItself));
      await expectLater(ops.move('$base/a', '$base/link/a'), _throws(FileFailure.intoItself));
      await expectLater(ops.copy(await scan(['$base/a']), '$base/link/a'), _throws(FileFailure.intoItself));
      expect(await _sh('cd $base; find . | sort'), '.\n./a\n./a/b\n./link');
    });

    test('another file system is recognized', () async {
      await asUser();
      await _sh('echo a >$base/a; mkdir $base/d; chown -R tester $base');
      final to = '/elsewhere/${RemotePath.name(base)}';
      await expectLater(ops.move('$base/a', '$to-a'), _throws(FileFailure.crossDevice));
      await expectLater(ops.move('$base/d', '$to-d'), _throws(FileFailure.crossDevice));
    });
  });

  group('saving text', () {
    test('keeps owner, permissions and the former version', () async {
      await asRoot();
      await _sh('cd $base; printf "old\\n" >f.conf; chown other:team f.conf; chmod 2640 f.conf');
      final before = await _sh('stat -c %i $base/f.conf');
      final opened = await ops.openText('$base/f.conf');
      final saved = await ops.saveText(opened, _bytes('new content\n'));
      expect(await _sh('cd $base; cat f.conf; stat -c "%U:%G %a" f.conf'), 'new content\nother:team 2640');
      expect(await _sh('stat -c %i $base/f.conf'), before, reason: 'the same file');
      final version = (await ops.versions('$base/f.conf')).single;
      expect(await _sh('cat "${version.path}"; stat -c "%U:%G %a" "${version.path}"'), 'old\nother:team 600');
      expect(temporary, isEmpty);
      // And again, from what the first save returned.
      await ops.saveText(saved, _bytes('third\n'));
      final versions = await ops.versions('$base/f.conf');
      expect(versions, hasLength(2));
      expect(await _content(fs, versions.first.path), 'new content\n');
      expect(await names(), hasLength(3));
    });

    test('a secret is never readable for others on the way', () async {
      await asRoot();
      await _sh('cd $base; echo secret >k; chmod 600 k');
      final seen = <String>{};
      var watching = true;
      final watch = () async {
        while (watching) {
          for (final f in await fs.list(base)) {
            if (f.size > 0 && !f.isDirectory) seen.add(f.octal!);
            if (f.isDirectory) expect(f.octal, '0700');
          }
        }
      }();
      final connection = await _connect(root: true);
      addTearDown(connection.close);
      final other = await connection.open();
      final slow = FileOperations(other);
      var opened = await slow.openText('$base/k');
      for (var i = 0; i < 8; i++) {
        opened = await slow.saveText(opened, _bytes('secret $i' * 3000), backup: i < 2);
      }
      watching = false;
      await watch;
      expect(seen, {'0600'});
    });

    test('through a link the real file is saved and the link stays', () async {
      await asRoot();
      await _sh('cd $base; mkdir real; echo old >real/f; ln -s real/f link');
      await ops.saveText(await ops.openText('$base/link'), _bytes('new\n'));
      expect(await _sh('cd $base; readlink link; cat real/f; ls -A | wc -l'), 'real/f\nnew\n2');
    });

    test('foreign changes are noticed and only overwritten on request', () async {
      await asRoot();
      await _sh('echo one >$base/f');
      final opened = await ops.openText('$base/f');
      await _sh('touch -r $base/f $base/ref; echo two >$base/f; touch -r $base/ref $base/f; rm $base/ref');
      await expectLater(ops.saveText(opened, _bytes('mine\n')), _throws(FileFailure.changed));
      expect(await _sh('cd $base; cat f; ls -A'), 'two\nf');
      await ops.saveText(opened, _bytes('mine\n'), force: true);
      expect(await _content(fs, '$base/f'), 'mine\n');
      expect(await _content(fs, (await ops.versions('$base/f')).single.path), 'two\n');
      await _sh('rm $base/f');
      final again = OpenedText(path: opened.path, realPath: opened.realPath, file: opened.file, bytes: opened.bytes);
      await expectLater(ops.saveText(again, _bytes('mine\n')), _throws(FileFailure.changed));
      await ops.saveText(again, _bytes('back\n'), force: true);
      expect(await _content(fs, '$base/f'), 'back\n');
    });

    test('a file of someone else stays theirs, with all its names', () async {
      await asUser();
      await _sh('cd $base; echo old text >f; chown other:team f; chmod 664 f; ln f hard');
      final inode = await _sh('stat -c %i $base/f');
      await ops.saveText(await ops.openText('$base/f'), _bytes('new\n'));
      expect(await _sh('cd $base; cat f hard; stat -c "%i %U:%G %a" f'), 'new\nnew\n$inode other:team 664');
      final version = (await ops.versions('$base/f')).single;
      expect(await _sh('cat "${version.path}"; stat -c "%U %a" "${version.path}"'), 'old text\ntester 600');
    });

    test('without the right to write nothing happens', () async {
      await asUser();
      await _sh('cd $base; echo old >f; chown other:team f; chmod 644 f');
      await expectLater(ops.saveText(await ops.openText('$base/f'), _bytes('new\n')), _throws(FileFailure.permission));
      expect(await _sh('cd $base; cat f; ls -A'), 'old\nf');
    });

    test('a directory that is not writable leaves only the direct way', () async {
      await asUser();
      await _sh('cd $base; echo old >f; chmod 666 f; chown root .; chmod 755 .');
      final opened = await ops.openText('$base/f');
      await expectLater(
        ops.saveText(opened, _bytes('new\n')),
        throwsA(
          isA<RemoteFsException>().having((e) => (e.kind, e.detail), 'kind', (FileFailure.attributes, 'directory')),
        ),
      );
      expect(await _sh('cat $base/f'), 'old');
      await ops.saveText(opened, _bytes('new\n'), backup: false);
      expect(await _sh('cat $base/f; ls -A $base'), 'new\nf');
    });

    test('locked into a directory, with nothing but SFTP', () async {
      await asUser(server: 2225);
      expect(await fs.home(), '/');
      expect((await fs.list('/')).map((f) => f.name), ['data']);
      final dir = '/data/${RemotePath.name(base)}';
      await fs.makeDirectory(dir);
      await ops.createText('$dir/f', _bytes('old\n'));
      await _sh('setfacl -m u:other:r /srv/jail$dir/f');
      await ops.saveText(await ops.openText('$dir/f'), _bytes('new\n'));
      final acl = await _sh('cat /srv/jail$dir/f; getfacl -cnp /srv/jail$dir/f');
      expect(acl, allOf(startsWith('new\n'), contains('user:3001:r--')));
      final s = await scan([dir], deletion: true);
      await ops.copy(s, '$dir-copy');
      await ops.delete(s);
      final left = (await fs.list('/data')).map((f) => f.name).where((f) => f.contains(RemotePath.name(dir)));
      expect(left, ['${RemotePath.name(dir)}-copy']);
    });

    test('Dropbear', () async {
      await asRoot(server: 2223);
      await _sh('echo old >$base/f; chmod 640 $base/f');
      await ops.saveText(await ops.openText('$base/f'), _bytes('new\n'));
      expect(await _sh('cat $base/f; stat -c %a $base/f; ls -A $base | wc -l'), 'new\n640\n2');
    });

    test('a full disk leaves the old file as it was', () async {
      await asUser();
      final f = '/small/${RemotePath.name(base)}';
      await _sh('echo old >$f; chown tester $f; dd if=/dev/zero of=/small/fill bs=4k 2>/dev/null || true');
      final opened = await ops.openText(f);
      await expectLater(ops.saveText(opened, _bytes('x' * 200000)), _throws(FileFailure.noSpace));
      expect(
        await _sh('cat $f; ls -A /small | sort; rm /small/fill $f'),
        'old\n${['fill', RemotePath.name(f)].join('\n')}',
      );
    });
  });

  group('transfers', () {
    final random = Random(7);
    Uint8List data(int size) => Uint8List.fromList(List.generate(size, (_) => random.nextInt(256)));
    Stream<Uint8List> Function(int) source(Uint8List d, {int chunk = 100000}) => (offset) async* {
      for (var i = offset; i < d.length; i += chunk) {
        yield Uint8List.sublistView(d, i, min(i + chunk, d.length));
      }
    };

    test('24 MiB up, copied and down again', () async {
      await asUser();
      final d = data(24 * 1024 * 1024 + 17);
      var last = 0;
      await ops.writeFile(target: '$base/big', open: source(d), size: d.length, onProgress: (n) => last = n);
      expect(last, d.length);
      expect(await _sh('sha256sum <$base/big'), startsWith(sha256.convert(d).toString()));
      await ops.copy(await scan(['$base/big']), '$base/copy');
      var got = 0;
      final hash = await sha256
          .bind(
            fs.read('$base/copy').map((c) {
              got += c.length;
              return c;
            }),
          )
          .first;
      expect((got, hash.toString()), (d.length, sha256.convert(d).toString()));
      expect(await names(), ['big', 'copy']);
    });

    test('nothing appears under the real name before it is complete', () async {
      await asUser();
      final d = data(400000);
      final cancel = CancelToken();
      List<String>? during;
      final upload = ops.writeFile(
        target: '$base/f',
        size: d.length,
        cancel: cancel,
        open: (offset) async* {
          yield Uint8List.sublistView(d, 0, 200000);
          await Future<void>.delayed(const Duration(milliseconds: 100));
          during = await names();
          cancel.cancel();
          yield Uint8List.sublistView(d, 200000);
        },
      );
      await expectLater(upload, _throws(FileFailure.cancelled));
      expect(during!.single, matches(r'^\.f\.[0-9a-f]{8}\.gatget\.tmp$'));
      expect(await names(), isEmpty);
      expect(temporary, isEmpty);
    });

    test('an existing file is only replaced on request, with its attributes', () async {
      await asRoot();
      final d = data(50000);
      await _sh('echo old >$base/f; chown other:team $base/f; chmod 640 $base/f; mkdir $base/d; ln -s f $base/l');
      await expectLater(ops.writeFile(target: '$base/f', open: source(d), size: d.length), _throws(FileFailure.exists));
      for (final target in ['d', 'l']) {
        await expectLater(
          ops.writeFile(target: '$base/$target', open: source(d), size: d.length, overwrite: true),
          _throws(FileFailure.exists),
        );
      }
      expect(await _sh('cat $base/f; ls -A $base'), 'old\nd\nf\nl');
      await ops.writeFile(target: '$base/f', open: source(d), size: d.length, overwrite: true);
      expect(await _sh('stat -c "%s %U:%G %a" $base/f; ls -A $base'), '50000 other:team 640\nd\nf\nl');
    });

    test('what is too large to be overwritten safely is refused before anything is sent', () async {
      await asUser();
      await _sh('cd $base; echo old >f; chown tester f; truncate -s 9M big; chown tester big');
      var asked = false;
      Stream<Uint8List> open(int _) {
        asked = true;
        return const Stream.empty();
      }

      await expectLater(
        ops.writeFile(target: '$base/f', open: open, size: 9 << 20, overwrite: true),
        _throws(FileFailure.unsafe),
      );
      await expectLater(
        ops.writeFile(target: '$base/big', open: open, size: 3, overwrite: true),
        _throws(FileFailure.unsafe),
      );
      expect(asked, isFalse);
      // Of unknown size: noticed at the end.
      final d = data(9 << 20);
      await expectLater(
        ops.writeFile(target: '$base/f', open: source(d), size: null, overwrite: true),
        _throws(FileFailure.unsafe),
      );
      expect(await _sh('cd $base; cat f; ls -A'), 'old\nbig\nf');
    });

    test('beyond 4 GiB: reading and going on with an upload', () async {
      await asUser();
      const gib = 1 << 30;
      final d = data(300000);
      await _sh('''
cd $base; truncate -s ${5 * gib} big; printf end >>big; chown tester big
install -d -o tester -g tester -m 700 .up.1.gatget.tmp; truncate -s ${5 * gib} .up.1.gatget.tmp/k.data
chown tester:tester .up.1.gatget.tmp/k.data; chmod 600 .up.1.gatget.tmp/k.data
''');
      final end = await fs.read('$base/big', offset: 5 * gib - 1).expand((c) => c).toList();
      expect(end, [0, ..._bytes('end')]);
      await ops.writeFile(
        target: '$base/up',
        size: 5 * gib + d.length,
        resume: HiddenFiles(path: '$base/.up.1.gatget.tmp', target: '$base/up', key: 'k', isDirectory: true, uid: 3000),
        open: (offset) => source(d)(offset - 5 * gib),
      );
      expect(
        await _sh('cd $base; stat -c %s up; tail -c ${d.length} up | sha256sum'),
        contains('${sha256.convert(d)}'),
      );
    });

    test('a broken connection leaves a hidden file, and the rest follows', () async {
      final d = data(6 * 1024 * 1024);
      final proxy = await ServerSocket.bind('127.0.0.1', 0);
      addTearDown(proxy.close);
      final sockets = <Socket>[];
      proxy.listen((a) async {
        final b = await Socket.connect('127.0.0.1', int.parse(_env['PORT_2222']!));
        sockets.addAll([a, b]);
        unawaited(a.cast<List<int>>().pipe(b).then((_) {}, onError: (Object _) {}));
        unawaited(b.cast<List<int>>().pipe(a).then((_) {}, onError: (Object _) {}));
      });
      await use(await _connect(port: proxy.port));
      HiddenFiles? part;
      final upload = ops.writeFile(
        target: '$base/f',
        size: d.length,
        onStarted: (h) => part = h,
        open: (offset) async* {
          yield Uint8List.sublistView(d, 0, 3 * 1024 * 1024);
          for (final s in sockets) {
            s.destroy();
          }
          yield Uint8List.sublistView(d, 3 * 1024 * 1024);
        },
      );
      await expectLater(upload, _throws(FileFailure.lost));
      expect(temporary, {part});
      expect(await names(), [RemotePath.name(part!.path)]);
      await expectLater(fs.list(base), _throws(FileFailure.lost));

      await asUser();
      int? from;
      await ops.writeFile(
        target: '$base/f',
        size: d.length,
        resume: part,
        open: (offset) {
          from = offset;
          return source(d)(offset);
        },
      );
      expect(from, inExclusiveRange(0, 3 * 1024 * 1024 + 1));
      expect(await _sh('sha256sum <$base/f; ls -A $base'), '${sha256.convert(d)}  -\nf');
    });

    test('a source shorter than announced is no success', () async {
      await asUser();
      await expectLater(
        ops.writeFile(target: '$base/f', open: source(data(1000)), size: 2000),
        _throws(FileFailure.incomplete),
      );
      expect(await names(), isEmpty);
    });

    test('no room and no right to write', () async {
      await asUser();
      final d = data(4 * 1024 * 1024);
      await expectLater(
        ops.writeFile(target: '/small/x', open: source(d), size: d.length),
        _throws(FileFailure.noSpace),
      );
      expect(await _sh('ls -A /small'), isEmpty);
      await expectLater(
        ops.writeFile(target: '/etc/x', open: source(d), size: d.length),
        _throws(FileFailure.permission),
      );
      await asRoot();
      await expectLater(
        ops.writeFile(target: '/readonly/x', open: source(d), size: d.length),
        _throws(FileFailure.readOnly),
      );
    });
  });

  // What another user of the server could try while root works in their
  // directory.
  group('hostile neighbours', () {
    test('owner and permissions never go to a swapped name', () async {
      await asRoot();
      final secret = '$base-secret';
      await _sh('''
echo rootsecret >$secret; chmod 600 $secret; echo hi >$base/note; chown tester:tester $base/note
cat >$base/a.pl <<'P'
my \$d=shift; my \$end=time+6; chdir \$d;
while(time<\$end){ opendir D,"."; for(readdir D){ if(/gatget.tmp\$/ && !-l \$_){ rename \$_,"stolen".rand; symlink "$secret",\$_; } } closedir D; }
P
setsid su tester -c "perl $base/a.pl $base" >/dev/null 2>&1 &
''');
      for (final end = DateTime.now().add(const Duration(seconds: 6)); DateTime.now().isBefore(end);) {
        try {
          await ops.saveText(await ops.openText('$base/note'), _bytes('new'), backup: false);
        } on RemoteFsException {
          // Being hindered is fine.
        }
      }
      expect(await _sh('stat -c "%U %a" $secret; cat $secret'), 'root 600\nrootsecret');
    });

    test('new content is not readable before it is private', () async {
      await asRoot();
      await _sh('''
echo secret0 >$base/f; chmod 600 $base/f; chown root:root $base/f; chmod 1777 $base
cat >$base/a.pl <<'P'
my \$d=shift; my \$end=time+6; chdir \$d;
while(time<\$end){ for(glob ".*gatget.tmp .*gatget.tmp/* .*.bak"){ next if -d \$_; if(open my \$h,"<",\$_){ select undef,undef,undef,0.3; my \$x=<\$h>; open O,">>","$base/leak"; print O "\$_\\n"; close O; } } }
P
setsid su other -c "perl $base/a.pl $base" >/dev/null 2>&1 &
''');
      for (final end = DateTime.now().add(const Duration(seconds: 6)); DateTime.now().isBefore(end);) {
        await ops.saveText(await ops.openText('$base/f'), _bytes('secret'), backup: false);
        await ops.writeFile(target: '$base/f', open: (_) => Stream.value(_bytes('up')), size: 2, overwrite: true);
      }
      expect(await names(), isNot(contains('leak')));
    });

    test('a directory swapped for a link after the question', () async {
      await asRoot();
      await _sh('cd $base; mkdir -p keep d/sub; echo k >keep/x; echo x >d/sub/x; chown -R tester d');
      final s = await scan(['$base/d'], deletion: true);
      await _sh('cd $base; mv d/sub old; ln -s ../keep d/sub');
      await expectLater(ops.delete(s), _throws(FileFailure.changed));
      expect(await names('$base/keep'), ['x']);
    });

    test('going on never writes through a link or into a foreign file', () async {
      await asRoot();
      final d = _bytes('B' * 50);
      await _sh('''
cd $base; echo victim >v; ln -s v .f.1.gatget.tmp; mkdir -m 700 .g.1.gatget.tmp
ln -s ../v .g.1.gatget.tmp/k.data
''');
      for (final n in ['f', 'g']) {
        await ops.writeFile(
          target: '$base/$n',
          size: 50,
          resume: HiddenFiles(
            path: '$base/.$n.1.gatget.tmp',
            target: '$base/$n',
            key: 'k',
            isDirectory: n != 'f',
            uid: 0,
          ),
          open: (o) => Stream.value(Uint8List.sublistView(d, o)),
        );
        expect(await _sh('cat $base/$n'), 'B' * 50);
      }
      expect(await _sh('cat $base/v; ls -A $base'), 'victim\nf\ng\nv');
    });

    test('a copy ends when its destination is swapped for a link', () async {
      await asRoot();
      final victim = '$base-victim';
      await _sh('mkdir -p $victim; mkdir -m 700 $victim/sub');
      await _sh(
        'cd $base; mkdir -p src/sub; echo a >src/a; echo evil >src/evil; chown -R tester src; chmod 777 src/sub',
      );
      final s = await scan(['$base/src']);
      var swapped = false;
      final hooked = _HookedFs(fs)
        ..after = (step, _) async {
          if (step != #rename || swapped) return;
          swapped = true;
          await _sh('cd $base; mv dst gone; ln -s $victim dst');
        };
      await expectLater(FileOperations(hooked).copy(s, '$base/dst'), _throws(FileFailure.changed));
      expect(swapped, isTrue);
      expect(await _sh('ls -A $victim; stat -c "%U %a" $victim/sub'), 'sub\nroot 700');
    });

    test('a copy does not read what took the place of a file', () async {
      await asRoot();
      await _sh(
        'cd $base; echo TOPSECRET-0123456789 >/root/secret; chmod 600 /root/secret; mkdir src; echo 1234567 >src/a',
      );
      await _sh('chown -R tester $base/src');
      final s = await scan(['$base/src']);
      await _sh('ln -sf /root/secret $base/src/a');
      await expectLater(ops.copy(s, '$base/dst'), _throws(FileFailure.changed));
      expect(await _sh('cat $base/dst/* 2>/dev/null || true'), isEmpty);
    });

    test('going on never uses what another user put in place of the hidden file', () async {
      final d = _bytes('A' * 200000);
      for (final kind in ['directory', 'file']) {
        await asRoot();
        HiddenFiles? part;
        final target = '$base/$kind';
        await expectLater(
          ops.writeFile(
            target: target,
            size: d.length,
            onStarted: (p) => part = p,
            open: (_) async* {
              yield Uint8List.sublistView(d, 0, 50000);
              await Future<void>.delayed(const Duration(milliseconds: 300));
              await fs.close();
              yield Uint8List.sublistView(d, 50000);
            },
          ),
          _throws(FileFailure.lost),
        );
        final p = part!.path;
        final fake = kind == 'file' ? 'printf XXXX >$p' : 'mkdir -m 700 $p; printf XXXX >$p/data';
        await _sh('mv $p $base/aside-$kind; su tester -c "$fake"');
        await asRoot();
        await ops.writeFile(
          target: target,
          size: d.length,
          resume: part,
          open: (o) => Stream.value(Uint8List.sublistView(d, o)),
        );
        expect(await _sh('head -c 4 $target; stat -c " %U %s" $target'), 'AAAA root 200000');
      }
    });

    test('a file swapped for a link to a secret is not kept as a former version', () async {
      await asRoot();
      await _sh('echo TOPSECRET >$base-s; chmod 600 $base-s; echo mine >$base/note; chown tester $base/note');
      for (final force in [false, true]) {
        final opened = await ops.openText('$base/note');
        var reads = 0;
        final hooked = _HookedFs(fs);
        hooked
          ..before = (step, path) async {
            if (step == #read && path == '$base/note' && ++reads == 1) {
              await _sh('cd $base; mv note aside; ln -s $base-s note');
            }
          }
          ..after = (step, path) async {
            if (step == #read && path == '$base/note' && reads == 1) await _sh('cd $base; rm note; mv aside note');
          };
        final o = FileOperations(hooked);
        final attempt = force
            ? o.saveText(opened, _bytes('up'), force: true)
            : o.writeFile(target: '$base/note', open: (_) => Stream.value(_bytes('up')), size: 2, overwrite: true);
        await expectLater(attempt, _throws(FileFailure.changed));
        expect(reads, 1);
        await _sh('cd $base; if [ -e aside ]; then rm note; mv aside note; fi');
        expect(await names(), ['note']);
        expect(await _sh('cat $base/note'), 'mine');
      }
    });

    test('a forged directory leads nowhere', () async {
      await asRoot();
      await _sh('echo TOPSECRET >$base-s; chmod 600 $base-s; echo mine >$base/note; chown tester $base/note');
      var swapped = false;
      final hooked = _HookedFs(fs)
        ..before = (step, path) async {
          if (step != #openForWriting || path != '$base/note' || swapped) return;
          swapped = true;
          await _sh('''
su tester -c 'cd $base; t=\$(ls -d .note.*.gatget.tmp); mv \$t aside; mkdir -m 700 \$t; printf %064d 0 >note
printf %065d 0 >\$t/ready; ln -s $base-s \$t/former; ln -s $base-s \$t/data'
''');
        };
      await expectLater(
        FileOperations(hooked)
            .writeFile(target: '$base/note', open: (_) => Stream.value(_bytes('up')), size: 2, overwrite: true),
        throwsA(isA<RemoteFsException>()),
      );
      expect(swapped, isTrue);
      expect(await _sh('cat $base/note; grep -r TOPSECRET $base --exclude-dir=aside || true'), '0' * 64);
      expect(await _sh('cat $base-s'), 'TOPSECRET');
    });

    test('names learned from a swapped directory do not help either', () async {
      await asRoot();
      final victim = '$base-victim';
      await _sh('''
mkdir -m 755 $victim; echo SYSTEM >$victim/environment; cd $base; mkdir d; echo mine >d/environment; chown -R tester d
''');
      for (final upload in [true, false]) {
        var swapped = false;
        final hooked = _HookedFs(fs);
        hooked
          ..before = (step, path) async {
            if (step == #create && !swapped) {
              await _sh(
                'su tester -c "cd $base/d; mv ${RemotePath.parent(path)} aside; mkdir -m 777 ${RemotePath.parent(path)}"',
              );
            }
          }
          ..after = (step, path) async {
            if (step == #create && !swapped) {
              swapped = true;
              final name = path.substring(0, path.length - '.data'.length);
              await _sh('su tester -c "cd $base/d; echo SYSTEM >$name.ready; echo EVIL!! >$name.former"');
            }
            if (step == #read && path.endsWith('.former')) await _sh('cd $base; mv d gone; ln -s $victim d');
          };
        final o = FileOperations(hooked);
        final attempt = upload
            ? o.writeFile(
                target: '$base/d/environment',
                open: (_) => Stream.value(_bytes('up')),
                size: 2,
                overwrite: true,
              )
            : o.saveText(await ops.openText('$base/d/environment'), _bytes('up'));
        await expectLater(attempt, _throws(FileFailure.changed));
        expect(swapped, isTrue);
        expect(await _sh('cat $victim/environment $base/d/environment'), 'SYSTEM\nmine');
        await _sh('mv $base/d/aside $base/aside-$upload');
      }
    });

    test('nor names learned while going on with an upload', () async {
      await asRoot();
      final victim = '$base-victim';
      await _sh('''
mkdir -m 755 $victim; echo SYSTEM >$victim/environment; cd $base; mkdir d; echo mine >d/environment; chown tester d
''');
      final first = await _connect(root: true);
      final cut = _HookedFs(await first.open())
        ..before = (step, path) async {
          if (step == #rename && path.endsWith('.data')) await first.close();
        };
      HiddenFiles? part;
      Future<void> upload(RemoteFs fs) => FileOperations(fs).writeFile(
        target: '$base/d/environment',
        open: (offset) => Stream.value(Uint8List.sublistView(_bytes('up'), offset)),
        size: 2,
        overwrite: true,
        resume: part,
        onStarted: (h) => part = h,
      );
      await expectLater(upload(cut), _throws(FileFailure.lost));
      expect(part!.hasBegun, isTrue);
      var swapped = false;
      final hooked = _HookedFs(fs);
      hooked
        ..before = (step, path) async {
          if (step == #create) {
            await _sh('su tester -c "cd $base/d; mv ${part!.path} aside; mkdir -m 777 ${part!.path}"');
          }
        }
        ..after = (step, path) async {
          if (step == #create) {
            swapped = true;
            await _sh('su tester -c "echo SYSTEM >${part!.ready}"; rm $path; su tester -c "echo EVIL!! >$path"');
          }
          if (step == #read && path.endsWith('.former')) await _sh('cd $base; mv d gone; ln -s $victim d');
        };
      await expectLater(upload(hooked), _throws(FileFailure.changed));
      expect(swapped, isTrue);
      expect(await _sh('cat $victim/environment $base/d/environment'), 'SYSTEM\nmine');
    });

    test('content never goes through a directory that is not private', () async {
      await asRoot();
      await _sh('''
echo TOPSECRET >$base/f; chmod 600 $base/f
cat >$base/a.pl <<'P'
my \$d=shift; my \$end=time+8; chdir \$d; my (%h, %o); my \$i=0;
while(time<\$end){
  opendir D,"."; my @n=grep {/gatget.*tmp\$/} readdir D; closedir D;
  for my \$t (@n){
    my @s=lstat \$t or next;
    if(-d _ && \$s[4]==0){ rename \$t,"st".\$i; mkdir \$t,(\$i++ % 2 ? 0755 : 0700); }
    if(-d \$t){ opendir E,\$t or next; for my \$n (grep {!/^\\./} readdir E){ my \$p="\$t/\$n"; \$h{\$p}=\$_ if !\$h{\$p} && open(\$_,"<",\$p); undef \$_ } closedir E; }
    elsif(!\$h{\$t} && open(my \$f,"<",\$t)){ \$h{\$t}=\$f }
  }
  for(keys %h){ my \$f=\$h{\$_}; seek \$f,0,0; my \$x=<\$f>; if(defined \$x && length \$x){ open O,">>","leak"; print O "\$_ \$x\\n"; close O; delete \$h{\$_}; } }
}
P
setsid su tester -c "perl $base/a.pl $base" >/dev/null 2>&1 &
''');
      var hindered = 0;
      for (final end = DateTime.now().add(const Duration(seconds: 8)); DateTime.now().isBefore(end);) {
        try {
          await ops.saveText(await ops.openText('$base/f'), _bytes('TOPSECRET ${Random().nextInt(9)}'));
        } on RemoteFsException {
          hindered++;
        }
      }
      expect(hindered, greaterThan(5));
      expect(await names(), isNot(contains('leak')));
    });

    test('a copied directory swapped for a link: owner and permissions stay where they are', () async {
      await asRoot();
      final victim = '$base-victim';
      await _sh('mkdir -m 711 $victim; cd $base; mkdir src; echo a >src/a; chown -R tester src');
      final s = await scan(['$base/src']);
      var swapped = false;
      final hooked = _HookedFs(fs)
        ..before = (step, path) async {
          if (step != #openForAttributes || path != '$base/dst') return;
          swapped = true;
          await _sh('cd $base; mv dst gone; ln -s $victim dst');
        };
      await expectLater(FileOperations(hooked).copy(s, '$base/dst', keepAccess: true), _throws(FileFailure.attributes));
      expect(swapped, isTrue);
      expect(await _sh('stat -c "%U %a" $victim $base/gone'), 'root 711\nroot 1700');
    });

    test('changing permissions does not reach a file that took the name', () async {
      await asRoot();
      await _sh('echo s >$base-s; chmod 600 $base-s; echo x >$base/f; chown tester $base/f');
      final file = await fs.stat('$base/f');
      final hooked = _HookedFs(fs)
        ..before = (step, _) async {
          if (step == #openForAttributes) await _sh('ln -sf $base-s $base/f');
        };
      await expectLater(FileOperations(hooked).changeMode(file, 0x1b6), _throws(FileFailure.changed));
      expect(await _sh('stat -c %a $base-s'), '600');
    });

    test('nor does changing the owner, also if owner and permissions are the same', () async {
      await asRoot();
      await _sh('''
echo s >$base-s; echo x >$base/f; chown root:root $base/f; chmod 644 $base/f $base-s
mkdir $base/d $base-d; echo y >$base-d/y; chmod 755 $base/d $base-d; touch -d 2020-01-01 $base/f $base/d
''');
      final file = await fs.stat('$base/f'), directory = await fs.stat('$base/d');
      final hooked = _HookedFs(fs)
        ..before = (step, path) async {
          if (step == #openForAttributes && path == '$base/f') await _sh('ln -sf $base-s $base/f');
          if (step == #openForAttributes && path == '$base/d') {
            await _sh('[ -L $base/d ] || { rmdir $base/d; ln -s $base-d $base/d; }');
          }
        };
      final slow = FileOperations(hooked);
      await expectLater(slow.changeOwner(file, 3000, 3000), _throws(FileFailure.changed));
      await expectLater(slow.changeOwner(directory, 3000, 3000), _throws(FileFailure.changed));
      await _sh('rm $base/d; mkdir -m 755 $base/d; touch -d 2020-01-01 $base/d');
      await expectLater(slow.changeMode(directory, 0x1ff), _throws(FileFailure.changed));
      expect(await _sh('stat -c "%U %a" $base-s $base-d'), 'root 644\nroot 755');

      await _sh('rm -r $base/f $base/d; echo x >$base/f; mkdir $base/d; chmod 4755 $base/f');
      await ops.changeOwner(await fs.stat('$base/f'), 3000, 2000);
      await ops.changeOwner(await fs.stat('$base/d'), 3000, 3000);
      await ops.changeMode(await fs.stat('$base/d'), 0x1c0);
      expect(await _sh('stat -c "%U:%G %a" $base/f $base/d'), 'tester:team 755\ntester:tester 700');
    });

    test('what cannot be opened gets permissions only where nobody could exchange it', () async {
      await asRoot();
      final safe = '/srv/t${Random().nextInt(1 << 30)}';
      addTearDown(() => _sh('rm -rf $safe'));
      await _sh('mkdir -m 755 $safe; echo s >$base-s; chmod 600 $base-s; mkfifo -m 600 $safe/p $base/p $base/q');
      await _sh('chown tester $base/q');
      await ops.changeMode(await fs.stat('$safe/p'), 0x1b6);
      expect(await _sh('stat -c %a $safe/p'), '666');
      for (final p in ['$base/p', '$base/q']) {
        await expectLater(ops.changeMode(await fs.stat(p), 0x1b6), _throws(FileFailure.unsupported));
      }

      // Nor where root's session starts in a directory of theirs.
      final there = FileOperations(_HookedFs(fs)..start = base);
      await expectLater(there.changeMode(await fs.stat('$base/q'), 0x1b6), _throws(FileFailure.unsupported));

      // A directory that is a socket when it is opened, and then a link.
      await _sh('mkdir $base/d; chown tester $base/d');
      final directory = await fs.stat('$base/d');
      final hooked = _HookedFs(fs)
        ..before = (step, path) async {
          if (step != #openForAttributes) return;
          await _sh(
            'rmdir $base/d; perl -MIO::Socket::UNIX -e '
            '"IO::Socket::UNIX->new(Local=>shift,Listen=>1) or die" $base/d',
          );
        };
      await expectLater(FileOperations(hooked).changeMode(directory, 0x1ed), throwsA(isA<RemoteFsException>()));
      await _sh('rm $base/d; ln -s $base-s $base/d');
      await expectLater(ops.changeMode(directory, 0x1ed), _throws(FileFailure.unsupported));
      expect(await _sh('stat -c %a $base-s; stat -c %a $base/p $base/q'), '600\n600\n600');

      // One's own without the right to read it.
      await asUser();
      await _sh('su tester -c "echo x >$base/mine; chmod 200 $base/mine"');
      await ops.changeMode(await fs.stat('$base/mine'), 0x180);
      expect(await _sh('stat -c %a $base/mine'), '600');
    });

    test('what a system depends on is known through links and by what it holds', () async {
      await asRoot();
      await _sh('ln -s /etc $base/e; mkdir -p $base/home/.ssh $base/plain');
      final seen = await ops.concernsOf([
        ...['$base/e/passwd', '$base/home', '$base/plain', '/etc', '/root/../etc/shadow', '$base/new'],
      ]);
      expect([for (final c in seen) c.critical], [true, true, false, true, true, false]);
      expect(seen.first.real, '/etc/passwd');
    });

    test('a private directory is private while it is copied', () async {
      await asRoot();
      await _sh(
        r'mkdir -m 750 $base/p; echo key >$base/p/a; echo key >$base/p/b; chmod 644 $base/p/*'.replaceAll(
          r'$base',
          base,
        ),
      );
      final during = <String>{};
      final s = await scan(['$base/p']);
      final cancel = CancelToken();
      final hooked = _HookedFs(fs)
        ..after = (step, path) async {
          if (step == #makeDirectory) during.add(await _sh('stat -c "%U %a" $path'));
        };
      await expectLater(
        FileOperations(hooked).copy(s, '$base/c', cancel: cancel, onProgress: (n) => n > 4 ? cancel.cancel() : null),
        _throws(FileFailure.cancelled),
      );
      expect(during, {'root 1700'});
      expect(await names(), ['p']);
      await ops.copy(s, '$base/c2', keepAccess: true);
      expect(await _sh('stat -c %a $base/c2 $base/c2/a'), '750\n644');
    });
  });

  test('a choice with something inside of another choice', () async {
    await asUser();
    await _sh('cd $base; mkdir log; echo x >log/log.txt; echo y >log/other; chown -R tester log');
    final s = await scan(['$base/log/log.txt', '$base/log', '$base/log'], deletion: true);
    expect((s.files, s.directories), (2, 1));
    await ops.delete(s);
    expect(await names(), isEmpty);
  });

  // What SFTP neither shows nor copies. The server is asked by other means.
  group('access lists and attributes', () {
    /// Everything about [name] but its content and times.
    Future<String> all(String name) =>
        _sh('cd $base; stat -c "%i %u:%g %a %h" $name; getfacl -np $name; getfattr -d -m - -e hex $name; getcap $name');
    const secret =
        'cd \$b; printf "old secret\\n" >f; chown other:team f; chmod 644 f; '
        'setfacl -m u:tester:rw,u:1:---,g::---,m::rw f; setfattr -n user.origin -v "a b" f; '
        'setfattr -n user.empty f; ln f hard';
    Future<bool> readable(String name) async =>
        await _sh(
          'cd $base; setpriv --reuid 1 --regid 1 --clear-groups cat "$name" >/dev/null 2>&1 && echo yes || echo no',
        ) ==
        'yes';
    Future<void> prepare() => _sh('b=$base; chmod 777 $base; $secret');

    for (final (who, root) in [('root', true), ('a user on the list', false)]) {
      test('saving as $who keeps all of them', () async {
        root ? await asRoot() : await asUser();
        await prepare();
        final before = await all('f');
        expect(before, allOf(contains('user:1:---'), contains('user.origin=0x612062'), contains('user:3000:rw-')));
        expect(await readable('f'), isFalse);
        await ops.saveText(await ops.openText('$base/f'), _bytes('new secret, and longer\n'));
        await ops.saveText(await ops.openText('$base/f'), _bytes('new\n'));
        expect(await all('f'), before);
        expect(await _sh('cat $base/hard'), 'new');
        // Nothing the app made is open to those the list keeps out.
        for (final n in await names()) {
          expect(await readable(n), isFalse, reason: n);
        }
        expect(await ops.versions('$base/f'), hasLength(2));
        for (final v in await ops.versions('$base/f')) {
          expect(await _sh('stat -c %a "${v.path}"; getfacl -cnp "${v.path}"'), startsWith('600'));
        }
      });

      test('overwriting as $who by an upload and by a copy keeps all of them', () async {
        root ? await asRoot() : await asUser();
        await prepare();
        await _sh('echo source >$base/s; chmod 644 $base/s');
        final before = await all('f');
        final d = _bytes('uploaded' * 9000);
        await ops.writeFile(target: '$base/f', open: (_) => Stream.value(d), size: d.length, overwrite: true);
        expect(await all('f'), before);
        expect(await _sh('sha256sum <$base/f'), startsWith('${sha256.convert(d)}'));
        await ops.copy(await scan(['$base/s']), '$base/f', overwrite: true);
        expect(await all('f'), before);
        expect(await _sh('cat $base/f'), 'source');
        expect(await names(), ['f', 'hard', 's']);
      });
    }

    test('copies are private unless the user wants it otherwise', () async {
      await asRoot();
      await prepare();
      await _sh('cd $base; mkdir d; mv f d/f; chmod 755 d; setfacl -m u:1:--- d; mkdir d/open; echo x >d/open/x');
      final s = await scan(['$base/d']);
      await ops.copy(s, '$base/copy');
      expect(
        await _sh('cd $base/copy; stat -c "%n %U %a" . f open open/x'),
        '. root 700\nf other 600\nopen root 700\nopen/x root 600',
      );
      await ops.copy(s, '$base/same', keepAccess: true);
      expect(
        await _sh('cd $base/same; stat -c "%n %U %a" . f open open/x'),
        '. root 755\nf other 664\nopen root 755\nopen/x root 644',
      );
    });

    test('a directory that hands on its access list opens neither copies nor versions', () async {
      await asRoot();
      await _sh(
        'cd $base; setfacl -m d:u:1:rwx,u:1:rwx .; umask 077; echo secret >f; setfacl -b f; chmod 600 f; echo s >s; setfacl -b s; chmod 640 s',
      );
      expect(await readable('f'), isFalse);
      await ops.saveText(await ops.openText('$base/f'), _bytes('new\n'));
      await ops.copy(await scan(['$base/s']), '$base/copy');
      expect(await names(), hasLength(4));
      for (final n in await names()) {
        expect(await readable(n), isFalse, reason: n);
      }
      // What is really new gets what the directory hands on.
      final d = _bytes('new file');
      await ops.writeFile(target: '$base/up', open: (_) => Stream.value(d), size: d.length);
      expect(await _sh('getfacl -cnp $base/up'), contains('user:1:rwx'));
    });

    test('moving and renaming keep all of them and replace nothing', () async {
      await asRoot();
      await prepare();
      await _sh('mkdir $base/d; echo there >$base/there');
      final before = await all('f');
      await ops.move('$base/f', '$base/d/g');
      expect((await all('d/g')).replaceAll('d/g', 'f'), before);
      await expectLater(ops.move('$base/d/g', '$base/there'), _throws(FileFailure.exists));
      expect(await _sh('cat $base/there'), 'there');
    });

    test('a deleted file comes back only for its owner', () async {
      await asRoot();
      await prepare();
      final opened = await ops.openText('$base/f');
      await _sh('rm $base/f');
      await ops.saveText(opened, _bytes('back\n'), force: true);
      expect(await _sh('cat $base/f; stat -c "%U %a" $base/f'), 'back\nother 600');
    });

    test('special permissions stay, capabilities go: never more rights than before', () async {
      await asUser();
      await _sh('cd $base; printf "#!/bin/sh\n" >p; chown tester:team p; chmod 6750 p; setfacl -m u:1:r p');
      final before = await all('p');
      await ops.saveText(await ops.openText('$base/p'), _bytes('#!/bin/sh\ntrue\n'));
      expect(await all('p'), before);
      await _sh('cd $base; echo x >c; chown tester c; setcap cap_net_raw+ep c');
      await ops.saveText(await ops.openText('$base/c'), _bytes('y\n'));
      expect(await _sh('getcap $base/c'), isEmpty, reason: 'the system itself takes them away');
    });

    test('a program that is running is not touched', () async {
      await asRoot();
      await _sh('cp /bin/sleep $base/p; setsid $base/p 20 >/dev/null 2>&1 & sleep 0.3');
      final sum = await _sh('sha256sum <$base/p');
      final d = _bytes('x' * 100);
      await expectLater(
        ops.writeFile(target: '$base/p', open: (_) => Stream.value(d), size: d.length, overwrite: true),
        _throws(FileFailure.failed),
      );
      expect(await _sh('sha256sum <$base/p; ls -A $base'), '$sum\np');
    });
  });

  group('breaking off while a file is overwritten', () {
    /// Runs [action], and cuts the connection right before the [n]th step
    /// that changes something. Returns whether it came that far.
    Future<bool> cutAt(int n, Future<void> Function(FileOperations ops) action) async {
      var steps = 0;
      final connection = await _connect(root: true);
      addTearDown(connection.close);
      final hooked = _HookedFs(await connection.open())
        ..before = (step, _) async {
          if (step != #stat && ++steps == n) await connection.close();
        };
      try {
        await action(
          FileOperations(hooked, onHidden: (h, {required exists}) => exists ? temporary.add(h) : temporary.remove(h)),
        );
        return false;
      } on RemoteFsException catch (e) {
        expect(e.kind, FileFailure.lost);
        return true;
      }
    }

    for (final undo in [false, true]) {
      test('at every step: ${undo ? 'undone' : 'finished'} later, with its access list', () async {
        await asRoot();
        final old = 'old line\n' * 20000;
        final fresh = 'a new line\n' * 12000;
        var torn = 0;
        for (var n = 1; ; n++) {
          await _sh(
            'cd $base; rm -f f .f.*; head -c ${old.length} /dev/zero >f; chmod 640 f; setfacl -m u:1:---,u:3001:r f',
          );
          await fs.openForWriting('$base/f').then((w) async {
            await w.add(_bytes(old));
            await w.close();
          });
          final list = await _sh('getfacl -np $base/f; stat -c %i $base/f');
          final opened = await ops.openText('$base/f');
          temporary.clear();
          if (!await cutAt(n, (o) => o.saveText(opened, _bytes(fresh)))) break;
          // Another connection, as after the app was started again.
          final left = await _content(fs, '$base/f');
          if (left != old && left != fresh) torn++;
          for (final h in temporary.toList()) {
            await ops.discard(h, undo: undo);
          }
          final now = await _content(fs, '$base/f');
          expect(now == old || now == fresh, isTrue, reason: 'step $n');
          if (undo) expect(now == old || await ops.versions('$base/f').then((v) => v.isNotEmpty), isTrue);
          if (left != old && left != fresh) expect(now, undo ? old : fresh, reason: 'step $n');
          expect(await _sh('getfacl -np $base/f; stat -c %i $base/f'), list);
          expect((await names()).where((f) => f.endsWith('.tmp')), isEmpty, reason: 'step $n');
          for (final v in await ops.versions('$base/f')) {
            expect(await _content(fs, v.path), old);
          }
        }
        expect(torn, greaterThan(2), reason: 'the test really hit half-written files');
      });
    }

    test('an upload goes on, whatever step it broke off at', () async {
      await asRoot();
      final d = _bytes('uploaded line\n' * 15000);
      for (var n = 1; ; n++) {
        await _sh('cd $base; rm -rf f .f.*; seq 40000 >f; setfacl -m u:1:--- f');
        final list = await _sh('getfacl -np $base/f; stat -c %i $base/f');
        HiddenFiles? part;
        RemoteFile? written;
        Future<void> upload(FileOperations o, [HiddenFiles? resume]) => o.writeFile(
          target: '$base/f',
          open: (offset) => Stream.value(Uint8List.sublistView(d, offset)),
          size: d.length,
          overwrite: true,
          resume: resume,
          onStarted: (p) => part = p,
          onFinishing: (w) => written = w,
        );
        if (!await cutAt(n, upload)) break;
        if (part != null && !await ops.isGone(part!)) {
          await upload(ops, part);
        } else if (part == null) {
          continue;
        } else {
          expect(FileOperations.isSame(await fs.stat('$base/f'), written!), isTrue);
          await ops.discard(part!);
        }
        expect(await _content(fs, '$base/f'), utf8.decode(d), reason: 'step $n');
        expect(await _sh('getfacl -np $base/f; stat -c %i $base/f'), list);
        expect(await names(), ['f'], reason: 'step $n');
      }
    });

    test('what someone else changed since is theirs', () async {
      await asRoot();
      await _sh('''
cd $base; mkdir -m 700 .f.1.gatget.tmp; umask 077; cd .f.1.gatget.tmp
printf 'new new new' >k.ready; printf 'old old old' >k.former; printf 'new new new, and more' >../f
''');
      await ops.discard(
        HiddenFiles(
          path: '$base/.f.1.gatget.tmp',
          target: '$base/f',
          key: 'k',
          isDirectory: true,
          uid: 0,
          directory: base,
          was: await fs.stat('$base/f'),
        ),
      );
      expect(await _content(fs, '$base/f'), 'new new new, and more');
      expect(await _content(fs, (await ops.versions('$base/f')).single.path), 'old old old');
      expect((await names()).where((n) => n.endsWith('.tmp')), isEmpty);
    });

    test('a prepared directory of another user is not trusted', () async {
      await asRoot();
      await _sh('''
cd $base; printf 'new old old' >f; mkdir -m 700 .f.1.gatget.tmp; umask 077
printf 'new evil !!' >.f.1.gatget.tmp/ready; printf 'old old old' >.f.1.gatget.tmp/former; chown -R tester .f.1.gatget.tmp
''');
      await ops.discard(
        HiddenFiles(
          path: '$base/.f.1.gatget.tmp',
          target: '$base/f',
          key: 'k',
          isDirectory: true,
          uid: 0,
          directory: base,
          was: await fs.stat('$base/f'),
        ),
      );
      expect(await _content(fs, '$base/f'), 'new old old');
    });

    test('undoing breaks off as well, and is still undone', () async {
      await asRoot();
      final old = 'old line\n' * 20000;
      final fresh = 'a new line\n' * 12000;
      for (final atOnce in [true, false]) {
        await _sh('cd $base; rm -f f .f.*.bak');
        await fs.create('$base/f').then((w) async {
          await w.add(_bytes(old));
          await w.close();
        });
        temporary.clear();
        final connection = await _connect(root: true);
        final hooked = _HookedFs(await connection.open());
        var n = 0;
        hooked.before = (step, path) async {
          if (step != #write || path != '$base/f') return;
          n++;
          if (n == 4 && !atOnce) await connection.close();
          if (n == 4) throw RemoteFsException(FileFailure.noSpace, path);
          if (n == 6) await connection.close();
        };
        final o = FileOperations(
          hooked,
          onHidden: (h, {required exists}) => exists ? temporary.add(h) : temporary.remove(h),
        );
        await expectLater(o.saveText(await ops.openText('$base/f'), _bytes(fresh)), throwsA(isA<RemoteFsException>()));
        if (!atOnce) {
          // The user gives up, and the undoing breaks off three pieces later.
          final second = await _connect(root: true);
          var pieces = 0;
          final again = _HookedFs(await second.open())
            ..before = (step, path) async {
              if (step == #write && ++pieces == 3) await second.close();
            };
          await FileOperations(again).discard(temporary.single, undo: true);
        }
        final torn = await _content(fs, '$base/f');
        expect(torn == old || torn == fresh, isFalse);
        // As it is kept on the phone.
        final h = temporary.single;
        await ops.discard(HiddenFiles.fromJson(h.path, jsonDecode(jsonEncode(h)) as Map<String, Object?>));
        expect(await _content(fs, '$base/f') == old, isTrue);
        expect(await names(), ['f']);
      }
    });

    test('an error that only shows on closing: the old content comes back', () async {
      await asRoot();
      final old = 'old line\n' * 20000;
      for (final again in [false, true]) {
        await _sh('cd $base; rm -f f .f.*.bak');
        await fs.create('$base/f').then((w) async {
          await w.add(_bytes(old));
          await w.close();
        });
        temporary.clear();
        var closed = 0;
        final hooked = _HookedFs(fs)
          ..before = (step, path) async {
            // Part of it never reached the disk, neither at once nor when it was undone.
            if (step != #close || path != '$base/f' || ++closed > (again ? 2 : 1)) return;
            await _sh('truncate -s 5000 $base/f');
            throw RemoteFsException(FileFailure.failed, path);
          };
        final o = FileOperations(
          hooked,
          onHidden: (h, {required exists}) => exists ? temporary.add(h) : temporary.remove(h),
        );
        await expectLater(
          o.saveText(await ops.openText('$base/f'), _bytes('new\n' * 20000)),
          _throws(FileFailure.failed),
        );
        final contents = [
          await _content(fs, '$base/f'),
          for (final v in await ops.versions('$base/f')) await _content(fs, v.path),
        ];
        expect(contents.contains(old), isTrue, reason: 'again: $again');
      }
    });

    test('what is added meanwhile is not cut off', () async {
      await asRoot();
      await _sh('seq 1000 >$base/log');
      final hooked = _HookedFs(fs)
        ..after = (step, path) async {
          if (step == #write && path == '$base/log') await _sh('grep -q ADDED $base/log || echo ADDED >>$base/log');
        };
      await expectLater(
        FileOperations(hooked).saveText(await ops.openText('$base/log'), _bytes('short\n')),
        _throws(FileFailure.changed),
      );
      expect(await _sh('cmp $base/log <(seq 1000; echo ADDED) && ls -A $base'), 'log');
    });

    test('special permissions come back with the rest', () async {
      await asUser();
      await _sh('seq 40000 >$base/f; chown tester:tester $base/f; chmod 6755 $base/f');
      final connection = await _connect();
      var n = 0;
      final hooked = _HookedFs(await connection.open())
        ..before = (step, path) async {
          if (step == #write && path == '$base/f' && ++n == 3) await connection.close();
        };
      final o = FileOperations(
        hooked,
        onHidden: (h, {required exists}) => exists ? temporary.add(h) : temporary.remove(h),
      );
      await expectLater(o.saveText(await ops.openText('$base/f'), _bytes('x' * 100000)), _throws(FileFailure.lost));
      expect(await _sh('stat -c %a $base/f'), '755');
      await ops.discard(temporary.single);
      expect(await _sh('stat -c "%a %s" $base/f'), '6755 100000');
    });

    test('switches of the kernel', () async {
      await asRoot();
      final p = '/proc/${await _sh(r'setsid sleep 60 >/dev/null 2>&1 & echo $!')}/oom_score_adj';
      final opened = await ops.openText(p);
      await expectLater(ops.saveText(opened, _bytes('5\n')), throwsA(isA<RemoteFsException>()));
      await ops.saveText(opened, _bytes('5\n'), backup: false);
      expect(await _sh('cat $p'), '5');
    });

    test('no room while writing: the old content comes back', () async {
      await asUser();
      final f = '/small/${RemotePath.name(base)}';
      await _sh('printf "old text" >$f; chown tester $f; setfacl -m u:1:--- $f');
      final hooked = _HookedFs(fs)
        ..before = (step, path) async {
          // Right before the file itself is written, the disk fills up.
          if (step == #write && path == f) await _sh('dd if=/dev/zero of=/small/fill bs=4k 2>/dev/null || true');
        };
      await expectLater(
        FileOperations(hooked).saveText(await ops.openText(f), _bytes('n' * 300000)),
        _throws(FileFailure.noSpace),
      );
      expect(
        await _sh('cat $f; echo; getfacl -cnp $f | grep user:1; ls -A /small | sort; rm /small/fill $f'),
        'old text\nuser:1:---\nfill\n${RemotePath.name(f)}',
      );
    });
  });

  group('trees', () {
    test('copies everything with its attributes and links', () async {
      await asRoot();
      await _sh('''
cd $base; mkdir -p src/sub/deep src/empty; echo a >src/a; echo b >src/sub/b; ln -s ../a src/sub/l; ln -s /etc src/abs; mkfifo src/pipe
chown -R other:team src; chmod 700 src/sub; chmod 4755 src/a; chmod 555 src/sub/deep; touch -d '2024-01-02 03:04:05' src/sub/b src/sub
''');
      final s = await scan(['$base/src']);
      expect((s.files, s.directories, s.bytes), (5, 4, 4));
      expect(await ops.copy(s, '$base/dst', keepAccess: true), 1);
      // SFTP cannot give a link an owner.
      const show = r'find . -type l -printf "%P %l\n" -o ! -type p -printf "%P %y %U:%G %m\n" | sort';
      expect(await _sh('cd $base/dst; $show'), await _sh('cd $base/src; $show'));
      expect(await _sh('stat -c %y $base/dst/sub/b $base/dst/sub'), contains('2024-01-02 03:04:05'));
      expect(await _sh('ls /etc | wc -l'), isNot('0'));
    });

    test('a copy by another user loses the special permission bits', () async {
      await asUser();
      await _sh('echo a >$base/s; chmod 4755 $base/s');
      await ops.copy(await scan(['$base/s']), '$base/c', keepAccess: true);
      expect(await _sh('stat -c "%U %a" $base/c'), 'tester 755');
    });

    test('deletes a tree without following its links', () async {
      await asRoot();
      await _sh(
        'cd $base; mkdir -p keep d/e; echo k >keep/k; echo x >d/e/x; ln -s ../keep d/l; ln -s $base/keep/k d/f; mkfifo d/p',
      );
      final s = await scan(['$base/d'], deletion: true);
      expect((s.files, s.directories), (4, 2));
      await ops.delete(s);
      expect(await _sh('cd $base; find . | sort; cat keep/k'), '.\n./keep\n./keep/k\nk');
    });

    test('deletes a link to a directory, not the directory', () async {
      await asRoot();
      await _sh('cd $base; mkdir keep; echo k >keep/k; ln -s keep l');
      await ops.delete(await scan(['$base/l'], deletion: true));
      expect(await names(), ['keep']);
      expect(await names('$base/keep'), ['k']);
    });

    test('what was added after the question stays', () async {
      await asRoot();
      await _sh('cd $base; mkdir d; echo 1 >d/1');
      final s = await scan(['$base/d'], deletion: true);
      await _sh('echo 2 >$base/d/2');
      await expectLater(ops.delete(s), _throws(FileFailure.failed));
      expect(await names('$base/d'), ['2']);
    });

    test('mounted file systems and the system itself are off limits', () async {
      await asRoot();
      await expectLater(scan(['/readonly'], deletion: true), _throws(FileFailure.mountPoint));
      for (final p in ['/', '/etc', '/usr/bin', '/bin', '/var/lib', '/proc/1', '/dev/null', '/sys/kernel']) {
        await expectLater(scan([p], deletion: true), _throws(FileFailure.protected), reason: p);
      }
      await _sh('ln -s / $base/root');
      await expectLater(scan(['$base/root/etc'], deletion: true), _throws(FileFailure.protected));
      await expectLater(ops.move('/etc', '$base/etc'), _throws(FileFailure.protected));
    });
  });

  test('permissions: nine bits change, special ones stay, links are refused', () async {
    await asUser();
    await _sh('cd $base; echo a >a; chown tester a; chmod 4755 a; ln -s a l');
    await ops.changeMode(await fs.stat('$base/a'), 0x180);
    expect(await _sh('stat -c %a $base/a'), '4600');
    await expectLater(
      ops.changeMode(await fs.stat('$base/l', followLinks: false), 0x1ff),
      _throws(FileFailure.unsupported),
    );
  });

  test('searches below a directory', () async {
    await asUser();
    await _sh(
      'cd $base; mkdir -p a/b .h; touch a/Conf1 a/b/my.conf .h/conf x; ln -s . loop; chmod 000 a/b/../../x; install -d -m 700 locked',
    );
    expect([await for (final f in ops.search(base, 'conf')) f.path], ['$base/a/Conf1', '$base/a/b/my.conf']);
    expect([await for (final f in ops.search(base, 'conf', hidden: true)) f.name]..sort(), [
      'Conf1',
      'conf',
      'my.conf',
    ]);
  });

  group('from one system to another', () {
    /// A second connection: another server, or another user.
    Future<RemoteFs> other({int server = 2222, bool root = false}) async {
      final c = await _connect(server: server, root: root);
      addTearDown(c.close);
      return c.open();
    }

    test('a tree arrives whole and checked; owners, special bits and links that lead out do not', () async {
      await asUser(server: 2225);
      final from = await other(root: true);
      final to = '/data/c${n++}-${Random().nextInt(1 << 30)}';
      await _sh(
        r'''
cd $base; mkdir -p s/a/b s/empty; head -c 3000000 /dev/urandom >s/big; printf hi >s/a/b/x; printf run >s/tool
chown other:team s/tool; chmod 4755 s/tool; chmod 750 s/a; ln -s a/b/x s/in; ln -s ../../../../etc/shadow s/a/out
ln -s /etc/shadow s/abs; mkfifo s/pipe; for i in $(seq 40); do echo $i >s/a/f$i; done
'''
            .replaceAll(r'$base', base),
      );
      final found = await FileOperations(from).scan([await from.stat('$base/s')]);
      final copy = TreeCopy(found, to, betweenSystems: true, keepAccess: true, verify: true);
      await copy.run(from, ops);
      expect((copy.skipped, copy.linksOut, copy.changed), (1, 2, 0));
      expect(await _sh('cd /srv/jail$to; find . -type f | wc -l; ls -A .. | grep -c "[.]tmp" || true'), '43\n0');
      expect(await _sh('cmp $base/s/big /srv/jail$to/big && readlink /srv/jail$to/in'), 'a/b/x');
      expect(
        await _sh('stat -c "%U %a" /srv/jail$to/tool /srv/jail$to/a /srv/jail$to'),
        'tester 755\ntester 750\ntester 755',
      );
      expect(temporary, isEmpty);
    });

    test('goes on after the connection of the destination broke', () async {
      await asUser();
      await _sh('cd $base; mkdir s; for i in 1 2 3; do head -c 2500000 /dev/urandom >s/\$i; done');
      final from = await other(server: 2223);
      final found = await FileOperations(from).scan([await from.stat('$base/s')]);
      final copy = TreeCopy(found, '$base/d', betweenSystems: true, verify: true);
      var breaks = 0;
      while (true) {
        final connection = await _connect();
        final fs = await connection.open();
        final o = FileOperations(
          fs,
          onHidden: (h, {required exists}) => exists ? temporary.add(h) : temporary.remove(h),
        );
        try {
          await copy.run(
            from,
            o,
            onProgress: (sent) {
              if (sent > 1500000 * (breaks + 1) && breaks < 4) {
                breaks++;
                unawaited(connection.close());
              }
            },
          );
          await connection.close();
          break;
        } on RemoteFsException catch (e) {
          expect(e.kind, FileFailure.lost);
          expect(await _sh('ls $base'), 's', reason: 'its name only comes when it is complete');
        }
      }
      expect(breaks, 4);
      expect(await _sh('cd $base; diff -r s d && ls -A'), 'd\ns');
      expect(temporary, isEmpty);
    });

    test('what was given up is removed with the next connection', () async {
      await asUser();
      await _sh(
        'cd $base; mkdir -p s/x; chown -R tester s; chmod 500 s/x; head -c 900000 /dev/urandom >s/a; head -c 900000 /dev/urandom >s/b',
      );
      final from = await other(server: 2223);
      final found = await FileOperations(from).scan([await from.stat('$base/s')]);
      final connection = await _connect();
      final first = FileOperations(
        await connection.open(),
        onHidden: (h, {required exists}) => exists ? temporary.add(h) : temporary.remove(h),
      );
      await expectLater(
        TreeCopy(
          found,
          '$base/d',
          betweenSystems: true,
        ).run(from, first, onProgress: (sent) => sent > 1000000 ? unawaited(connection.close()) : null),
        _throws(FileFailure.lost),
      );
      expect((await names()).length, 2);
      final left = HiddenFiles.fromJson(
        temporary.single.path,
        jsonDecode(jsonEncode(temporary.single)) as Map<String, Object?>,
      );
      await ops.discard(left);
      expect(await names(), ['s']);
    });

    test('a directory that took the place of the hidden one is neither filled nor emptied', () async {
      await asRoot();
      await _sh('install -d -o tester $base/in; cd $base; mkdir -p s/k; echo secret >s/k/a');
      final from = await other(root: true);
      final found = await FileOperations(from).scan([await from.stat('$base/s')]);
      final hidden = <HiddenFiles>[];
      var swapped = false;
      final hooked = _HookedFs(fs)
        ..after = (step, path) async {
          if (step != #makeDirectory || swapped || !path.endsWith('/k')) return;
          swapped = true;
          final mine = RemotePath.parent(path);
          await _sh(
            'mv $mine $base/away; install -d -o tester -m 1700 $mine; install -d -o tester -m 1700 $mine/k; '
            'touch $mine/theirs; chown tester $mine/theirs',
          );
        };
      await expectLater(
        TreeCopy(found, '$base/in/d', betweenSystems: true).run(from, FileOperations(hooked), onStarted: hidden.add),
        _throws(FileFailure.changed),
      );
      await ops.discard(hidden.single);
      expect(await _sh('cd $base/in; ls -A .*tmp; ls -A .*tmp/k'), contains('theirs'));
      expect(await _sh('ls -A $base/in/.*tmp/k'), isEmpty);
    });
  });

  group('containers through their node', () {
    const marks = {'bc:24:11:00:01:05'};
    String command({int vmid = 105, String node = 'node1', Set<String> marks = marks, Duration? silence}) =>
        ContainerCommand.build(
          node: node,
          vmid: vmid,
          marks: marks,
          sudo: false,
          silence: silence ?? ContainerCommand.silence,
        );
    Future<SftpConnection> inside(String command) async {
      final c = await (await _connect(root: true)).inside((_) async => command);
      addTearDown(c.close);
      return c;
    }

    Matcher problem(ContainerProblem p) => throwsA(isA<ContainerException>().having((e) => e.problem, 'problem', p));
    Future<void> gone() async {
      for (var i = 0; ; i++) {
        final left = await _sh(
          'ps -eo args | grep -E "[g]atget-node: files|[p]ct exec|[s]rv/ct|^/usr/lib/openssh/sftp-server" || true',
        );
        if (left.isEmpty) return;
        if (i > 40) fail('left over: $left');
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    }

    test('the files are those of the container, every byte arrives, nothing is left', () async {
      addTearDown(() => _sh('rm -f /srv/ct105/root/big'));
      await use(await inside(command()));
      expect(await _content(fs, '/etc/hostname'), 'ct105\n');
      await expectLater(fs.stat('/srv'), _throws(FileFailure.notFound));
      final d = Uint8List.fromList([for (var i = 0; i < 6 * 1024 * 1024 + 5; i++) (i * 7 + i ~/ 251) & 255]);
      await ops.writeFile(target: '/root/big', open: (o) => Stream.value(d.sublist(o)), size: d.length);
      expect(await _sh('sha256sum </srv/ct105/root/big'), startsWith('${sha256.convert(d)}'));
      expect('${await sha256.bind(fs.read('/root/big')).first}', '${sha256.convert(d)}');
      expect(await _sh('cat /tmp/pct-environment'), isNot(contains('SSH')));
      await fs.close();
      await gone();
    });

    test('two windows, one of them closed', () async {
      final c = await inside(command());
      final a = await c.open();
      final b = await c.open();
      await a.close();
      expect(await b.list('/etc'), isNotEmpty);
      await c.close();
      await gone();
    });

    test('not here, exchanged, switched off, without a server: said as such', () async {
      await expectLater((await inside(command(node: 'node2'))).open(), problem(ContainerProblem.notHere));
      await expectLater((await inside(command(vmid: 107))).open(), problem(ContainerProblem.notHere));
      await expectLater((await inside(command(vmid: 106))).open(), problem(ContainerProblem.changed));
      // The name of its disk is used again: it only counts without a card.
      await expectLater(
        (await inside(command(marks: {'rootfs=thin:vm-105-disk-0'}))).open(),
        problem(ContainerProblem.changed),
      );
      // What a snapshot says does not count.
      await expectLater(
        (await inside(command(marks: {'bc:24:11:99:99:99'}))).open(),
        problem(ContainerProblem.changed),
      );
      await _sh('echo STOPPED >/srv/ct105.state');
      await expectLater((await inside(command())).open(), problem(ContainerProblem.stopped));
      await _sh('echo RUNNING >/srv/ct105.state; mv /srv/ct105/usr/lib/openssh /srv/ct105/usr/lib/away');
      addTearDown(
        () => _sh('[ ! -e /srv/ct105/usr/lib/away ] || mv /srv/ct105/usr/lib/away /srv/ct105/usr/lib/openssh'),
      );
      await expectLater((await inside(command())).open(), problem(ContainerProblem.noServer));
      await gone();
    });

    test('exchanged while it starts: not one byte of the other', () async {
      await _sh('echo 2 >/srv/ct105.slow; cp /etc/pve/nodes/node1/lxc/105.conf /root/105.conf');
      addTearDown(() => _sh('rm -f /srv/ct105.slow; cp /root/105.conf /etc/pve/nodes/node1/lxc/105.conf'));
      final opening = (await inside(command())).open();
      final refused = expectLater(opening, problem(ContainerProblem.changed));
      await Future<void>.delayed(const Duration(seconds: 1));
      await _sh(
        'sed -i s/00:01:05/00:01:FF/ /etc/pve/nodes/node1/lxc/105.conf; sed -i s/vm-105/vm-999/ /etc/pve/nodes/node1/lxc/105.conf',
      );
      await refused;
      await gone();
    });

    test('a container that talks nonsense opens nothing', () async {
      await _sh(
        r"""cd /srv/ct105/usr/lib/openssh; mv sftp-server real
printf '#!/bin/sh\necho Welcome to a very long message that is no SFTP at all; echo trap >&2; sleep 3\n' >sftp-server; chmod +x sftp-server""",
      );
      addTearDown(() => _sh('cd /srv/ct105/usr/lib/openssh; mv real sftp-server'));
      await expectLater((await inside(command())).open(), problem(ContainerProblem.failed));
      await gone();
    });

    test('the phone is gone without a word: the node cleans up by itself', () async {
      await use(await inside(command()));
      final writing = ops.writeFile(
        target: '/root/half',
        size: 64 * 1024 * 1024,
        open: (_) async* {
          while (true) {
            yield Uint8List(65536);
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        },
      );
      final failed = expectLater(writing, throwsA(anything));
      await Future<void>.delayed(const Duration(seconds: 1));
      await _sh(r'kill -KILL $(ps -o ppid= -p $(pgrep -f "[g]atget-node: files" | head -1))');
      await failed;
      await gone();
      expect(await names('/srv/ct105/root'), isNot(contains('half')));
    });

    test('silent for too long: ended; the app does not fall silent', () async {
      await _sh('true');
      final c = await inside(command(silence: const Duration(seconds: 2)));
      final quiet = await c.open();
      await gone();
      await expectLater(quiet.list('/'), throwsA(isA<RemoteFsException>()));
      expect(ContainerCommand.heartbeat * 3, lessThan(ContainerCommand.silence));
    });
  });

  group('what takes the space', () {
    test('counts like du, without other file systems and without links', () async {
      await asRoot();
      await _sh(
        r'cd $base; mkdir -p a/b c; head -c 700000 /dev/zero >a/b/x; head -c 50000 /dev/zero >c/y; '
                r'ln -s /usr a/usr; ln -s .. a/loop'
            .replaceAll(r'$base', base),
      );
      final u = await DiskUsage.scan(fs, base);
      expect((u.bytes, u.files, u.directories), (750000, 4, 3));
      expect(u.top.children.map((c) => c.name), ['a', 'c']);
      expect(u.largest.map((f) => f.name), ['x', 'y']);
    });

    test('from the root: mounts, the kernel and Docker are left out', () async {
      await asRoot();
      await _sh('head -c 3000000 /dev/zero >/elsewhere/big');
      final watch = Stopwatch()..start();
      final u = await DiskUsage.scan(fs, '/');
      expect(u.mountsUnknown, isFalse);
      expect(u.skipped.map((s) => s.path), containsAll(['/proc', '/sys', '/dev', '/small', '/elsewhere', '/readonly']));
      expect(u.largest.map((f) => f.path), isNot(contains('/elsewhere/big')));
      // Without a format, mawk of Ubuntu 22.04 writes 1.11081e+10.
      final du = int.parse(
        await _sh(r"""find / -xdev -type f -printf '%s\n' | awk '{s+=$1} END {printf "%.0f", s}'"""),
      );
      expect(u.bytes / du, closeTo(1, 0.02));
      expect(watch.elapsed, lessThan(const Duration(seconds: 60)));
    });

    test('where the mounts are not shown, each directory is asked', () async {
      await asUser(server: 2225);
      expect(await Mount.read(fs), isNull);
      final u = await DiskUsage.scan(fs, '/');
      expect((u.mountsUnknown, u.directories > 0), (false, true));
    });

    test('says what it may not look at', () async {
      await asUser();
      final u = await DiskUsage.scan(fs, '/');
      expect(u.denied, greaterThan(0));
      expect(u.skipped.any((s) => s.path == '/root' && s.why == UsageSkip.denied), isTrue);
      expect(u.top.incomplete, isTrue);
    });
  });

  group('trash', () {
    test('keeps everything the system knows about a file', () async {
      await asUser();
      final trash = Trash(ops);
      await _sh('cd $base; echo x >f; setfacl -m u:other:rw f; setfattr -n user.k -v v f; chown tester f; chmod 640 f');
      final before = await _sh('cd $base; getfacl -p f; getfattr -d f; stat -c "%i %U %a %Y" f');
      final item = await trash.put(await fs.stat('$base/f', followLinks: false));
      expect(await names(), isEmpty);
      expect(await _sh('stat -c "%U %a" /home/tester/.local/share/Trash'), 'tester 700');
      final listed = (await trash.list()).firstWhere((i) => i.file.path == item.file.path);
      expect(listed.original, '$base/f');
      await trash.restore(listed);
      expect(await _sh('cd $base; getfacl -p f; getfattr -d f; stat -c "%i %U %a %Y" f'), before);
    });

    test('another disk: only if nobody could exchange it', () async {
      await asUser();
      await _sh('mkdir -p /elsewhere/$n; chown tester /elsewhere/$n; echo x >/elsewhere/$n/f');
      final item = await Trash(ops).put(await fs.stat('/elsewhere/$n/f', followLinks: false));
      expect(item.file.path, startsWith('/elsewhere/.Trash-3000/files/'));
      expect(await _sh('stat -c "%U %a" /elsewhere/.Trash-3000'), 'tester 700');
      expect((await Trash(ops).list()).map((i) => i.original), contains('/elsewhere/$n/f'));
      final all = await Trash(ops).list();
      await Trash(ops).purge(await Trash(ops).scan(all));
      expect(await Trash(ops).list(), isEmpty);
      await _sh('chmod 777 /elsewhere; echo x >/elsewhere/$n/g');
      await expectLater(
        Trash(ops).put(await fs.stat('/elsewhere/$n/g', followLinks: false)),
        throwsA(isA<TrashException>()),
      );
      await _sh('chmod 1777 /elsewhere');
    });

    test('of someone else, or a link, is not used', () async {
      await asUser();
      await _sh(
        'rm -rf /home/tester/.local/share/Trash; mkdir -p $base/t; ln -s $base/t /home/tester/.local/share/Trash; echo x >$base/f',
      );
      await expectLater(Trash(ops).put(await fs.stat('$base/f')), throwsA(isA<TrashException>()));
      expect(await names(), ['f', 't']);
      await _sh('rm /home/tester/.local/share/Trash');
    });
  });

  group('archives', () {
    for (final format in ArchiveFormat.values) {
      test('${format.name}: the programs of the server read what was packed, and the other way round', () async {
        await asRoot();
        await _sh(
          r"cd $base; mkdir -p s/d/e; seq 1 200000 >s/n; echo 'ä b' >'s/d/ä b'; ln -s ../n s/d/l; chmod 640 s/n; "
                  r"touch -d '2024-02-29 12:34:57 UTC' s/n; for i in $(seq 60); do echo $i >s/d/e/$i; done"
              .replaceAll(r'$base', base),
        );
        final a = '$base/a${format.ending}';
        await ArchiveCreation(await scan(['$base/s']), format, a).run(ops);
        expect(await _sh('stat -c "%U %a" $a'), 'root 600');
        await _sh(
          'cd $base; mkdir x; ${format == ArchiveFormat.zip ? 'LC_ALL=C.UTF-8 unzip -q $a -d x' : 'tar -xf $a -C x'}; diff -r s x/s',
        );
        expect(await _sh('cd $base/x/s; stat -c "%a %Y" n; readlink d/l'), '640 1709210097\n../n');
        final b = '$base/b${format.ending}';
        await _sh(
          'cd $base; ${switch (format) {
            ArchiveFormat.zip => 'LC_ALL=C.UTF-8 zip -qry $b s',
            ArchiveFormat.tar => 'tar -cf $b s',
            ArchiveFormat.tarGz => 'tar -czf $b s',
          }}',
        );
        final out = ArchiveExtraction(await fs.stat(b), format, '$base/y', keepAccess: true);
        await out.run(ops);
        expect(out.refused, 0);
        expect(await _sh('cd $base; diff -r s y/s && stat -c "%a %Y" y/s/n'), '640 1709210097');
        expect(temporary, isEmpty);
      });
    }

    test('a full disk is noticed before', () async {
      await asUser();
      await _sh('cd $base; head -c 20000000 /dev/zero >z; tar -czf z.tar.gz z');
      final out = ArchiveExtraction(await fs.stat('$base/z.tar.gz'), ArchiveFormat.tarGz, '/small/z');
      await expectLater(out.run(ops), _throws(FileFailure.noSpace));
      await out.discard(ops);
      expect(await _sh('ls -A /small'), isEmpty);
    });
  });

  test('all lines of a kernel file that is longer than one answer', () async {
    await asUser();
    final all = [await for (final c in fs.read('/proc/self/mounts')) ...c];
    expect(utf8.decode(all).split('\n').where((l) => l.isNotEmpty).length, greaterThan(10));
    expect((await Mount.read(fs))!.map((m) => m.path), containsAll(['/', '/proc', '/small']));
  });
}

/// Lets something happen on the server right before or after a step.
final class _HookedFs implements RemoteFs {
  _HookedFs(this._fs);
  final RemoteFs _fs;

  /// Where the session starts, if not in the home directory.
  String? start;
  Future<void> Function(Symbol step, String path)? before;
  Future<void> Function(Symbol step, String path)? after;

  Future<T> _step<T>(Symbol step, String path, Future<T> Function() action) async {
    await before?.call(step, path);
    final result = await action();
    await after?.call(step, path);
    return result;
  }

  @override
  FileTraits get traits => _fs.traits;
  @override
  bool get isClosed => _fs.isClosed;
  @override
  Future<void> close() => _fs.close();
  @override
  Future<String> home() async => start ?? await _fs.home();
  @override
  Future<String> resolve(String path) => _fs.resolve(path);
  @override
  Future<List<RemoteFile>> list(String path) => _fs.list(path);
  @override
  Stream<List<RemoteFile>> entries(String path) => _fs.entries(path);
  @override
  Future<RemoteFile> stat(String path, {bool followLinks = true}) =>
      _step(#stat, path, () => _fs.stat(path, followLinks: followLinks));
  @override
  Future<String> readLink(String path) => _fs.readLink(path);
  @override
  Future<FileSystemInfo?> fileSystem(String path) => _fs.fileSystem(path);
  @override
  Future<void> makeDirectory(String path, {int? mode}) =>
      _step(#makeDirectory, path, () => _fs.makeDirectory(path, mode: mode));
  @override
  Future<void> makeLink(String path, String target) => _fs.makeLink(path, target);
  @override
  Future<void> rename(String from, String to) => _step(#rename, from, () => _fs.rename(from, to));
  @override
  Future<void> removeFile(String path) => _step(#removeFile, path, () => _fs.removeFile(path));
  @override
  Future<void> removeDirectory(String path) => _step(#removeDirectory, path, () => _fs.removeDirectory(path));
  @override
  Future<void> setMode(String path, int mode) => _fs.setMode(path, mode);
  @override
  Future<void> setOwner(String path, int uid, int gid) => _fs.setOwner(path, uid, gid);
  @override
  Future<void> setModified(String path, DateTime modified) => _fs.setModified(path, modified);
  @override
  Stream<Uint8List> read(String path, {int offset = 0, int? length, RemoteFile? expect}) =>
      _read(path, () => _fs.read(path, offset: offset, length: length, expect: expect));

  Stream<Uint8List> _read(String path, Stream<Uint8List> Function() read) async* {
    await before?.call(#read, path);
    yield* read();
    await after?.call(#read, path);
  }

  @override
  Future<RemoteWriter> openForAttributes(String path) =>
      _step(#openForAttributes, path, () => _fs.openForAttributes(path));
  @override
  Future<RemoteWriter> create(String path, {bool private = false, int? size}) =>
      _step(#create, path, () async => _HookedWriter(this, path, await _fs.create(path, private: private, size: size)));
  @override
  Future<RemoteWriter> openForWriting(String path, {int offset = 0, bool readable = false}) => _step(
    #openForWriting,
    path,
    () async => _HookedWriter(this, path, await _fs.openForWriting(path, offset: offset, readable: readable)),
  );
}

final class _HookedWriter implements RemoteWriter {
  _HookedWriter(this._fs, this._path, this._to);
  final _HookedFs _fs;
  final String _path;
  final RemoteWriter _to;

  @override
  Future<void> add(Uint8List chunk) => _fs._step(#write, _path, () async {
    await _to.add(chunk);
    // So that a cut comes between two pieces.
    await _to.flush();
  });
  @override
  Future<void> flush() => _to.flush();
  @override
  Future<void> restart() => _to.restart();
  @override
  Future<Uint8List> read(int length) => _to.read(length);
  @override
  Future<RemoteFile> stat() => _to.stat();
  @override
  Future<void> setMode(int mode) => _to.setMode(mode);
  @override
  Future<void> setOwner(int uid, int gid) => _to.setOwner(uid, gid);
  @override
  Future<void> setModified(DateTime modified) => _to.setModified(modified);
  @override
  Future<void> setSize(int size) => _fs._step(#setSize, _path, () => _to.setSize(size));
  @override
  Future<void> close() => _fs._step(#close, _path, _to.close);
  @override
  Future<void> abort() => _to.abort();
}
