import 'dart:async';
import 'dart:convert';
import 'dart:io' show gzip, zlib;
import 'dart:math';
import 'dart:typed_data';

import '../../core/files/archive_zip.dart' show Crc32;
import '../../core/files/remote_file.dart';
import '../../core/files/remote_fs.dart';
import '../../core/files/remote_path.dart';
import '../../core/files/text_file.dart';
import '../../core/sync/sync.dart';
import '../files/file_connection.dart';
import '../files/file_host.dart';
import '../sync/sync_pair.dart';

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

  /// A container that is opened through its node: hardly more than Debian.
  DemoFiles.container(
    String this._hostname, {
    this.latency = const Duration(milliseconds: 60),
    this.bytesPerSecond = 40 * 1024 * 1024,
    DateTime? now,
  }) : _guest = true,
       _now = (now ?? DateTime.now()).toUtc() {
    _build();
  }

  /// A share: nothing but the files of the user.
  DemoFiles.share(
    FileHostKind this._share, {
    this.latency = const Duration(milliseconds: 60),
    this.bytesPerSecond = 40 * 1024 * 1024,
    DateTime? now,
  }) : _guest = true,
       _now = (now ?? DateTime.now()).toUtc() {
    _build();
  }

  /// What large files of the demo consist of: nobody has to keep it.
  static Uint8List filler(int at, int size) => _DemoFs._filler(at, size);

  final bool _guest;
  String? _hostname;
  FileHostKind? _share;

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
  Future<RemoteFs> open() async => _share == FileHostKind.webdav ? _DemoDav(this) : _DemoFs(this);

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
    void data(String path, Uint8List content, {int days = 10, int uid = 0, int gid = 0}) =>
        _parent(path).children![RemotePath.name(path)] = _Node.file(content, _ago(days: days))
          ..uid = uid
          ..gid = gid;
    void link(String path, String target) =>
        _parent(path).children![RemotePath.name(path)] = _Node.link(target, _ago(days: 200));

    switch (_share) {
      case FileHostKind.smb:
        dir('/Media/Movies', days: 30);
        dir('/Media/Music', days: 12);
        dir('/Media/Photos', days: 4);
        dir('/Documents/Notes', days: 3);
        dir('/Backup', days: 9);
        large('/Media/Movies/holiday.mp4', 940 * 1024 * 1024, days: 30);
        large('/Media/Music/live-set.flac', 210 * 1024 * 1024, days: 12);
        data('/Media/Photos/evening.png', _evening);
        text('/Documents/insurance.txt', 'Policy 12-345, renews in March\n', days: 60);
        text('/Documents/Notes/garden.md', '# Garden\n\n- [ ] Order seeds\n', days: 3);
        large('/Backup/notebook-2026-12.zip', 1300 * 1024 * 1024, days: 9);
        return;
      case FileHostKind.webdav:
        dir('/Notes', days: 1);
        dir('/Photos', days: 4);
        text('/Notes/shopping.md', '- Coffee\n- Cables\n', days: 1);
        text('/Notes/ideas.md', '# Ideas\n\nLabel the patch panel.\n', days: 5);
        data('/Photos/evening.png', _evening);
        text('/Readme.md', 'Welcome to your cloud.\n', days: 120);
        large('/Photos/2026-summer.mov', 318 * 1024 * 1024, days: 4);
        return;
      case FileHostKind.device:
        dir('/Notes', days: 2);
        dir('/Camera', days: 2);
        text('/Notes/shopping.md', '- Coffee\n', days: 2);
        data('/Camera/evening.png', _evening);
        return;
      default:
    }
    for (final d in ['boot', 'dev', 'home', 'media', 'opt', 'proc/self', 'run', 'srv', 'sys', 'usr/bin', 'usr/lib']) {
      dir('/$d', days: 200);
    }
    link('/bin', 'usr/bin');
    link('/lib', 'usr/lib');
    dir('/tmp', days: 0, mode: 0x3ff);
    dir('/root', mode: 0x1c0);
    text('/root/.bashrc', "# ~/.bashrc\nexport LS_OPTIONS='--color=auto'\nalias ll='ls \$LS_OPTIONS -l'\n", days: 200);
    dir('/etc', days: 30);
    text(
      '/etc/passwd',
      'root:x:0:0:root:/root:/bin/bash\nbackup:x:34:34:backup:/var/backups:/usr/sbin/nologin\n'
          'www-data:x:33:33:www-data:/var/www:/usr/sbin/nologin\nnobody:x:65534:65534:nobody:/nonexistent:/usr/sbin/nologin\n',
      days: 200,
    );
    text('/etc/group', 'root:x:0:\nadm:x:4:\nwww-data:x:33:\nbackup:x:34:\nnogroup:x:65534:\n', days: 200);
    if (_hostname case final name?) {
      dir('/opt/app', days: 3);
      text('/etc/hostname', '$name\n', days: 200);
      text('/etc/hosts', '127.0.0.1 localhost\n127.0.1.1 $name\n', days: 200);
      text('/etc/fstab', '# UNCONFIGURED FSTAB FOR BASE SYSTEM\n', days: 200);
      text(
        '/proc/self/mounts',
        'proc /proc proc rw 0 0\nsysfs /sys sysfs rw 0 0\nnone /dev tmpfs rw 0 0\ntmpfs /run tmpfs rw 0 0\n'
            '/dev/mapper/pve-vm--1--disk--0 / ext4 rw,relatime 0 0\nnas.example:/share /mnt/nas nfs4 rw 0 0\n',
        days: 0,
      );
      dir('/mnt/nas/shared', days: 6);
      text('/mnt/nas/shared/readme.txt', 'Shared with other systems.\n', days: 6);
      dir('/etc/systemd/system', days: 30);
      text('/opt/app/config.yaml', 'listen: 0.0.0.0:8080\ndata: /var/lib/app\nlog_level: info\n', days: 3);
      text('/opt/app/.env', 'TZ=Europe/Berlin\n', days: 3, mode: 0x180);
      dir('/var/lib/app', days: 1);
      large('/var/lib/app/app.db', 38 * 1024 * 1024, days: 0);
      dir('/var/log', days: 0);
      text('/var/log/app.log', 'INFO  started\nINFO  listening on :8080\n', days: 0);
      return;
    }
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
      text(
        '/proc/self/mounts',
        'proc /proc proc rw 0 0\nsysfs /sys sysfs rw 0 0\nnone /dev tmpfs rw 0 0\ntmpfs /run tmpfs rw 0 0\n'
            '/dev/mapper/pve-vm--101--disk--0 / ext4 rw,relatime 0 0\n',
        days: 0,
      );
      dir('/srv/media/photos', days: 4, uid: 1000, gid: 1000);
      large('/srv/media/photos/2026-summer.mov', 318 * 1024 * 1024, days: 4);
      large('/srv/media/holiday.mp4', 940 * 1024 * 1024, days: 30);
      data('/srv/media/photos/evening.png', _evening, uid: 1000, gid: 1000);
      data(
        '/srv/media/photos/album.tar.gz',
        _tarGz({
          'album/evening.png': _evening,
          'album/captions.txt': utf8.encode('evening.png: view from the balcony\n'),
        }),
        days: 9,
        uid: 1000,
        gid: 1000,
      );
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
    data(
      '/opt/homepage-before-update.tar.gz',
      _tarGz({
        'homepage/compose.yaml': utf8.encode('services:\n  homepage:\n    image: ghcr.io/gethomepage/homepage:v1.4\n'),
        'homepage/config/settings.yaml': utf8.encode('title: Homelab\ntheme: light\n'),
      }),
    );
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
    dir('/mnt/backup/photos', days: 15);
    large('/mnt/backup/photos/2025-summer.mov', 2100 * 1024 * 1024, days: 40);
    text(
      '/proc/self/mounts',
      'sysfs /sys sysfs rw 0 0\nproc /proc proc rw 0 0\nudev /dev devtmpfs rw 0 0\ntmpfs /run tmpfs rw 0 0\n'
          '/dev/mapper/pve-root / ext4 rw,relatime 0 0\n/dev/sdb1 $_disk ext4 rw,relatime 0 0\n'
          'nas.example:/srv/proxmox $_nas nfs4 rw,relatime 0 0\n',
      days: 0,
    );
    large('/mnt/pve/nas/images/vm-200-disk-0.qcow2', 1536 * 1024 * 1024, days: 0);
  }

  // --- Tree -------------------------------------------------------------------

  static const _nas = '/mnt/pve/nas';
  static const _disk = '/mnt/backup';

  /// The file system a real path is on.
  static String _on(String path) => RemotePath.isWithin(path, _nas)
      ? _nas
      : RemotePath.isWithin(path, _disk)
      ? _disk
      : RemotePath.root;

  _Node? _find(String path) {
    _Node? at = _root;
    for (final part in path.split('/').where((p) => p.isNotEmpty)) {
      at = at?.children?[_spelled(at, part)];
    }
    return at;
  }

  /// Where the names of a share are the same in capitals, the one that is
  /// there counts.
  String _spelled(_Node at, String name) => _share == null || _share == FileHostKind.webdav
      ? name
      : at.children?.keys.where((k) => k.toLowerCase() == name.toLowerCase()).firstOrNull ?? name;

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

  RemoteFile _describe(String path, _Node n, {int? size}) {
    final target = n.target == null ? null : _find(_real(path));
    return RemoteFile(
      path: path,
      type: n.type,
      size: size ?? target?.size ?? n.size,
      version: _share == FileHostKind.webdav && n.children == null ? '"${n.serial}"' : null,
      mode: _share != null
          ? null
          : n.type == RemoteFileType.link
          ? 0x1ff
          : n.mode,
      uid: _share != null ? null : n.uid,
      gid: _share != null ? null : n.gid,
      owner: _share != null ? null : _names[n.uid],
      group: _share != null ? null : _names[n.gid],
      modified: n.modified,
      target: n.target,
      targetType: target?.type,
    );
  }
}

/// A small archive as `tar` writes it.
Uint8List _tarGz(Map<String, List<int>> files) {
  final out = BytesBuilder();
  for (final MapEntry(:key, :value) in files.entries) {
    final head = Uint8List(512);
    void put(int at, String text) => head.setAll(at, ascii.encode(text));
    String octal(int n, int digits) => n.toRadixString(8).padLeft(digits, '0');
    put(0, key);
    put(100, '0000644\x000001750\x000001750');
    put(124, octal(value.length, 11));
    put(136, octal(DateTime.utc(2026, 12, 11).millisecondsSinceEpoch ~/ 1000, 11));
    put(148, '        0');
    put(257, 'ustar\x0000');
    put(148, '${octal(head.fold(0, (a, b) => a + b), 6)}\x00 ');
    out
      ..add(head)
      ..add(value)
      ..add(Uint8List((512 - value.length % 512) % 512));
  }
  out.add(Uint8List(1024));
  return Uint8List.fromList(gzip.encode(out.takeBytes()));
}

final Uint8List _evening = _picture(480, 300);

/// An evening sky over hills, so that there is a picture to look at.
Uint8List _picture(int width, int height) {
  final rows = BytesBuilder();
  for (var y = 0; y < height; y++) {
    rows.addByte(0);
    for (var x = 0; x < width; x++) {
      final u = x / width;
      final v = y / height;
      final far = v > 0.62 + 0.07 * sin(u * 9) + 0.02 * sin(u * 31);
      final near = v > 0.78 + 0.06 * sin(u * 6 + 2);
      final sun = pow((u - 0.68) * width / height, 2) + pow(v - 0.5, 2) < 0.006;
      rows.add(
        near
            ? const [18, 24, 44]
            : far
            ? const [48, 44, 86]
            : sun
            ? const [255, 226, 160]
            : [(52 + 200 * v).round(), (48 + 120 * v).round(), (110 + 20 * v).round()],
      );
    }
  }
  final out = BytesBuilder()..add(const [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  Uint8List number(int n) => Uint8List(4)..buffer.asByteData().setUint32(0, n);
  void chunk(String type, List<int> body) {
    final all = [...ascii.encode(type), ...body];
    out
      ..add(number(body.length))
      ..add(all)
      ..add(number((Crc32()..add(Uint8List.fromList(all))).value));
  }

  chunk('IHDR', [...number(width), ...number(height), 8, 2, 0, 0, 0]);
  chunk('IDAT', zlib.encode(rows.takeBytes()));
  chunk('IEND', const []);
  return out.takeBytes();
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

  /// Counts the contents all files ever had.
  int serial = _serials++;
  static int _serials = 1;
  int mode;
  int uid = 0;
  int gid = 0;
  DateTime modified;
}

base class _DemoFs implements RemoteFs {
  _DemoFs(this._demo);
  final DemoFiles _demo;
  bool _closed = false;

  @override
  FileTraits get traits => switch (_demo._share) {
    null => FileTraits.unix,
    FileHostKind.smb => ShareHost.smbTraits,
    FileHostKind.webdav => ShareHost.webDavTraits,
    _ => ShareHost.deviceTraits,
  };

  void _needs(bool able, String path) {
    if (!able) throw RemoteFsException(FileFailure.unsupported, path);
  }

  @override
  bool get isClosed => _closed || _demo._broken;

  @override
  Future<void> close() async => _closed = true;

  Future<void> _answer(String path) => _demo._answer(path);

  @override
  Future<String> home() async {
    if (_demo._share != null) return '/';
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
  Stream<List<RemoteFile>> entries(String path) async* {
    yield await list(path);
  }

  @override
  Future<RemoteFile> stat(String path, {bool followLinks = true}) async {
    await _answer(path);
    final n = _demo._node(path, followLinks: followLinks);
    // As with SFTP the link itself is as long as what it says.
    return _demo._describe(path, n, size: n.type == RemoteFileType.link ? n.target!.length : null);
  }

  @override
  Future<String> readLink(String path) async {
    await _answer(path);
    return _demo._node(path).target ?? (throw RemoteFsException(FileFailure.failed, path));
  }

  @override
  Future<FileSystemInfo?> fileSystem(String path) async {
    await _answer(path);
    return switch (DemoFiles._on(_demo._real(path))) {
      DemoFiles._nas => const FileSystemInfo(id: 'nas', total: 8 << 40, free: 5 << 40),
      DemoFiles._disk => const FileSystemInfo(id: 'disk', total: 2 << 40, free: 1 << 40),
      _ => const FileSystemInfo(id: 'root', total: 94 << 30, free: 61 << 30),
    };
  }

  _Node _free(String path) {
    if (_demo._share != null && !traits.accepts(RemotePath.name(path))) {
      throw RemoteFsException(FileFailure.failed, path, 'name');
    }
    final parent = _demo._parent(path);
    if (parent.children!.containsKey(_demo._spelled(parent, RemotePath.name(path)))) {
      throw RemoteFsException(FileFailure.exists, path);
    }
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
    _needs(traits.links, path);
    await _answer(path);
    _free(path).children![RemotePath.name(path)] = _Node.link(target, _stamp);
  }

  void _move(String from, String to) {
    final node = _demo._node(from);
    if (DemoFiles._on(_demo._entry(from)) != DemoFiles._on(_demo._entry(to))) {
      throw RemoteFsException(FileFailure.failed, from);
    }
    final target = _demo._parent(to);
    final above = _demo._parent(from);
    above.children!.remove(_demo._spelled(above, RemotePath.name(from)));
    target.children![RemotePath.name(to)] = node;
  }

  @override
  Future<void> rename(String from, String to) async {
    await _answer(from);
    final moved = _demo._node(from);
    // Only other capitals of the same name.
    if (_demo._share == null || _demo._find(to) != moved) {
      _free(to);
    }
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
    _needs(traits.rights, path);
    await _answer(path);
    _demo._node(path, followLinks: true).mode = mode;
  }

  @override
  Future<void> setOwner(String path, int uid, int gid) async {
    _needs(traits.rights, path);
    await _answer(path);
    _demo._node(path, followLinks: true)
      ..uid = uid
      ..gid = gid;
  }

  @override
  Future<void> setModified(String path, DateTime modified) async {
    _needs(traits.setsModified, path);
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
      yield n.bytes == null ? _filler(at, stop - at) : Uint8List.sublistView(n.bytes!, at, stop);
    }
  }

  static const _line = 'demo data, nothing is stored on this device\n';
  static final _block = Uint8List.fromList(utf8.encode(_line * (_step ~/ _line.length + 2)));

  /// The same bytes at the same place, whoever asks from where.
  static Uint8List _filler(int at, int size) {
    final from = at % _line.length;
    return Uint8List.sublistView(_block, from, from + size);
  }

  @override
  Future<RemoteWriter> create(String path, {bool private = false, int? size}) async {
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

/// As with WebDAV: a file is there when it is complete, and is exchanged as a
/// whole.
final class _DemoDav extends _DemoFs implements WholeFileFs {
  _DemoDav(super.demo);

  @override
  Future<RemoteWriter> create(String path, {bool private = false, int? size}) async {
    await _answer(path);
    _free(path);
    return _DemoWriter(this, path, _Node.file(Uint8List(0), _stamp), 0, place: () => _free(path));
  }

  @override
  Future<RemoteWriter> openForWriting(String path, {int offset = 0, bool readable = false}) async =>
      throw RemoteFsException(FileFailure.unsupported, path);

  @override
  Future<RemoteFile> replaceContent(
    String path,
    Stream<Uint8List> Function() open,
    int size, {
    required RemoteFile was,
    void Function(int bytes)? onProgress,
  }) async {
    final next = _Node.file(Uint8List(0), _stamp);
    final writer = _DemoWriter(this, path, next, 0);
    await for (final chunk in open()) {
      await writer.add(chunk);
      onProgress?.call(next.size);
    }
    await _answer(path);
    final node = _demo._node(path);
    if (_demo._describe(path, node).version != was.version) throw RemoteFsException(FileFailure.changed, path);
    if (next.size != size) throw RemoteFsException(FileFailure.incomplete, path);
    final parent = _demo._parent(path);
    parent.children![RemotePath.name(path)] = next;
    return _demo._describe(path, next);
  }

  @override
  Future<void> copyFile(String from, String to) async {
    await _answer(from);
    final node = _demo._node(from);
    _free(to).children![RemotePath.name(to)] = switch (node.bytes) {
      null => _Node.large(node.size, _stamp),
      final bytes => _Node.file(bytes, _stamp),
    };
  }

  @override
  Future<({RemoteWriter writer, int offset})?> resumeCreate(String path, {required int size}) async => null;

  @override
  Future<void> dropCreate(String path) async {}
}

final class _DemoWriter implements RemoteWriter {
  _DemoWriter(this._fs, this._path, this._node, this._offset, {this._place});

  /// Where the complete file goes, if it is not there before.
  _Node Function()? _place;
  final _DemoFs _fs;
  final String _path;
  final _Node _node;
  int _offset;

  /// Larger content is only counted, not kept in memory.
  static const _kept = 16 * 1024 * 1024;

  @override
  Future<void> add(Uint8List chunk) async {
    if (_fs.isClosed) throw RemoteFsException(FileFailure.lost, _path);
    if (_fs._demo.breaksAfter != null) await _fs._answer(_path);
    await _fs._transmit(chunk.length);
    final end = _offset + chunk.length;
    final old = _node.bytes;
    // The content of the large files is the same everywhere: counting is enough.
    if (old != null && end <= _kept && !(_offset > 512 * 1024 && _isFiller(old, chunk))) {
      if (end > old.length) {
        var room = Uint8List.sublistView(old).buffer.asUint8List(old.offsetInBytes);
        if (room.length < end || old.offsetInBytes != 0) room = Uint8List(max(end, old.length * 2))..setAll(0, old);
        _node.bytes = Uint8List.sublistView(room, 0, end);
      }
      _node.bytes!.setAll(_offset, chunk);
    } else {
      _node.bytes = null;
    }
    _offset = end;
    _node
      ..serial = _Node._serials++
      ..size = max(_node.size, end)
      ..modified = _fs._stamp;
  }

  static bool _isFiller(Uint8List old, Uint8List chunk) =>
      old.length >= 64 &&
      chunk.length >= 64 &&
      sameBytes(Uint8List.sublistView(old, 0, 64), Uint8List.sublistView(_DemoFs._block, 0, 64));

  @override
  Future<void> flush() async {
    await _fs._answer(_path);
    final place = _place;
    if (place == null) return;
    _place = null;
    place().children![RemotePath.name(_path)] = _node;
  }

  @override
  Future<void> restart() async => _offset = 0;

  @override
  Future<Uint8List> read(int length) async {
    await _fs._answer(_path);
    final size = min(length, _node.size);
    return _node.bytes?.sublist(0, size) ?? _read(size);
  }

  Uint8List _read(int size) {
    final out = BytesBuilder();
    for (var at = 0; at < size; at += _DemoFs._step) {
      out.add(_DemoFs._filler(at, min(_DemoFs._step, size - at)));
    }
    return out.takeBytes();
  }

  @override
  Future<RemoteFile> stat() async {
    await _fs._answer(_path);
    return _fs._demo._describe(_path, _node);
  }

  @override
  Future<void> setMode(int mode) async {
    _fs._needs(_fs.traits.rights, _path);
    await _fs._answer(_path);
    _node.mode = mode;
  }

  @override
  Future<void> setOwner(int uid, int gid) async {
    _fs._needs(_fs.traits.rights, _path);
    await _fs._answer(_path);
    _node
      ..uid = uid
      ..gid = gid;
  }

  @override
  Future<void> setModified(DateTime modified) async {
    _fs._needs(_fs.traits.setsModified, _path);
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

/// The shares of the demo.
abstract final class DemoShares {
  static const hosts = [
    ShareHost(
      id: 'demo-nas',
      kind: FileHostKind.smb,
      name: 'NAS',
      host: 'nas.example',
      port: 445,
      username: 'demo',
      demo: true,
    ),
    ShareHost(
      id: 'demo-cloud',
      kind: FileHostKind.webdav,
      name: 'Nextcloud',
      host: 'cloud.example',
      port: 443,
      username: 'demo',
      nextcloud: true,
      demo: true,
    ),
    ShareHost(
      id: 'demo-phone',
      kind: FileHostKind.device,
      name: 'GATGET',
      path: 'content://demo/tree/primary%3ADocuments%2FGATGET',
      demo: true,
    ),
  ];

  static const pairs = [
    SyncPair(
      id: 'demo-notes',
      name: 'Notes',
      left: SyncPlace('demo-phone', '/Notes'),
      right: SyncPlace('demo-cloud', '/Notes'),
      rules: SyncRules(direction: SyncDirection.both, deletion: SyncDeletion.keep),
      schedule: SyncSchedule(every: Duration(hours: 1)),
    ),
    SyncPair(
      id: 'demo-backup',
      name: 'Notes to the NAS',
      left: SyncPlace('demo-phone', '/Notes'),
      right: SyncPlace('demo-nas', '/Documents/Notes'),
    ),
  ];
}
