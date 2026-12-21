/// Operating system identity from `/etc/os-release` (or the guest agent).
final class OsRelease {
  const OsRelease({required this.id, this.version, this.codename, this.name, this.idLike = const []});

  /// Parses the `KEY=value` file; quoted values are unquoted, nothing is
  /// evaluated.
  factory OsRelease.parse(List<String> lines) {
    final v = <String, String>{};
    for (final line in lines) {
      final m = RegExp(r'^([A-Z][A-Z0-9_]*)=(.*)$').firstMatch(line.trim());
      if (m == null) continue;
      var value = m.group(2)!.trim();
      if (value.length >= 2 && (value.startsWith('"') || value.startsWith("'")) && value.endsWith(value[0])) {
        value = value.substring(1, value.length - 1);
      }
      v[m.group(1)!] = value;
    }
    return OsRelease(
      id: (v['ID'] ?? 'linux').toLowerCase(),
      version: _nonEmpty(v['VERSION_ID']),
      codename: _nonEmpty(v['VERSION_CODENAME']) ?? _nonEmpty(v['UBUNTU_CODENAME']),
      name: _nonEmpty(v['PRETTY_NAME']) ?? _nonEmpty(v['NAME']),
      idLike: (v['ID_LIKE'] ?? '').toLowerCase().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList(),
    );
  }

  factory OsRelease.fromJson(Map<String, dynamic> j) => OsRelease(
    id: j['id'] as String? ?? 'linux',
    version: j['v'] as String?,
    codename: j['c'] as String?,
    name: j['n'] as String?,
    idLike: [for (final s in j['l'] as List<dynamic>? ?? const []) '$s'],
  );

  final String id;
  final String? version;
  final String? codename;
  final String? name;
  final List<String> idLike;

  /// What users call it: "Debian GNU/Linux 12 (bookworm)".
  String get displayName => name ?? [id, ?version].join(' ');

  bool get isWindows => id == 'mswindows' || id == 'windows';

  Map<String, dynamic> toJson() => {
    'id': id,
    'v': ?version,
    'c': ?codename,
    'n': ?name,
    if (idLike.isNotEmpty) 'l': idLike,
  };

  static String? _nonEmpty(String? s) => s == null || s.isEmpty ? null : s;
}

/// How long a release gets security updates, as the distribution announced.
final class OsSupport {
  const OsSupport(this.version, {required this.standardEnd, this.extendedEnd, this.lts = false});

  /// Release as in `VERSION_ID`; for Alpine `major.minor`.
  final String version;

  /// End of regular updates by the distribution itself.
  final DateTime standardEnd;

  /// End of the free long-term support that follows (Debian LTS).
  final DateTime? extendedEnd;
  final bool lts;
}

enum SupportPhase {
  supported,

  /// Regular support ended, free LTS updates continue for part of the
  /// packages.
  extended,

  /// Ends within [supportWarning].
  endingSoon,
  ended,
  unknown,
}

const supportWarning = Duration(days: 90);

/// Dates as published by the projects. Source: the endoflife.date data set
/// (MIT), checked against `meta-release-lts` for Ubuntu; as of
/// [supportDataAsOf]. Releases that are missing are reported as unknown,
/// never as unsupported.
final supportDataAsOf = DateTime(2026, 12, 21);

final Map<String, List<OsSupport>> _support = {
  'debian': [
    OsSupport('9', standardEnd: DateTime(2020, 7, 18), extendedEnd: DateTime(2022, 7)),
    OsSupport('10', standardEnd: DateTime(2022, 9, 10), extendedEnd: DateTime(2024, 6, 30)),
    OsSupport('11', standardEnd: DateTime(2024, 8, 14), extendedEnd: DateTime(2026, 8, 31)),
    OsSupport('12', standardEnd: DateTime(2026, 7, 11), extendedEnd: DateTime(2028, 6, 30)),
    OsSupport('13', standardEnd: DateTime(2028, 8, 9), extendedEnd: DateTime(2030, 6, 30)),
  ],
  'ubuntu': [
    OsSupport('18.04', standardEnd: DateTime(2023, 5, 31), lts: true),
    OsSupport('20.04', standardEnd: DateTime(2025, 5, 31), lts: true),
    OsSupport('22.04', standardEnd: DateTime(2027, 6), lts: true),
    OsSupport('24.04', standardEnd: DateTime(2029, 5, 31), lts: true),
    OsSupport('24.10', standardEnd: DateTime(2025, 7, 10)),
    OsSupport('25.04', standardEnd: DateTime(2026, 1, 15)),
    OsSupport('25.10', standardEnd: DateTime(2026, 7, 9)),
    OsSupport('26.04', standardEnd: DateTime(2031, 5, 29), lts: true),
    OsSupport('26.10', standardEnd: DateTime(2027, 7, 15)),
  ],
  'alpine': [
    OsSupport('3.18', standardEnd: DateTime(2025, 5, 9)),
    OsSupport('3.19', standardEnd: DateTime(2025, 11)),
    OsSupport('3.20', standardEnd: DateTime(2026, 4)),
    OsSupport('3.21', standardEnd: DateTime(2026, 11)),
    OsSupport('3.22', standardEnd: DateTime(2027, 5)),
    OsSupport('3.23', standardEnd: DateTime(2027, 11)),
    OsSupport('3.24', standardEnd: DateTime(2028, 6)),
    OsSupport('3.25', standardEnd: DateTime(2028, 11)),
  ],
  'fedora': [
    OsSupport('40', standardEnd: DateTime(2025, 5, 13)),
    OsSupport('41', standardEnd: DateTime(2025, 12, 15)),
    OsSupport('42', standardEnd: DateTime(2026, 5, 27)),
    OsSupport('43', standardEnd: DateTime(2026, 12, 2)),
    OsSupport('44', standardEnd: DateTime(2027, 6, 2)),
    OsSupport('45', standardEnd: DateTime(2027, 12, 8)),
  ],
  'proxmox': [OsSupport('7', standardEnd: DateTime(2024, 7, 31)), OsSupport('8', standardEnd: DateTime(2026, 8, 31))],
};

/// Release key of [version] in the support table.
String? _supportKey(String id, String? version) {
  if (version == null) return null;
  final parts = version.split('.');
  return switch (id) {
    'debian' || 'fedora' || 'proxmox' => parts.first,
    'alpine' || 'ubuntu' when parts.length >= 2 => '${parts[0]}.${parts[1]}',
    _ => null,
  };
}

/// Support entry for a release, `null` if the app has no data on it.
OsSupport? osSupport(String id, String? version) {
  final key = _supportKey(id, version);
  if (key == null) return null;
  return _support[id]?.where((s) => s.version == key).firstOrNull;
}

SupportPhase supportPhase(OsSupport? s, DateTime now) {
  if (s == null) return SupportPhase.unknown;
  final last = s.extendedEnd ?? s.standardEnd;
  if (!now.isBefore(last)) return SupportPhase.ended;
  if (last.difference(now) <= supportWarning) return SupportPhase.endingSoon;
  if (!now.isBefore(s.standardEnd)) return SupportPhase.extended;
  return SupportPhase.supported;
}

/// One officially supported step to a newer release. Skipping releases is
/// not supported by Debian or Ubuntu LTS, so only the next step exists.
final class UpgradePath {
  const UpgradePath({
    required this.id,
    required this.from,
    required this.to,
    required this.fromCodename,
    required this.toCodename,
    required this.minRootFree,
    this.minPveContainer = const {},
  });

  final String id;
  final String from;
  final String to;
  final String fromCodename;
  final String toCodename;

  /// Free space on `/` below which the app calls the upgrade unsafe. The
  /// release notes ask to check with apt; this is a deliberately cautious
  /// floor for small systems.
  final int minRootFree;

  /// First `pve-container` version per major release that knows the target
  /// (from its changelogs). Older versions refuse to start the container.
  final Map<int, String> minPveContainer;

  /// Whether `pve-container` [version] starts the target release; `null` if
  /// that cannot be told.
  bool? containerSupported(String? version) {
    if (minPveContainer.isEmpty) return true;
    final major = int.tryParse(RegExp(r'^\d+').stringMatch(version ?? '') ?? '');
    if (major == null) return null;
    final min = minPveContainer[major];
    if (min != null) return compareVersions(version!, min) >= 0;
    return major > minPveContainer.keys.reduce((a, b) => a > b ? a : b);
  }

  String get label => '$from → $to';
}

const _gib = 1024 * 1024 * 1024;

const upgradePaths = [
  UpgradePath(
    id: 'debian',
    from: '11',
    to: '12',
    fromCodename: 'bullseye',
    toCodename: 'bookworm',
    minRootFree: 3 * _gib,
  ),
  UpgradePath(
    id: 'debian',
    from: '12',
    to: '13',
    fromCodename: 'bookworm',
    toCodename: 'trixie',
    minRootFree: 3 * _gib,
    minPveContainer: {5: '5.3.1', 6: '6.0.10'},
  ),
  UpgradePath(
    id: 'ubuntu',
    from: '20.04',
    to: '22.04',
    fromCodename: 'focal',
    toCodename: 'jammy',
    minRootFree: 5 * _gib,
  ),
  UpgradePath(
    id: 'ubuntu',
    from: '22.04',
    to: '24.04',
    fromCodename: 'jammy',
    toCodename: 'noble',
    minRootFree: 5 * _gib,
    minPveContainer: {5: '5.1.10'},
  ),
  UpgradePath(
    id: 'ubuntu',
    from: '24.04',
    to: '26.04',
    fromCodename: 'noble',
    toCodename: 'resolute',
    minRootFree: 5 * _gib,
    minPveContainer: {5: '5.3.3', 6: '6.0.12'},
  ),
];

/// The next supported release for [os]; `null` when it is current, unknown
/// or has no path the app knows.
UpgradePath? nextUpgrade(OsRelease os) {
  final key = _supportKey(os.id, os.version);
  if (key == null) return null;
  return upgradePaths.where((p) => p.id == os.id && p.from == key).firstOrNull;
}

/// Compares dotted version numbers such as `6.0.10` (missing parts are 0;
/// anything after a non-numeric character is ignored).
int compareVersions(String a, String b) {
  List<int> parts(String v) => [
    for (final p in (RegExp(r'^[\d.]+').stringMatch(v) ?? '0').split('.')) int.tryParse(p) ?? 0,
  ];
  final x = parts(a);
  final y = parts(b);
  for (var i = 0; i < x.length || i < y.length; i++) {
    final c = (i < x.length ? x[i] : 0).compareTo(i < y.length ? y[i] : 0);
    if (c != 0) return c;
  }
  return 0;
}

/// Proxmox products built on Debian. They are updated with `dist-upgrade`
/// and never upgraded to a new release like a plain Debian.
enum ProxmoxProduct {
  pve('Proxmox VE'),
  pbs('Proxmox Backup Server'),
  pmg('Proxmox Mail Gateway');

  const ProxmoxProduct(this.label);
  final String label;

  static ProxmoxProduct? parse(String? v) => values.where((p) => p.name == v).firstOrNull;
}
