import '../json.dart';

/// Installed Proxmox packages of a node (`GET …/apt/versions`), reduced to
/// what maintenance needs.
final class NodePackages {
  const NodePackages({this.managerVersion, this.runningKernel, this.kernels = const [], this.containerVersion});

  factory NodePackages.fromJson(List<JsonMap> list) {
    String? field(String package, String key) {
      for (final p in list) {
        if (asString(p['Package']) == package) return asString(p[key]);
      }
      return null;
    }

    // `ManagerVersion` is `pve-manager/8.4.14/<commit>`, the plain version
    // is `OldVersion` (what apt calls the installed one).
    return NodePackages(
      managerVersion: field('pve-manager', 'OldVersion'),
      runningKernel: field('proxmox-ve', 'RunningKernel'),
      containerVersion: field('pve-container', 'OldVersion'),
      kernels: [
        for (final p in list)
          if (RegExp(r'^(?:proxmox|pve)-kernel-(\d+\.\d+\.\d+-\d+-pve)(?:-signed)?$')
                  .firstMatch(asString(p['Package']) ?? '')
              case final m? when asString(p['CurrentState']) == 'Installed')
            m.group(1)!,
      ],
    );
  }

  final String? managerVersion;
  final String? runningKernel;

  /// Releases of all installed kernels, as `uname -r` prints them.
  final List<String> kernels;
  final String? containerVersion;
}

/// One entry of a node's package sources.
final class AptRepository {
  const AptRepository({
    required this.path,
    required this.enabled,
    this.uris = const [],
    this.suites = const [],
    this.components = const [],
  });

  factory AptRepository.fromJson(String path, JsonMap j) {
    List<String> strings(Object? v) => [for (final s in v is List ? v : const <Object?>[]) ?asString(s)];
    return AptRepository(
      path: path,
      enabled: asBool(j['Enabled'], fallback: true),
      // Private mirrors may carry credentials in the address.
      uris: [for (final u in strings(j['URIs'])) u.replaceFirst(RegExp(r'//[^/@]*@'), '//')],
      suites: strings(j['Suites']),
      components: strings(j['Components']),
    );
  }

  final String path;
  final bool enabled;
  final List<String> uris;
  final List<String> suites;
  final List<String> components;

  /// Offers Proxmox packages, from Proxmox or a mirror.
  bool get isProxmox =>
      components.any((c) => c.startsWith('pve-')) ||
      uris.any((u) => Uri.tryParse(u)?.host.endsWith('.proxmox.com') ?? false);
  bool get isEnterprise => uris.any((u) => Uri.tryParse(u)?.host == 'enterprise.proxmox.com');
}

/// `GET /nodes/{node}/apt/repositories`: configured package sources with the
/// problems Proxmox itself reports. Read-only.
final class AptRepositories {
  const AptRepositories({this.repositories = const [], this.errors = const [], this.warnings = const []});

  factory AptRepositories.fromJson(JsonMap j) => AptRepositories(
    repositories: [
      for (final f in asMapList(j['files']))
        for (final r in asMapList(f['repositories'])) AptRepository.fromJson(asString(f['path']) ?? '', r),
    ],
    errors: [
      for (final e in asMapList(j['errors'])) '${asString(e['path']) ?? ''}: ${asString(e['error']) ?? ''}'.trim(),
    ],
    warnings: {
      for (final i in asMapList(j['infos']))
        if (asString(i['kind']) == 'warning') ?asString(i['message']),
    }.toList(),
  );

  final List<AptRepository> repositories;
  final List<String> errors;
  final List<String> warnings;

  Iterable<AptRepository> get enabled => repositories.where((r) => r.enabled);
  bool get usesEnterprise => enabled.any((r) => r.isEnterprise);
}

/// A TLS certificate of a node (`GET …/certificates/info`).
final class NodeCertificate {
  const NodeCertificate({required this.fileName, required this.fingerprint, this.notAfter, this.subject, this.issuer});

  factory NodeCertificate.fromJson(JsonMap j) {
    final end = asInt(j['notafter']);
    return NodeCertificate(
      fileName: asString(j['filename']) ?? '',
      fingerprint: (asString(j['fingerprint']) ?? '').replaceAll(':', '').toLowerCase(),
      notAfter: end == null ? null : DateTime.fromMillisecondsSinceEpoch(end * 1000),
      subject: asString(j['subject']),
      issuer: asString(j['issuer']),
    );
  }

  final String fileName;

  /// SHA-256, lower-case hex.
  final String fingerprint;
  final DateTime? notAfter;
  final String? subject;
  final String? issuer;

  /// The cluster's own certificate authority (valid for ten years).
  bool get isRoot => fileName == 'pve-root-ca.pem';
}

/// State of a command started through the QEMU guest agent.
final class AgentExecStatus {
  const AgentExecStatus({
    required this.exited,
    this.exitCode,
    this.signal,
    this.stdout = '',
    this.stderr = '',
    this.truncated = false,
  });

  factory AgentExecStatus.fromJson(JsonMap j) => AgentExecStatus(
    exited: asBool(j['exited']),
    exitCode: asInt(j['exitcode']),
    signal: asInt(j['signal']),
    stdout: asString(j['out-data']) ?? '',
    stderr: asString(j['err-data']) ?? '',
    truncated: asBool(j['out-truncated']),
  );

  final bool exited;
  final int? exitCode;
  final int? signal;
  final String stdout;
  final String stderr;
  final bool truncated;
}

/// Operating system as the QEMU guest agent reports it.
final class AgentOsInfo {
  const AgentOsInfo({required this.id, this.name, this.versionId, this.kernel});

  factory AgentOsInfo.fromJson(JsonMap j) => AgentOsInfo(
    id: (asString(j['id']) ?? '').toLowerCase(),
    name: asString(j['pretty-name']) ?? asString(j['name']),
    versionId: asString(j['version-id']),
    kernel: asString(j['kernel-release']),
  );

  final String id;
  final String? name;
  final String? versionId;
  final String? kernel;

  bool get isWindows => id == 'mswindows';
}
