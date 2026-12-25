import 'dart:convert';

import '../../core/proxmox/proxmox.dart';
import '../storage/bound_secrets.dart';

enum SshAuthMethod { password, key }

/// A saved direct SSH connection. Holds no secrets: the password, private
/// key and passphrase live in the SecretStore under [secretKey].
final class SshHost {
  const SshHost({
    required this.id,
    required this.name,
    required this.host,
    required this.username,
    this.port = 22,
    this.auth = SshAuthMethod.password,
    this.rememberPassword = false,
    this.hostKeyType,
    this.hostKeyFingerprint,
    this.demo = false,
  }) : container = null;

  /// The files of a container, reached through the SSH host of its node
  /// (ADR 0036). It has an id of its own but no credentials: everything about
  /// signing in is that of the node. Never saved among the SSH hosts, and no
  /// terminal or update uses it.
  SshHost.container({required this.id, required this.name, required ContainerPlace this.container})
    : host = container.nodeHost.host,
      port = container.nodeHost.port,
      username = 'root',
      auth = container.nodeHost.auth,
      rememberPassword = container.nodeHost.rememberPassword,
      hostKeyType = container.nodeHost.hostKeyType,
      hostKeyFingerprint = container.nodeHost.hostKeyFingerprint,
      demo = container.nodeHost.demo;

  factory SshHost.fromJson(Map<String, dynamic> j) => SshHost(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    host: j['host'] as String,
    port: j['port'] as int? ?? 22,
    username: j['user'] as String? ?? 'root',
    auth: j['auth'] == 'key' ? SshAuthMethod.key : SshAuthMethod.password,
    rememberPassword: j['remember'] as bool? ?? false,
    hostKeyType: j['hkType'] as String?,
    hostKeyFingerprint: j['hkFp'] as String?,
  );

  /// Built-in hosts of the demo mode; they connect to simulated systems.
  static const demoHost = SshHost(
    id: 'demo',
    name: 'Demo SSH',
    host: 'pve.example',
    username: 'root',
    auth: SshAuthMethod.password,
    rememberPassword: true,
    demo: true,
  );

  /// The demo container "Fileserver", with an account of its own.
  static const demoGuestHost = SshHost(
    id: 'demo-files',
    name: 'Fileserver SSH',
    host: 'fileserver.example',
    username: 'root',
    auth: SshAuthMethod.password,
    rememberPassword: true,
    demo: true,
  );

  static const demoHosts = [demoHost, demoGuestHost];

  /// Which system of the demo homelab each of them is, as in
  /// `MaintenanceTarget.key`.
  static const demoSystems = {'node/pve': 'demo', 'guest/100': 'demo-files'};

  final String id;
  final String name;
  final String host;
  final int port;
  final String username;
  final SshAuthMethod auth;

  /// Store the password in the SecretStore; otherwise ask on every connect.
  final bool rememberPassword;

  /// Pinned host key (trust on first use), e.g. `ssh-ed25519` and
  /// `SHA256:…` as OpenSSH prints it.
  final String? hostKeyType;
  final String? hostKeyFingerprint;
  final bool demo;

  /// Set for the files of a container.
  final ContainerPlace? container;

  /// Whether the user or the system gave it a name. "root" for root is none:
  /// every other host would be called the same.
  bool get hasName => name.trim().isNotEmpty && name.trim() != username;

  String get displayName => hasName ? name : host;

  /// [displayName], with what tells it apart if another one of [all] is
  /// called the same.
  String nameAmong(Iterable<SshHost> all) {
    final same = all.where((h) => h.id != id && h.displayName == displayName);
    if (same.isEmpty) return displayName;
    return '$displayName (${same.any((h) => h.username == username) ? address : username})';
  }

  /// The machine this leads to, whoever signs in.
  String get place => '${host.toLowerCase()}:$port${container == null ? '' : '/ct/${container!.vmid}'}';

  /// For a container also who acts there, and which node it is on.
  String get address => container != null
      ? '$username@CT ${container!.vmid} · ${container!.node}'
      : port == 22
      ? '$username@$host'
      : '$username@$host:$port';

  String secretKey(String kind) => 'ssh.$id.$kind';

  /// Identity the saved password, key and passphrase are bound to (see
  /// [BoundSecrets]): changing address, port, user or method drops them.
  ///
  /// For a container: which one it is and the way there. Anything else that
  /// answers under this id is another system.
  String get credentialBinding => switch (container) {
    null => BoundSecrets.binding(['ssh', host.toLowerCase(), port, username, auth.name]),
    final c => BoundSecrets.binding(['container', id, c.vmid, c.node, c.nodeHost.id, c.nodeHost.credentialBinding]),
  };

  bool sameIdentity(SshHost other) => credentialBinding == other.credentialBinding;

  /// Whether this is the same login on the same server, however it signs in.
  bool sameAccount(String host, int port, String username) =>
      this.host.toLowerCase() == host.toLowerCase() && this.port == port && this.username == username;

  SshHost copyWith({
    String? name,
    String? host,
    int? port,
    String? username,
    SshAuthMethod? auth,
    bool? rememberPassword,
    String? hostKeyType,
    String? hostKeyFingerprint,
    bool clearHostKey = false,
  }) => container != null
      ? throw StateError('belongs to its node')
      : SshHost(
          id: id,
          name: name ?? this.name,
          host: host ?? this.host,
          port: port ?? this.port,
          username: username ?? this.username,
          auth: auth ?? this.auth,
          rememberPassword: rememberPassword ?? this.rememberPassword,
          hostKeyType: clearHostKey ? null : (hostKeyType ?? this.hostKeyType),
          hostKeyFingerprint: clearHostKey ? null : (hostKeyFingerprint ?? this.hostKeyFingerprint),
          demo: demo,
        );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'host': host,
    'port': port,
    'user': username,
    'auth': auth.name,
    'remember': rememberPassword,
    'hkType': ?hostKeyType,
    'hkFp': ?hostKeyFingerprint,
  };

  static List<SshHost> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      return [for (final e in jsonDecode(raw) as List<dynamic>) SshHost.fromJson((e as Map).cast<String, dynamic>())];
    } on Object {
      return const [];
    }
  }

  static String encodeList(List<SshHost> hosts) => jsonEncode([
    for (final h in hosts)
      if (h.container == null) h.toJson(),
  ]);
}

/// Where a container is, and how its node is reached.
final class ContainerPlace {
  const ContainerPlace({required this.vmid, required this.node, required this.nodeHost, required this.marks});
  final int vmid;
  final String node;
  final SshHost nodeHost;

  /// What tells it from a later container with the same number.
  final Set<String> marks;
}

extension SshHosts on List<SshHost> {
  SshHost? byId(String? id) => where((h) => h.id == id).firstOrNull;
}

/// Host key presented by a server, formatted like OpenSSH.
final class SshHostKey {
  const SshHostKey({required this.type, required this.fingerprint});

  final String type;

  /// `SHA256:` + unpadded base64 of the SHA-256 of the key blob.
  final String fingerprint;
}

enum SshFailure { hostKeyMismatch, hostKeyRejected, authFailed, keyInvalid, passphraseRequired, connection, timeout }

/// SSH errors with a stable kind for the UI. Messages never contain secrets.
base class SshException implements Exception {
  const SshException(this.kind, [this.detail, this.presented]);

  final SshFailure kind;
  final String? detail;

  /// For [SshFailure.hostKeyMismatch]: the key the server presented.
  final SshHostKey? presented;

  @override
  String toString() => 'SshException(${kind.name}${detail == null ? '' : ': $detail'})';
}

/// Why no connection came about, as far as the network says.
enum SshObstacle { refused, noRoute, unknownName, silent, notSsh }

/// The server was not reached, or something else answered there.
final class SshUnreachableException extends SshException {
  const SshUnreachableException(super.kind, this.obstacle, this.address, [super.detail]);
  final SshObstacle obstacle;

  /// For the user. Not part of [toString], which may end up in a report.
  final String address;
}

/// The connection was gone before the command was sent, so it did not run.
final class SshNotSentException extends SshException {
  const SshNotSentException() : super(SshFailure.connection, 'connection lost');
}

/// Host name, IPv4 or IPv6 address of an SSH server.
InputProblem? validateSshAddress(String value) {
  final v = value.trim();
  if (v.isEmpty) return InputProblem.required;
  if (validateIp(v, optional: false) == null || validateIp(v, v6: true, optional: false) == null) return null;
  return validateHostname(v);
}

/// Login name: no blanks, control characters or `@` (which would be
/// mistaken for the host part).
InputProblem? validateSshUser(String value) {
  final v = value.trim();
  if (v.isEmpty) return InputProblem.required;
  if (v.length > 64) return InputProblem.tooLong;
  if (v.runes.any((r) => r <= 0x20 || r == 0x7f || r == 0x40)) return InputProblem.invalidUserName;
  return null;
}

/// Whether [pem] looks like a private key (the full check happens when the
/// key is parsed).
bool looksLikePrivateKey(String pem) => RegExp(r'-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----').hasMatch(pem);
