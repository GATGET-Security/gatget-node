import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';

import 'bytes.dart';
import 'isolate_transport.dart';
import 'smb_exception.dart';
import 'srvsvc.dart';
import 'transport.dart';

/// A share this session is connected to.
final class SmbTree {
  const SmbTree(this.id, this.name, {required this.isDisk, required this.isReadOnly});
  final int id;
  final String name;
  final bool isDisk;

  /// The share itself lets this user only read, whatever its files say.
  final bool isReadOnly;
}

/// What the server knows about a file or directory (MS-FSCC).
final class SmbInfo {
  const SmbInfo({
    required this.attributes,
    required this.size,
    required this.written,
    this.name = '',
    this.tag,
    this.id = 0,
  });
  final String name;
  final int attributes;
  final int size;

  /// Time of the last change of the content, in 100 ns since 1601.
  final int written;

  /// What a reparse point is, if that is known.
  final int? tag;

  /// Number of the file in its volume; 0 if the server has none.
  final int id;

  bool get isDirectory => attributes & SmbAttribute.directory != 0;
  bool get isHidden => attributes & (SmbAttribute.hidden | SmbAttribute.system) != 0;
  bool get isReparsePoint => attributes & SmbAttribute.reparsePoint != 0;

  /// Stands for something at another place: a link or a mounted volume.
  /// Other reparse points are ordinary files to everybody, only stored in
  /// another way (deduplicated, or in a cloud). In doubt it is one.
  bool get leadsAway => isReparsePoint && (tag == null || tag! & 0x20000000 != 0);

  /// UTC to the second, rounded down; `null` if the server has none.
  DateTime? get modified =>
      written <= 0 ? null : DateTime.fromMillisecondsSinceEpoch((written ~/ 10000000 - _epoch) * 1000, isUtc: true);

  /// Seconds from 1601 to 1970.
  static const _epoch = 11644473600;

  /// The other way round, or `null` if it is before 1601.
  static int? ticks(DateTime time) {
    final seconds = (time.millisecondsSinceEpoch / 1000).floor() + _epoch;
    return seconds <= 0 ? null : seconds * 10000000;
  }
}

abstract final class SmbAttribute {
  static const readOnly = 0x1;
  static const hidden = 0x2;
  static const system = 0x4;
  static const directory = 0x10;
  static const normal = 0x80;
  static const reparsePoint = 0x400;
}

/// Rights to ask for when opening something.
abstract final class SmbAccess {
  static const readData = 0x1;
  static const writeData = 0x2;
  static const appendData = 0x4;
  static const readAttributes = 0x80;
  static const writeAttributes = 0x100;
  static const delete = 0x10000;
}

/// What others may do with it meanwhile.
abstract final class SmbSharing {
  static const read = 1;
  static const all = 7;
}

/// What it must be, or it is not opened.
enum SmbKind { any, file, directory }

final class SmbHandle {
  SmbHandle(this.tree, this.id, this.info);
  final SmbTree tree;
  final Uint8List id;

  /// As it was when it was opened.
  final SmbInfo info;
  bool isClosed = false;
}

/// Room of a volume, in bytes.
typedef SmbRoom = ({int total, int free});
typedef SmbVolume = ({int serial, bool isReadOnly});

/// Files of an SMB server: one signed-in session with as many shares as are
/// asked for. Paths are relative to the share, with `\`, and empty for its
/// top. Throws only [SmbException].
///
/// There are no compound requests: opening already tells everything about a
/// file, and nothing waits for the answer of closing one that was only read.
final class SmbClient {
  SmbClient(this._transport, {required String host}) : _host = _unc(host);

  /// Signs in. The password is not kept.
  static Future<SmbClient> connect(SmbLogin login, {SmbProgress? onStep}) async {
    final client = SmbClient(await IsolateTransport.connect(login, onStep: onStep), host: login.host);
    try {
      await client._confirm();
      return client;
    } on Object {
      await client.close();
      rethrow;
    }
  }

  final SmbTransport _transport;
  final String _host;
  final _trees = <String, Future<SmbTree>>{};
  Future<void>? _confirmed;
  SmbException? _problem;
  int _credits = 16;

  /// How much is asked for at once. It follows the speed of the way there,
  /// so that a large file never holds up everything else for long.
  final _reading = SmbPace();
  final _writing = SmbPace();

  SmbSession get session => _transport.session;
  bool get isClosed => _transport.isClosed;

  /// What ended the connection, if nobody closed it.
  SmbException? get problem => _problem ?? _transport.problem;

  Future<void> close() => _transport.close();

  /// An IPv6 address needs another form in a path.
  static String _unc(String host) =>
      host.contains(':') ? '${host.replaceAll(':', '-').replaceAll('%', 's')}.ipv6-literal.net' : host;

  Future<ByteReader> _call(
    int command,
    Uint8List body, {
    SmbTree? tree,
    Uint8List? data,
    int answer = 0,
    int size = 0,
    Set<int> also = const {},
  }) async {
    final reply = await _transport.send(command, body, tree: tree?.id ?? 0, data: data, answer: answer);
    _credits = reply.credits;
    final r = ByteReader(reply.message);
    if (reply.status != NtStatus.success && !also.contains(reply.status)) {
      // Such an answer to something that was not a question would be success
      // to a careless reader.
      if (!NtStatus.isError(reply.status) && reply.status != NtStatus.stoppedOnSymlink) {
        throw SmbException(SmbFailure.protocol, status: reply.status, detail: 'unexpected status');
      }
      if (reply.status == NtStatus.networkNameDeleted && tree != null) {
        unawaited(_trees.remove(tree.name.toLowerCase()));
      }
      throw refusal(reply.status);
    }
    if (size != 0 && !NtStatus.isError(reply.status) && r.u16(64) != size) {
      throw const SmbException.protocol('size of a structure');
    }
    return r;
  }

  // --- Shares -------------------------------------------------------------------

  /// Before 3.1.1 somebody on the way could have changed the negotiation.
  /// Asked again over the protected connection, the server has to say the
  /// same (MS-SMB2 3.2.5.5).
  Future<void> _confirm() async {
    if (session.question == null) return;
    try {
      await tree(r'IPC$');
    } on SmbException {
      // Then the first share has to do, before anything else is asked there.
      if (isClosed) rethrow;
    }
  }

  Future<SmbTree> tree(String share) {
    final key = share.toLowerCase();
    return _trees[key] ??= () async {
      try {
        return await _connectTree(share);
      } on Object {
        unawaited(_trees.remove(key));
        rethrow;
      }
    }();
  }

  Future<SmbTree> _connectTree(String share) async {
    final path = encodeUtf16('\\\\$_host\\$share');
    final body = ByteWriter()
      ..u16(9)
      ..u16(0)
      ..u16(72)
      ..u16(path.length)
      ..add(path);
    final r = await _call(SmbCommand.treeConnect, body.take(), size: 16);
    final type = r.u8(66), flags = r.u32(68), access = r.u32(76);
    final tree = SmbTree(
      r.u32(36),
      share,
      isDisk: type == 1,
      isReadOnly: access & (SmbAccess.writeData | SmbAccess.appendData) == 0,
    );
    // The share wants to be encrypted, and this session cannot.
    if (flags & 0x8000 != 0 && !session.isEncrypted) throw const SmbException(SmbFailure.encryptionRequired);
    await (_confirmed ??= _compare(tree));
    return tree;
  }

  Future<void> _compare(SmbTree tree) async {
    final question = session.question, expected = session.expected;
    if (question == null || expected == null) return;
    try {
      final r = await _ioctl(tree, 0x00140204, Uint8List(16)..fillRange(0, 16, 0xff), question, 24);
      if (sameSecret(r, expected)) return;
    } on SmbException catch (e) {
      if (isClosed) rethrow;
      // Servers of the time before this question exist know no 3.0 either, so
      // nothing was taken away. A refusal is signed, too.
      const unknown = {NtStatus.notSupported, NtStatus.invalidDeviceRequest, NtStatus.fileClosed};
      if (session.dialect < SmbDialect.v300 && unknown.contains(e.status)) return;
    }
    _problem = const SmbException(SmbFailure.integrity, detail: 'negotiation');
    await _transport.close();
    throw _problem!;
  }

  Future<Uint8List> _ioctl(SmbTree tree, int code, Uint8List file, Uint8List input, int most) async {
    final body = ByteWriter()
      ..u16(57)
      ..u16(0)
      ..u32(code)
      ..add(file)
      ..u32(120)
      ..u32(input.length)
      ..u32(0)
      ..u32(0)
      ..u32(0)
      ..u32(most)
      ..u32(1)
      ..u32(0)
      ..add(input);
    final r = await _call(
      SmbCommand.ioctl,
      body.take(),
      tree: tree,
      answer: most,
      size: 49,
      also: const {NtStatus.bufferOverflow},
    );
    return r.slice(r.u32(96), r.u32(100));
  }

  /// What the server has to offer. Not every server tells everybody.
  Future<List<SmbShare>> shares() async {
    final ipc = await tree(r'IPC$');
    // Reading and writing, as far as a pipe knows them.
    final pipe = await open(ipc, 'srvsvc', access: 0x12019f, sharing: SmbSharing.all);
    try {
      Srvsvc.checkBound((await _converse(pipe, Srvsvc.bind())).single);
      final answer = BytesBuilder();
      for (final packet in await _converse(pipe, Srvsvc.ask(_host))) {
        answer.add(Srvsvc.content(packet));
      }
      return Srvsvc.shares(answer.takeBytes());
    } finally {
      _forget(pipe);
    }
  }

  static const _maxList = 4 * 1024 * 1024;

  /// Sends one packet through [pipe] and returns all of the answer, which may
  /// be cut at any place.
  Future<List<Uint8List>> _converse(SmbHandle pipe, Uint8List packet) async {
    var there = await _ioctl(pipe.tree, 0x0011c017, pipe.id, packet, 65536);
    final out = <Uint8List>[];
    for (var total = there.length; ;) {
      while (there.length < 16 || there.length < Srvsvc.lengthOf(there)) {
        final more = await read(pipe, 0, 65536);
        total += more.length;
        if (more.isEmpty || total > _maxList) throw const SmbException.protocol('list of shares');
        there = Uint8List.fromList([...there, ...more]);
      }
      final n = Srvsvc.lengthOf(there);
      final one = Uint8List.sublistView(there, 0, n);
      out.add(one);
      if (Srvsvc.isLast(one)) return out;
      there = Uint8List.sublistView(there, n);
    }
  }

  // --- Files --------------------------------------------------------------------

  /// Opens what is at [path]. With [create] it must not exist yet, else it
  /// must. With [itself] a link is opened and not followed.
  Future<SmbHandle> open(
    SmbTree tree,
    String path, {
    required int access,
    required int sharing,
    SmbKind kind = SmbKind.any,
    bool create = false,
    bool itself = false,
  }) async {
    final name = encodeUtf16(path);
    final options = switch (kind) {
      SmbKind.any => 0,
      SmbKind.directory => 0x1,
      SmbKind.file => 0x40,
    };
    final body = ByteWriter()
      ..u16(57)
      ..u8(0)
      ..u8(0)
      ..u32(2)
      ..zeros(16)
      ..u32(access)
      ..u32(create && kind != SmbKind.directory ? SmbAttribute.normal : 0)
      ..u32(sharing)
      ..u32(create ? 2 : 1)
      ..u32(options | (itself ? 0x200000 : 0))
      ..u16(120)
      ..u16(name.length)
      ..u32(0)
      ..u32(0)
      ..add(name.isEmpty ? [0] : name);
    final r = await _call(SmbCommand.create, body.take(), tree: tree, size: 89);
    return SmbHandle(
      tree,
      Uint8List.fromList(r.slice(128, 16)),
      SmbInfo(written: r.u64(88), size: r.size64(112), attributes: r.u32(120)),
    );
  }

  static Uint8List _short(int size, SmbHandle h) =>
      (ByteWriter()
            ..u16(size)
            ..zeros(6)
            ..add(h.id))
          .take();

  Future<void> closeHandle(SmbHandle h) async {
    if (h.isClosed) return;
    h.isClosed = true;
    await _call(SmbCommand.close, _short(24, h), tree: h.tree, size: 60);
  }

  /// Closes without waiting: nothing was changed through it.
  void _forget(SmbHandle h) => closeHandle(h).ignore();

  /// Runs [use] with an open file and closes it. What was [changed] counts
  /// only when closing has worked as well.
  Future<T> withHandle<T>(
    Future<SmbHandle> opening,
    Future<T> Function(SmbHandle h) use, {
    bool changed = false,
  }) async {
    final h = await opening;
    try {
      final result = await use(h);
      if (changed) await closeHandle(h);
      return result;
    } finally {
      if (!h.isClosed) _forget(h);
    }
  }

  /// Everything about the open file, as it is now.
  Future<SmbInfo> info(SmbHandle h) async {
    final r = await _query(h, 1, 34, 56);
    final attributes = r.u32(48);
    return SmbInfo(
      written: r.u64(16),
      size: r.size64(40),
      attributes: attributes,
      tag: attributes & SmbAttribute.reparsePoint == 0 ? null : await tag(h),
    );
  }

  /// What kind of reparse point [h] is.
  Future<int> tag(SmbHandle h) async => (await _query(h, 1, 35, 8)).u32(4);

  /// The name with its real letters, where the server tells it.
  Future<String> realName(SmbHandle h) async {
    final r = await _query(h, 1, 48, 4, most: 65536);
    return r.text(4, r.u32(0));
  }

  Future<SmbRoom> room(SmbHandle h) async {
    final r = await _query(h, 2, 7, 32);
    final unit = r.u32(24) * r.u32(28);
    // Larger than any number here: then it is as good as endless.
    int bytes(int units) => units < 0 || unit != 0 && units > 0x7fffffffffffffff ~/ unit ? 1 << 62 : units * unit;
    return (total: bytes(r.u64(0)), free: bytes(r.u64(8)));
  }

  Future<SmbVolume> volume(SmbHandle h) async {
    final r = await _query(h, 2, 1, 18, most: 4096);
    final attributes = (await _query(h, 2, 5, 12, most: 4096)).u32(0);
    return (serial: r.u32(8), isReadOnly: attributes & 0x80000 != 0);
  }

  Future<ByteReader> _query(SmbHandle h, int type, int what, int least, {int? most}) async {
    final body = ByteWriter()
      ..u16(41)
      ..u8(type)
      ..u8(what)
      ..u32(most ?? least)
      ..zeros(16)
      ..add(h.id);
    final r = await _call(
      SmbCommand.queryInfo,
      body.take(),
      tree: h.tree,
      answer: most ?? least,
      size: 9,
      also: const {NtStatus.bufferOverflow},
    );
    final out = ByteReader(r.slice(r.u16(66), r.u32(68)));
    if (out.length < least) throw const SmbException.protocol('answer too short');
    return out;
  }

  Future<void> _set(SmbHandle h, int what, Uint8List value) async {
    final body = ByteWriter()
      ..u16(33)
      ..u8(1)
      ..u8(what)
      ..u32(value.length)
      ..u16(96)
      ..u16(0)
      ..u32(0)
      ..add(h.id)
      ..add(value);
    await _call(SmbCommand.setInfo, body.take(), tree: h.tree, size: 2);
  }

  Future<void> setSize(SmbHandle h, int size) => _set(h, 20, (ByteWriter()..u64(size)).take());

  /// Only the time of the last change; the others stay.
  Future<void> setWritten(SmbHandle h, int ticks) => _set(
    h,
    4,
    (ByteWriter()
          ..zeros(16)
          ..u64(ticks)
          ..zeros(16))
        .take(),
  );

  /// Never over something that is there.
  Future<void> rename(SmbHandle h, String to) {
    final name = encodeUtf16(to);
    return _set(
      h,
      10,
      (ByteWriter()
            ..zeros(16)
            ..u32(name.length)
            ..add(name))
          .take(),
    );
  }

  /// It goes when it is closed.
  Future<void> delete(SmbHandle h) => _set(h, 13, Uint8List.fromList([1]));

  /// What is on its way to the disk arrives there.
  Future<void> flush(SmbHandle h) => _call(SmbCommand.flush, _short(24, h), tree: h.tree, size: 4);

  // --- Directories --------------------------------------------------------------

  /// More than anybody keeps in one directory: a server without an end would
  /// fill the memory of the phone.
  static const maxListed = 500000;

  /// Everything in the directory [h], in the parts the server sends.
  Stream<List<SmbInfo>> list(SmbHandle h) async* {
    final most = min(session.maxTransact, 256 * 1024);
    var empty = 0, all = 0;
    for (var first = true; ; first = false) {
      final answer = await _directory(h, most, first: first);
      if (answer == null) return;
      final part = parseDirectory(answer);
      // It has to come to an end.
      empty = part.isEmpty ? empty + 1 : 0;
      if (empty > 100 || (all += part.length) > maxListed) throw const SmbException.protocol('endless directory');
      if (part.isNotEmpty) yield part;
    }
  }

  /// Numbers of the directory [h] itself and of the one it lies in, 0 if the
  /// server does not tell. Whoever lists [h] after that begins at the start.
  Future<({int self, int parent})> dots(SmbHandle h) async {
    final answer = await _directory(h, 1024, first: true);
    final all = answer == null ? const <SmbInfo>[] : parseDirectory(answer, dots: true);
    int of(String name) => all.where((i) => i.name == name).firstOrNull?.id ?? 0;
    return (self: of('.'), parent: of('..'));
  }

  /// `null` when there is nothing more.
  Future<Uint8List?> _directory(SmbHandle h, int most, {required bool first}) async {
    final body = ByteWriter()
      ..u16(33)
      ..u8(37)
      ..u8(first ? 1 : 0)
      ..u32(0)
      ..add(h.id)
      ..u16(96)
      ..u16(2)
      ..u32(most)
      ..u16(0x2a);
    final r = await _call(
      SmbCommand.queryDirectory,
      body.take(),
      tree: h.tree,
      answer: most,
      size: 9,
      also: const {NtStatus.noMoreFiles, NtStatus.noSuchFile},
    );
    return r.u32(8) == NtStatus.success ? r.slice(r.u16(66), r.u32(68)) : null;
  }

  /// FileIdBothDirectoryInformation. Names that are no single name are left
  /// out: a path made of them would lead somewhere else.
  static List<SmbInfo> parseDirectory(Uint8List bytes, {bool dots = false}) {
    final r = ByteReader(bytes);
    final out = <SmbInfo>[];
    for (var at = 0; ;) {
      final next = r.u32(at);
      // Longer than any name can be, all of them could be the same bytes.
      final length = r.u32(at + 60);
      if (length > 1024) throw const SmbException.protocol('name');
      final name = r.text(at + 104, length);
      final attributes = r.u32(at + 56);
      if (dots ? name == '..' || name == '.' : isName(name)) {
        out.add(
          SmbInfo(
            name: name,
            written: r.u64(at + 24),
            size: r.size64(at + 40),
            attributes: attributes,
            id: r.u64(at + 96),
            // The place for the size of extended attributes says it here.
            tag: attributes & SmbAttribute.reparsePoint == 0 ? null : r.u32(at + 64),
          ),
        );
      }
      if (next == 0) return out;
      if (next < 104) throw const SmbException.protocol('directory');
      at += next;
    }
  }

  static bool isName(String name) =>
      name.isNotEmpty && name != '.' && name != '..' && !name.contains(RegExp('[/\\\\\u0000]'));

  // --- Content ------------------------------------------------------------------

  /// Up to [length] bytes from [offset]; nothing at the end of the file.
  Future<Uint8List> read(SmbHandle h, int offset, int length) async {
    final body = ByteWriter()
      ..u16(49)
      ..u8(80)
      ..u8(0)
      ..u32(length)
      ..u64(offset)
      ..add(h.id)
      ..zeros(17);
    final r = await _call(
      SmbCommand.read,
      body.take(),
      tree: h.tree,
      answer: length,
      size: 17,
      // A pipe says so when there is more.
      also: const {NtStatus.endOfFile, NtStatus.bufferOverflow},
    );
    if (r.u32(8) == NtStatus.endOfFile) return Uint8List(0);
    final size = r.u32(68);
    if (size > length) throw const SmbException.protocol('more than asked for');
    return r.slice(r.u8(66), size);
  }

  /// The content from [offset] on, several requests ahead of the reader but
  /// never more than fits into a few megabytes.
  ///
  /// At the size it had when it was opened the server is asked whether it grew
  /// since. Reading past the end would tell as well, but ksmbd signs that
  /// answer wrongly, and then the connection would be over.
  Stream<Uint8List> readAll(SmbHandle h, {int offset = 0, int? length}) async* {
    final end = length == null ? null : offset + length;
    var known = h.info.size;
    final ahead = Queue<({int at, int size, Future<Uint8List> content})>();
    for (var next = offset; ;) {
      while (ahead.length < _reading.window && next < known && (end == null || next < end)) {
        var size = min(_reading.sizeFor(session.maxRead, _credits), known - next);
        if (end != null) size = min(size, end - next);
        final at = next;
        final content = _reading.time(size, () => read(h, at, size), session.maxRead)..ignore();
        ahead.add((at: at, size: size, content: content));
        next += size;
      }
      if (ahead.isEmpty) {
        if (end != null && next >= end) return;
        known = (await info(h)).size;
        if (next >= known) return;
        continue;
      }
      final (:at, :size, :content) = ahead.removeFirst();
      for (var have = 0; have < size;) {
        final part = have == 0 ? await content : await read(h, at + have, size - have);
        if (part.isEmpty) return;
        yield part;
        have += part.length;
      }
    }
  }

  /// How much [write] should be given at once.
  int get writeSize => _writing.sizeFor(session.maxWrite, _credits);

  /// Writes all of [data] at [offset], or fails.
  Future<void> write(SmbHandle h, int offset, Uint8List data) => _writing.time(data.length, () async {
    final body = ByteWriter()
      ..u16(49)
      ..u16(112)
      ..u32(data.length)
      ..u64(offset)
      ..add(h.id)
      ..zeros(16);
    final r = await _call(SmbCommand.write, body.take(), tree: h.tree, data: data, size: 17);
    if (r.u32(68) != data.length) throw const SmbException(SmbFailure.refused, detail: 'written only in part');
  }, session.maxWrite);

  /// Asks whether the server is still there.
  Future<void> echo() => _call(SmbCommand.echo, Uint8List.fromList([4, 0, 0, 0]), size: 4);
}

/// Finds out how much to send at once: as much as goes through in a moment.
final class SmbPace {
  static const _least = 64 * 1024;
  int _size = 256 * 1024;

  /// So many requests at once.
  int get window => _window;
  int _window = 2;

  int sizeFor(int most, int credits) {
    // The others need credits as well.
    final affordable = credits * _least * 3 ~/ (4 * _window);
    return max(_least, min(min(_size, most), affordable ~/ _least * _least)).clamp(1, most);
  }

  Future<T> time<T>(int bytes, Future<T> Function() action, int most) async {
    final watch = Stopwatch()..start();
    final result = await action();
    if (bytes < min(_size, most)) return result;
    if (watch.elapsedMilliseconds < 250) {
      if (_size < most) {
        _size *= 2;
      } else if (_window < 4) {
        _window++;
      }
    } else if (watch.elapsedMilliseconds > 1000) {
      if (_window > 1) {
        _window--;
      } else {
        _size = max(_least, _size ~/ 2);
      }
    }
    return result;
  }
}
