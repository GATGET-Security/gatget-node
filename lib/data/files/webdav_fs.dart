import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpClientResponse, SecurityContext;
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../../core/files/file_operations.dart';
import '../../core/files/remote_file.dart';
import '../../core/files/remote_fs.dart';
import '../../core/files/remote_path.dart';
import '../../core/webdav/webdav.dart';
import 'file_connection.dart';
import 'file_host.dart';
import 'share_exception.dart';

/// What the pages know about a failure of the client.
ShareFailure shareFailureOf(WebDavException e) => switch (e.kind) {
  WebDavFailure.address || WebDavFailure.notReachable => ShareFailure.unreachable,
  WebDavFailure.notHttps || WebDavFailure.authUnsupported => ShareFailure.unsafe,
  WebDavFailure.timeout => ShareFailure.timeout,
  WebDavFailure.certificate => ShareFailure.certificate,
  WebDavFailure.authFailed => ShareFailure.signIn,
  WebDavFailure.forbidden => ShareFailure.forbidden,
  WebDavFailure.notFound => ShareFailure.notFound,
  WebDavFailure.notWebDav || WebDavFailure.protocol => ShareFailure.wrongService,
  WebDavFailure.redirected => ShareFailure.redirected,
  WebDavFailure.tooManyRequests => ShareFailure.tooManyRequests,
  WebDavFailure.maintenance => ShareFailure.maintenance,
  WebDavFailure.lost => ShareFailure.lost,
  _ => ShareFailure.other,
};

/// Helps to set up a share. Throws [WebDavException], which has the
/// certificate or the other address the user needs to see; [shareFailureOf]
/// turns it into what the pages know.
abstract final class WebDavSetup {
  static const _finder = WebDavFinder();

  /// What is behind the address the user [typed]. If the certificate is not
  /// trusted, the exception has it; after the user has confirmed it, call
  /// this again with its fingerprint as [certificate].
  static Future<WebDavPlace> find(String typed, {String? certificate, WebDavFinder finder = _finder}) =>
      finder.find(typed, pin: certificate);

  /// Signs in and returns what is to be saved as [ShareHost.host], `port` and
  /// `path`. Only then the path of a Nextcloud user is known.
  static Future<WebDavPlace> signIn(
    WebDavPlace place,
    String username,
    String password, {
    String? certificate,
    WebDavFinder finder = _finder,
  }) => finder.signIn(place, username, password, pin: certificate);

  static Stream<({WebDavStep step, ShareFailure? failure, String? detail, bool known})> diagnose(
    ShareHost host,
    String password, {
    SecurityContext? trustedContext,
  }) =>
      diagnoseWebDav(
        address: WebDavConnection.addressOf(host),
        username: host.username,
        password: password,
        nextcloud: host.nextcloud,
        pin: host.certificate,
        trustedContext: trustedContext,
      ).map((c) {
        final e = c.failure;
        return (
          step: c.step,
          failure: e == null ? null : shareFailureOf(e),
          detail: e == null ? c.detail : e.location ?? e.status?.toString() ?? e.detail,
          known: c.known,
        );
      });

  /// Takes the app password of [host] back on the server, for when the share
  /// is deleted. `false` if there was none to take back.
  static Future<bool> revoke(ShareHost host, String password, {SecurityContext? trustedContext}) async {
    final address = WebDavConnection.addressOf(host);
    final at = address.path.indexOf('/remote.php/');
    if (!host.nextcloud || at < 0) return false;
    final client = WebDavClient(
      address: address,
      username: host.username,
      password: password,
      pinnedFingerprint: host.certificate,
      trustedContext: trustedContext,
    );
    try {
      return await NextcloudLogin.revoke(client, address.path.substring(0, at));
    } finally {
      client.close();
    }
  }
}

/// A WebDAV server the user signed in to. HTTP has no lasting connection:
/// each request finds its own way, so this one only ends when it is closed or
/// the server no longer takes the password.
final class WebDavConnection implements FileConnection {
  WebDavConnection._(this._host, this._newClient);

  final ShareHost _host;
  final WebDavClient Function() _newClient;
  final _sessions = <WebDavFs>{};
  bool _closed = false;

  /// Large uploads that broke off, by the path of the file. They stay to be
  /// continued, and go with the directory they were for.
  final _uploads = <String, String>{};

  /// Whether the server makes changes under a condition; `false` once it
  /// refused one that was true.
  bool _takesConditions = true;

  /// Addresses of what else is left of attempts whose connection broke.
  final _leftovers = <String>{};

  /// Looks whether there are files at the address of [host] for this
  /// [password]. Throws only [ShareException].
  static Future<WebDavConnection> connect(
    ShareHost host,
    String password, {
    Duration timeout = const Duration(seconds: 15),
    SecurityContext? trustedContext,
    WebDavPatience? patience,
  }) async {
    final address = addressOf(host);
    WebDavClient client({bool answered = false}) => WebDavClient(
      address: address,
      username: host.username,
      password: password,
      pinnedFingerprint: host.certificate,
      trustedContext: trustedContext,
      patience: patience ?? WebDavPatience(connect: timeout),
      answered: answered,
    );
    final first = client();
    try {
      final top = await first.find('${address.path}/');
      if (!top.self.isDirectory) throw const ShareException(ShareFailure.wrongService, 'a file');
      return WebDavConnection._(host, () => client(answered: true));
    } on WebDavException catch (e) {
      throw ShareException(shareFailureOf(e), e.status?.toString() ?? e.detail);
    } finally {
      first.close();
    }
  }

  /// [ShareHost.path] is encoded, as in an address.
  static WebDavAddress addressOf(ShareHost host) => WebDavAddress(
    host: host.host,
    port: host.port == 0 ? 443 : host.port,
    path: WebDavAddress.encodePath(WebDavAddress.decodePath(host.path)),
  );

  @override
  Future<RemoteFs> open() async {
    if (_closed) throw const RemoteFsException(FileFailure.lost);
    final fs = WebDavFs._(this, _newClient());
    _sessions.add(fs);
    return fs;
  }

  @override
  bool get isClosed => _closed;

  @override
  Future<void> close() async {
    _closed = true;
    for (final s in [..._sessions]) {
      await s.close();
    }
  }
}

/// Files on a WebDAV server. Measured on Nextcloud, Apache, rclone and
/// SFTPGo; what they do differently decides how things are done here:
///
/// * **A new file.** Nextcloud and Apache take it only if there is none
///   (`If-None-Match`), and drop what breaks off. The servers written in Go
///   ignore that and keep the part that arrived: here it helps to look first,
///   and to remove what broke off.
/// * **New content** is never sent into the file: after a broken connection
///   half of it would be left, on Nextcloud too, which goes on showing the
///   size and ETag of the old content then. It goes next to the file and is
///   moved over it, on Nextcloud from where it collects uploads: that keeps
///   its versions and shares. Nextcloud and Apache do so only if the file
///   still has the ETag that was seen. The servers written in Go know no such
///   condition; the file is looked at right before, and whoever changes it
///   between this look and the move (a few milliseconds) loses their change.
/// * **Deleting** a directory always takes its content along. It is listed
///   right before. Apache also gets the ETag of the empty directory, which
///   changes when something is added. Nextcloud and the servers in Go cannot
///   be told: what is added in that moment goes with it (on Nextcloud into
///   its trash).
/// * **Large files** go to Nextcloud in parts, and go on where they broke
///   off. Other servers have nothing like that.
///
/// A change is never sent twice. If its answer is lost, that is said
/// ([FileFailure.lost]), and the next look tells what happened.
final class WebDavFs implements WholeFileFs {
  WebDavFs._(this._connection, this._client) : _base = _client.address.path {
    final names = WebDavAddress.decodePath(_base);
    final at = names.indexOf('remote.php');
    if (_connection._host.nextcloud && at >= 0 && names.length > at + 3 && names[at + 2] == 'files') {
      _parts = WebDavAddress.encodePath([...names.take(at), 'remote.php', 'dav', 'uploads', names[at + 3]]);
    }
  }

  final WebDavConnection _connection;
  final WebDavClient _client;
  final String _base;

  /// Where Nextcloud collects the parts of large files; `null` elsewhere.
  String? _parts;
  bool get _isCloud => _parts != null;
  bool _closed = false;

  /// Directories seen before. Apache wants a slash behind them, and would
  /// answer every question twice without.
  final _directories = <String>{};

  @override
  FileTraits get traits => _connection._host.traits;

  @override
  bool get isClosed => _closed || _connection._closed;

  @override
  Future<void> close() async {
    _closed = true;
    _connection._sessions.remove(this);
    _client.close();
  }

  // --- Addresses and errors -----------------------------------------------------

  String _url(String path, {bool directory = false}) {
    final plain = RemotePath.normalize(path);
    // A name nobody could read would lead to another file.
    if (plain.runes.any((r) => r < 0x20 || r == 0x7f || r == 0xfffd)) {
      throw RemoteFsException(FileFailure.unsupported, path);
    }
    final url = '$_base${WebDavAddress.encodePath(plain.split('/').where((n) => n.isNotEmpty))}';
    return directory || plain == RemotePath.root ? '$url/' : url;
  }

  Future<T> _do<T>(String path, Future<T> Function() action, {bool changes = false}) async {
    if (isClosed) throw RemoteFsException(FileFailure.lost, path);
    try {
      return await action();
    } on Object catch (e) {
      throw _translate(e, path, changes: changes);
    }
  }

  RemoteFsException _translate(Object e, String path, {bool changes = false}) {
    if (e is RemoteFsException) return e;
    if (isClosed) return RemoteFsException(FileFailure.lost, path);
    if (e is! WebDavException) return RemoteFsException(FileFailure.failed, path, e.runtimeType.toString());
    switch (e.kind) {
      case WebDavFailure.lost || WebDavFailure.timeout || WebDavFailure.notReachable || WebDavFailure.certificate:
        return RemoteFsException(FileFailure.lost, path, e.kind.name);
      case WebDavFailure.authFailed:
        // Connecting again says why, or asks for the new password.
        unawaited(_connection.close());
        return RemoteFsException(FileFailure.lost, path, e.kind.name);
      case WebDavFailure.server when changes && (e.status == 502 || e.status == 504):
        // A proxy that got no answer from the server behind it.
        return RemoteFsException(FileFailure.lost, path, '${e.status}');
      default:
    }
    return switch (e.kind) {
      WebDavFailure.forbidden => RemoteFsException(FileFailure.permission, path),
      WebDavFailure.notFound => RemoteFsException(FileFailure.notFound, path),
      WebDavFailure.precondition => RemoteFsException(FileFailure.changed, path),
      WebDavFailure.quota => RemoteFsException(FileFailure.noSpace, path, e.status == 413 ? 'too large' : null),
      WebDavFailure.locked => RemoteFsException(FileFailure.failed, path, 'in use'),
      WebDavFailure.maintenance => RemoteFsException(FileFailure.failed, path, 'maintenance'),
      _ => RemoteFsException(FileFailure.failed, path, e.status?.toString() ?? e.detail ?? e.kind.name),
    };
  }

  /// Servers have few numbers for why something cannot be put at [to]. This
  /// finds out which it was.
  Future<RemoteFsException> _explain(Object e, String to) async {
    final plain = _translate(e, to, changes: true);
    if (e is! WebDavException || plain.kind == FileFailure.lost) return plain;
    if (e.kind == WebDavFailure.precondition) return RemoteFsException(FileFailure.exists, to);
    // Nextcloud, for names its rules forbid.
    if (e.status == 400) return RemoteFsException(FileFailure.failed, to, 'name');
    final unclear =
        const {
          WebDavFailure.conflict,
          WebDavFailure.forbidden,
          WebDavFailure.notFound,
          // Apache, if there is a directory at [to].
          WebDavFailure.redirected,
        }.contains(e.kind) ||
        e.status == 500;
    if (!unclear) return plain;
    try {
      final above = RemotePath.parent(to);
      if (await _look(above) == null) return RemoteFsException(FileFailure.notFound, above);
      if (await _look(to) != null) return RemoteFsException(FileFailure.exists, to);
    } on RemoteFsException catch (other) {
      if (other.kind == FileFailure.lost) return other;
    }
    return plain;
  }

  // --- Looking --------------------------------------------------------------------

  static RemoteFile _file(String path, DavEntry e) => RemoteFile(
    path: path,
    type: e.isDirectory ? RemoteFileType.directory : RemoteFileType.file,
    size: e.isDirectory ? 0 : e.size ?? 0,
    modified: e.modified,
    // That of a directory changes with what is in it.
    version: e.isDirectory ? null : e.etag,
  );

  void _remember(RemoteFile f) {
    if (f.type != RemoteFileType.directory) {
      _directories.remove(f.path);
      return;
    }
    if (_directories.length > 5000) _directories.clear();
    _directories.add(f.path);
  }

  Future<DavListing> _find(String path, {bool children = false, List<String> properties = WebDavClient.listed}) async {
    final known = _directories.contains(path);
    try {
      return await _client.find(
        _url(path, directory: known || children),
        children: children,
        properties: properties,
      );
    } on WebDavException catch (e) {
      if (!known || children || e.kind != WebDavFailure.notFound) rethrow;
      // Maybe a file took its place.
      _directories.remove(path);
      return _client.find(_url(path), properties: properties);
    }
  }

  @override
  Future<RemoteFile> stat(String path, {bool followLinks = true}) => _do(path, () async {
    final f = _file(path, (await _find(path)).self);
    _remember(f);
    return f;
  });

  Future<RemoteFile?> _look(String path) async {
    try {
      return await stat(path);
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.notFound) return null;
      rethrow;
    }
  }

  @override
  Future<String> home() async => RemotePath.root;

  @override
  Future<String> resolve(String path) async => (await stat(RemotePath.normalize(path))).path;

  @override
  Future<List<RemoteFile>> list(String path) async {
    final out = <RemoteFile>[];
    await for (final part in entries(path)) {
      out.addAll(part);
      if (out.length > FileOperations.maxEntries) throw RemoteFsException(FileFailure.tooMany, path);
    }
    return out;
  }

  @override
  Stream<List<RemoteFile>> entries(String path) async* {
    final DavListing found;
    try {
      found = await _do(path, () => _find(path, children: true));
    } on RemoteFsException catch (e) {
      // Apache finds no file if there is a slash behind it.
      if (e.kind != FileFailure.notFound || await _look(path) == null) rethrow;
      throw RemoteFsException(FileFailure.failed, path, 'not a directory');
    }
    if (!found.self.isDirectory) throw RemoteFsException(FileFailure.failed, path, 'not a directory');
    final files = [
      for (final MapEntry(:key, :value) in found.children.entries) _file(RemotePath.join(path, key), value),
    ];
    files.forEach(_remember);
    yield files;
  }

  /// Nextcloud tells the quota of the user; without a limit it tells nothing,
  /// as most servers.
  @override
  Future<FileSystemInfo?> fileSystem(String path) => _do(path, () async {
    final DavEntry e;
    try {
      e = (await _find(path, properties: WebDavClient.quota)).self;
    } on WebDavException catch (e) {
      if (e.kind == WebDavFailure.notFound) rethrow;
      if (_translate(e, path).kind == FileFailure.lost) rethrow;
      return null;
    }
    final (free, used) = (e.available ?? -1, e.used ?? -1);
    return free < 0 || used < 0 ? null : FileSystemInfo(id: 'webdav', total: used + free, free: free);
  });

  /// Whether [now] still is what was [seen]. Without an ETag size and date
  /// have to do: a change of the same size within the same second goes
  /// unnoticed then.
  static bool _isAsSeen(RemoteFile now, RemoteFile seen) =>
      now.type == seen.type &&
      (now.version != null && seen.version != null
          ? now.version == seen.version
          : now.size == seen.size && now.modified == seen.modified);

  /// The ETag of the answer itself says whether it is the file that is
  /// [expect]ed: with a condition in the question, Apache would refuse every
  /// file younger than a second.
  @override
  Stream<Uint8List> read(String path, {int offset = 0, int? length, RemoteFile? expect}) async* {
    var seen = expect;
    // Without knowing its version, or whether it is a file at all, for which
    // some servers would send a page with links.
    final nothing = length == 0 || expect != null && offset > 0 && offset >= expect.size;
    if (seen?.version == null || nothing) {
      final now = await stat(path);
      if (expect != null && !_isAsSeen(now, expect)) throw RemoteFsException(FileFailure.changed, path);
      seen = now;
    }
    if (seen!.type != RemoteFileType.file) throw RemoteFsException(FileFailure.unsupported, path);
    if (nothing || offset > 0 && offset >= seen.size) return;

    final HttpClientResponse response = await _do(path, () => _client.get(_url(path), offset: offset, length: length));
    final parts = StreamIterator(_client.parts(response));
    try {
      final etag = plainEtag(response.headers.value('etag'));
      if (expect != null && etag != null && seen.version != null && etag != seen.version) {
        throw RemoteFsException(FileFailure.changed, path);
      }
      int? left;
      var skip = 0;
      if (response.statusCode == 206) {
        final range = RegExp(r'^bytes (\d+)-(\d+)/(\d+|\*)$').firstMatch(response.headers.value('content-range') ?? '');
        final last = int.tryParse(range?[2] ?? '');
        if (last == null || int.tryParse(range![1]!) != offset || last < offset) {
          throw RemoteFsException(FileFailure.failed, path, 'range');
        }
        left = last - offset + 1;
        if (range[3] != '*' && int.tryParse(range[3]!) != seen.size) {
          throw RemoteFsException(FileFailure.changed, path);
        }
      } else {
        // The server ignores the range and sends all of it.
        skip = offset;
        if (response.contentLength > seen.size) throw RemoteFsException(FileFailure.changed, path);
        if (response.contentLength >= 0) left = max(0, response.contentLength - offset);
      }
      // As long as it was said to be, whatever the answer says of itself:
      // the start of a file must not pass for all of it.
      final whole = seen.size - offset, wanted = length == null ? whole : min(length, whole);
      if (left != null && left < wanted) throw RemoteFsException(FileFailure.incomplete, path);
      left = wanted;
      while (left! > 0 && await _do(path, parts.moveNext)) {
        var part = parts.current;
        if (skip > 0) {
          final n = min(skip, part.length);
          skip -= n;
          part = Uint8List.sublistView(part, n);
          if (part.isEmpty) continue;
        }
        if (part.length > left) part = Uint8List.sublistView(part, 0, left);
        left -= part.length;
        yield part;
      }
      // Something may end without the connection breaking.
      if (left > 0) throw RemoteFsException(FileFailure.incomplete, path);
    } finally {
      unawaited(Future.sync(parts.cancel).then((_) {}, onError: (Object _) {}));
    }
  }

  // --- Changing -------------------------------------------------------------------

  @override
  Future<void> makeDirectory(String path, {int? mode}) async {
    // rclone says "created" to one that is there.
    if (!_isCloud && await _look(path) != null) throw RemoteFsException(FileFailure.exists, path);
    await _do(path, () async {
      try {
        await _client.change('MKCOL', _url(path, directory: true));
      } on WebDavException catch (e) {
        throw await _explain(e, path);
      }
    });
  }

  Map<String, String> _to(String path, {bool directory = false, bool overwrite = false}) => {
    'destination': _client.destination(_url(path, directory: directory)),
    'overwrite': overwrite ? 'T' : 'F',
  };

  @override
  Future<void> rename(String from, String to) async {
    if (from != to && RemotePath.isWithin(to, from)) throw RemoteFsException(FileFailure.intoItself, from);
    final directory = (await stat(from)).type == RemoteFileType.directory;
    await _do(to, () async {
      try {
        await _client.change(
          'MOVE',
          _url(from, directory: directory),
          headers: _to(to, directory: directory),
        );
      } on WebDavException catch (e) {
        throw await _explain(e, to);
      }
    });
    _directories.removeWhere((d) => RemotePath.isWithin(d, from));
  }

  @override
  Future<void> copyFile(String from, String to) async {
    if ((await stat(from)).type != RemoteFileType.file) throw RemoteFsException(FileFailure.unsupported, from);
    await _do(to, () async {
      try {
        await _client.change('COPY', _url(from), headers: _to(to));
      } on WebDavException catch (e) {
        throw await _explain(e, to);
      }
    });
  }

  @override
  Future<void> removeFile(String path) async {
    final f = await stat(path);
    if (f.type != RemoteFileType.file) throw RemoteFsException(FileFailure.failed, path, 'directory');
    await _do(path, changes: true, () async {
      final url = _url(path);
      if (_isCloud) {
        await _client.change('DELETE', url, headers: {'if-match': ?f.version});
        return;
      }
      await _changeIf(
        'DELETE',
        url,
        about: url,
        etag: f.version,
        check: () async {
          if ((await stat(path)).type != RemoteFileType.file) throw RemoteFsException(FileFailure.changed, path);
        },
      );
    });
  }

  @override
  Future<void> removeDirectory(String path) async {
    if (RemotePath.normalize(path) == RemotePath.root) throw RemoteFsException(FileFailure.protected, path);
    await _do(path, changes: true, () async {
      if ((await stat(path)).type != RemoteFileType.directory) {
        throw RemoteFsException(FileFailure.failed, path, 'not a directory');
      }
      Future<DavEntry> empty() async {
        final found = await _find(path, children: true);
        if (found.children.isNotEmpty || found.odd > 0) throw RemoteFsException(FileFailure.failed, path, 'not empty');
        return found.self;
      }

      final directory = await empty();
      final url = _url(path, directory: true);
      if (_isCloud) {
        // Refuses every condition on a directory, also a true one.
        await _client.change('DELETE', url);
      } else {
        await _changeIf('DELETE', url, about: url, etag: directory.etag, check: empty);
      }
    });
    _directories.remove(path);
    for (final file in _connection._uploads.keys.where((f) => RemotePath.isWithin(f, path)).toList()) {
      await dropCreate(file);
    }
  }

  /// Makes a change only if what is at [about] still has this [etag]. [check]
  /// looks at it once more, and throws if it is not what it was.
  ///
  /// Apache keeps to such a condition. The servers written in Go refuse every
  /// one, so a refusal of what has not changed tells that it is of no use
  /// there. A refused change was not made, so it can be asked for again.
  Future<void> _changeIf(
    String method,
    String url, {
    required String about,
    required String? etag,
    required Future<void> Function() check,
    Map<String, String> headers = const {},
  }) async {
    if (etag != null && _connection._takesConditions) {
      try {
        await _client.change(method, url, headers: {...headers, 'if': _condition(about, etag)});
        return;
      } on WebDavException catch (e) {
        if (e.kind != WebDavFailure.precondition) rethrow;
      }
      await check();
      _connection._takesConditions = false;
    } else {
      await check();
    }
    await _client.change(method, url, headers: headers);
  }

  String _condition(String url, String etag) => '<${_client.destination(url)}> ([$etag])';
  String? _conditionFor(String url, String? etag) => etag == null ? null : _condition(url, etag);

  /// Nextcloud has a property of its own for it. Others say yes and do
  /// nothing (Apache), or know another one.
  @override
  Future<void> setModified(String path, DateTime modified) async {
    if (!_isCloud) throw RemoteFsException(FileFailure.unsupported, path);
    final seconds = modified.millisecondsSinceEpoch ~/ 1000;
    await _do(path, changes: true, () async {
      final answer = await _client.change(
        'PROPPATCH',
        _url(path),
        body:
            '<?xml version="1.0" encoding="utf-8"?><d:propertyupdate xmlns:d="DAV:"><d:set><d:prop>'
            '<d:lastmodified>$seconds</d:lastmodified></d:prop></d:set></d:propertyupdate>',
      );
      final said = parseMultistatus(answer.body).firstOrNull;
      if (said == null || said.refused.isNotEmpty) throw RemoteFsException(FileFailure.unsupported, path);
    });
  }

  @override
  Future<RemoteWriter> create(String path, {bool private = false, int? size}) async {
    if (!traits.accepts(RemotePath.name(path))) throw RemoteFsException(FileFailure.failed, path, 'name');
    await _tidy();
    if (await _look(path) != null) throw RemoteFsException(FileFailure.exists, path);
    return _DavWriter(this, path, size);
  }

  static String _random() {
    final r = Random.secure();
    return List.generate(8, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  @override
  Future<RemoteFile> replaceContent(
    String path,
    Stream<Uint8List> Function() open,
    int size, {
    required RemoteFile was,
    void Function(int bytes)? onProgress,
  }) async {
    await _tidy();
    await _checkUnchanged(path, was);
    final url = _url(path);
    final beside = RemotePath.join(RemotePath.parent(path), '.${_random()}.gatget.tmp');
    final _Upload upload;
    if (!_isCloud) {
      upload = _Whole(await _do(path, () => _client.put(_url(beside), length: size)));
      _connection._leftovers.add(_url(beside));
    } else {
      final parts = '${_parts!}/gatget-${_random()}';
      _connection._leftovers.add('$parts/');
      upload = _Parts(
        this,
        path,
        parts,
        size,
        was: was,
        condition: {'if': ?_conditionFor(url, was.version), 'overwrite': 'T'},
      );
    }
    try {
      var sent = 0;
      await for (final chunk in open()) {
        if (sent + chunk.length > size) throw RemoteFsException(FileFailure.incomplete, path);
        await _do(path, () => upload.add(chunk), changes: true);
        sent += chunk.length;
        onProgress?.call(sent);
      }
      if (sent != size) throw RemoteFsException(FileFailure.incomplete, path);
      if (_isCloud) {
        await _do(path, upload.finish, changes: true);
      } else {
        await _do(beside, upload.finish, changes: true);
        if ((await stat(beside)).size != size) throw RemoteFsException(FileFailure.incomplete, path);
        await _do(
          path,
          changes: true,
          () => _changeIf(
            'MOVE',
            _url(beside),
            about: url,
            etag: was.version,
            check: () => _checkUnchanged(path, was),
            headers: _to(path, overwrite: true),
          ),
        );
      }
    } on Object catch (e) {
      upload.abort();
      final lost = e is RemoteFsException && e.kind == FileFailure.lost;
      // The server may still be putting them together, into this very file.
      // Taking them away now could leave half of it. Nextcloud removes them
      // itself after a day.
      if (lost && upload is _Parts && upload.isAsked) _connection._leftovers.remove('${upload.directory}/');
      if (!lost) await _tidy();
      rethrow;
    }
    _connection._leftovers.removeAll([_url(beside), if (upload is _Parts) '${upload.directory}/']);
    final now = await stat(path);
    if (now.size != size) throw RemoteFsException(FileFailure.incomplete, path);
    return now;
  }

  Future<void> _checkUnchanged(String path, RemoteFile was) async {
    final now = await _look(path);
    if (now == null || !_isAsSeen(now, was)) throw RemoteFsException(FileFailure.changed, path);
  }

  /// Removes what earlier attempts left. All of it has a random name of this
  /// app. That it goes is not part of what comes next.
  Future<void> _tidy() async {
    for (final url in [..._connection._leftovers]) {
      try {
        await _client.change('DELETE', url);
      } on WebDavException catch (e) {
        if (e.kind != WebDavFailure.notFound) continue;
      }
      _connection._leftovers.remove(url);
    }
  }

  // --- Large files on Nextcloud ---------------------------------------------------

  /// Where the parts of [path] are. The same for everyone who knows the path,
  /// so another connection finds them, also after a restart of the app.
  String _partsOf(String path) =>
      '${_parts!}/gatget-${sha256.convert(utf8.encode(_url(path))).toString().substring(0, 40)}';

  @override
  Future<({RemoteWriter writer, int offset})?> resumeCreate(String path, {required int size}) async {
    if (!_isCloud || size <= _Parts.from) return null;
    final directory = _partsOf(path);
    return _do(path, () async {
      final DavListing there;
      try {
        there = await _client.find('$directory/', children: true);
      } on WebDavException catch (e) {
        if (e.kind == WebDavFailure.notFound) return null;
        rethrow;
      }
      // Whole parts from the first one on. Anything after a gap, or of
      // another size, is sent again under the same number.
      var parts = 0;
      while (parts * _Parts.sizeFor(size) < size) {
        final part = there.children[_Parts.name(parts + 1)];
        if (part?.size != min(_Parts.sizeFor(size), size - parts * _Parts.sizeFor(size))) break;
        parts++;
      }
      if (parts == 0) return null;
      final offset = min(parts * _Parts.sizeFor(size), size);
      _connection._uploads[path] = directory;
      return (
        writer: _DavWriter(
          this,
          path,
          size,
          resumed: _Parts(this, path, directory, size, done: parts),
          sent: offset,
        ),
        offset: offset,
      );
    });
  }

  @override
  Future<void> dropCreate(String path) async {
    if (!_isCloud) return;
    await _do(path, changes: true, () async {
      try {
        await _client.change('DELETE', '${_partsOf(path)}/');
      } on WebDavException catch (e) {
        if (e.kind != WebDavFailure.notFound) rethrow;
      }
    });
    _connection._uploads.remove(path);
  }

  // --- What WebDAV does not have ----------------------------------------------------

  static Future<Never> _none(String path) async => throw RemoteFsException(FileFailure.unsupported, path);

  @override
  Future<String> readLink(String path) => _none(path);
  @override
  Future<void> makeLink(String path, String target) => _none(path);
  @override
  Future<void> setMode(String path, int mode) => _none(path);
  @override
  Future<void> setOwner(String path, int uid, int gid) => _none(path);
  @override
  Future<RemoteWriter> openForAttributes(String path) => _none(path);
  @override
  Future<RemoteWriter> openForWriting(String path, {int offset = 0, bool readable = false}) => _none(path);
}

/// Content on its way.
abstract interface class _Upload {
  Future<void> add(Uint8List chunk);

  /// Ends it. Whether the server made something new of it, if it says so.
  Future<bool> finish();
  void abort();
}

final class _Whole implements _Upload {
  _Whole(this._put);
  final DavUpload _put;

  @override
  Future<void> add(Uint8List chunk) => _put.add(chunk);
  @override
  Future<bool> finish() async => (await _put.finish()).status == 201;
  @override
  void abort() => _put.abort();
}

/// A large file, or new content, for Nextcloud ("chunked upload v2"): parts go
/// into a directory of their own, and the server puts them together at the
/// end, if they are as long as they should be.
final class _Parts implements _Upload {
  _Parts(
    this._fs,
    this._path,
    this.directory,
    this._size, {
    int done = 0,
    this.was,
    this.condition = const {'overwrite': 'F'},
  }) : _number = done,
       _begun = done > 0 {
    _sent = _size == null ? 0 : min(done * _length, _size);
  }

  final WebDavFs _fs;
  final String _path;
  final String directory;
  final int? _size;

  /// The file that gets new content.
  final RemoteFile? was;
  final Map<String, String> condition;

  /// Larger files go this way.
  static const from = 20 * 1024 * 1024;
  static const _usual = 10 * 1024 * 1024;

  /// Nextcloud takes 10,000 parts. The size only depends on that of the
  /// file, so that whoever goes on finds the same borders.
  static int sizeFor(int size) => max(_usual, (size / 9000).ceil());
  static String name(int number) => number.toString().padLeft(5, '0');

  late final int _length = _size == null ? _usual : sizeFor(_size);
  int _number;
  bool _begun;
  int _sent = 0;
  DavUpload? _part;

  /// Whether the server was told to put the parts together.
  bool isAsked = false;

  /// Of a file whose size nobody knows: a part has to say its own first.
  final _waiting = BytesBuilder();

  Map<String, String> get _target => {
    'destination': _fs._client.destination(_fs._url(_path)),
    if (_size != null) 'oc-total-length': '$_size',
  };

  Future<void> _begin() async {
    if (_begun) return;
    try {
      await _fs._client.change('MKCOL', '$directory/', headers: _target);
    } on WebDavException catch (e) {
      if (e.kind != WebDavFailure.conflict || e.status != 405) rethrow;
      // Of an attempt nobody could go on with.
      await _fs._client.change('DELETE', '$directory/');
      await _fs._client.change('MKCOL', '$directory/', headers: _target);
    }
    _begun = true;
  }

  Future<DavUpload> _open(int length) =>
      _fs._client.put('$directory/${name(_number + 1)}', length: length, headers: _target);

  @override
  Future<void> add(Uint8List chunk) async {
    await _begin();
    for (var i = 0; i < chunk.length;) {
      if (_size == null) {
        final n = min(_length - _waiting.length, chunk.length - i);
        _waiting.add(Uint8List.sublistView(chunk, i, i += n));
        if (_waiting.length == _length) await _sendWaiting();
        continue;
      }
      final part = _part ??= await _open(min(_length, _size - _sent));
      final n = min(part.length! - part.sent, chunk.length - i);
      await part.add(Uint8List.sublistView(chunk, i, i += n));
      _sent += n;
      if (part.sent == part.length) {
        await part.finish();
        _part = null;
        _number++;
      }
    }
  }

  Future<void> _sendWaiting() async {
    final content = _waiting.takeBytes();
    final part = _part = await _open(content.length);
    await part.add(content);
    await part.finish();
    _part = null;
    _number++;
    _sent += content.length;
  }

  @override
  Future<bool> finish() async {
    // Nothing was added to a file without content.
    await _begin();
    if (_waiting.isNotEmpty || _number == 0) await _sendWaiting();
    isAsked = true;
    try {
      await _fs._client.change(
        'MOVE',
        '$directory/.file',
        headers: {..._target, 'oc-total-length': '$_sent', ...condition},
      );
    } on WebDavException catch (e) {
      if (!await _wasDone(e)) rethrow;
    }
    return true;
  }

  /// Putting a large file together can take longer than a proxy waits, or
  /// the answer gets lost. Then this looks whether it happens: the parts are
  /// gone, and the file is there in full. Never asked for a second time here.
  Future<bool> _wasDone(WebDavException e) async {
    // Usually 20 seconds and 10 minutes.
    final Duration limit;
    final finish = _fs._client.patience.finish;
    switch (e.kind) {
      case WebDavFailure.lost:
        // It may never have arrived there. Whoever goes on asks again.
        limit = finish ~/ 15;
      // 423: an attempt before this one still is at it.
      case WebDavFailure.timeout || WebDavFailure.locked:
        limit = finish * 2;
      case WebDavFailure.server when e.status == 502 || e.status == 504:
        limit = finish * 2;
      default:
        return false;
    }
    final clock = Stopwatch()..start();
    var pause = const Duration(seconds: 1);
    do {
      await Future<void>.delayed(pause);
      if (pause.inSeconds < 10) pause *= 2;
      try {
        await _fs._client.find('$directory/');
      } on WebDavException catch (e) {
        if (e.kind != WebDavFailure.notFound) continue;
        final now = await _fs._look(_path);
        return now != null && now.size == _sent && (was == null || !WebDavFs._isAsSeen(now, was!));
      }
    } while (clock.elapsed < limit && !_fs.isClosed);
    return false;
  }

  @override
  void abort() => _part?.abort();
}

/// Holds a new file until [flush] ends it.
final class _DavWriter implements RemoteWriter {
  _DavWriter(this._fs, this._path, this._size, {_Parts? resumed, this._sent = 0}) : _upload = resumed;

  final WebDavFs _fs;
  final String _path;
  final int? _size;
  _Upload? _upload;
  int _sent;
  RemoteFile? _done;
  RemoteFsException? _error;

  /// The start of a file of unknown size: most are small, and then the
  /// server is told the size after all.
  final _start = BytesBuilder();
  static const _most = 8 * 1024 * 1024;

  Future<T> _step<T>(Future<T> Function() action) async {
    if (_error case final e?) throw e;
    try {
      return await _fs._do(_path, action, changes: true);
    } on RemoteFsException catch (e) {
      _error = e;
      rethrow;
    }
  }

  Future<_Upload> _begin(int? size) async {
    if (_fs._isCloud && (size == null || size > _Parts.from)) {
      return _Parts(_fs, _path, _fs._connection._uploads[_path] = _fs._partsOf(_path), size);
    }
    return _Whole(await _fs._client.put(_fs._url(_path), length: size, headers: const {'if-none-match': '*'}));
  }

  @override
  Future<void> add(Uint8List chunk) => _step(() async {
    if (_done != null) throw RemoteFsException(FileFailure.unsupported, _path);
    if (_size != null && _sent + chunk.length > _size) throw RemoteFsException(FileFailure.incomplete, _path);
    if (_upload == null && _size == null && _sent + chunk.length <= _most) {
      _start.add(chunk);
    } else {
      if (_upload == null) {
        _upload = await _begin(_size);
        if (_start.isNotEmpty) await _upload!.add(_start.takeBytes());
      }
      await _upload!.add(chunk);
    }
    _sent += chunk.length;
  });

  @override
  Future<void> flush() => _step(() async {
    if (_done != null) return;
    if (_size != null && _sent != _size) throw RemoteFsException(FileFailure.incomplete, _path);
    final bool isNew;
    try {
      if (_upload == null) {
        _upload = await _begin(_sent);
        if (_start.isNotEmpty) await _upload!.add(_start.takeBytes());
      }
      isNew = await _upload!.finish();
    } on WebDavException catch (e) {
      throw await _fs._explain(e, _path);
    }
    _fs._connection._uploads.remove(_path);
    final there = await _fs.stat(_path);
    if (there.size != _sent) {
      // Only if it is surely the one that was just made.
      if (isNew) await _fs._client.change('DELETE', _fs._url(_path));
      throw RemoteFsException(FileFailure.incomplete, _path);
    }
    _done = there;
  });

  /// Before [flush] nothing is there; this is what is known of it.
  @override
  Future<RemoteFile> stat() async => _done ?? RemoteFile(path: _path, type: RemoteFileType.file, size: _sent);

  @override
  Future<void> setModified(DateTime modified) async {
    if (_done == null) throw RemoteFsException(FileFailure.unsupported, _path);
    await _fs.setModified(_path, modified);
    _done = await _fs.stat(_path);
  }

  @override
  Future<void> close() => flush();

  /// Parts of a large file stay for [WebDavFs.resumeCreate]; whoever does not
  /// go on calls [WebDavFs.dropCreate]. Where the server keeps half of a file
  /// that broke off, it goes, unless the connection is gone as well.
  @override
  Future<void> abort() async {
    final upload = _upload;
    if (_done != null || upload == null) return;
    upload.abort();
    const known = {FileFailure.lost, FileFailure.exists};
    if (_fs._isCloud || known.contains(_error?.kind)) return;
    _error ??= RemoteFsException(FileFailure.cancelled, _path);
    try {
      final left = await _fs._look(_path);
      if (left != null && left.type == RemoteFileType.file && left.size <= _sent) await _fs.removeFile(_path);
    } on RemoteFsException {
      // Whoever knows the name looks again.
    }
  }

  @override
  Future<void> restart() => WebDavFs._none(_path);
  @override
  Future<Uint8List> read(int length) => WebDavFs._none(_path);
  @override
  Future<void> setMode(int mode) => WebDavFs._none(_path);
  @override
  Future<void> setOwner(int uid, int gid) => WebDavFs._none(_path);
  @override
  Future<void> setSize(int size) => WebDavFs._none(_path);
}
