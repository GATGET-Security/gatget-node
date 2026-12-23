// Runs the file manager's code against real, DISPOSABLE SSH servers made by
// disposable_ssh.sh: OpenSSH, Dropbear, one without SFTP and one that
// cannot replace files in one step.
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
import 'package:gatget_node/core/files/files.dart';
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
  Future<String?> askPassword(SshHost host) async => null;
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
  final temporary = <String>{};
  var n = 0;

  Future<void> use(SftpConnection c) async {
    addTearDown(c.close);
    fs = await c.open();
    temporary.clear();
    ops = FileOperations(fs, onTemporary: (p, _, {required exists}) => exists ? temporary.add(p) : temporary.remove(p));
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
      for (final server in [2222, 2223, 2225]) {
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

    test('renames and replacements at the same time keep their rules', () async {
      await asUser();
      await _sh('cd $base; for i in \$(seq 40); do echo new >n\$i; echo old >o\$i; done; chown tester *');
      final results = await Future.wait([
        for (var i = 1; i <= 40; i++)
          (i.isEven ? fs.replace('$base/n$i', '$base/o$i') : fs.rename('$base/n$i', '$base/o$i')).then(
            (_) => 'done',
            onError: (Object e) => (e as RemoteFsException).kind.name,
          ),
      ]);
      expect(results, [for (var i = 1; i <= 40; i++) i.isEven ? 'done' : 'exists']);
      expect(await _sh('cd $base; cat o1 o2 o39 o40'), 'old\nnew\nold\nnew');
    });

    test('overwriting on request is one step and keeps directories safe', () async {
      await asUser();
      await _sh('cd $base; echo a >a; echo b >b; mkdir d; chown tester a b d');
      await expectLater(ops.move('$base/a', '$base/d', overwrite: true), _throws(FileFailure.exists));
      await ops.move('$base/a', '$base/b', overwrite: true);
      expect(await _sh('cd $base; cat b; ls'), 'a\nb\nd');
    });

    test('not into itself, not even through a link', () async {
      await asUser();
      await _sh('cd $base; mkdir -p a/b; ln -s a/b link; chown -R tester .');
      await expectLater(ops.move('$base/a', '$base/a/b/a'), _throws(FileFailure.intoItself));
      await expectLater(ops.move('$base/a', '$base/link/a'), _throws(FileFailure.intoItself));
      final root = await fs.stat('$base/a');
      await expectLater(ops.copy(root, await scan(['$base/a']), '$base/link/a'), _throws(FileFailure.intoItself));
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
      expect(await _sh('stat -c %i $base/f.conf'), isNot(before));
      final version = (await ops.versions('$base/f.conf')).single;
      expect(await _sh('cat "${version.path}"; stat -c "%U:%G %a" "${version.path}"'), 'old\nother:team 2640');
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
      final other = await (await _connect(root: true)).open();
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

    test('if the owner cannot be kept, nothing changes until the user agrees', () async {
      await asUser();
      await _sh('cd $base; echo old text >f; chown other:team f; chmod 664 f; ln f hard');
      final inode = await _sh('stat -c %i $base/f');
      final opened = await ops.openText('$base/f');
      await expectLater(ops.saveText(opened, _bytes('new\n')), _throws(FileFailure.attributes));
      expect(await _sh('cd $base; cat f; ls -A | sort'), 'old text\nf\nhard');
      await ops.saveText(opened, _bytes('new\n'), inPlace: true);
      expect(await _sh('cd $base; cat f hard; stat -c "%i %U:%G %a" f'), 'new\nnew\n$inode other:team 664');
      final version = (await ops.versions('$base/f')).single;
      expect(await _sh('cat "${version.path}"; stat -c %a "${version.path}"'), 'old text\n600');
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
      await expectLater(ops.saveText(opened, _bytes('new\n'), inPlace: true), _throws(FileFailure.attributes));
      expect(await _sh('cat $base/f'), 'old');
      await ops.saveText(opened, _bytes('new\n'), inPlace: true, backup: false);
      expect(await _sh('cat $base/f; ls -A $base'), 'new\nf');
    });

    test('a server that cannot replace in one step', () async {
      await asRoot(server: 2225);
      await _sh('echo old >$base/f');
      final saved = await ops.saveText(await ops.openText('$base/f'), _bytes('new\n'));
      expect(utf8.decode(saved.bytes), 'new\n');
      expect(await _sh('cat $base/f; ls -A $base | wc -l'), 'new\n2');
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
      final root = await fs.stat('$base/big');
      await ops.copy(root, await scan(['$base/big']), '$base/copy');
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
      String? hidden;
      PartialFile? part;
      final upload = ops.writeFile(
        target: '$base/f',
        size: d.length,
        onStarted: (t) => hidden = (part = t).path,
        open: (offset) async* {
          yield Uint8List.sublistView(d, 0, 3 * 1024 * 1024);
          for (final s in sockets) {
            s.destroy();
          }
          yield Uint8List.sublistView(d, 3 * 1024 * 1024);
        },
      );
      await expectLater(upload, _throws(FileFailure.lost));
      expect(temporary, {hidden});
      expect(await names(), [RemotePath.name(hidden!)]);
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
while(time<\$end){ for(glob ".*gatget.tmp .*gatget.tmp/data .*.bak"){ next if -d \$_; if(open my \$h,"<",\$_){ select undef,undef,undef,0.3; my \$x=<\$h>; open O,">>","$base/leak"; print O "\$_\\n"; close O; } } }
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
cd $base; echo victim >v; ln -s v .f.1.gatget.tmp; mkdir -m 700 .g.1.gatget.tmp .h.1.gatget.tmp
ln -s ../v .g.1.gatget.tmp/data; ln v .h.1.gatget.tmp/data; chown tester .h.1.gatget.tmp
''');
      for (final n in ['f', 'g', 'h']) {
        await ops.writeFile(
          target: '$base/$n',
          size: 50,
          resume: PartialFile('$base/.$n.1.gatget.tmp', uid: 0, isDirectory: n != 'f'),
          open: (o) => Stream.value(Uint8List.sublistView(d, o)),
        );
        expect(await _sh('cat $base/$n'), 'B' * 50);
      }
      expect(await _sh('cat $base/v; ls -A $base'), 'victim\nf\ng\nh\nv');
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
      await expectLater(FileOperations(hooked).copy(s.roots.single, s, '$base/dst'), _throws(FileFailure.changed));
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
      await expectLater(ops.copy(s.roots.single, s, '$base/dst'), _throws(FileFailure.changed));
      expect(await _sh('cat $base/dst/* 2>/dev/null || true'), isEmpty);
    });

    test('going on never uses what another user put in place of the hidden file', () async {
      final d = _bytes('A' * 200000);
      for (final kind in ['directory', 'file']) {
        await asRoot();
        PartialFile? part;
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

    test('a private directory is private while it is copied', () async {
      await asRoot();
      await _sh(
        r'mkdir -m 750 $base/p; echo key >$base/p/a; echo key >$base/p/b; chmod 644 $base/p/*'.replaceAll(
          r'$base',
          base,
        ),
      );
      String? during;
      final s = await scan(['$base/p']);
      final cancel = CancelToken();
      await expectLater(
        ops.copy(s.roots.single, s, '$base/c', cancel: cancel, onProgress: (n) => n > 4 ? cancel.cancel() : null),
        _throws(FileFailure.cancelled),
      );
      during = await _sh('stat -c %a $base/c');
      expect(during, '700');
      await ops.copy(s.roots.single, s, '$base/c2');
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

  test('without the exchange in one step, a cut between both steps loses nothing', () async {
    await asRoot(server: 2225);
    final d = _bytes('new content');
    // As the connection would leave it.
    await _sh(
      'cd $base; mkdir -m 700 .f.1.gatget.tmp; printf "new content" >.f.1.gatget.tmp/data; echo old >.f.1.gatget.tmp/former',
    );
    Future<void> resume() => ops.writeFile(
      target: '$base/f',
      size: d.length,
      overwrite: true,
      resume: PartialFile('$base/.f.1.gatget.tmp', uid: 0, isDirectory: true),
      open: (o) => Stream.value(Uint8List.sublistView(d, o)),
    );
    await resume();
    expect(await _sh('cd $base; cat f; ls -A'), 'new contentf');
    // Given up instead: the old file comes back.
    await _sh(
      'cd $base; rm f; mkdir -m 700 .f.1.gatget.tmp; echo half >.f.1.gatget.tmp/data; echo old >.f.1.gatget.tmp/former',
    );
    await ops.discard('$base/.f.1.gatget.tmp', '$base/f');
    expect(await _sh('cd $base; cat f; ls -A'), 'old\nf');
  });

  test('without the exchange in one step, a file that appears in between costs neither', () async {
    await asUser(server: 2225);
    await _sh('echo old >$base/f; chown tester:tester $base/f');
    var done = false;
    final hooked = _HookedFs(fs)
      ..after = (step, path) async {
        if (step != #rename || path != '$base/f' || done) return;
        done = true;
        await _sh('echo daemon >$base/f');
      };
    await expectLater(
      FileOperations(hooked)
          .writeFile(target: '$base/f', overwrite: true, size: 4, open: (_) => Stream.value(_bytes('new\n'))),
      _throws(FileFailure.exists),
    );
    expect(await _sh('cat $base/f'), 'daemon');
    expect(await _sh('cat "${(await ops.versions('$base/f')).single.path}"'), 'old');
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
      expect(await ops.copy(s.roots.single, s, '$base/dst'), 1);
      // SFTP cannot give a link an owner.
      const show = r'find . -type l -printf "%P %l\n" -o ! -type p -printf "%P %y %U:%G %m\n" | sort';
      expect(await _sh('cd $base/dst; $show'), await _sh('cd $base/src; $show'));
      expect(await _sh('stat -c %y $base/dst/sub/b $base/dst/sub'), contains('2024-01-02 03:04:05'));
      expect(await _sh('ls /etc | wc -l'), isNot('0'));
    });

    test('a copy by another user loses the special permission bits', () async {
      await asUser();
      await _sh('echo a >$base/s; chmod 4755 $base/s');
      await ops.copy(await fs.stat('$base/s'), await scan(['$base/s']), '$base/c');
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

    test('moving to another file system deletes only unchanged originals', () async {
      await asUser();
      await _sh('cd $base; mkdir d; echo 1 >d/1; echo 2 >d/2; chown -R tester d');
      final to = '/elsewhere/${RemotePath.name(base)}';
      var s = await scan(['$base/d'], deletion: true);
      await ops.copy(s.roots.single, s, to);
      await _sh('echo changed >>$base/d/2');
      await expectLater(ops.deleteCopied(s), _throws(FileFailure.changed));
      expect(await names('$base/d'), ['1', '2']);
      s = await scan(['$base/d'], deletion: true);
      await ops.copy(s.roots.single, s, '$to-2');
      await ops.deleteCopied(s);
      expect(await names(), isEmpty);
      expect(await _sh('cat $to-2/*'), '1\n2\nchanged');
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
}

/// Lets something happen on the server right before or after a step.
final class _HookedFs implements RemoteFs {
  _HookedFs(this._fs);
  final RemoteFs _fs;
  Future<void> Function(Symbol step, String path)? before;
  Future<void> Function(Symbol step, String path)? after;

  Future<T> _step<T>(Symbol step, String path, Future<T> Function() action) async {
    await before?.call(step, path);
    final result = await action();
    await after?.call(step, path);
    return result;
  }

  @override
  bool get isClosed => _fs.isClosed;
  @override
  Future<void> close() => _fs.close();
  @override
  Future<String> home() => _fs.home();
  @override
  Future<String> resolve(String path) => _fs.resolve(path);
  @override
  Future<List<RemoteFile>> list(String path) => _fs.list(path);
  @override
  Future<RemoteFile> stat(String path, {bool followLinks = true}) => _fs.stat(path, followLinks: followLinks);
  @override
  Future<String> readLink(String path) => _fs.readLink(path);
  @override
  Future<FileSystemInfo?> fileSystem(String path) => _fs.fileSystem(path);
  @override
  Future<void> makeDirectory(String path, {bool private = false}) => _fs.makeDirectory(path, private: private);
  @override
  Future<void> makeLink(String path, String target) => _fs.makeLink(path, target);
  @override
  Future<void> rename(String from, String to) => _step(#rename, from, () => _fs.rename(from, to));
  @override
  Future<void> replace(String from, String to) => _fs.replace(from, to);
  @override
  Future<void> removeFile(String path) => _fs.removeFile(path);
  @override
  Future<void> removeDirectory(String path) => _fs.removeDirectory(path);
  @override
  Future<void> setMode(String path, int mode) => _fs.setMode(path, mode);
  @override
  Future<void> setOwner(String path, int uid, int gid) => _fs.setOwner(path, uid, gid);
  @override
  Future<void> setModified(String path, DateTime modified) => _fs.setModified(path, modified);
  @override
  Stream<Uint8List> read(String path, {int offset = 0, int? length, RemoteFile? expect}) =>
      _fs.read(path, offset: offset, length: length, expect: expect);
  @override
  Future<RemoteWriter> openForAttributes(String path) =>
      _step(#openForAttributes, path, () => _fs.openForAttributes(path));
  @override
  Future<RemoteWriter> create(String path, {bool private = false}) => _fs.create(path, private: private);
  @override
  Future<RemoteWriter> openForWriting(String path, {int offset = 0}) => _fs.openForWriting(path, offset: offset);
}
