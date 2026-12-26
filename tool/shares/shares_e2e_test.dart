// Sets up shares the way the app does, and copies and synchronises between
// all kinds of systems, against real, DISPOSABLE servers: OpenSSH, Samba,
// Nextcloud and Apache. The folder of the phone is imitated.
//
//   tool/sftp/disposable_ssh.sh gn-ssh-a /tmp/gn-ssh-a
//   tool/smb/disposable_samba.sh gn-smb-a /tmp/gn-smb-a
//   tool/webdav/disposable_webdav.sh gn-dav-a /tmp/gn-dav-a stable
//   GN_SSH_DIR=/tmp/gn-ssh-a GN_SMB_DIR=/tmp/gn-smb-a GN_DAV_DIR=/tmp/gn-dav-a \
//     flutter test tool/shares/shares_e2e_test.dart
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
import 'package:gatget_node/core/sync/sync.dart';
import 'package:gatget_node/core/webdav/webdav.dart';
import 'package:gatget_node/data/files/device_fs.dart';
import 'package:gatget_node/data/files/file_connection.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/data/files/live_share_setup.dart';
import 'package:gatget_node/data/files/sftp_fs.dart';
import 'package:gatget_node/data/files/share_exception.dart';
import 'package:gatget_node/data/files/share_setup.dart';
import 'package:gatget_node/data/files/smb_fs.dart';
import 'package:gatget_node/data/files/webdav_fs.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';

import '../../test/helpers/phone_folder.dart';

final _env = Platform.environment;

Map<String, String> _read(String dir) => {
  for (final l in File('$dir/server.env').readAsLinesSync())
    if (l.contains('=')) l.substring(0, l.indexOf('=')): l.substring(l.indexOf('=') + 1),
};

final class _Prompter implements SshPrompter {
  @override
  Future<bool> confirmHostKey(SshHost host, SshHostKey key) async => true;
  @override
  Future<String?> askPassphrase(SshHost host) async => null;
  @override
  Future<String?> askPassword(FileHost host) async => null;
}

/// A connection in the middle that breaks after some bytes to the server.
final class _Wire {
  _Wire._(this._server, this._to);
  final ServerSocket _server;
  final int _to;
  int get port => _server.port;
  int? breaksAfter;
  final _open = <Socket>{};

  static Future<_Wire> to(int port) async {
    final w = _Wire._(await ServerSocket.bind(InternetAddress.loopbackIPv4, 0), port);
    w._server.listen(w._join);
    addTearDown(() {
      w._cut();
      return w._server.close();
    });
    return w;
  }

  void _cut() {
    for (final s in [..._open]) {
      s.destroy();
    }
    _open.clear();
  }

  Future<void> _join(Socket a) async {
    if ((breaksAfter ?? 1) <= 0) return a.destroy();
    final b = await Socket.connect(InternetAddress.loopbackIPv4, _to);
    _open.addAll([a, b]);
    void pipe(Socket from, Socket to, {bool counts = false}) {
      unawaited(to.done.then((_) {}, onError: (_) {}));
      // Ends with the socket.
      // ignore: cancel_subscriptions
      late final StreamSubscription<Uint8List> s;
      s = from.listen(
        (d) async {
          if (counts && breaksAfter != null && (breaksAfter = breaksAfter! - d.length) <= 0) return _cut();
          s.pause();
          try {
            to.add(d);
            await to.flush();
          } on Object {
            from.destroy();
            return;
          }
          s.resume();
        },
        onError: (Object _) => to.destroy(),
        onDone: () => to.destroy(),
      );
    }

    pipe(a, b, counts: true);
    pipe(b, a);
  }
}

/// One kind of system, with a directory of its own for each test.
final class _Side {
  _Side(this.name, this.port, this._connect, this.base);
  final String name;
  final int port;
  final Future<FileConnection> Function(int port) _connect;
  final String base;
  late String root;

  Future<RemoteFs> open([_Wire? wire]) async {
    final c = await _connect(wire?.port ?? port);
    addTearDown(c.close);
    return c.open();
  }
}

Uint8List _noise(int n, int seed) {
  final r = Random(seed);
  return Uint8List.fromList([for (var i = 0; i < n; i++) r.nextInt(256)]);
}

Future<void> _put(RemoteFs fs, String path, List<int> content) async {
  final ops = FileOperations(fs);
  for (var at = path.indexOf('/', 1); at > 0; at = path.indexOf('/', at + 1)) {
    final up = path.substring(0, at);
    if (up.isNotEmpty && await ops.look(up) == null) await fs.makeDirectory(up);
  }
  if (await ops.look(path) != null) await fs.removeFile(path);
  await ops.writeFile(
    target: path,
    open: (o) => Stream.value(Uint8List.fromList(content.sublist(o))),
    size: content.length,
  );
}

/// Everything below [root] with the sum of its content.
Future<Map<String, String>> _tree(RemoteFs fs, String root, {bool all = false}) async {
  final out = <String, String>{};
  final waiting = [root];
  while (waiting.isNotEmpty) {
    for (final f in await fs.list(waiting.removeLast())) {
      final below = f.path.substring(root.length + 1);
      if (!all && below == SyncTree.removed) continue;
      if (f.isDirectory) {
        out[below] = 'directory';
        waiting.add(f.path);
      } else {
        out[below] = '${(await sha256.bind(fs.read(f.path)).first)}';
      }
    }
  }
  return out;
}

void main() {
  final (ssh, smb, dav) = (_env['GN_SSH_DIR'] ?? '', _env['GN_SMB_DIR'] ?? '', _env['GN_DAV_DIR'] ?? '');
  if (ssh.isEmpty || smb.isEmpty || dav.isEmpty) {
    test('skipped', () {}, skip: 'needs the disposable servers');
    return;
  }
  TestWidgetsFlutterBinding.ensureInitialized();
  // Only to this computer: the servers above.
  HttpOverrides.global = null;
  final (sshEnv, smbEnv, davEnv) = (_read(ssh), _read(smb), _read(dav));
  final trust = SecurityContext(withTrustedRoots: false)..setTrustedCertificates('$dav/tls/ca.pem');
  final setup = LiveShareSetup(
    trustedContext: trust,
    finder: WebDavFinder(trustedContext: trust),
  );
  const stranger = LiveShareSetup();
  final cloudPort = int.parse(davEnv['PORT_NC_STABLE']!);
  final smbHost = ShareHost.smb(
    id: 's',
    name: 's',
    host: '127.0.0.1',
    port: int.parse(smbEnv['PORT_4450']!),
    username: 'tester',
  );
  ShareHost davHost(int port, String path, {bool nextcloud = false}) => ShareHost(
    id: 'd',
    kind: FileHostKind.webdav,
    name: 'd',
    host: '127.0.0.1',
    port: port,
    username: nextcloud ? 'alice' : 'tester',
    path: path,
    nextcloud: nextcloud,
  );
  Matcher refuses(ShareFailure kind) => throwsA(isA<ShareException>().having((e) => e.kind, 'kind', kind));

  late final sides = {
    'sftp': _Side(
      'sftp',
      int.parse(sshEnv['PORT_2222']!),
      (port) => SftpConnection.connect(
        host: SshHost(id: 'x', name: 'x', host: '127.0.0.1', port: port, username: 'tester', rememberPassword: false),
        credentials: SshCredentials(password: sshEnv['PASSWORD']),
        prompter: _Prompter(),
        onPin: (_) async {},
      ),
      '/home/tester',
    ),
    'smb': _Side(
      'smb',
      smbHost.port,
      (port) => SmbConnection.connect(smbHost.copyWith(port: port), smbEnv['PASSWORD']!),
      '/data',
    ),
    'nextcloud': _Side(
      'nextcloud',
      cloudPort,
      (port) => WebDavConnection.connect(
        davHost(port, '/remote.php/dav/files/alice', nextcloud: true),
        davEnv['APP_PASSWORD_STABLE']!,
        trustedContext: trust,
      ),
      '',
    ),
    'apache': _Side(
      'apache',
      int.parse(davEnv['PORT_APACHE']!),
      (port) => WebDavConnection.connect(davHost(port, '/dav'), davEnv['PASSWORD']!, trustedContext: trust),
      '',
    ),
    'phone': _Side('phone', 0, (_) => const PlatformDeviceFolders().open(PhoneFolder.tree), ''),
  };

  late Directory temp;
  setUp(() async {
    temp = Directory.systemTemp.createTempSync('gatget-shares');
    PhoneFolder(temp).install();
    addTearDown(() => temp.deleteSync(recursive: true));
    for (final s in sides.values) {
      s.root = '${s.base}/e2e-${Random().nextInt(1 << 30)}';
    }
  });
  tearDownAll(PhoneFolder.uninstall);

  group('setting up', () {
    test('a share of Samba, step by step', () async {
      final good = await setup.diagnose(smbHost, smbEnv['PASSWORD']!).last;
      expect((good.failed, good.isOver), (null, true));
      expect(good.link, (dialect: 'SMB 3.1.1', encrypted: true, signed: true));
      final bad = await setup.diagnose(smbHost, 'wrong').last;
      expect((bad.failed, bad.failure), (ShareStep.signIn, ShareFailure.signIn));
      expect(bad.done, {ShareStep.name, ShareStep.port, ShareStep.safe});
      final old = await setup.diagnose(smbHost.copyWith(port: int.parse(smbEnv['PORT_4456']!)), 'x').last;
      expect((old.failed, old.failure), (ShareStep.safe, ShareFailure.outdated));
      final guest = await setup
          .diagnose(smbHost.copyWith(port: int.parse(smbEnv['PORT_4457']!), username: '', guest: true), '')
          .last;
      expect((guest.failed, guest.link?.encrypted, guest.link?.signed), (null, false, false));
    });

    test('a Nextcloud: certificate, the files of the user, a directory in it', () async {
      final address = Uri.parse('https://127.0.0.1:$cloudPort');
      final unknown = await stranger.find(address);
      expect(unknown.untrusted?.sha256.toUpperCase(), davEnv['FINGERPRINT']);
      await expectLater(stranger.find(address, certificate: '00' * 32).then((s) => s.pinned), completion(isNull));
      final pin = unknown.untrusted!.sha256;
      final site = await stranger.find(address, certificate: pin);
      expect((site.nextcloud, site.untrusted, site.pinned), (true, null, pin));

      final password = davEnv['APP_PASSWORD_STABLE']!;
      var host = davHost(site.port, site.path, nextcloud: true).copyWith(certificate: pin);
      host = await stranger.settle(host, password);
      expect(host.path, '/remote.php/dav/files/alice');
      expect((await stranger.settle(host, password)).path, host.path, reason: 'again, as when it is edited');
      await expectLater(stranger.settle(host, 'wrong'), refuses(ShareFailure.signIn));
      await expectLater(
        stranger.settle(host.copyWith(clearCertificate: true), password),
        refuses(ShareFailure.certificate),
      );
      final fs = await (await WebDavConnection.connect(host, password)).open();
      final folder = sides['nextcloud']!.root;
      await fs.makeDirectory(folder);
      final inside = await stranger.find(address.replace(path: '/remote.php/dav/files/alice$folder'), certificate: pin);
      final below = await stranger.settle(host.copyWith(path: inside.path), password);
      expect(below.path, '/remote.php/dav/files/alice$folder');

      final good = await stranger.diagnose(host, password).last;
      expect((good.failed, good.isOver), (null, true));
      final bad = await stranger.diagnose(host, 'wrong').last;
      expect((bad.failed, bad.failure), (ShareStep.signIn, ShareFailure.signIn));
      final changed = await stranger.diagnose(host.copyWith(certificate: '11' * 32), password).last;
      expect((changed.failed, changed.failure), (ShareStep.certificate, ShareFailure.certificate));
      // Its own password is not one of an app: nothing is taken back.
      await stranger.revoke(host, davEnv['PASSWORD']!);
      await stranger.settle(host, davEnv['PASSWORD']!);
      final browser = await stranger.signIn(site);
      expect((browser.page.scheme, browser.page.host, browser.page.port), ('https', '127.0.0.1', cloudPort));
      final done = browser.done;
      browser.cancel();
      await expectLater(done, throwsA(isA<ShareException>()));
    });
  });

  for (final (from, to) in [
    ('sftp', 'smb'),
    ('smb', 'nextcloud'),
    ('nextcloud', 'phone'),
    ('phone', 'apache'),
    ('apache', 'sftp'),
    ('phone', 'smb'),
  ]) {
    test('a tree goes from $from to $to; the connection breaks, the app ends, and it goes on', () async {
      final a = sides[from]!, b = sides[to]!;
      final source = await a.open();
      await source.makeDirectory(a.root);
      final large = _noise(12 * 1024 * 1024, 1);
      await _put(source, '${a.root}/Größe & 日本/a b.txt', utf8.encode('one'));
      await _put(source, '${a.root}/empty', const []);
      await source.makeDirectory('${a.root}/nothing in it');
      await _put(source, '${a.root}/large.bin', large);
      for (var i = 0; i < 6; i++) {
        await _put(source, '${a.root}/many/$i.txt', utf8.encode('file $i'));
      }
      final wanted = await _tree(source, a.root);
      final date = DateTime.utc(2021, 3, 4, 5, 6, 8);
      if (source.traits.setsModified) await source.setModified('${a.root}/many/1.txt', date);
      final hidden = <String>{};
      FileOperations ops(RemoteFs fs) =>
          FileOperations(fs, onHidden: (h, {required exists}) => exists ? hidden.add(h.path) : hidden.remove(h.path));
      Future<TreeScan> scan(RemoteFs fs) async => FileOperations(fs).scan([await fs.stat(a.root, followLinks: false)]);

      final wire = b.port == 0 ? null : await _Wire.to(b.port);
      var target = await b.open(wire);
      var copy = TreeCopy(await scan(source), b.root, betweenSystems: true, verify: true);
      if (wire != null) {
        wire.breaksAfter = 6 * 1024 * 1024;
        await expectLater(
          copy.run(source, ops(target)),
          throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', FileFailure.lost)),
        );
        wire.breaksAfter = null;
        final saved = (jsonDecode(jsonEncode(copy.save())) as Map).cast<String, Object?>();
        final again = await a.open();
        target = await b.open(wire);
        expect(await FileOperations(target).look(b.root), isNull, reason: 'nothing half is shown');
        copy = TreeCopy.restore(saved, await scan(again), b.root, betweenSystems: true, verify: true)!;
        await copy.run(again, ops(target));
      } else {
        await copy.run(source, ops(target));
      }
      expect((copy.unfit, copy.skipped, copy.changed), (0, 0, 0));
      expect(await _tree(target, b.root), wanted);
      if (source.traits.setsModified && target.traits.setsModified) {
        expect((await target.stat('${b.root}/many/1.txt')).modified?.toUtc(), date);
      }
      expect(hidden, isEmpty);
      final around = await target.list(RemotePath.parent(b.root));
      expect(around.where((f) => f.name.endsWith('.gatget.tmp')), isEmpty);
    });
  }

  for (final (l, r) in [
    ('smb', 'nextcloud'),
    ('sftp', 'smb'),
    ('phone', 'nextcloud'),
    ('phone', 'smb'),
    ('sftp', 'apache'),
  ]) {
    test('$l and $r stay the same: changes, conflicts, deletions, a break', () async {
      final a = sides[l]!, b = sides[r]!;
      final wire = await _Wire.to(b.port);
      var left = await a.open(), right = await b.open(wire);
      await left.makeDirectory(a.root);
      await right.makeDirectory(b.root);
      var saved = jsonEncode(SyncState().toJson());
      const rules = SyncRules(
        direction: SyncDirection.both,
        deletion: SyncDeletion.keep,
        conflict: SyncConflict.keepBoth,
        exchange: true,
      );
      Future<SyncReport> sync() async {
        late final SyncEngine engine;
        engine = SyncEngine(
          left: left,
          right: right,
          state: SyncState.fromJson((jsonDecode(saved) as Map).cast()),
          save: () async => saved = jsonEncode(engine.state.toJson()),
        );
        final plan = await engine.prepare(a.root, b.root, rules);
        expect(plan.alarms, isEmpty);
        return engine.run(plan);
      }

      Future<void> same() async => expect(await _tree(left, a.root), await _tree(right, b.root));
      (int, int, int, int) numbers(SyncReport s) => (s.toLeft, s.toRight, s.deleted, s.trouble.length);

      await _put(left, '${a.root}/one.txt', utf8.encode('one'));
      await _put(left, '${a.root}/sub/Übung.txt', utf8.encode('two'));
      await _put(left, '${a.root}/both.txt', utf8.encode('both'));
      await _put(left, '${a.root}/large.bin', _noise(9 * 1024 * 1024, 1));
      for (var i = 0; i < 8; i++) {
        await _put(left, '${a.root}/rest/$i', utf8.encode('$i'));
      }
      await _put(right, '${b.root}/there.txt', utf8.encode('there'));
      await _put(right, '${b.root}/both.txt', utf8.encode('both'));
      expect(numbers(await sync()), (1, 11, 0, 0));
      await same();
      expect(numbers(await sync()), (0, 0, 0, 0));

      // Everything at once, and in the middle of it the connection breaks.
      await _put(left, '${a.root}/one.txt', utf8.encode('one, changed'));
      await _put(left, '${a.root}/large.bin', _noise(9 * 1024 * 1024 + 5, 2));
      await _put(right, '${b.root}/there.txt', utf8.encode('there, changed'));
      await left.removeFile('${a.root}/rest/3');
      await right.removeFile('${b.root}/sub/Übung.txt');
      await _put(left, '${a.root}/both.txt', utf8.encode('from the left'));
      await _put(right, '${b.root}/both.txt', utf8.encode('from the right!'));
      wire.breaksAfter = 3 * 1024 * 1024;
      final broken = await sync();
      expect(broken.stopped, FileFailure.lost);
      wire.breaksAfter = null;
      (left, right) = (await a.open(), await b.open(wire));
      final whole = await sync();
      expect(whole.stopped, isNull);
      expect(whole.trouble, isEmpty);
      await same();
      final now = await _tree(left, a.root);
      String sum(List<int> c) => '${sha256.convert(c)}';
      expect(now['one.txt'], sum(utf8.encode('one, changed')));
      expect(now['there.txt'], sum(utf8.encode('there, changed')));
      expect(now['large.bin'], sum(_noise(9 * 1024 * 1024 + 5, 2)));
      expect(now.values, containsAll([sum(utf8.encode('from the left')), sum(utf8.encode('from the right!'))]));
      expect(now.keys, isNot(anyOf(contains('rest/3'), contains('sub/Übung.txt'))));
      // Deleted on one side: put aside on the other, not gone.
      expect((await _tree(left, a.root, all: true)).values, contains(sum(utf8.encode('two'))));
      expect((await _tree(right, b.root, all: true)).values, contains(sum(utf8.encode('3'))));
      expect(numbers(await sync()), (0, 0, 0, 0));
    });
  }
}
