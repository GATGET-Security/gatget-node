import 'dart:convert';
import 'dart:typed_data';

import 'remote_fs.dart';
import 'remote_path.dart';

/// One mounted file system, as the kernel lists it.
final class Mount {
  const Mount({required this.path, required this.type, this.source = ''});
  final String path;
  final String type;
  final String source;

  /// Made by the kernel: nothing in it takes space on a disk.
  bool get isVirtual => _virtual.contains(type);

  bool get isNetwork => _network.contains(type) || type.startsWith('fuse.sshfs') || type.startsWith('fuse.gluster');

  static const _virtual = {
    ...['autofs', 'binfmt_misc', 'bpf', 'cgroup', 'cgroup2', 'configfs', 'debugfs', 'devpts', 'devtmpfs'],
    ...['efivarfs', 'fuse.gvfsd-fuse', 'fuse.lxcfs', 'fusectl', 'hugetlbfs', 'mqueue', 'nsfs', 'proc', 'pstore'],
    ...['ramfs', 'rpc_pipefs', 'securityfs', 'selinuxfs', 'sysfs', 'tracefs'],
  };
  static const _network = {'9p', 'afs', 'ceph', 'cifs', 'fuse.ceph', 'glusterfs', 'nfs', 'nfs4', 'smb3', 'virtiofs'};

  /// Lines of `/proc/self/mounts`. Spaces in names are written in octal.
  static List<Mount> parse(String text) => [
    for (final line in const LineSplitter().convert(text))
      if (line.split(' ') case [final source, final path, final type, ...])
        if (path.startsWith('/')) Mount(path: _plain(path), type: type, source: _plain(source)),
  ];

  /// The octal codes stand for bytes, not for characters.
  static String _plain(String s) {
    if (!s.contains(r'\')) return s;
    final bytes = utf8.encode(s);
    final out = <int>[];
    for (var i = 0; i < bytes.length; i++) {
      final code = bytes[i] == 0x5c && i + 3 < bytes.length
          ? int.tryParse(String.fromCharCodes(bytes, i + 1, i + 4), radix: 8)
          : null;
      out.add(code ?? bytes[i]);
      if (code != null) i += 3;
    }
    return utf8.decode(out, allowMalformed: true);
  }

  /// What is mounted, or `null` where the server does not show it (another
  /// system than Linux, or a session locked into a directory).
  static Future<List<Mount>?> read(RemoteFs fs) async {
    try {
      final out = BytesBuilder(copy: false);
      await for (final chunk in fs.read('/proc/self/mounts')) {
        out.add(chunk);
        if (out.length > 4 * 1024 * 1024) return null;
      }
      final mounts = parse(utf8.decode(out.takeBytes(), allowMalformed: true));
      return mounts.any((m) => m.path == RemotePath.root) ? mounts : null;
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.lost) rethrow;
      return null;
    }
  }

  /// The file system the real path [path] lies on: of several mounts at the
  /// same place, the last one is on top.
  static Mount? of(String path, List<Mount> mounts) {
    Mount? best;
    for (final m in mounts) {
      if (RemotePath.isWithin(path, m.path) && m.path.length >= (best?.path.length ?? 0)) best = m;
    }
    return best;
  }
}
