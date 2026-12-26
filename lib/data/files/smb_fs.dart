import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import '../../core/files/file_operations.dart';
import '../../core/files/remote_file.dart';
import '../../core/files/remote_fs.dart';
import '../../core/files/remote_path.dart';
import '../../core/smb/smb.dart';
import 'file_connection.dart';
import 'file_host.dart';
import 'share_exception.dart';

/// What [SmbConnection.diagnose] looks at, in this order.
enum SmbCheckStep { name, port, negotiation, signIn, shares }

/// [step] worked, or [failure] says why not. [fact] is for the eyes: an
/// address, `3.1.1, AES-128-GCM`, the number of shares.
final class SmbCheck {
  const SmbCheck(this.step, {this.fact = '', this.failure});
  final SmbCheckStep step;
  final String fact;
  final ShareException? failure;
  bool get isOk => failure == null;
}

/// A signed-in session on an SMB server. All file systems opened from it share
/// its connection: requests are kept so small that a large transfer lets the
/// others through, and the password need not be kept for another one.
final class SmbConnection implements FileConnection {
  SmbConnection._(this._client, this._typed, this._identity);

  final SmbClient _client;
  final List<String> _typed;
  final String _identity;

  /// Those that nobody has closed, by server and user.
  static final _open = <String, List<SmbConnection>>{};

  /// Signs in. Throws only [ShareException].
  static Future<SmbConnection> connect(
    ShareHost host,
    String password, {
    Duration timeout = const Duration(seconds: 15),
    Duration patience = const Duration(seconds: 30),
    SmbProgress? onStep,
  }) async {
    final identity = '${host.host}:${host.port}/${host.domain}/${host.username}/${host.guest}'.toLowerCase();
    final known = _open[identity] ??= [];
    // The server may not have noticed yet that a connection broke, and holds
    // its files as long. It gives them back if told which session that was.
    final broken = known.where((c) => c._client.isClosed).lastOrNull;
    known.remove(broken);
    try {
      final client = await SmbClient.connect(
        SmbLogin(
          host: host.host,
          port: host.port == 0 ? 445 : host.port,
          user: host.username,
          domain: host.domain,
          password: password,
          guest: host.guest,
          encryption: host.encrypted ? SmbEncryption.required : SmbEncryption.whenPossible,
          timeout: timeout,
          patience: patience,
          previousSession: broken?._client.session.id ?? 0,
        ),
        onStep: onStep,
      );
      final connection = SmbConnection._(client, host.shares.where(SmbClient.isName).toList(), identity);
      known.add(connection);
      return connection;
    } on SmbException catch (e) {
      if (broken != null) known.add(broken);
      throw failure(e);
    }
  }

  /// Goes the way of [connect] step by step and ends at the first that fails.
  static Stream<SmbCheck> diagnose(
    ShareHost host,
    String password, {
    Duration timeout = const Duration(seconds: 15),
  }) async* {
    final done = <SmbCheck>[];
    ShareException? problem;
    SmbConnection? connection;
    try {
      connection = await connect(
        host,
        password,
        timeout: timeout,
        onStep: (step, fact) => done.add(SmbCheck(SmbCheckStep.values[step.index], fact: fact)),
      );
    } on ShareException catch (e) {
      problem = e;
    }
    yield* Stream.fromIterable(done);
    if (connection == null) {
      yield SmbCheck(SmbCheckStep.values[min(done.length, SmbCheckStep.signIn.index)], failure: problem);
      return;
    }
    try {
      final names = await connection._shares();
      for (final name in connection._typed) {
        await connection._client.tree(name);
      }
      yield SmbCheck(SmbCheckStep.shares, fact: '${names.length}');
    } on SmbException catch (e) {
      yield SmbCheck(SmbCheckStep.shares, failure: failure(e));
    } finally {
      await connection.close();
    }
  }

  static ShareException failure(SmbException e) {
    final status = e.status == null ? null : '0x${e.status!.toRadixString(16).toUpperCase()}';
    return ShareException(switch (e.kind) {
      SmbFailure.notReachable => ShareFailure.unreachable,
      SmbFailure.timeout => ShareFailure.timeout,
      SmbFailure.notSmb => ShareFailure.wrongService,
      SmbFailure.smb1Only || SmbFailure.dialectRefused => ShareFailure.outdated,
      SmbFailure.integrity => ShareFailure.tampered,
      SmbFailure.encryptionUnsupported => ShareFailure.notEncrypted,
      SmbFailure.encryptionRequired || SmbFailure.authUnsupported => ShareFailure.unsafe,
      SmbFailure.authFailed => ShareFailure.signIn,
      SmbFailure.accountLocked ||
      SmbFailure.accountDisabled ||
      SmbFailure.accountExpired ||
      SmbFailure.accountRestricted ||
      SmbFailure.passwordExpired => ShareFailure.account,
      SmbFailure.guestRefused => ShareFailure.guest,
      SmbFailure.shareNotFound => ShareFailure.notFound,
      SmbFailure.accessDenied => ShareFailure.forbidden,
      SmbFailure.lost => ShareFailure.lost,
      SmbFailure.protocol || SmbFailure.unsupported || SmbFailure.refused => ShareFailure.other,
    }, [?e.detail, ?status].join(', '));
  }

  /// `3.1.1`.
  String get dialect => _client.session.dialectName;

  /// `AES-128-GCM`, `AES-128-CMAC` …, or `none` for a guest.
  String get protection => _client.session.protection;
  bool get isEncrypted => _client.session.isEncrypted;

  /// Whether every answer is known to be the server's. Encryption proves that
  /// as well; only the connection of a guest does not.
  bool get isSigned => !_client.session.isGuest;
  bool get isGuest => _client.session.isGuest;

  /// What broke the connection, if anything did.
  ShareException? get problem => _client.problem == null ? null : failure(_client.problem!);

  /// Names of all shares: those the server lists, and those the user knows.
  Future<List<String>> _shares() async {
    final names = <String>[];
    try {
      names.addAll([
        for (final s in await _client.shares())
          if (s.isFolder && SmbClient.isName(s.name)) s.name,
      ]);
    } on SmbException {
      // Not every server tells everybody. What the user typed in is enough.
      if (_client.isClosed || _typed.isEmpty) rethrow;
    }
    for (final t in _typed) {
      if (!names.any((n) => n.toLowerCase() == t.toLowerCase())) names.add(t);
    }
    return names;
  }

  @override
  bool get isClosed => _client.isClosed;

  @override
  Future<RemoteFs> open() async {
    if (isClosed) throw const RemoteFsException(FileFailure.lost);
    return SmbFs._(this);
  }

  @override
  Future<void> close() async {
    _open[_identity]?.remove(this);
    await _client.close();
  }
}

/// The shares of an SMB server as one tree: `/share/directory/file`.
///
/// * Links are special files here, never followed when a tree is copied or
///   deleted. One that leads to a directory can still be opened like one.
///   Samba before 4.22 follows its own links and says nothing. Those that
///   lead to a directory give themselves away by where that lies ([_Links]);
///   those that lead to a file look like it.
/// * There is no [RemoteFile.version]: the dates and numbers a server lists may
///   lag behind those of the open file, and would look like a change.
/// * `in use` is the detail of [FileFailure.failed] when another program has
///   the file open.
final class SmbFs implements RemoteFs {
  SmbFs._(this._connection) : _client = _connection._client;

  final SmbConnection _connection;
  final SmbClient _client;
  bool _closed = false;

  /// Real names of paths that were asked for, and what volumes are like.
  final _names = <String, String>{};
  final _volumes = <String, SmbVolume>{};
  bool _tellsNames = true;

  static const inUse = 'in use';
  static const _slice = 64 * 1024;
  static const _together = 32;

  static const _look = SmbAccess.readAttributes;
  static const _read = SmbAccess.readData | SmbAccess.readAttributes;
  static const _write =
      SmbAccess.writeData | SmbAccess.appendData | SmbAccess.readAttributes | SmbAccess.writeAttributes;

  @override
  FileTraits get traits => ShareHost.smbTraits;

  @override
  bool get isClosed => _closed || _client.isClosed;

  @override
  Future<void> close() async => _closed = true;

  Future<T> _do<T>(String path, Future<T> Function() action) async {
    if (isClosed) throw RemoteFsException(FileFailure.lost, path);
    try {
      return await action();
    } on SmbException catch (e) {
      throw _translate(e, path);
    }
  }

  RemoteFsException _translate(SmbException e, String path) {
    if (isClosed) {
      final kind = _client.problem?.kind;
      return RemoteFsException(FileFailure.lost, path, kind == SmbFailure.lost ? null : kind?.name);
    }
    final (kind, detail) = switch (e.status) {
      NtStatus.objectNameNotFound ||
      NtStatus.objectPathNotFound ||
      NtStatus.noSuchFile ||
      NtStatus.notFound ||
      NtStatus.badNetworkName ||
      NtStatus.networkNameDeleted ||
      NtStatus.volumeDismounted ||
      NtStatus.fileDeleted ||
      NtStatus.deletePending ||
      // Something below a file, as the other servers say it.
      NtStatus.notADirectory => (FileFailure.notFound, null),
      NtStatus.accessDenied || NtStatus.cannotDelete => (FileFailure.permission, null),
      NtStatus.objectNameCollision => (FileFailure.exists, null),
      NtStatus.diskFull || NtStatus.quotaExceeded || NtStatus.diskQuotaExceeded => (FileFailure.noSpace, null),
      NtStatus.mediaWriteProtected => (FileFailure.readOnly, null),
      NtStatus.notSameDevice => (FileFailure.crossDevice, null),
      NtStatus.sharingViolation || NtStatus.fileLockConflict || NtStatus.lockNotGranted => (FileFailure.failed, inUse),
      NtStatus.directoryNotEmpty => (FileFailure.failed, 'not empty'),
      NtStatus.fileIsADirectory => (FileFailure.failed, 'directory'),
      NtStatus.objectNameInvalid ||
      NtStatus.objectPathInvalid ||
      NtStatus.objectPathSyntaxBad ||
      NtStatus.nameTooLong => (FileFailure.unsupported, 'name'),
      NtStatus.notSupported || NtStatus.invalidDeviceRequest => (FileFailure.unsupported, null),
      NtStatus.reparseTagNotHandled => (FileFailure.unsupported, 'link'),
      final status? => (
        e.kind == SmbFailure.unsupported ? FileFailure.unsupported : FileFailure.failed,
        e.detail ?? '0x${status.toRadixString(16).toUpperCase()}',
      ),
      null => switch (e.kind) {
        SmbFailure.lost || SmbFailure.timeout || SmbFailure.integrity => (FileFailure.lost, null),
        SmbFailure.accessDenied => (FileFailure.permission, null),
        SmbFailure.encryptionRequired => (FileFailure.permission, 'encryption'),
        SmbFailure.unsupported => (FileFailure.unsupported, e.detail),
        // A write that was answered with fewer bytes.
        SmbFailure.refused => (FileFailure.incomplete, null),
        _ => (FileFailure.failed, e.detail),
      },
    };
    return RemoteFsException(kind, path, detail);
  }

  /// The share and the way inside of it. Characters that mean something else
  /// to a server never get there (`:` names a hidden part of a file), nor do
  /// ends of names that Windows cuts off: `a.` would be `a`.
  ({String share, String inside}) _locate(String path) {
    final parts = RemotePath.normalize(path).substring(1).split('/');
    for (final p in parts) {
      if (p.split('').any((c) => traits.forbidden.contains(c) || c.codeUnitAt(0) < 0x20) ||
          p.endsWith('.') ||
          p.endsWith(' ')) {
        throw RemoteFsException(FileFailure.unsupported, path, 'name');
      }
    }
    final inside = parts.skip(1).join(r'\');
    if (inside.length > 32000) throw RemoteFsException(FileFailure.unsupported, path, 'name');
    return (share: parts.first, inside: inside);
  }

  static bool _isShare(String path) => path != RemotePath.root && RemotePath.parent(path) == RemotePath.root;

  Future<SmbTree> _tree(String path) async {
    final (:share, inside: _) = _locate(path);
    if (share.isEmpty) throw RemoteFsException(FileFailure.unsupported, path);
    final tree = await _client.tree(share);
    if (!tree.isDisk) throw RemoteFsException(FileFailure.notFound, path);
    return tree;
  }

  Future<SmbHandle> _openAt(
    String path, {
    required int access,
    int sharing = SmbSharing.all,
    SmbKind kind = SmbKind.any,
    bool create = false,
    bool itself = false,
  }) async => _client.open(
    await _tree(path),
    _locate(path).inside,
    access: access,
    sharing: sharing,
    kind: kind,
    create: create,
    itself: itself,
  );

  /// A change below a share; the shares themselves are not the user's to
  /// change.
  Future<T> _change<T>(String path, Future<T> Function() action) async {
    if (path == RemotePath.root || _isShare(path)) throw RemoteFsException(FileFailure.unsupported, path);
    try {
      return await _do(path, action);
    } on RemoteFsException catch (e) {
      if (e.kind != FileFailure.permission) rethrow;
      // Not the file but the share says no.
      if ((await _do(path, () => _tree(path))).isReadOnly) throw RemoteFsException(FileFailure.readOnly, path);
      rethrow;
    }
  }

  // --- Looking ------------------------------------------------------------------

  @override
  Future<String> home() async => RemotePath.root;

  /// With the letters the names really have, if the server tells them: two
  /// ways of writing one directory should not look like two.
  @override
  Future<String> resolve(String path) => _do(path, () async {
    final plain = RemotePath.normalize(path);
    if (plain == RemotePath.root) return plain;
    final tree = await _tree(plain);
    final top = '/${tree.name}';
    if (_isShare(plain)) return top;
    return _client.withHandle(_openAt(plain, access: _look), (h) async {
      if (_names[plain] case final known?) return known;
      final typed = _locate(plain).inside;
      var name = typed;
      if (_tellsNames) {
        try {
          name = await _client.realName(h);
          if (name.startsWith(r'\')) name = name.substring(1);
        } on SmbException {
          if (_client.isClosed) rethrow;
          _tellsNames = false;
        }
      }
      // Anything else than other letters would be a name for something else.
      if (name.toLowerCase() != typed.toLowerCase()) name = typed;
      if (_names.length > 1000) _names.clear();
      return _names[plain] = '$top/${name.replaceAll(r'\', '/')}';
    });
  });

  static RemoteFile _file(String path, SmbInfo i) => RemoteFile(
    path: path,
    type: i.leadsAway
        ? RemoteFileType.special
        : i.isDirectory
        ? RemoteFileType.directory
        : RemoteFileType.file,
    size: i.isDirectory || i.leadsAway ? 0 : i.size,
    modified: i.modified,
    targetType: i.leadsAway && i.isDirectory ? RemoteFileType.directory : null,
    isMarkedHidden: i.isHidden,
  );

  @override
  Future<RemoteFile> stat(String path, {bool followLinks = true}) => _do(path, () async {
    if (path == RemotePath.root) return const RemoteFile(path: RemotePath.root, type: RemoteFileType.directory);
    if (_isShare(path)) {
      await _tree(path);
      return RemoteFile(path: path, type: RemoteFileType.directory);
    }
    final file = await _client.withHandle(
      _openAt(path, access: _look, itself: !followLinks),
      (h) => _describe(path, h),
    );
    if (followLinks || file.type != RemoteFileType.directory) return file;
    // Whoever deletes this one must know whether it is one.
    final parent = RemotePath.parent(path);
    final links = _Links();
    final around = await _openAt(parent, access: _read, kind: SmbKind.directory);
    await _client.withHandle(Future.value(around), (h) async {
      links.home = (await _client.dots(h)).self;
      await for (final part in _client.list(h)) {
        links.add(part);
      }
    });
    return await _isLink(path, links) ? _asLink(file) : file;
  });

  static RemoteFile _asLink(RemoteFile f) => RemoteFile(
    path: f.path,
    type: RemoteFileType.special,
    targetType: RemoteFileType.directory,
    modified: f.modified,
    isMarkedHidden: f.isMarkedHidden,
  );

  Future<bool> _isLink(String path, _Links links) async {
    final SmbHandle h;
    try {
      h = await _openAt(path, access: _read, itself: true);
    } on SmbException catch (e) {
      if (e.status == null) rethrow;
      // One that cannot be looked through can still say what it is. Samba 4.23
      // calls a link "not found" here. Without a plain "no" it may be one.
      return _client.withHandle(_openAt(path, access: _look, itself: true), (h) async {
        return e.status != NtStatus.accessDenied || (await _describe(path, h)).type == RemoteFileType.special;
      });
    }
    return _client.withHandle(Future.value(h), (h) async {
      if ((await _describe(path, h)).type == RemoteFileType.special) return true;
      return h.info.isDirectory && links.leadAway(await _client.dots(h));
    });
  }

  /// [h] as it was opened: that answer already has everything.
  Future<RemoteFile> _describe(String path, SmbHandle h) async {
    final i = h.info;
    if (!i.isReparsePoint) return _file(path, i);
    return _file(path, SmbInfo(attributes: i.attributes, size: i.size, written: i.written, tag: await _client.tag(h)));
  }

  @override
  Future<String> readLink(String path) async => throw RemoteFsException(FileFailure.unsupported, path);

  @override
  Stream<List<RemoteFile>> entries(String path) async* {
    if (path == RemotePath.root) {
      yield [
        for (final name in await _do(path, _connection._shares))
          RemoteFile(path: '/$name', type: RemoteFileType.directory),
      ];
      return;
    }
    final h = await _do(path, () => _openAt(path, access: _read, kind: SmbKind.directory));
    final links = _Links();
    final all = <List<RemoteFile>>[];
    final parts = StreamIterator(_client.list(h));
    try {
      links.home = (await _do(path, () => _client.dots(h))).self;
      while (await _do(path, parts.moveNext)) {
        links.add(parts.current);
        final files = [for (final i in parts.current) _file(RemotePath.join(path, i.name), i)];
        // Nobody waits for the directories to see the files.
        final directories = [
          for (final f in files)
            if (f.type == RemoteFileType.directory) f,
        ];
        if (directories.isNotEmpty) all.add(directories);
        if (directories.length < files.length) {
          yield [
            for (final f in files)
              if (f.type != RemoteFileType.directory) f,
          ];
        }
      }
    } finally {
      unawaited(parts.cancel());
      _client.closeHandle(h).ignore();
    }
    for (final part in all) {
      yield await _tellLinks(part, links);
    }
  }

  /// Samba lists a link to a directory as a directory and only says what it
  /// is when the link itself is opened, or not even then. Whoever deletes a
  /// tree must know.
  Future<List<RemoteFile>> _tellLinks(List<RemoteFile> files, _Links links) async {
    Future<void> look(int at) async {
      final f = files[at];
      if (f.hasUnreadableName) return;
      try {
        if (await _do(f.path, () => _isLink(f.path, links))) files[at] = _asLink(f);
      } on RemoteFsException catch (e) {
        if (e.kind == FileFailure.lost) rethrow;
        // One that may not be looked at cannot be looked through either. Of
        // all others nobody knows what they are: nothing goes through them.
        if (e.kind != FileFailure.permission && e.kind != FileFailure.unsupported) files[at] = _asLink(f);
      }
    }

    for (var i = 0; i < files.length; i += _together) {
      await Future.wait([for (var n = i; n < min(i + _together, files.length); n++) look(n)]);
    }
    return files;
  }

  @override
  Future<List<RemoteFile>> list(String path) async {
    final out = <RemoteFile>[];
    await for (final part in entries(path)) {
      out.addAll(part);
      if (out.length > FileOperations.maxEntries) throw RemoteFsException(FileFailure.tooMany, path);
    }
    return out;
  }

  /// `null` for the list of shares, and where the server does not tell.
  @override
  Future<FileSystemInfo?> fileSystem(String path) async {
    if (path == RemotePath.root) return null;
    try {
      return await _do(
        path,
        () => _client.withHandle(_openAt(path, access: _look), (h) async {
          final (:total, :free) = await _client.room(h);
          final key = h.tree.name.toLowerCase();
          final volume = _volumes[key] ??= await _client.volume(h);
          return FileSystemInfo(
            id: '$key/${volume.serial}',
            total: total,
            free: free,
            readOnly: volume.isReadOnly || h.tree.isReadOnly,
          );
        }),
      );
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.unsupported || e.kind == FileFailure.failed) return null;
      rethrow;
    }
  }

  @override
  Stream<Uint8List> read(String path, {int offset = 0, int? length, RemoteFile? expect}) async* {
    final h = await _do(path, () => _openAt(path, access: _read, kind: SmbKind.file));
    final chunks = StreamIterator(_client.readAll(h, offset: offset, length: length));
    try {
      checkExpected(expect, _file(path, h.info));
      while (await _do(path, chunks.moveNext)) {
        // Small enough to be hashed or sent on between two frames.
        final chunk = chunks.current;
        for (var i = 0; i < chunk.length; i += _slice) {
          yield Uint8List.sublistView(chunk, i, min(i + _slice, chunk.length));
        }
      }
    } finally {
      unawaited(chunks.cancel());
      _client.closeHandle(h).ignore();
    }
  }

  // --- Changing -----------------------------------------------------------------

  /// There are no permissions to give it: [mode] has no meaning here.
  @override
  Future<void> makeDirectory(String path, {int? mode}) => _change(
    path,
    () => _client.withHandle(_openAt(path, access: _look, kind: SmbKind.directory, create: true), (_) async {}),
  );

  @override
  Future<void> makeLink(String path, String target) async => throw RemoteFsException(FileFailure.unsupported, path);

  @override
  Future<void> rename(String from, String to) => _change(from, () async {
    if (_isShare(to) || to == RemotePath.root) throw RemoteFsException(FileFailure.unsupported, to);
    final (a, b) = (await _tree(from), await _tree(to));
    if (a.id != b.id) throw RemoteFsException(FileFailure.crossDevice, from);
    _names.clear();
    await _client.withHandle(
      _openAt(from, access: SmbAccess.delete | _look, itself: true),
      (h) => _client.rename(h, _locate(to).inside),
      changed: true,
    );
  });

  @override
  Future<void> removeFile(String path) => _remove(path, directory: false);

  @override
  Future<void> removeDirectory(String path) => _remove(path, directory: true);

  /// What is deleted is what was opened, whatever has its name by then; and
  /// of a link the link itself.
  Future<void> _remove(String path, {required bool directory}) => _change(
    path,
    () => _client.withHandle(_openAt(path, access: SmbAccess.delete | _look, itself: true), (h) async {
      final type = (await _describe(path, h)).type;
      if ((type == RemoteFileType.directory) != directory) {
        throw RemoteFsException(FileFailure.failed, path, directory ? 'no directory' : 'directory');
      }
      await _client.delete(h);
    }, changed: true),
  );

  @override
  Future<void> setMode(String path, int mode) async => throw RemoteFsException(FileFailure.unsupported, path);

  @override
  Future<void> setOwner(String path, int uid, int gid) async => throw RemoteFsException(FileFailure.unsupported, path);

  @override
  Future<void> setModified(String path, DateTime modified) => _change(
    path,
    () => _client.withHandle(
      _openAt(path, access: SmbAccess.writeAttributes | _look),
      (h) => _setModified(path, h, modified),
      changed: true,
    ),
  );

  Future<void> _setModified(String path, SmbHandle h, DateTime modified) {
    final ticks = SmbInfo.ticks(modified);
    if (ticks == null) throw RemoteFsException(FileFailure.unsupported, path);
    return _client.setWritten(h, ticks);
  }

  @override
  Future<RemoteWriter> openForAttributes(String path) async {
    Future<SmbHandle> open(int access) => _do(path, () => _openAt(path, access: access));
    try {
      return _SmbWriter(this, await open(SmbAccess.writeAttributes | _read), path, 0);
    } on RemoteFsException catch (e) {
      if (e.kind != FileFailure.permission) rethrow;
      return _SmbWriter(this, await open(_read), path, 0);
    }
  }

  /// Others may read what grows here, but neither write into it nor take it
  /// away.
  @override
  Future<RemoteWriter> create(String path, {bool private = false, int? size}) => _change(path, () async {
    try {
      const access = _write | SmbAccess.readData;
      final h = await _openAt(path, access: access, sharing: SmbSharing.read, kind: SmbKind.file, create: true);
      return _SmbWriter(this, h, path, 0);
    } on SmbException catch (e) {
      if (e.status == NtStatus.fileIsADirectory) throw RemoteFsException(FileFailure.exists, path);
      rethrow;
    }
  });

  /// As long as it is open here, nobody else can write into it. If somebody
  /// already can, it is [inUse].
  @override
  Future<RemoteWriter> openForWriting(String path, {int offset = 0, bool readable = false}) => _change(
    path,
    () async => _SmbWriter(
      this,
      await _openAt(
        path,
        access: _write | (readable ? SmbAccess.readData : 0),
        sharing: SmbSharing.read,
        kind: SmbKind.file,
      ),
      path,
      offset,
    ),
  );
}

/// Collects what comes in small pieces and writes it in large ones, one after
/// the other: a server may finish several at once in any order. If the
/// connection broke then, the file could be as long as what was sent and have
/// a hole, and going on at its end would never fill it.
final class _SmbWriter implements RemoteWriter {
  _SmbWriter(this._fs, this._file, this._path, this._offset);

  final SmbFs _fs;
  final SmbHandle _file;
  final String _path;
  int _offset;
  final _collected = BytesBuilder();
  Future<void>? _running;
  RemoteFsException? _error;

  SmbClient get _client => _fs._client;

  @override
  Future<void> add(Uint8List chunk) async {
    for (var i = 0; i < chunk.length;) {
      final most = _client.writeSize;
      while (_collected.length >= most && _running != null) {
        await _running;
      }
      _check();
      final n = min(chunk.length - i, max(1, most - _collected.length));
      _collected.add(Uint8List.sublistView(chunk, i, i + n));
      i += n;
      _send();
    }
  }

  void _send() {
    if (_running != null || _collected.isEmpty || _error != null) return;
    final data = _collected.takeBytes();
    final at = _offset;
    _offset += data.length;
    _running = _fs
        ._do(_path, () => _client.write(_file, at, data))
        .then<void>((_) {}, onError: (Object e) => _error ??= e as RemoteFsException)
        .whenComplete(() {
          _running = null;
          _send();
        });
  }

  void _check() {
    if (_error case final e?) throw e;
  }

  Future<void> _arrived() async {
    while (_running != null) {
      await _running;
    }
  }

  @override
  Future<void> flush() async {
    await _arrived();
    _check();
    await _fs._do(_path, () => _client.flush(_file));
  }

  @override
  Future<void> restart() async {
    await _arrived();
    _collected.clear();
    _error = null;
    _offset = 0;
  }

  @override
  Future<Uint8List> read(int length) async {
    await _arrived();
    _check();
    final out = BytesBuilder(copy: false);
    // It may be shorter by now than it was when it was opened.
    final size = (await stat()).size;
    final chunks = StreamIterator(_client.readAll(_file, length: min(length, size)));
    while (await _fs._do(_path, chunks.moveNext)) {
      out.add(chunks.current);
    }
    return out.takeBytes();
  }

  @override
  Future<RemoteFile> stat() async {
    await _arrived();
    return _fs._do(_path, () async => SmbFs._file(_path, await _client.info(_file)));
  }

  @override
  Future<void> setMode(int mode) async => throw RemoteFsException(FileFailure.unsupported, _path);

  @override
  Future<void> setOwner(int uid, int gid) async => throw RemoteFsException(FileFailure.unsupported, _path);

  @override
  Future<void> setModified(DateTime modified) async {
    await _arrived();
    await _fs._change(_path, () => _fs._setModified(_path, _file, modified));
  }

  @override
  Future<void> setSize(int size) async {
    await _arrived();
    await _fs._change(_path, () => _client.setSize(_file, size));
  }

  @override
  Future<void> close() async {
    await _arrived();
    _check();
    await _fs._do(_path, () => _client.closeHandle(_file));
  }

  /// Waits for the answer to closing, but not for success: as long as the
  /// file is open here, its name can be neither changed nor deleted.
  @override
  Future<void> abort() async {
    _collected.clear();
    _error ??= RemoteFsException(FileFailure.cancelled, _path);
    await _arrived();
    if (_client.isClosed) return;
    try {
      await _client.closeHandle(_file);
    } on SmbException {
      // Nothing was promised.
    }
  }
}

/// Finds the links to directories a server keeps to itself, by the numbers of
/// the directories: what a link leads to lies in another directory than the
/// link, or has the same number as something next to it. In that case nobody
/// can tell which of the two is the link, and both are taken for one: nothing
/// is copied or deleted by mistake.
final class _Links {
  /// The directory everything is looked at in.
  int home = 0;
  final _seen = <int>{};
  final _twice = <int>{};

  void add(List<SmbInfo> part) {
    for (final i in part) {
      if (i.isDirectory && i.id != 0 && !_seen.add(i.id)) _twice.add(i.id);
    }
  }

  bool leadAway(({int self, int parent}) at) =>
      home != 0 && at.parent != 0 && at.parent != home || at.self != 0 && _twice.contains(at.self);
}
