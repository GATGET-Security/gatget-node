import 'dart:convert';

import '../../core/files/remote_fs.dart';
import '../ssh/ssh_host.dart';
import '../storage/bound_secrets.dart';

enum FileHostKind {
  /// A machine over SSH.
  ssh,

  /// A container, through the SSH host of its node.
  container,
  smb,
  webdav,

  /// A folder of this phone that the user chose.
  device;

  /// Something the user set up for its files alone: nothing else can be done
  /// with it, and no shell is behind it.
  bool get isShare => this == smb || this == webdav || this == device;
}

/// Something with files the user can open, whatever way leads there. List,
/// tabs, clipboard, transfers and synchronisation know only this.
abstract interface class FileHost {
  String get id;
  FileHostKind get kind;

  /// What the file system is expected to do, before there is a connection.
  FileTraits get traits;

  bool get hasName;
  String get displayName;

  /// Who signs in where, for the eyes.
  String get address;
  String get username;

  /// The machine this leads to, whoever signs in.
  String get place;

  /// Identity that saved secrets, tabs and transfers belong to.
  String get credentialBinding;

  /// What the server proved itself with when the user confirmed it: a host
  /// key, or a certificate.
  String? get hostKeyFingerprint;

  /// Set for the files of a container.
  ContainerPlace? get container;
  bool get demo;
}

extension FileHostNames on FileHost {
  bool sameIdentity(FileHost other) => credentialBinding == other.credentialBinding;

  /// The saved name or the address, with what tells it apart if another one of
  /// [all] is called the same.
  String nameAmong(Iterable<FileHost> all) {
    final same = all.where((h) => h.id != id && h.displayName == displayName);
    if (same.isEmpty) return displayName;
    return '$displayName (${same.any((h) => h.username == username) ? address : username})';
  }
}

extension FileHosts on Iterable<FileHost> {
  FileHost? byId(String? id) => where((h) => h.id == id).firstOrNull;
}

/// A saved share: SMB, WebDAV or a folder of this phone. Holds no secrets:
/// the password lives in the SecretStore under [secretKey].
final class ShareHost implements FileHost {
  const ShareHost({
    required this.id,
    required this.kind,
    required this.name,
    this.host = '',
    this.port = 0,
    this.username = '',
    this.domain = '',
    this.path = '',
    this.shares = const [],
    this.encrypted = false,
    this.guest = false,
    this.rememberPassword = true,
    this.nextcloud = false,
    this.issued = false,
    this.certificate,
    this.demo = false,
  });

  factory ShareHost.smb({
    required String id,
    required String name,
    required String host,
    int port = 445,
    String username = '',
    String domain = '',
    List<String> shares = const [],
    bool encrypted = false,
    bool guest = false,
    bool rememberPassword = true,
    bool demo = false,
  }) => ShareHost(
    id: id,
    kind: FileHostKind.smb,
    name: name,
    host: host,
    port: port,
    username: username,
    domain: domain,
    shares: shares,
    encrypted: encrypted,
    guest: guest,
    rememberPassword: rememberPassword,
    demo: demo,
  );

  /// `null` if it is nothing this version knows.
  static ShareHost? tryParse(Object? raw) {
    try {
      final j = (raw! as Map).cast<String, dynamic>();
      final kind = FileHostKind.values.asNameMap()[j['kind']];
      if (kind == null || !kind.isShare) return null;
      return ShareHost(
        id: j['id'] as String,
        kind: kind,
        name: j['name'] as String? ?? '',
        host: j['host'] as String? ?? '',
        port: j['port'] as int? ?? 0,
        username: j['user'] as String? ?? '',
        domain: j['domain'] as String? ?? '',
        path: j['path'] as String? ?? '',
        shares: [for (final s in j['shares'] as List? ?? const []) s as String],
        encrypted: j['encrypted'] == true,
        guest: j['guest'] == true,
        rememberPassword: j['remember'] != false,
        nextcloud: j['nextcloud'] == true,
        issued: j['issued'] == true,
        certificate: j['cert'] as String?,
      );
    } on Object {
      return null;
    }
  }

  @override
  final String id;
  @override
  final FileHostKind kind;
  final String name;
  final String host;
  final int port;
  @override
  final String username;

  /// Of a Windows user; empty for a local one.
  final String domain;

  /// WebDAV: where the files begin on the server. A folder of the phone: the
  /// permission Android gave for it, a `content:` address.
  final String path;

  /// SMB: shares the server does not list by itself.
  final List<String> shares;

  /// SMB: nothing without encryption.
  final bool encrypted;

  /// SMB: without a user.
  final bool guest;
  final bool rememberPassword;
  final bool nextcloud;

  /// The password is one the server made for this app alone. It is taken back
  /// when the share is deleted.
  final bool issued;

  /// SHA-256 of the certificate the user confirmed; without it the system
  /// decides whom to trust.
  final String? certificate;
  @override
  final bool demo;

  static const defaultPorts = {FileHostKind.smb: 445, FileHostKind.webdav: 443};

  @override
  String? get hostKeyFingerprint => certificate;
  @override
  ContainerPlace? get container => null;

  @override
  FileTraits get traits => switch (kind) {
    FileHostKind.smb => smbTraits,
    FileHostKind.webdav => nextcloud ? nextcloudTraits : webDavTraits,
    _ => deviceTraits,
  };

  static const smbTraits = FileTraits(
    sharesOnTop: true,
    partialWrites: true,
    setsModified: true,
    caseSensitive: false,
    forbidden: r'\:*?"<>|',
    windowsNames: true,
  );
  static const webDavTraits = FileTraits(forbidden: r'\');
  static const nextcloudTraits = FileTraits(forbidden: r'\', setsModified: true);

  /// Android hands out folders of memory cards as well, which know the names
  /// of Windows only.
  static const deviceTraits = FileTraits(
    partialWrites: true,
    caseSensitive: false,
    forbidden: r'\:*?"<>|',
    windowsNames: true,
  );

  @override
  bool get hasName => name.trim().isNotEmpty;
  @override
  String get displayName => hasName ? name.trim() : host;

  String get _port => port == 0 || port == defaultPorts[kind] ? '' : ':$port';

  @override
  String get address => switch (kind) {
    FileHostKind.device => _folder,
    FileHostKind.webdav => '${username.isEmpty ? '' : '$username@'}$host$_port',
    _ => '${username.isEmpty ? '' : '$username@'}$host$_port',
  };

  /// `primary:Documents/Notes` as the user knows it.
  String get _folder {
    final id = Uri.tryParse(path)?.pathSegments.lastOrNull ?? '';
    final at = id.indexOf(':');
    final below = id.substring(at + 1);
    // Up to Android 10 the documents are a place of their own.
    return id.startsWith('home:') ? 'Documents${below.isEmpty ? '' : '/$below'}' : below;
  }

  @override
  String get place => switch (kind) {
    FileHostKind.device => path,
    _ => '${kind.name}://${host.toLowerCase()}:$port',
  };

  String get secretKey => 'share.$id.password';

  /// Changing the address, the user or where the files begin makes it another
  /// place: the password was not entered for that one.
  @override
  String get credentialBinding =>
      BoundSecrets.binding(['share', kind.name, host.toLowerCase(), port, domain.toLowerCase(), username, path, guest]);

  ShareHost copyWith({
    String? name,
    String? host,
    int? port,
    String? username,
    String? domain,
    String? path,
    List<String>? shares,
    bool? encrypted,
    bool? guest,
    bool? rememberPassword,
    bool? nextcloud,
    bool? issued,
    String? certificate,
    bool clearCertificate = false,
  }) => ShareHost(
    id: id,
    kind: kind,
    name: name ?? this.name,
    host: host ?? this.host,
    port: port ?? this.port,
    username: username ?? this.username,
    domain: domain ?? this.domain,
    path: path ?? this.path,
    shares: shares ?? this.shares,
    encrypted: encrypted ?? this.encrypted,
    guest: guest ?? this.guest,
    rememberPassword: rememberPassword ?? this.rememberPassword,
    nextcloud: nextcloud ?? this.nextcloud,
    issued: issued ?? this.issued,
    certificate: clearCertificate ? null : certificate ?? this.certificate,
    demo: demo,
  );

  Map<String, Object> toJson() => {
    'id': id,
    'kind': kind.name,
    'name': name,
    if (host.isNotEmpty) 'host': host,
    if (port != 0) 'port': port,
    if (username.isNotEmpty) 'user': username,
    if (domain.isNotEmpty) 'domain': domain,
    if (path.isNotEmpty) 'path': path,
    if (shares.isNotEmpty) 'shares': shares,
    if (encrypted) 'encrypted': true,
    if (guest) 'guest': true,
    if (!rememberPassword) 'remember': false,
    if (nextcloud) 'nextcloud': true,
    if (issued) 'issued': true,
    'cert': ?certificate,
  };

  static List<ShareHost> decodeList(String? raw) {
    try {
      return [for (final j in jsonDecode(raw ?? '[]') as List) ?tryParse(j)];
    } on Object {
      return const [];
    }
  }

  static String encodeList(List<ShareHost> hosts) => jsonEncode([for (final h in hosts) h.toJson()]);
}
