import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/smb/bytes.dart';
import 'package:gatget_node/core/smb/ciphers.dart';
import 'package:gatget_node/core/smb/ntlm.dart';
import 'package:gatget_node/core/smb/smb.dart';
import 'package:gatget_node/core/smb/spnego.dart';
import 'package:pointycastle/export.dart' show KeyParameter, RC4Engine;

/// A server that keeps to the rules as far as the test wants it to.
final class _Server {
  _Server._(this._listener);
  final ServerSocket _listener;
  int get port => _listener.port;

  int dialect = SmbDialect.v210;
  int abilities = 0x4;
  int sessionFlags = 0;
  List<int> mechanisms = const [];

  /// Credits for every answer, whatever was asked for.
  int? credits;

  /// What the server says about the negotiation when asked again.
  Uint8List Function(Uint8List answer) again = (a) => a;

  /// Answers to the commands of a signed-in user.
  final answers = <int, (int, Uint8List)>{
    SmbCommand.echo: (0, _of([4, 0, 0, 0])),
    SmbCommand.logoff: (0, _of([4, 0, 0, 0])),
    SmbCommand.treeConnect: (0, _of([16, 0, 1, 0, ...List.filled(8, 0), 0xff, 0x01, 0x1f, 0])),
  };

  /// Whether the answer is signed, and what is done to it afterwards. `null`
  /// swallows it.
  bool Function(int command) signs = (_) => true;
  Uint8List? Function(int command, Uint8List message) last = (_, m) => m;

  /// Goes out before every answer, as it is.
  List<Uint8List> Function(int command, int id) before = (_, _) => const [];

  final asked = <int>[];

  static Uint8List _of(List<int> b) => Uint8List.fromList(b);

  static Future<_Server> start() async {
    final s = _Server._(await ServerSocket.bind('127.0.0.1', 0));
    s._listener.listen(s._serve);
    addTearDown(s._listener.close);
    return s;
  }

  static Uint8List header(int command, int id, int status, {int credits = 1, int session = 7, int flags = 1}) =>
      (ByteWriter()
            ..add([0xfe, 0x53, 0x4d, 0x42])
            ..u16(64)
            ..u16(1)
            ..u32(status)
            ..u16(command)
            ..u16(credits)
            ..u32(flags)
            ..u32(0)
            ..u64(id)
            ..u32(0)
            ..u32(5)
            ..u64(session)
            ..zeros(16))
          .take();

  static Uint8List frame(List<int> message) =>
      (ByteData(4)..setUint32(0, message.length)).buffer.asUint8List().followedBy(message).toList().asBytes;

  void _serve(Socket socket) {
    unawaited(socket.done.then((_) {}, onError: (Object _) {}));
    final kept = <int>[];
    final guid = List.generate(16, (i) => i);
    Uint8List? key;
    Uint8List sign(Uint8List m) => dialect == SmbDialect.v210
        ? _of(Hmac(sha256, key!).convert(m).bytes.sublist(0, 16))
        : AesCmac(deriveKey(key!, [...ascii.encode('SMB2AESCMAC'), 0], [...ascii.encode('SmbSign'), 0])).mac(m);

    socket.listen((data) {
      kept.addAll(data);
      while (kept.length >= 4) {
        final size = kept[1] << 16 | kept[2] << 8 | kept[3];
        if (kept.length < 4 + size) return;
        final r = ByteReader(_of(kept.sublist(4, 4 + size)));
        kept.removeRange(0, 4 + size);
        final command = r.u16(12), id = r.u64(24);
        asked.add(command);
        var status = 0;
        var isOver = false;
        final body = ByteWriter();
        switch (command) {
          case SmbCommand.negotiate:
            body
              ..u16(65)
              ..u16(1)
              ..u16(dialect)
              ..u16(0)
              ..add(guid)
              ..u32(abilities)
              ..u32(1 << 20)
              ..u32(1 << 20)
              ..u32(1 << 20)
              ..zeros(16)
              ..u16(128)
              ..u16(mechanisms.length)
              ..u32(0)
              ..add(mechanisms);
          case SmbCommand.sessionSetup:
            final wrapped = r.slice(r.u16(76), r.u16(78));
            final token = Uint8List.sublistView(wrapped, latin1.decode(wrapped).indexOf('NTLMSSP'));
            var reply = Uint8List(0);
            if (token[8] == 1) {
              status = NtStatus.moreProcessingRequired;
              reply = Spnego.second(_challenge(), Uint8List(16));
            } else {
              isOver = true;
              final t = ByteReader(token);
              final nt = t.slice(t.u32(24), t.u16(20));
              final base = Hmac(md5, Ntlm.ownerKey('tester', '', 'right')).convert(nt.sublist(0, 16)).bytes;
              key = (RC4Engine()..init(false, KeyParameter(_of(base)))).process(t.slice(t.u32(56), t.u16(52)));
            }
            body
              ..u16(9)
              ..u16(isOver ? sessionFlags : 0)
              ..u16(72)
              ..u16(reply.length)
              ..add(reply);
          case SmbCommand.ioctl when r.u32(68) == 0x00140204:
            final said = ByteWriter()
              ..u32(abilities)
              ..add(guid)
              ..u16(1)
              ..u16(dialect);
            final told = again(said.take());
            body
              ..u16(49)
              ..u16(0)
              ..u32(0x00140204)
              ..zeros(24)
              ..u32(112)
              ..u32(told.length)
              ..u64(0)
              ..add(told);
          default:
            final (s, b) = answers[command] ?? (NtStatus.notSupported, _of([9, 0, 0, 0, 0, 0, 0, 0, 0]));
            status = s;
            body.add(b);
        }
        final signed = key != null && signs(command);
        final message = _of([
          ...header(command, id, status, credits: credits ?? max(1, r.u16(14)), flags: signed ? 9 : 1),
          ...body.take(),
        ]);
        if (signed) message.setAll(48, sign(message));
        for (final b in before(command, id)) {
          socket.add(frame(b));
        }
        final out = last(command, message);
        if (out != null) socket.add(frame(out));
      }
    }, onError: (Object _) {});
  }

  static Uint8List _challenge() =>
      (ByteWriter()
            ..add([...ascii.encode('NTLMSSP'), 0, 2, 0, 0, 0])
            ..zeros(8)
            ..u32(0xe28a8233)
            ..add([1, 2, 3, 4, 5, 6, 7, 8])
            ..zeros(8)
            ..u16(4)
            ..u16(4)
            ..u32(56)
            ..zeros(8)
            ..zeros(4))
          .take();
}

extension on List<int> {
  Uint8List get asBytes => Uint8List.fromList(this);
}

Matcher _fails(SmbFailure kind) => throwsA(isA<SmbException>().having((e) => e.kind, 'kind', kind));

void main() {
  late _Server server;
  setUp(() async => server = await _Server.start());

  Future<SmbClient> connect({
    String password = 'right',
    bool guest = false,
    SmbEncryption encryption = SmbEncryption.whenPossible,
    Duration timeout = const Duration(seconds: 5),
    Duration patience = const Duration(seconds: 5),
    int? port,
    SmbProgress? onStep,
  }) async {
    final c = await SmbClient.connect(
      SmbLogin(
        host: '127.0.0.1',
        port: port ?? server.port,
        user: 'tester',
        password: password,
        guest: guest,
        encryption: encryption,
        timeout: timeout,
        patience: patience,
      ),
      onStep: onStep,
    );
    addTearDown(c.close);
    return c;
  }

  for (final dialect in [SmbDialect.v210, SmbDialect.v300, SmbDialect.v302]) {
    test('${SmbDialect.name(dialect)}: signs in, asks again, works', () async {
      server.dialect = dialect;
      final steps = <String>[];
      final c = await connect(onStep: (s, fact) => steps.add(s.name));
      expect(steps, ['name', 'port', 'negotiation', 'signIn']);
      expect((c.session.dialect, c.session.isEncrypted, c.session.isGuest), (dialect, false, false));
      await c.echo();
      expect(server.asked, [0, 1, 1, 3, 11, 13]);
      await c.close();
      expect((c.isClosed, c.problem), (true, null));
      await expectLater(c.echo(), _fails(SmbFailure.lost));
    });
  }

  group('a greeting', () {
    test('says the version and never signs in', () async {
      server.dialect = SmbDialect.v302;
      expect(await SocketTransport.greet('127.0.0.1', port: server.port), '3.0.2');
      expect(server.asked, [SmbCommand.negotiate]);
    });

    test('finds nothing in what is no server of SMB, or in silence', () async {
      final other = await ServerSocket.bind('127.0.0.1', 0);
      addTearDown(other.close);
      other.listen((s) => s.add(ascii.encode('SSH-2.0-OpenSSH_9.6\r\n')));
      const short = Duration(milliseconds: 300);
      await expectLater(
        SocketTransport.greet('127.0.0.1', port: other.port, timeout: short),
        throwsA(isA<SmbException>()),
      );
      final silent = await ServerSocket.bind('127.0.0.1', 0);
      addTearDown(silent.close);
      silent.listen((s) => s.listen((_) {}, onError: (Object _) {}));
      await expectLater(
        SocketTransport.greet('127.0.0.1', port: silent.port, timeout: short),
        _fails(SmbFailure.timeout),
      );
    });
  });

  group('a server that is not who it says', () {
    test('does not know the password: its signature is wrong', () async {
      await expectLater(connect(password: 'other'), _fails(SmbFailure.integrity));
    });

    test('leaves out the signature of the sign-in', () async {
      server.signs = (c) => c != SmbCommand.sessionSetup;
      await expectLater(connect(), _fails(SmbFailure.integrity));
    });

    test('takes the user for a guest', () async {
      for (final flags in [1, 2, 3]) {
        server.sessionFlags = flags;
        await expectLater(connect(), _fails(SmbFailure.guestRefused));
      }
      final c = await connect(guest: true);
      expect((c.session.isGuest, c.session.protection), (true, 'none'));
      await expectLater(
        connect(guest: true, encryption: SmbEncryption.required),
        _fails(SmbFailure.encryptionUnsupported),
      );
    });

    test('answers without a signature, or with a wrong one, later on', () async {
      final c = await connect();
      server.signs = (_) => false;
      await expectLater(c.echo(), _fails(SmbFailure.integrity));
      expect((c.isClosed, c.problem?.kind), (true, SmbFailure.integrity));
      server.signs = (_) => true;
      final d = await connect();
      server.last = (_, m) => m..[70 - 4] ^= 1;
      await expectLater(d.echo(), _fails(SmbFailure.integrity));
      expect(d.isClosed, isTrue);
    });

    test('changed the negotiation of the versions before 3.1.1', () async {
      for (final dialect in [SmbDialect.v210, SmbDialect.v300]) {
        server.dialect = dialect;
        // More abilities, another server, another version; or nothing at all.
        for (final at in [0, 4, 20, 22]) {
          server.again = (a) => a..[a.length > at ? at : 0] ^= 0x40;
          await expectLater(connect(), _fails(SmbFailure.integrity), reason: '$at');
        }
        server.again = (_) => Uint8List(0);
        await expectLater(connect(), _fails(SmbFailure.integrity));
      }
    });

    test('refuses to repeat the negotiation of 3.0', () async {
      server
        ..dialect = SmbDialect.v300
        ..last = (command, m) => command == SmbCommand.ioctl ? null : m;
      await expectLater(connect(patience: const Duration(seconds: 1)), _fails(SmbFailure.lost));
    });
  });

  group('before the sign-in', () {
    test('a server without encryption, though it is wanted, hears nothing of the user', () async {
      await expectLater(connect(encryption: SmbEncryption.required), _fails(SmbFailure.encryptionUnsupported));
      expect(server.asked, [SmbCommand.negotiate]);
      server.dialect = SmbDialect.v300;
      await expectLater(connect(encryption: SmbEncryption.required), _fails(SmbFailure.encryptionUnsupported));
      expect(server.asked, [SmbCommand.negotiate, SmbCommand.negotiate]);
    });

    test('nor does one that only takes Kerberos, or speaks a version nobody offered', () async {
      server.mechanisms = [
        ...[0x60, 0x1b, 0x06, 0x06, 0x2b, 0x06, 0x01, 0x05, 0x05, 0x02, 0xa0, 0x11, 0x30, 0x0f, 0xa0, 0x0d, 0x30, 0x0b],
        ...[0x06, 0x09, 0x2a, 0x86, 0x48, 0x86, 0xf7, 0x12, 0x01, 0x02, 0x02],
      ];
      await expectLater(connect(), _fails(SmbFailure.authUnsupported));
      server.mechanisms = const [];
      for (final d in [0x0202, 0x02ff, 0x0312, 0]) {
        server.dialect = d;
        await expectLater(connect(), _fails(SmbFailure.dialectRefused));
      }
      // 3.1.1 without the hash that protects it.
      server.dialect = SmbDialect.v311;
      await expectLater(connect(), _fails(SmbFailure.protocol));
      expect(server.asked, everyElement(SmbCommand.negotiate));
    });
  });

  group('the rules of a conversation', () {
    test('"it takes longer" is waited for, and is no answer', () async {
      server.before = (command, id) =>
          command != SmbCommand.echo ? const [] : [_Server.header(command, id, NtStatus.pending, credits: 0, flags: 3)];
      final c = await connect();
      await c.echo();
      expect(c.isClosed, isFalse);
      // Without the mark of such an answer it is an unsigned one.
      server.before = (command, id) => [_Server.header(command, id, NtStatus.pending)];
      await expectLater(c.echo(), _fails(SmbFailure.integrity));
    });

    test('a break of a lock means nothing', () async {
      server.before = (command, _) => [_Server.header(0x12, -1, 0), if (command == 13) _Server.header(0x12, -1, 0)];
      final c = await connect();
      await c.echo();
    });

    test('answers to nothing, twice, or to something else', () async {
      for (final wrong in [
        (int c, int id) => (c, id + 5),
        (int c, int id) => (SmbCommand.read, id),
        (int c, int id) => (c, 0),
      ]) {
        server.before = (_, _) => const [];
        final c = await connect();
        server.before = (command, id) {
          final (a, b) = wrong(command, id);
          return [_Server.header(a, b, 0, flags: 9)];
        };
        await expectLater(c.echo(), _fails(SmbFailure.protocol));
        expect(c.isClosed, isTrue);
      }
    });

    test('a server that lends no credits is left, not asked for ever', () async {
      final c = await connect();
      server.credits = 0;
      final all = [for (var i = 0; i < 600; i++) c.echo().then((_) => true, onError: (Object e) => e is! SmbException)];
      expect(await Future.wait(all).timeout(const Duration(seconds: 20)), contains(false));
      expect(c.isClosed, isTrue);
    });

    test('with one credit at a time everything still arrives', () async {
      server.credits = 1;
      final c = await connect();
      await Future.wait([for (var i = 0; i < 300; i++) c.echo()]);
    });

    test('a session that is over ends the connection, signed or not', () async {
      for (final signed in [true, false]) {
        server
          ..answers[SmbCommand.echo] = (NtStatus.userSessionDeleted, Uint8List(9)..[0] = 9)
          ..signs = (c) => signed || c != SmbCommand.echo;
        final c = await connect();
        await expectLater(c.echo(), _fails(SmbFailure.lost));
        expect(c.isClosed, isTrue);
      }
    });

    test('silence', () async {
      final c = await connect(patience: const Duration(milliseconds: 500));
      server.last = (_, _) => null;
      await expectLater(Future.wait([c.echo(), c.echo()]), _fails(SmbFailure.lost));
      await expectLater(connect(timeout: const Duration(milliseconds: 500)), _fails(SmbFailure.timeout));
    });
  });

  test('whatever arrives instead of an answer ends in an error of ours', () async {
    // Every place of every answer up to the first share, cut or changed.
    final random = Random(3);
    for (var i = 0; i < 400; i++) {
      final at = random.nextInt(6), cut = random.nextBool();
      final seed = random.nextInt(1 << 30);
      var count = 0;
      server
        ..dialect = i.isEven ? SmbDialect.v210 : SmbDialect.v300
        ..last = (_, m) {
          if (count++ != at) return m;
          final r = Random(seed);
          if (cut) return Uint8List.sublistView(m, 0, 8 + r.nextInt(m.length - 8));
          for (var k = 0; k < 3; k++) {
            m[r.nextInt(m.length)] = r.nextInt(256);
          }
          return m;
        };
      try {
        final c = await connect(timeout: const Duration(seconds: 2), patience: const Duration(seconds: 2));
        await c.echo();
        await c.close();
      } on SmbException {
        // The only thing that may come out.
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  group('something else listens there', () {
    Future<int> says(List<int> bytes, {bool hangsUp = false}) async {
      final s = await ServerSocket.bind('127.0.0.1', 0);
      addTearDown(s.close);
      s.listen((c) {
        unawaited(c.done.then((_) {}, onError: (Object _) {}));
        c.listen((_) {
          if (bytes.isNotEmpty) c.add(bytes);
          if (hangsUp) c.destroy();
        }, onError: (Object _) {});
      });
      return s.port;
    }

    test('and is told apart', () async {
      Future<void> check(List<int> bytes, SmbFailure kind, {bool hangsUp = false}) async => expectLater(
        connect(
          port: await says(bytes, hangsUp: hangsUp),
          timeout: const Duration(seconds: 1),
        ),
        _fails(kind),
        reason: '$bytes',
      );
      await check(ascii.encode('HTTP/1.1 400 Bad Request\r\n\r\n'), SmbFailure.notSmb);
      await check(ascii.encode('SSH-2.0-OpenSSH_9.6\r\n'), SmbFailure.notSmb);
      await check([0, 0, 0, 40, ...List.filled(40, 0x41)], SmbFailure.notSmb);
      // More than any answer to an offer: nothing is set aside for it.
      await check([0, 0xff, 0xff, 0xff], SmbFailure.notSmb);
      await check([0, 0, 0, 40, 0xff, 0x53, 0x4d, 0x42, ...List.filled(36, 0)], SmbFailure.smb1Only);
      await check([], SmbFailure.timeout);
      await check([], SmbFailure.dialectRefused, hangsUp: true);
    });

    test('or nobody does', () async {
      final s = await ServerSocket.bind('127.0.0.1', 0);
      final port = s.port;
      await s.close();
      await expectLater(connect(port: port), _fails(SmbFailure.notReachable));
      await expectLater(connect(port: 70000), _fails(SmbFailure.notReachable));
    });
  });

  test('no secret in anything that could be shown', () {
    const login = SmbLogin(host: 'nas.example', user: 'me', password: 'secret');
    expect('$login', 'SmbLogin(nas.example:445)');
  });
}
