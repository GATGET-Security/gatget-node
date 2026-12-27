import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'bytes.dart';
import 'ciphers.dart';
import 'ntlm.dart';
import 'smb_exception.dart';
import 'spnego.dart';
import 'transport.dart';

/// SMB over TCP (MS-SMB2): the negotiation, signing in, and then signatures,
/// encryption, credits and the pairing of answers with requests.
///
/// Every request is signed or encrypted, and so must be every answer. The
/// first one that is not, or that breaks the rules, ends the connection.
final class SocketTransport implements SmbTransport {
  SocketTransport._(this._socket, this._patience, this._onEnd) {
    _socket.setOption(SocketOption.tcpNoDelay, true);
    _incoming = _socket.listen(
      _receive,
      onError: (Object _) => _end(_hungUp),
      onDone: () => _end(_hungUp),
      cancelOnError: true,
    );
    unawaited(_socket.done.then((_) {}, onError: (Object _) => _end(_hungUp)));
    _watch = Timer.periodic(_patience ~/ 10, (_) => _checkPatience());
  }

  final Socket _socket;
  final Duration _patience;
  final void Function(SmbException? problem)? _onEnd;
  late final StreamSubscription<Uint8List> _incoming;
  late final Timer _watch;
  final _clock = Stopwatch()..start();
  Duration _heard = Duration.zero;

  @override
  late final SmbSession session;

  @override
  SmbException? problem;

  @override
  bool get isClosed => _closed;
  bool _closed = false;

  /// The most one answer holds, and what a server may do to our memory.
  static const maxPayload = 1024 * 1024;
  int _maxFrame = 256 * 1024;

  /// Credits to have in total: enough for several large requests at once.
  static const _wanted = 128;
  static const _mostCredits = 8192;
  static const _perCredit = 64 * 1024;

  int _credits = 1;
  int _lent = 0;
  int _begged = 0;
  int _next = 0;
  bool _large = false;

  final _waiting = Queue<_Request>();
  final _sent = <int, _Request>{};

  int _sessionId = 0;
  bool _established = false;
  bool _isPlain = false;
  bool _heardAnything = false;

  Uint8List Function(int id, Uint8List message, {required bool ours})? _sign;
  SmbCipher? _seal;
  SmbCipher? _open;
  int _nonce = 0;

  static const _header = 64;
  static const _envelope = 52;
  static const _fromServer = 0x1, _isAsync = 0x2, _isSigned = 0x8;

  SmbException get _hungUp => _heardAnything
      ? const SmbException(SmbFailure.lost)
      : const SmbException(SmbFailure.dialectRefused, detail: 'the server hung up at the offer');

  /// [onEnd] hears of the end of the connection, whatever the reason.
  static Future<SocketTransport> connect(
    SmbLogin login, {
    SmbProgress? onStep,
    void Function(SmbException? problem)? onEnd,
  }) async {
    if (login.guest && login.encryption == SmbEncryption.required) {
      throw const SmbException(SmbFailure.encryptionUnsupported, detail: 'a guest has no key');
    }
    final t = SocketTransport._(await _reach(login, onStep), login.patience, onEnd);
    try {
      await t._handshake(login, onStep).timeout(login.timeout);
      return t;
    } on TimeoutException {
      t._end(const SmbException(SmbFailure.timeout));
      throw const SmbException(SmbFailure.timeout, detail: 'no answer');
    } on SmbException catch (e) {
      t._end(e);
      rethrow;
    } on Object catch (e) {
      final problem = SmbException.protocol('sign-in: ${e.runtimeType}');
      t._end(problem);
      throw problem;
    }
  }

  static Future<Socket> _reach(SmbLogin login, SmbProgress? onStep) async {
    final List<InternetAddress> found;
    try {
      found = await InternetAddress.lookup(login.host).timeout(login.timeout);
    } on Object {
      throw const SmbException(SmbFailure.notReachable, detail: 'name');
    }
    if (found.isEmpty) throw const SmbException(SmbFailure.notReachable, detail: 'name');
    onStep?.call(SmbStep.name, found.first.address);
    try {
      // Closed when the connection ends.
      // ignore: close_sinks
      final socket = await Socket.connect(login.host, login.port, timeout: login.timeout);
      onStep?.call(SmbStep.port, '${login.port}');
      return socket;
    } on SocketException catch (e) {
      final code = e.osError?.errorCode;
      // Without a number it is the one of Dart: nobody answered in time.
      throw code == null || code == 110 || code == 60
          ? const SmbException(SmbFailure.timeout, detail: 'port')
          : SmbException(SmbFailure.notReachable, detail: 'port, error $code');
    } on Object {
      // A port no computer has.
      throw const SmbException(SmbFailure.notReachable, detail: 'port');
    }
  }

  // --- Beginning ----------------------------------------------------------------

  /// The offer of this app and what the server makes of it.
  Future<({_Exchange hello, ByteReader r, int dialect, int can, Uint8List guid})> _negotiate(
    List<int> dialects,
    Random random,
  ) async {
    Uint8List some(int n) => Uint8List.fromList(List.generate(n, (_) => random.nextInt(256)));
    // A new one every time: it would show that it is the same device.
    final guid = some(16);
    // Large requests, and encryption for the versions that ask this way.
    final can = dialects.any((d) => d >= SmbDialect.v300) ? 0x44 : 0x04;
    final hello = await _exchange(SmbCommand.negotiate, _offer(dialects, can, guid, some(32)));
    if (hello.status != NtStatus.success) {
      throw SmbException(
        hello.status == NtStatus.notSupported ? SmbFailure.dialectRefused : SmbFailure.protocol,
        status: hello.status,
        detail: 'negotiation',
      );
    }
    final r = ByteReader(hello.answer);
    if (r.u16(_header) != 65) throw const SmbException.protocol('negotiation');
    final dialect = r.u16(_header + 4);
    if (!dialects.contains(dialect)) {
      throw SmbException(SmbFailure.dialectRefused, detail: SmbDialect.name(dialect));
    }
    return (hello: hello, r: r, dialect: dialect, can: can, guid: guid);
  }

  /// Asks which version a server speaks, such as `3.1.1`, and hangs up. No
  /// name, no password and no sign-in: this only tells whether the app could
  /// use the server. Throws [SmbException] if not.
  static Future<String> greet(String host, {int port = 445, Duration timeout = const Duration(seconds: 3)}) async {
    final login = SmbLogin(host: host, port: port, timeout: timeout);
    final t = SocketTransport._(await _reach(login, null), timeout * 2, null);
    try {
      final (hello: _, :r, :dialect, can: _, guid: _) = await t
          ._negotiate(login.dialects, Random.secure())
          .timeout(timeout);
      if (!Spnego.offersNtlm(r.slice(r.u16(_header + 56), r.u16(_header + 58)))) {
        throw const SmbException(SmbFailure.authUnsupported);
      }
      return SmbDialect.name(dialect);
    } on TimeoutException {
      throw const SmbException(SmbFailure.timeout, detail: 'no answer');
    } on SmbException {
      rethrow;
    } on Object catch (e) {
      throw SmbException.protocol('greeting: ${e.runtimeType}');
    } finally {
      t._end(const SmbException(SmbFailure.lost));
    }
  }

  Future<void> _handshake(SmbLogin login, SmbProgress? onStep) async {
    final random = Random.secure();
    final (:hello, :r, :dialect, :can, :guid) = await _negotiate(login.dialects, random);
    const signingRequired = 2;
    final abilities = r.u32(_header + 24);
    _large = abilities & 0x4 != 0;
    int most(int place) {
      final v = min(r.u32(_header + place), _large ? maxPayload : _perCredit);
      if (v < 4096) throw const SmbException.protocol('sizes');
      return v;
    }

    var cipher = 0, signature = dialect < SmbDialect.v300 ? 0 : 1;
    var hash = Uint8List(64);
    void remember(Uint8List message) => hash = Uint8List.fromList(sha512.convert([...hash, ...message]).bytes);
    if (dialect == SmbDialect.v311) {
      (:cipher, :signature) = _agreed(r);
      remember(hello.question);
      remember(hello.answer);
    } else if (dialect >= SmbDialect.v300 && abilities & 0x40 != 0) {
      cipher = 1;
    }
    if (cipher == 0 && login.encryption == SmbEncryption.required) {
      throw SmbException(SmbFailure.encryptionUnsupported, detail: 'SMB ${SmbDialect.name(dialect)}');
    }
    final protection = cipher != 0
        ? const ['', 'AES-128-CCM', 'AES-128-GCM', 'AES-256-CCM', 'AES-256-GCM'][cipher]
        : const ['HMAC-SHA256', 'AES-128-CMAC', 'AES-128-GMAC'][signature];
    onStep?.call(SmbStep.negotiation, '${SmbDialect.name(dialect)}, $protection');
    if (!Spnego.offersNtlm(r.slice(r.u16(_header + 56), r.u16(_header + 58)))) {
      throw const SmbException(SmbFailure.authUnsupported, detail: 'no NTLM, probably only Kerberos');
    }

    final (:user, :domain) = login.guest ? (user: 'guest', domain: '') : splitUser(login.user, login.domain);
    final ntlm = Ntlm(
      user: user,
      domain: domain,
      password: login.guest ? '' : login.password,
      target: 'cifs/${login.host}',
      random: random,
    );
    Future<_Exchange> setup(Uint8List token) async {
      final body = ByteWriter()
        ..u16(25)
        ..u8(0)
        ..u8(signingRequired)
        ..zeros(8)
        ..u16(_header + 24)
        ..u16(token.length)
        ..u64(login.previousSession)
        ..add(token);
      final x = await _exchange(SmbCommand.sessionSetup, body.take());
      remember(x.question);
      return x;
    }

    final first = await setup(Spnego.first(ntlm.hello));
    if (first.status != NtStatus.moreProcessingRequired) {
      if (NtStatus.isError(first.status)) throw refusal(first.status, 'sign-in');
      throw const SmbException.protocol('sign-in without a question');
    }
    remember(first.answer);
    final asked = ByteReader(first.answer);
    _sessionId = asked.u64(40);
    final proof = ntlm.answer(Spnego.token(asked.slice(asked.u16(_header + 4), asked.u16(_header + 6))));
    final last = await setup(Spnego.second(proof, ntlm.sign(Spnego.offers)));
    if (last.status != NtStatus.success) {
      if (NtStatus.isError(last.status)) throw refusal(last.status, 'sign-in');
      throw const SmbException.protocol('sign-in');
    }
    final flags = ByteReader(last.answer).u16(_header + 2);
    final isGuest = flags & 3 != 0;
    if (isGuest) {
      // A server that does not know the user may take anybody for a guest.
      // Whoever sits in between could say so as well, to get at our files.
      if (!login.guest) throw const SmbException(SmbFailure.guestRefused);
      _isPlain = true;
    } else {
      _makeKeys(ntlm.sessionKey, dialect, cipher: cipher, signature: signature, hash: hash);
      if (cipher == 0 && flags & 4 != 0) throw const SmbException(SmbFailure.encryptionRequired);
      // For 3.1.1 this proves the whole negotiation: the keys come from it.
      if (!_isRight(last.answer)) throw const SmbException(SmbFailure.integrity, detail: 'sign-in');
    }
    final asks = dialect != SmbDialect.v311 && !isGuest;
    session = SmbSession(
      id: _sessionId,
      dialect: dialect,
      protection: isGuest ? 'none' : protection,
      isEncrypted: _seal != null,
      isGuest: isGuest,
      maxTransact: most(28),
      maxRead: most(32),
      maxWrite: most(36),
      question: !asks
          ? null
          : (ByteWriter()
                  ..u32(can)
                  ..add(guid)
                  ..u16(signingRequired)
                  ..u16(login.dialects.length)
                  ..add([
                    for (final d in login.dialects) ...[d & 0xff, d >> 8],
                  ]))
                .take(),
      expected: !asks
          ? null
          : (ByteWriter()
                  ..u32(abilities)
                  ..add(r.slice(_header + 8, 16))
                  ..u16(r.u16(_header + 2))
                  ..u16(dialect))
                .take(),
    );
    _maxFrame = maxPayload + 64 * 1024;
    _established = true;
    onStep?.call(SmbStep.signIn, isGuest ? 'guest' : '');
  }

  static Uint8List _offer(List<int> dialects, int can, Uint8List guid, Uint8List salt) {
    final newest = dialects.contains(SmbDialect.v311);
    // Counted from the header, which is a multiple of eight as well.
    final places = 36 + 2 * dialects.length, contexts = places + 7 & ~7;
    final w = ByteWriter()
      ..u16(36)
      ..u16(dialects.length)
      ..u16(2)
      ..u16(0)
      ..u32(can)
      ..add(guid)
      ..u32(newest ? _header + contexts : 0)
      ..u32(newest ? 3 : 0);
    dialects.forEach(w.u16);
    if (!newest) return w.take();
    void context(int type, List<int> data) {
      w
        ..align(8)
        ..u16(type)
        ..u16(data.length)
        ..u32(0)
        ..add(data);
    }

    context(1, [1, 0, 32, 0, 1, 0, ...salt]);
    context(2, [4, 0, 2, 0, 4, 0, 1, 0, 3, 0]);
    // GMAC first: here it is several times as fast as CMAC.
    context(8, [2, 0, 2, 0, 1, 0]);
    return w.take();
  }

  /// What a server of 3.1.1 chose.
  static ({int cipher, int signature}) _agreed(ByteReader r) {
    var cipher = 0, signature = 1;
    var hashed = false;
    var at = r.u32(_header + 60);
    final count = r.u16(_header + 6);
    if (count > 32) throw const SmbException.protocol('negotiation');
    for (var i = 0; i < count; i++) {
      final data = ByteReader(r.slice(at + 8, r.u16(at + 2)));
      switch (r.u16(at)) {
        case 1:
          if (data.u16(0) != 1 || data.u16(4) != 1) throw const SmbException.protocol('hash of the negotiation');
          hashed = true;
        case 2:
          cipher = data.u16(2);
          if (data.u16(0) != 1 || cipher > 4) throw const SmbException.protocol('cipher');
        case 8:
          signature = data.u16(2);
          if (data.u16(0) != 1 || signature != 1 && signature != 2) throw const SmbException.protocol('signature');
      }
      at += 8 + data.length + 7 & ~7;
    }
    if (!hashed) throw const SmbException.protocol('hash of the negotiation');
    return (cipher: cipher, signature: signature);
  }

  /// `DOMAIN\user`. A name with an @ goes to the server as a whole, which
  /// knows better where to cut it.
  static ({String user, String domain}) splitUser(String user, String domain) {
    final at = user.indexOf(r'\');
    if (domain.isNotEmpty || at < 0) return (user: user, domain: domain);
    return (user: user.substring(at + 1), domain: user.substring(0, at));
  }

  void _makeKeys(Uint8List key, int dialect, {required int cipher, required int signature, required Uint8List hash}) {
    if (dialect < SmbDialect.v300) {
      _sign = (id, message, {required ours}) =>
          Uint8List.fromList(Hmac(sha256, key).convert(message).bytes.sublist(0, 16));
      return;
    }
    List<int> z(String s) => [...s.codeUnits, 0];
    final isNew = dialect == SmbDialect.v311;
    Uint8List derive(String label, String older, String context, [int length = 16]) =>
        deriveKey(key, z(isNew ? label : older), isNew ? hash : z(context), length: length);

    final signing = derive('SMBSigningKey', 'SMB2AESCMAC', 'SmbSign');
    if (signature == 2) {
      final gmac = AesGcm(signing);
      _sign = (id, message, {required ours}) {
        // The number of the message and who sent it: never twice the same.
        final nonce = Uint8List(12);
        ByteData.sublistView(nonce)
          ..setInt64(0, id, Endian.little)
          ..setUint32(8, ours ? 0 : 1, Endian.little);
        return gmac.mac(nonce, message);
      };
    } else {
      final cmac = AesCmac(signing);
      _sign = (id, message, {required ours}) => cmac.mac(message);
    }
    if (cipher == 0) return;
    final length = cipher > 2 ? 32 : 16;
    SmbCipher make(Uint8List k) => cipher.isEven ? AesGcm(k) : AesCcm(k);
    _seal = make(derive('SMBC2SCipherKey', 'SMB2AESCCM', 'ServerIn ', length));
    _open = make(derive('SMBS2CCipherKey', 'SMB2AESCCM', 'ServerOut', length));
  }

  Future<_Exchange> _exchange(int command, Uint8List body) async {
    final request = _Request(command, body, null, 0, 1, _clock.elapsed);
    _waiting.add(request);
    _pump();
    final reply = await request.done.future;
    return _Exchange(request.message!, reply.message, reply.status);
  }

  // --- Sending ------------------------------------------------------------------

  @override
  Future<SmbReply> send(int command, Uint8List body, {int tree = 0, Uint8List? data, int answer = 0}) {
    if (_closed) return Future.error(problem ?? const SmbException(SmbFailure.lost));
    final most = max(data?.length ?? 0, answer);
    if (most > (_large ? maxPayload : _perCredit)) {
      return Future.error(const SmbException(SmbFailure.unsupported, detail: 'request too large'));
    }
    final charge = max(1, (most + _perCredit - 1) ~/ _perCredit);
    final request = _Request(command, body, data, tree, charge, _clock.elapsed);
    _waiting.add(request);
    _pump();
    return request.done.future;
  }

  void _pump() {
    while (!_closed && _waiting.isNotEmpty && _waiting.first.charge <= _credits) {
      _transmit(_waiting.removeFirst());
    }
    if (_closed || _waiting.isEmpty || _sent.isNotEmpty) return;
    // Nothing is on its way that could bring more: ask for them alone.
    if (_credits < 1 || ++_begged > 8) return _end(const SmbException.protocol('no credits'));
    final echo = _Request(SmbCommand.echo, Uint8List.fromList([4, 0, 0, 0]), null, 0, 1, _clock.elapsed);
    echo.done.future.ignore();
    _transmit(echo, credits: _waiting.first.charge);
  }

  void _transmit(_Request q, {int credits = 0}) {
    final cipher = _established ? _seal : null;
    final start = 4 + (cipher == null ? 0 : _envelope);
    final data = q.data;
    final size = _header + q.body.length + (data?.length ?? 0);
    final frame = Uint8List(start + size);
    final head = ByteData.sublistView(frame, start);
    final id = _next;
    _next += q.charge;
    _credits -= q.charge;
    _lent += q.charge;
    final signs = _established && !_isPlain && cipher == null;
    head
      ..setUint32(0, 0xfe534d42)
      ..setUint16(4, _header, Endian.little)
      // Without large requests the field does not exist.
      ..setUint16(6, _large ? q.charge : 0, Endian.little)
      ..setUint16(12, q.command, Endian.little)
      ..setUint16(14, max(credits, q.charge + max(0, _wanted - _credits - _lent)), Endian.little)
      ..setUint32(16, signs ? _isSigned : 0, Endian.little)
      ..setInt64(24, id, Endian.little)
      ..setUint32(36, q.tree, Endian.little)
      ..setInt64(40, _sessionId, Endian.little);
    frame.setAll(start + _header, q.body);
    if (data != null) frame.setAll(start + _header + q.body.length, data);
    final message = Uint8List.sublistView(frame, start);
    if (signs) message.setAll(48, _sign!(id, message, ours: true));
    if (!_established) q.message = message;
    if (cipher != null) _encrypt(cipher, frame, size);
    ByteData.sublistView(frame).setUint32(0, frame.length - 4);
    q
      ..data = null
      ..since = _clock.elapsed;
    _sent[id] = q;
    _socket.add(frame);
  }

  void _encrypt(SmbCipher cipher, Uint8List frame, int size) {
    // The keys are for this session only, so counting never repeats.
    final nonce = Uint8List(cipher.nonceLength);
    ByteData.sublistView(nonce).setInt64(0, ++_nonce, Endian.little);
    ByteData.sublistView(frame, 4)
      ..setUint32(0, 0xfd534d42)
      ..setUint32(36, size, Endian.little)
      ..setUint16(42, 1, Endian.little)
      ..setInt64(44, _sessionId, Endian.little);
    frame.setAll(4 + 20, nonce);
    final tag = cipher.seal(nonce, Uint8List.sublistView(frame, 4 + 20, 4 + _envelope), frame, 4 + _envelope);
    frame.setAll(4 + 4, tag);
  }

  // --- Receiving ----------------------------------------------------------------

  final _length = Uint8List(4);
  int _lengthAt = 0;
  Uint8List? _frame;
  int _frameAt = 0;

  void _receive(Uint8List chunk) {
    _heard = _clock.elapsed;
    try {
      for (var at = 0; at < chunk.length && !_closed;) {
        final frame = _frame;
        if (frame == null) {
          _length[_lengthAt++] = chunk[at++];
          if (_lengthAt < 4) continue;
          _lengthAt = 0;
          _begin();
          continue;
        }
        final n = min(chunk.length - at, frame.length - _frameAt);
        frame.setRange(_frameAt, _frameAt + n, chunk, at);
        at += n;
        _frameAt += n;
        if (_frameAt == frame.length) {
          _frame = null;
          _process(frame);
        }
      }
    } on SmbException catch (e) {
      _end(e);
    } on Object catch (e) {
      _end(SmbException.protocol('answer: ${e.runtimeType}'));
    }
  }

  SmbException _nonsense(String what) =>
      SmbException(_heardAnything ? SmbFailure.protocol : SmbFailure.notSmb, detail: what);

  void _begin() {
    final size = _length[1] << 16 | _length[2] << 8 | _length[3];
    // The sign of life of NetBIOS.
    if (_length[0] == 0x85 && size == 0) return;
    if (_length[0] != 0 || size > _maxFrame || size < 8) throw _nonsense('length of an answer');
    _frame = Uint8List(size);
    _frameAt = 0;
  }

  void _process(Uint8List frame) {
    var message = frame;
    var r = ByteReader(message);
    final secret = r.u32(0) == 0x424d53fd;
    if (secret) {
      message = _decrypt(r);
      r = ByteReader(message);
    }
    if (r.u32(0) == 0x424d53ff) throw const SmbException(SmbFailure.smb1Only);
    if (r.u32(0) != 0x424d53fe) throw _nonsense('kind of an answer');
    _heardAnything = true;
    final status = r.u32(8), flags = r.u32(16), id = r.u64(24);
    // A break of a lock on the content. There are none here, so it means
    // nothing, whoever sent it.
    if (id == -1) return;
    if (r.u16(4) != _header || flags & _fromServer == 0 || r.u32(20) != 0) throw const SmbException.protocol('header');
    final q = _sent[id];
    if (q == null || r.u16(12) != q.command) throw const SmbException.protocol('answer to nothing');

    final checks = _established && !_isPlain;
    if (checks && _open != null && !secret) {
      _checkEnd(status);
      throw const SmbException(SmbFailure.integrity, detail: 'answer in the clear');
    }
    final granted = r.u16(14);
    if (status == NtStatus.pending && flags & _isAsync != 0) {
      // "It takes longer". May come without a signature, and does nothing but
      // wait on; not for ever, see [_checkPatience].
      _grant(granted);
      return _pump();
    }
    if (checks && !secret && !_isRight(message)) {
      _checkEnd(status);
      throw const SmbException(SmbFailure.integrity, detail: 'signature');
    }
    if (checks && r.u64(40) != _sessionId) throw const SmbException.protocol('session');
    _sent.remove(id);
    _lent -= q.charge;
    _grant(granted);
    if (q.command != SmbCommand.echo) _begged = 0;
    if (_established) {
      try {
        _checkEnd(status);
      } on SmbException catch (e) {
        q.done.completeError(e);
        rethrow;
      }
    }
    q.done.complete(SmbReply(status, message, _credits + _lent));
    _pump();
  }

  /// A session the server has forgotten has no keys any more. That it is
  /// over is all such an answer can cause.
  void _checkEnd(int status) {
    if (status == NtStatus.userSessionDeleted || status == NtStatus.networkSessionExpired) throw refusal(status);
  }

  void _grant(int credits) => _credits = min(_mostCredits, _credits + credits);

  bool _isRight(Uint8List message) {
    final r = ByteReader(message);
    if (r.u32(16) & _isSigned == 0) return false;
    final theirs = Uint8List.fromList(r.slice(48, 16));
    message.fillRange(48, 64, 0);
    return sameSecret(theirs, _sign!(r.u64(24), message, ours: false));
  }

  Uint8List _decrypt(ByteReader r) {
    final cipher = _open;
    if (cipher == null || !_established) throw const SmbException.protocol('encrypted without a key');
    final size = r.length - _envelope;
    if (size < _header || r.u32(36) != size || r.u16(42) != 1 || r.u64(44) != _sessionId) {
      throw const SmbException(SmbFailure.integrity, detail: 'envelope');
    }
    final tag = cipher.open(r.slice(20, cipher.nonceLength), r.slice(20, 32), r.bytes, _envelope);
    if (!sameSecret(tag, r.slice(4, 16))) throw const SmbException(SmbFailure.integrity, detail: 'encryption');
    return r.slice(_envelope, size);
  }

  // --- Ending -------------------------------------------------------------------

  /// The server may be silent for [_patience] while something is asked of it.
  /// As long as anything arrives it is there, but not for ever.
  void _checkPatience() {
    final now = _clock.elapsed;
    for (final q in _sent.values) {
      final silent = now - (q.since > _heard ? q.since : _heard);
      if (silent > _patience || now - q.since > _patience * 4) {
        return _end(const SmbException(SmbFailure.lost, detail: 'no answer'));
      }
    }
  }

  void _end(SmbException e, {bool wanted = false}) {
    if (_closed) return;
    _closed = true;
    problem = wanted ? null : e;
    _watch.cancel();
    unawaited(_incoming.cancel().then((_) {}, onError: (Object _) {}));
    _socket.destroy();
    _sign = null;
    _seal = _open = null;
    _frame = null;
    final all = [..._sent.values, ..._waiting];
    _sent.clear();
    _waiting.clear();
    for (final q in all) {
      if (!q.done.isCompleted) q.done.completeError(e);
    }
    _onEnd?.call(problem);
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    try {
      await send(SmbCommand.logoff, Uint8List.fromList([4, 0, 0, 0])).timeout(const Duration(seconds: 2));
    } on Object {
      // It ends either way.
    }
    _end(const SmbException(SmbFailure.lost, detail: 'closed'), wanted: true);
  }
}

final class _Request {
  _Request(this.command, this.body, this.data, this.tree, this.charge, this.since);
  final int command;
  final Uint8List body;
  Uint8List? data;
  final int tree;
  final int charge;
  Duration since;

  /// As it was sent, only while signing in.
  Uint8List? message;
  final done = Completer<SmbReply>();
}

final class _Exchange {
  _Exchange(this.question, this.answer, this.status);
  final Uint8List question;
  final Uint8List answer;
  final int status;
}
