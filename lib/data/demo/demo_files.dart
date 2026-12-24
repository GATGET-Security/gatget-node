import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import '../../core/files/remote_file.dart';
import '../../core/files/remote_fs.dart';
import '../../core/files/remote_path.dart';
import '../files/file_connection.dart';

/// The file system of a demo host in memory: a small Proxmox node, or a
/// container that serves files. It follows the same rules as a real one
/// (permissions apart: the demo is signed in as root), so the file manager
/// needs no demo code of its own.
final class DemoFiles implements FileConnection {
  DemoFiles({this.latency = const Duration(milliseconds: 60), this.bytesPerSecond = 40 * 1024 * 1024, DateTime? now})
    : _guest = false,
      _now = (now ?? DateTime.now()).toUtc() {
    _build();
  }

  /// The container "Fileserver".
  DemoFiles.guest({
    this.latency = const Duration(milliseconds: 60),
    this.bytesPerSecond = 40 * 1024 * 1024,
    DateTime? now,
  }) : _guest = true,
       _now = (now ?? DateTime.now()).toUtc() {
    _build();
  }

  final bool _guest;

  /// Delay of every answer, and the simulated speed; 0 is "at once".
  final Duration latency;
  final int bytesPerSecond;
  final DateTime _now;
  late final _root = _Node.directory(_ago(days: 200));

  /// How many answers still come before the connection "breaks", for tests.
  int? breaksAfter;
  bool _broken = false;

  /// Brings a broken connection back, like signing in again.
  void repair() {
    breaksAfter = null;
    _broken = false;
  }

  @override
  Future<RemoteFs> open() async => _DemoFs(this);

  @override
  bool get isClosed => _broken;

  @override
  Future<void> close() async {}

  Future<void> _answer(String path) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (breaksAfter case final n?) {
      if (n <= 0) _broken = true;
      breaksAfter = n - 1;
    }
    if (_broken) throw RemoteFsException(FileFailure.lost, path);
  }

  DateTime _ago({int days = 0, int hours = 0}) {
    final t = _now.subtract(Duration(days: days, hours: hours));
    return DateTime.fromMillisecondsSinceEpoch(t.millisecondsSinceEpoch ~/ 1000 * 1000, isUtc: true);
  }

  void _build() {
    _Node dir(String path, {int days = 30, int mode = 0x1ed, int uid = 0, int gid = 0}) {
      var at = _root;
      for (final part in path.split('/').where((p) => p.isNotEmpty)) {
        at = at.children!.putIfAbsent(part, () => _Node.directory(_ago(days: days)));
      }
      return at
        ..mode = mode
        ..uid = uid
        ..gid = gid;
    }

    void text(String path, String content, {int days = 12, int mode = 0x1a4, int uid = 0, int gid = 0}) =>
        _parent(path)
            .children![RemotePath.name(path)] = _Node.file(Uint8List.fromList(utf8.encode(content)), _ago(days: days))
          ..mode = mode
          ..uid = uid
          ..gid = gid;
    void large(String path, int size, {int days = 20, int mode = 0x1a4}) =>
        _parent(path).children![RemotePath.name(path)] = _Node.large(size, _ago(days: days))..mode = mode;
    void link(String path, String target) =>
        _parent(path).children![RemotePath.name(path)] = _Node.link(target, _ago(days: 200));

    for (final d in ['boot', 'dev', 'home', 'media', 'opt', 'proc', 'run', 'srv', 'sys', 'usr/bin', 'usr/lib']) {
      dir('/$d', days: 200);
    }
    link('/bin', 'usr/bin');
    link('/lib', 'usr/lib');
    dir('/tmp', days: 0, mode: 0x3ff);
    dir('/root', mode: 0x1c0);
    text('/root/.bashrc', "# ~/.bashrc\nexport LS_OPTIONS='--color=auto'\nalias ll='ls \$LS_OPTIONS -l'\n", days: 200);
    if (_guest) {
      dir('/etc/samba', days: 60);
      text(
        '/etc/samba/smb.conf',
        '[global]\n   workgroup = HOMELAB\n   server role = standalone server\n\n'
            '[media]\n   path = /srv/media\n   read only = no\n   valid users = @family\n',
        days: 1,
      );
      text('/etc/hostname', 'fileserver\n', days: 200);
      text('/etc/hosts', '127.0.0.1 localhost\n192.0.2.20 fileserver.example fileserver\n', days: 200);
      dir('/srv/media/photos', days: 4, uid: 1000, gid: 1000);
      large('/srv/media/photos/2026-summer.zip', 318 * 1024 * 1024, days: 4);
      large('/srv/media/holiday.mp4', 940 * 1024 * 1024, days: 30);
      dir('/var/log/samba', days: 0);
      text('/var/log/samba/log.smbd', '[2026/12/20 08:12:44] smbd version 4.22.6-Debian started.\n', days: 4);
      return;
    }
    text(
      '/root/notes.md',
      '# Homelab\n\n- [x] Update the node\n- [ ] Replace the disk in bay 2\n- [ ] Test the restore of the backups\n',
      days: 2,
    );
    text(
      '/root/backup-check.sh',
      '#!/bin/sh\n# Lists the latest backups.\nls -lt /var/lib/vz/dump | head -n 10\n',
      days: 40,
      mode: 0x1ed,
    );
    dir('/etc/apt/sources.list.d', days: 60);
    text(
      '/etc/apt/sources.list.d/proxmox.sources',
      'Types: deb\nURIs: http://download.proxmox.com/debian/pve\nSuites: trixie\n'
          'Components: pve-no-subscription\nSigned-By: /usr/share/keyrings/proxmox-archive-keyring.gpg\n',
      days: 60,
    );
    dir('/etc/network');
    text(
      '/etc/network/interfaces',
      'auto lo\niface lo inet loopback\n\niface eno1 inet manual\n\nauto vmbr0\niface vmbr0 inet static\n'
          '        address 192.0.2.10/24\n        gateway 192.0.2.1\n        bridge-ports eno1\n'
          '        bridge-stp off\n        bridge-fd 0\n',
      days: 90,
    );
    dir('/etc/pve', mode: 0x1ed, gid: 33);
    text(
      '/etc/pve/storage.cfg',
      'dir: local\n\tpath /var/lib/vz\n\tcontent iso,vztmpl,backup\n\n'
          'nfs: nas\n\tserver nas.example\n\texport /srv/proxmox\n\tpath /mnt/pve/nas\n\tcontent images,backup\n',
      days: 33,
      mode: 0x1a0,
      gid: 33,
    );
    dir('/etc/ssh');
    text('/etc/ssh/sshd_config', 'PermitRootLogin prohibit-password\nPasswordAuthentication no\n', days: 180);
    text('/etc/fstab', '# <file system> <mount point> <type> <options>\n/dev/pve/root / ext4 errors=remount-ro 0 1\n');
    text('/etc/hostname', 'pve\n', days: 200);
    text('/etc/hosts', '127.0.0.1 localhost\n192.0.2.10 pve.example pve\n', days: 200);
    text('/etc/motd', 'Welcome to the demo node.\n', days: 200);
    link('/etc/os-release', '../usr/lib/os-release');
    text('/usr/lib/os-release', 'PRETTY_NAME="Debian GNU/Linux 13 (trixie)"\nID=debian\n', days: 100);
    dir('/opt/homepage', days: 8, uid: 1000, gid: 1000);
    text(
      '/opt/homepage/compose.yaml',
      'services:\n  homepage:\n    image: ghcr.io/gethomepage/homepage:latest\n    restart: unless-stopped\n'
          '    ports:\n      - "3000:3000"\n    volumes:\n      - ./config:/app/config\n',
      days: 8,
      uid: 1000,
      gid: 1000,
    );
    text('/opt/homepage/.env', 'TZ=Europe/Berlin\n', days: 8, mode: 0x180, uid: 1000, gid: 1000);
    dir('/opt/homepage/config', days: 5, uid: 1000, gid: 1000);
    text('/opt/homepage/config/settings.yaml', 'title: Homelab\ntheme: dark\n', days: 5, uid: 1000, gid: 1000);
    dir('/var/lib/vz/dump', days: 1);
    dir('/var/lib/vz/template/iso', days: 20);
    large('/var/lib/vz/template/iso/debian-13.2.0-amd64-netinst.iso', 783 * 1024 * 1024);
    large('/var/lib/vz/dump/vzdump-lxc-100.tar.zst', 412 * 1024 * 1024, days: 1);
    text(
      '/var/lib/vz/dump/vzdump-lxc-100.log',
      'INFO: Starting Backup of VM 100 (lxc)\nINFO: Finished Backup of VM 100\n',
      days: 1,
    );
    dir('/var/log', days: 0);
    text(
      '/var/log/pveam.log',
      [for (var i = 40; i > 0; i--) '${_ago(hours: i * 5).toIso8601String()} update successful', ''].join('\n'),
      days: 0,
    );
    large('/var/log/syslog.1', 3 * 1024 * 1024, days: 1, mode: 0x1a0);
    dir('/mnt/pve/nas/images', days: 15);
    large('/mnt/pve/nas/images/vm-200-disk-0.qcow2', 1536 * 1024 * 1024, days: 0);
  }

  // --- Tree -------------------------------------------------------------------

  static const _nas = '/mnt/pve/nas';

  _Node? _find(String path) {
    _Node? at = _root;
    for (final part in path.split('/').where((p) => p.isNotEmpty)) {
      at = at?.children?[part];
    }
    return at;
  }

  _Node _parent(String path) {
    final at = _find(_real(RemotePath.parent(path)));
    if (at?.children == null) throw RemoteFsException(FileFailure.notFound, path);
    return at!;
  }

  /// Follows links in every part of [path].
  String _real(String path, [int depth = 0]) {
    if (depth > 20) throw RemoteFsException(FileFailure.notFound, path);
    var at = RemotePath.root;
    for (final part in RemotePath.normalize(path).split('/').where((p) => p.isNotEmpty)) {
      final next = RemotePath.join(at, part);
      final target = _find(next)?.target;
      at = target == null ? next : _real(target.startsWith('/') ? target : '$at/$target', depth + 1);
    }
    return at;
  }

  /// The entry itself; only the directories above it are followed.
  String _entry(String path) =>
      path == RemotePath.root ? path : RemotePath.join(_real(RemotePath.parent(path)), RemotePath.name(path));

  _Node _node(String path, {bool followLinks = false}) =>
      _find(followLinks ? _real(path) : _entry(path)) ?? (throw RemoteFsException(FileFailure.notFound, path));

  static const _names = {0: 'root', 33: 'www-data', 1000: 'admin'};

  RemoteFile _describe(String path, _Node n) {
    final target = n.target == null ? null : _find(_real(path));
    return RemoteFile(
      path: path,
      type: n.type,
      size: target?.size ?? n.size,
      mode: n.type == RemoteFileType.link ? 0x1ff : n.mode,
      uid: n.uid,
      gid: n.gid,
      owner: _names[n.uid],
      group: _names[n.gid],
      modified: n.modified,
      target: n.target,
      targetType: target?.type,
    );
  }
}

final class _Node {
  _Node.directory(this.modified) : type = RemoteFileType.directory, children = {}, target = null, mode = 0x1ed;
  _Node.file(Uint8List content, this.modified)
    : type = RemoteFileType.file,
      children = null,
      target = null,
      bytes = content,
      size = content.length,
      mode = 0x1a4;
  _Node.large(this.size, this.modified) : type = RemoteFileType.file, children = null, target = null, mode = 0x1a4;
  _Node.link(this.target, this.modified) : type = RemoteFileType.link, children = null, mode = 0x1ff;

  final RemoteFileType type;
  final Map<String, _Node>? children;
  final String? target;

  /// `null` for large files: they only have a size.
  Uint8List? bytes;
  int size = 0;
  int mode;
  int uid = 0;
  int gid = 0;
  DateTime modified;
}

final class _DemoFs implements RemoteFs {
  _DemoFs(this._demo);
  final DemoFiles _demo;
  bool _closed = false;

  @override
  bool get isClosed => _closed || _demo._broken;

  @override
  Future<void> close() async => _closed = true;

  Future<void> _answer(String path) => _demo._answer(path);

  @override
  Future<String> home() async {
    await _answer('/root');
    return '/root';
  }

  @override
  Future<String> resolve(String path) async {
    await _answer(path);
    final real = _demo._real(path);
    if (_demo._find(real) == null) throw RemoteFsException(FileFailure.notFound, path);
    return real;
  }

  @override
  Future<List<RemoteFile>> list(String path) async {
    await _answer(path);
    final n = _demo._node(path, followLinks: true);
    if (n.children == null) throw RemoteFsException(FileFailure.notFound, path);
    return [for (final e in n.children!.entries) _demo._describe(RemotePath.join(path, e.key), e.value)];
  }

  @override
  Future<RemoteFile> stat(String path, {bool followLinks = true}) async {
    await _answer(path);
    return _demo._describe(path, _demo._node(path, followLinks: followLinks));
  }

  @override
  Future<String> readLink(String path) async {
    await _answer(path);
    return _demo._node(path).target ?? (throw RemoteFsException(FileFailure.failed, path));
  }

  @override
  Future<FileSystemInfo?> fileSystem(String path) async {
    await _answer(path);
    final nas = RemotePath.isWithin(_demo._real(path), DemoFiles._nas);
    return nas
        ? const FileSystemInfo(id: 'nas', total: 8 << 40, free: 5 << 40)
        : const FileSystemInfo(id: 'root', total: 94 << 30, free: 61 << 30);
  }

  _Node _free(String path) {
    final parent = _demo._parent(path);
    if (parent.children!.containsKey(RemotePath.name(path))) throw RemoteFsException(FileFailure.exists, path);
    return parent;
  }

  DateTime get _stamp {
    final t = DateTime.now().toUtc();
    return DateTime.fromMillisecondsSinceEpoch(t.millisecondsSinceEpoch ~/ 1000 * 1000, isUtc: true);
  }

  @override
  Future<void> makeDirectory(String path, {int? mode}) async {
    await _answer(path);
    final node = _Node.directory(_stamp);
    if (mode != null) node.mode = mode;
    _free(path).children![RemotePath.name(path)] = node;
  }

  @override
  Future<void> makeLink(String path, String target) async {
    await _answer(path);
    _free(path).children![RemotePath.name(path)] = _Node.link(target, _stamp);
  }

  void _move(String from, String to) {
    final node = _demo._node(from);
    final nas = [from, to].map((p) => RemotePath.isWithin(_demo._entry(p), DemoFiles._nas)).toSet();
    if (nas.length > 1) throw RemoteFsException(FileFailure.failed, from);
    final target = _demo._parent(to);
    _demo._parent(from).children!.remove(RemotePath.name(from));
    target.children![RemotePath.name(to)] = node;
  }

  @override
  Future<void> rename(String from, String to) async {
    await _answer(from);
    _demo._node(from);
    _free(to);
    _move(from, to);
  }

  @override
  Future<void> removeFile(String path) async {
    await _answer(path);
    if (_demo._node(path).children != null) throw RemoteFsException(FileFailure.failed, path);
    _demo._parent(path).children!.remove(RemotePath.name(path));
  }

  @override
  Future<void> removeDirectory(String path) async {
    await _answer(path);
    final n = _demo._node(path);
    if (n.children == null) throw RemoteFsException(FileFailure.notFound, path);
    if (n.children!.isNotEmpty) throw RemoteFsException(FileFailure.failed, path);
    _demo._parent(path).children!.remove(RemotePath.name(path));
  }

  @override
  Future<void> setMode(String path, int mode) async {
    await _answer(path);
    _demo._node(path, followLinks: true).mode = mode;
  }

  @override
  Future<void> setOwner(String path, int uid, int gid) async {
    await _answer(path);
    _demo._node(path, followLinks: true)
      ..uid = uid
      ..gid = gid;
  }

  @override
  Future<void> setModified(String path, DateTime modified) async {
    await _answer(path);
    _demo._node(path, followLinks: true).modified = modified;
  }

  static const _step = 1024 * 1024;

  Future<void> _transmit(int bytes) async {
    if (_demo.bytesPerSecond > 0) {
      await Future<void>.delayed(Duration(microseconds: bytes * 1000000 ~/ _demo.bytesPerSecond));
    }
  }

  @override
  Stream<Uint8List> read(String path, {int offset = 0, int? length, RemoteFile? expect}) async* {
    await _answer(path);
    final n = _demo._node(path, followLinks: true);
    if (n.type != RemoteFileType.file) throw RemoteFsException(FileFailure.failed, path);
    checkExpected(expect, _demo._describe(path, n));
    final end = length == null ? n.size : min(n.size, offset + length);
    for (var at = offset; at < end; at += _step) {
      final stop = min(at + _step, end);
      await _answer(path);
      await _transmit(stop - at);
      yield n.bytes == null ? _filler(stop - at) : Uint8List.sublistView(n.bytes!, at, stop);
    }
  }

  static const _line = 'demo data, nothing is stored on this device\n';
  static final _block = Uint8List.fromList(utf8.encode(_line * (_step ~/ _line.length + 1)));

  static Uint8List _filler(int size) => Uint8List.sublistView(_block, 0, size);

  @override
  Future<RemoteWriter> create(String path, {bool private = false}) async {
    await _answer(path);
    final node = _Node.file(Uint8List(0), _stamp)..mode = private ? 0x180 : 0x1a4;
    _free(path).children![RemotePath.name(path)] = node;
    return _DemoWriter(this, path, node, 0);
  }

  @override
  Future<RemoteWriter> openForAttributes(String path) => openForWriting(path);

  @override
  Future<RemoteWriter> openForWriting(String path, {int offset = 0, bool readable = false}) async {
    await _answer(path);
    return _DemoWriter(this, path, _demo._node(path, followLinks: true), offset);
  }
}

final class _DemoWriter implements RemoteWriter {
  _DemoWriter(this._fs, this._path, this._node, this._offset);
  final _DemoFs _fs;
  final String _path;
  final _Node _node;
  int _offset;

  /// Larger content is only counted, not kept in memory.
  static const _kept = 1024 * 1024;

  @override
  Future<void> add(Uint8List chunk) async {
    if (_fs.isClosed) throw RemoteFsException(FileFailure.lost, _path);
    if (_fs._demo.breaksAfter != null) await _fs._answer(_path);
    await _fs._transmit(chunk.length);
    final end = _offset + chunk.length;
    final old = _node.bytes;
    if (old != null && end <= _kept) {
      _node.bytes = Uint8List(max(end, old.length))
        ..setAll(0, old)
        ..setAll(_offset, chunk);
    } else {
      _node.bytes = null;
    }
    _offset = end;
    _node
      ..size = max(_node.size, end)
      ..modified = _fs._stamp;
  }

  @override
  Future<void> flush() => _fs._answer(_path);

  @override
  Future<void> restart() async => _offset = 0;

  @override
  Future<Uint8List> read(int length) async {
    await _fs._answer(_path);
    final size = min(length, _node.size);
    return Uint8List.fromList(_node.bytes?.sublist(0, size) ?? _DemoFs._filler(size));
  }

  @override
  Future<RemoteFile> stat() async {
    await _fs._answer(_path);
    return _fs._demo._describe(_path, _node);
  }

  @override
  Future<void> setMode(int mode) async {
    await _fs._answer(_path);
    _node.mode = mode;
  }

  @override
  Future<void> setOwner(int uid, int gid) async {
    await _fs._answer(_path);
    _node
      ..uid = uid
      ..gid = gid;
  }

  @override
  Future<void> setModified(DateTime modified) async {
    await _fs._answer(_path);
    _node.modified = modified;
  }

  @override
  Future<void> setSize(int size) async {
    await _fs._answer(_path);
    final bytes = _node.bytes;
    if (bytes != null) _node.bytes = Uint8List(size)..setAll(0, bytes.take(size));
    _node.size = size;
  }

  @override
  Future<void> close() => _fs._answer(_path);

  @override
  Future<void> abort() async {}
}
