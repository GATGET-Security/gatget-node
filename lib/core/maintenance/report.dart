import 'model.dart';
import 'os_release.dart';
import 'plan_parsers.dart';

/// Why a system should be restarted, as far as it can be known.
enum RebootNeed {
  /// The distribution set its "restart required" flag.
  flagged,

  /// A newer kernel is installed than the running one.
  newerKernel,

  /// Nothing points to it. Not a guarantee: not every system sets a flag.
  none,
}

/// What went wrong while the package index was refreshed or the plan made.
enum CheckProblem {
  /// Another program holds the package manager lock.
  busy,

  /// The index could not be (fully) refreshed; the list may be outdated.
  refreshFailed,

  /// The package manager could not compute an update.
  planFailed,

  /// Packages are half installed or unconfigured.
  brokenPackages,
}

final class FreeSpace {
  const FreeSpace(this.mount, this.total, this.free);
  final String mount;
  final int total;
  final int free;
}

/// Data lines of `df -Pk`.
List<FreeSpace> parseFreeSpace(List<String> lines) => [
  for (final l in lines)
    if (l.trim().split(RegExp(r'\s+')) case final f when f.length >= 6)
      if ((int.tryParse(f[1]), int.tryParse(f[3])) case (final total?, final free?))
        FreeSpace(f.sublist(5).join(' '), total * 1024, free * 1024),
];

/// Result of one system check.
final class SystemReport {
  const SystemReport({
    required this.checkedAt,
    required this.ident,
    required this.os,
    required this.packageManager,
    this.isRoot = true,
    this.viaApi = false,
    this.product,
    this.kernel,
    this.inContainer = false,
    this.updates = const [],
    this.planDigest,
    this.keptBack = const [],
    this.held = const [],
    this.brokenDetails,
    this.downloadSize,
    this.diskDelta,
    this.indexAge,
    this.reboot = RebootNeed.none,
    this.rebootPackages = const [],
    this.staleProcesses = const [],
    this.space = const [],
    this.problems = const {},
    this.problemDetails = const [],
    this.busyWith,
    this.macs = const [],
    this.jobs = const [],
  });

  /// Throws a [FormatException] on incomplete output: a truncated answer
  /// must never look like "no updates".
  factory SystemReport.fromOutput(ScriptOutput o) {
    if (!o.complete || !isSha256(o['ident'] ?? '')) throw const FormatException('incomplete check output');
    final pm = PackageManager.parse(o['pm']);
    final plan = o.section('plan');
    final updates = switch (pm) {
      PackageManager.apt => parseAptPlan(plan, titles: o.section('titles')),
      PackageManager.dnf => parseDnfPlan(plan, titles: o.section('titles'), security: o.section('security')),
      PackageManager.apk => parseApkPlan(plan),
      _ => const <PackageUpdate>[],
    };
    final kernel = o['kernel'];
    final newest = o['kernel_newest'];
    final audit = o.section('audit').where((l) => l.trim().isNotEmpty).join('\n').trim();
    final simFailed = (o.integer('sim') ?? 0) != 0;
    // Lines the parser did not understand would hide a change from the user.
    final unparsed = pm.managed && updates.length != plan.where((l) => l.trim().isNotEmpty).length;
    return SystemReport(
      checkedAt: DateTime.now(),
      ident: o['ident']!,
      os: OsRelease.parse(o.section('os')),
      packageManager: pm,
      isRoot: o['uid'] == '0',
      product: ProxmoxProduct.parse(o['product']),
      kernel: kernel,
      inContainer: o['container'] == '1',
      updates: updates..sort(_byImportance),
      planDigest: !simFailed && !unparsed && isSha256(o['digest'] ?? '') ? o['digest'] : null,
      keptBack: _words(o.section('kept')),
      held: _words(o.section('held')),
      brokenDetails: audit.isEmpty ? null : _short(audit, 4000),
      downloadSize: o.integer('download'),
      diskDelta: o.integer('delta'),
      indexAge: o.time('lists'),
      reboot: o['reboot'] != null
          ? RebootNeed.flagged
          : (newest != null && kernel != null && isNewerKernel(newest, kernel))
          ? RebootNeed.newerKernel
          : RebootNeed.none,
      rebootPackages: _words(o.section('reboot_pkgs')),
      staleProcesses: _words(o.section('stale')),
      space: parseFreeSpace(o.section('space')),
      problems: {
        if (o['busy'] != null) CheckProblem.busy,
        if ((o.integer('refresh') ?? 0) != 0) CheckProblem.refreshFailed,
        if (simFailed || unparsed) CheckProblem.planFailed,
        if (audit.isNotEmpty) CheckProblem.brokenPackages,
      },
      problemDetails: [
        for (final l in [...o.section('refresh_log'), ...o.section('sim_errors')].take(40)) _short(l, 400),
      ],
      busyWith: o['busy'],
      macs: [for (final m in o.section('macs')) m.trim().toLowerCase()],
      jobs: o.section('jobs').map((j) => j.trim()).where(isJobId).toList(),
    );
  }

  factory SystemReport.fromJson(Map<String, dynamic> j) {
    List<String> strings(String key) => [for (final s in j[key] as List<dynamic>? ?? const []) '$s'];
    return SystemReport(
      checkedAt: DateTime.fromMillisecondsSinceEpoch(j['at'] as int),
      ident: j['ident'] as String? ?? '',
      os: OsRelease.fromJson((j['os'] as Map).cast<String, dynamic>()),
      packageManager: PackageManager.parse(j['pm'] as String?),
      isRoot: j['root'] as bool? ?? true,
      viaApi: j['api'] as bool? ?? false,
      product: ProxmoxProduct.parse(j['product'] as String?),
      kernel: j['kernel'] as String?,
      inContainer: j['ct'] as bool? ?? false,
      updates: [
        for (final u in j['updates'] as List<dynamic>? ?? const [])
          PackageUpdate.fromJson((u as Map).cast<String, dynamic>()),
      ],
      keptBack: strings('kept'),
      held: strings('held'),
      brokenDetails: j['broken'] as String?,
      downloadSize: j['size'] as int?,
      diskDelta: j['delta'] as int?,
      indexAge: j['index'] is int ? DateTime.fromMillisecondsSinceEpoch(j['index'] as int) : null,
      reboot: RebootNeed.values.where((r) => r.name == j['reboot']).firstOrNull ?? RebootNeed.none,
      staleProcesses: strings('stale'),
      problems: {for (final p in strings('problems')) ...CheckProblem.values.where((v) => v.name == p)},
    );
  }

  final DateTime checkedAt;

  /// Digest identifying the system; sent back when an update starts.
  final String ident;
  final OsRelease os;
  final PackageManager packageManager;
  final bool isRoot;

  /// Built from the Proxmox API alone: no security marking, no sizes, no
  /// plan to install.
  final bool viaApi;

  /// Set for Proxmox products, whichever way the system was reached.
  final ProxmoxProduct? product;
  final String? kernel;
  final bool inContainer;
  final List<PackageUpdate> updates;

  /// Digest of the exact plan. `null` when no plan could be made – and for
  /// results restored from storage: installing needs a fresh check.
  final String? planDigest;

  /// Not upgraded now: would need removals, or phased by the distribution.
  final List<String> keptBack;

  /// Pinned by the administrator (`apt-mark hold`).
  final List<String> held;
  final String? brokenDetails;
  final int? downloadSize;
  final int? diskDelta;

  /// When the package index was last refreshed.
  final DateTime? indexAge;
  final RebootNeed reboot;
  final List<String> rebootPackages;

  /// Running programs that still use replaced libraries.
  final List<String> staleProcesses;
  final List<FreeSpace> space;
  final Set<CheckProblem> problems;

  /// Messages of the package manager for [problems].
  final List<String> problemDetails;
  final String? busyWith;
  final List<String> macs;

  /// Update jobs of the app known to the system.
  final List<String> jobs;

  /// The next release the app knows a way to. Proxmox products have their
  /// own upgrade instructions; the Debian steps would break them.
  UpgradePath? get upgradePath => product == null ? nextUpgrade(os) : null;

  int get updateCount => updates.where((u) => !u.removed).length;
  int get securityCount => updates.where((u) => u.security).length;
  List<PackageUpdate> get removals => updates.where((u) => u.removed).toList();

  /// Whether the package manager tells security updates apart.
  bool get securityKnown => !viaApi && (packageManager == PackageManager.apt || packageManager == PackageManager.dnf);

  FreeSpace? spaceOf(String mount) =>
      space.where((s) => s.mount == mount).firstOrNull ?? space.where((s) => s.mount == '/').firstOrNull;

  /// `false` when download plus growth would leave less than 200 MiB on
  /// `/var` or `/`; `null` when unknown.
  bool? get enoughSpace {
    final need = downloadSize;
    final free = spaceOf('/var')?.free;
    if (need == null || free == null) return null;
    final delta = diskDelta ?? 0;
    return free > need + (delta > 0 ? delta : 0) + 200 * 1024 * 1024;
  }

  /// Results for storage: no plan digest, identity addresses or raw logs.
  Map<String, dynamic> toJson() => {
    'at': checkedAt.millisecondsSinceEpoch,
    'ident': ident,
    'os': os.toJson(),
    'pm': packageManager.name,
    if (!isRoot) 'root': false,
    if (viaApi) 'api': true,
    'product': ?product?.name,
    'kernel': ?kernel,
    if (inContainer) 'ct': true,
    'updates': [for (final u in updates.take(400)) u.toJson()],
    if (keptBack.isNotEmpty) 'kept': keptBack,
    if (held.isNotEmpty) 'held': held,
    'broken': ?brokenDetails,
    'size': ?downloadSize,
    'delta': ?diskDelta,
    'index': ?indexAge?.millisecondsSinceEpoch,
    'reboot': reboot.name,
    if (staleProcesses.isNotEmpty) 'stale': staleProcesses,
    if (problems.isNotEmpty) 'problems': [for (final p in problems) p.name],
  };

  /// Package and program names. Limited, because the answer comes from the
  /// managed system and is stored on the phone.
  static List<String> _words(List<String> lines) => [
    for (final l in lines.take(400))
      for (final w in _short(l, 4000).trim().split(RegExp(r'\s+')))
        if (w.isNotEmpty) _short(w, 128),
  ].take(400).toList();

  static String _short(String s, int max) => s.length <= max ? s : '${s.substring(0, max)}…';

  static int _byImportance(PackageUpdate a, PackageUpdate b) {
    int rank(PackageUpdate u) => u.removed
        ? 0
        : u.security
        ? 1
        : 2;
    final c = rank(a).compareTo(rank(b));
    return c != 0 ? c : a.name.compareTo(b.name);
  }
}

/// Whether kernel release [candidate] is newer than [running]. Releases of
/// different flavours (e.g. `-pve` vs. `-amd64`) are not compared.
bool isNewerKernel(String candidate, String running) {
  if (candidate == running) return false;
  String flavour(String v) => RegExp(r'[a-z][a-z0-9-]*$').stringMatch(v) ?? '';
  if (flavour(candidate) != flavour(running)) return false;
  List<int> numbers(String v) => [for (final m in RegExp(r'\d+').allMatches(v)) int.parse(m[0]!)];
  final a = numbers(candidate);
  final b = numbers(running);
  for (var i = 0; i < a.length && i < b.length; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return a.length > b.length;
}
