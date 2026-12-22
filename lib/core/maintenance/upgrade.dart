import 'job.dart';
import 'os_release.dart';
import 'readiness.dart';
import 'restart.dart';

/// What the app checks before it guides through a release upgrade.
enum UpgradeCheckKind {
  systemKnown,
  root,
  busy,
  pendingUpdates,
  brokenPackages,
  heldPackages,
  rebootPending,
  rootSpace,
  bootSpace,
  sources,
  thirdPartySources,
  backports,
  foreignPackages,
  services,
  failedUnits,
  containerSupport,
  nesting,
  backup,
  backupVerified,
  excludedVolumes,
}

final class UpgradeCheck {
  const UpgradeCheck(this.kind, this.level, {this.items = const [], this.value, this.limit});

  final UpgradeCheckKind kind;
  final CheckLevel level;

  /// Affected packages, sources, volumes … for the details.
  final List<String> items;

  /// Measured value and limit (bytes, counts), if the check has any.
  final int? value;
  final int? limit;
}

/// Facts about a guest's backups, computed from the backup overview.
final class BackupFacts {
  const BackupFacts({
    this.latest,
    this.verified,
    this.lastRunFailed = false,
    this.complete = true,
    this.excluded = const [],
  });

  final DateTime? latest;

  /// Verified by Proxmox Backup Server; `null` when never verified or not
  /// on PBS.
  final bool? verified;

  /// The newest backup task failed and nothing was created since.
  final bool lastRunFailed;

  /// `false` when a backup storage could not be read.
  final bool complete;

  /// Volumes that no backup contains.
  final List<String> excluded;

  /// A backup counts for an upgrade when it is at most a day old and no
  /// later run failed.
  bool isRecent(DateTime now) =>
      latest != null && !lastRunFailed && now.difference(latest!) <= const Duration(hours: 24);
}

/// Everything known before an upgrade of a guest or SSH host.
final class UpgradeContext {
  const UpgradeContext({
    required this.path,
    required this.facts,
    required this.now,
    this.backup,
    this.isContainer = false,
    this.unprivileged = false,
    this.nesting = false,
    this.pveContainerVersion,
  });

  final UpgradePath path;
  final ReadinessFacts facts;
  final DateTime now;

  /// `null` for systems Proxmox does not back up (standalone SSH hosts).
  final BackupFacts? backup;
  final bool isContainer;
  final bool unprivileged;
  final bool nesting;

  /// Installed `pve-container` version of the node; `null` when unknown.
  final String? pveContainerVersion;
}

final class UpgradeReadiness {
  const UpgradeReadiness(this.checks);
  final List<UpgradeCheck> checks;

  Iterable<UpgradeCheck> at(CheckLevel level) => checks.where((c) => c.level == level);
  bool get blocked => at(CheckLevel.blocker).isNotEmpty;
}

/// Free space on a separate `/boot` the Debian release notes ask for.
const bootSpaceNeeded = 300 * 1024 * 1024;

/// systemd of these releases needs the container feature "nesting" in
/// unprivileged containers for some of its services.
const _needsNesting = {'debian/12', 'debian/13', 'ubuntu/24.04', 'ubuntu/26.04'};

/// Evaluates [c]. Every check is reported, also the passed ones, so the
/// user sees what was looked at.
UpgradeReadiness evaluateUpgrade(UpgradeContext c) {
  final f = c.facts;
  final path = c.path;
  CheckLevel when(bool problem, CheckLevel level) => problem ? level : CheckLevel.ok;

  final root = f.spaceOf('/');
  final boot = f.spaceOf('/boot');
  final official = f.sources.where((s) => s.isOfficial(f.os)).toList();
  // `bookworm`, `bookworm-updates`, `bookworm-security` all belong to it.
  final foreignRelease = {
    for (final s in official)
      if (s.codename case final n? when n != path.fromCodename && !n.startsWith('${path.fromCodename}-')) n,
  };
  // Ubuntu enables backports by default; its upgrader takes care of them.
  final backports = {
    for (final s in f.sources)
      if (path.id == 'debian' && s.isBackports) s.suite ?? s.codename ?? s.host,
  };
  final backup = c.backup;
  final container = c.isContainer ? path.containerSupported(c.pveContainerVersion) : true;
  final next = nextUpgrade(f.os);

  return UpgradeReadiness([
    UpgradeCheck(
      UpgradeCheckKind.systemKnown,
      // Proxmox products have their own upgrade instructions.
      when(f.product != null || next == null || next.to != path.to, CheckLevel.blocker),
      items: [f.product?.label ?? f.os.displayName],
    ),
    UpgradeCheck(UpgradeCheckKind.root, when(!f.isRoot, CheckLevel.blocker)),
    if (f.busyWith != null) UpgradeCheck(UpgradeCheckKind.busy, CheckLevel.blocker, items: [f.busyWith!]),
    UpgradeCheck(
      UpgradeCheckKind.pendingUpdates,
      when(f.simulationFailed || f.pending > 0, CheckLevel.blocker),
      value: f.pending,
    ),
    UpgradeCheck(
      UpgradeCheckKind.brokenPackages,
      when(f.brokenDetails != null, CheckLevel.blocker),
      items: [?f.brokenDetails],
    ),
    UpgradeCheck(UpgradeCheckKind.heldPackages, when(f.held.isNotEmpty, CheckLevel.warning), items: f.held),
    if (f.reboot.advice == RestartAdvice.required)
      const UpgradeCheck(UpgradeCheckKind.rebootPending, CheckLevel.blocker),
    UpgradeCheck(
      UpgradeCheckKind.rootSpace,
      root == null ? CheckLevel.warning : when(root.free < path.minRootFree, CheckLevel.blocker),
      value: root?.free,
      limit: path.minRootFree,
    ),
    if (boot != null)
      UpgradeCheck(
        UpgradeCheckKind.bootSpace,
        when(boot.free < bootSpaceNeeded, CheckLevel.warning),
        value: boot.free,
        limit: bootSpaceNeeded,
      ),
    // No source of the distribution, or sources of different releases:
    // the plan apt makes would be unpredictable.
    UpgradeCheck(
      UpgradeCheckKind.sources,
      when(official.isEmpty || foreignRelease.isNotEmpty, CheckLevel.blocker),
      items: foreignRelease.toList(),
    ),
    UpgradeCheck(
      UpgradeCheckKind.thirdPartySources,
      when(f.thirdParty.isNotEmpty, CheckLevel.warning),
      items: [for (final s in f.thirdParty) s.origin == null ? s.host : '${s.origin} (${s.host})'],
    ),
    if (backports.isNotEmpty) UpgradeCheck(UpgradeCheckKind.backports, CheckLevel.warning, items: backports.toList()),
    if (f.foreignPackages.isNotEmpty)
      UpgradeCheck(UpgradeCheckKind.foreignPackages, CheckLevel.info, items: f.foreignPackages),
    if (f.services.isNotEmpty) UpgradeCheck(UpgradeCheckKind.services, CheckLevel.warning, items: f.services),
    if (f.failedUnits.isNotEmpty) UpgradeCheck(UpgradeCheckKind.failedUnits, CheckLevel.info, items: f.failedUnits),
    if (c.isContainer) ...[
      UpgradeCheck(
        UpgradeCheckKind.containerSupport,
        container == null ? CheckLevel.warning : when(!container, CheckLevel.blocker),
        items: [?c.pveContainerVersion],
      ),
      if (c.unprivileged && _needsNesting.contains('${path.id}/${path.to}'))
        UpgradeCheck(UpgradeCheckKind.nesting, when(!c.nesting, CheckLevel.warning)),
    ],
    if (backup != null) ...[
      UpgradeCheck(UpgradeCheckKind.backup, when(!backup.isRecent(c.now), CheckLevel.blocker)),
      if (backup.latest != null)
        UpgradeCheck(
          UpgradeCheckKind.backupVerified,
          backup.verified == false
              ? CheckLevel.blocker
              : backup.verified == null
              ? CheckLevel.info
              : CheckLevel.ok,
        ),
      if (backup.excluded.isNotEmpty)
        UpgradeCheck(UpgradeCheckKind.excludedVolumes, CheckLevel.warning, items: backup.excluded),
    ],
  ]);
}

/// How far a release upgrade got, judged by the system itself.
enum UpgradeProgress {
  notStarted,

  /// The package sources already name the new release, the system is still
  /// the old one (or packages are missing): continue, do not start over.
  unfinished,
  finished,
}

UpgradeProgress upgradeProgress(UpgradePath path, ReadinessFacts f) {
  final version = f.os.version ?? '';
  if (f.os.id == path.id && (version == path.to || version.startsWith('${path.to}.'))) {
    return f.pending == 0 && !f.simulationFailed && f.brokenDetails == null
        ? UpgradeProgress.finished
        : UpgradeProgress.unfinished;
  }
  final switched = f.sources.any((s) => s.isOfficial(f.os) && (s.codename ?? '').startsWith(path.toCodename));
  return switched ? UpgradeProgress.unfinished : UpgradeProgress.notStarted;
}

/// One step of the guided upgrade. Commands are constants built from the
/// path's code names; the app types them into a console and the user sends
/// them.
enum UpgradeStepKind {
  saveSources,
  switchSources,
  refresh,
  minimalUpgrade,
  fullUpgrade,
  installUpgrader,
  releaseUpgrade,
}

final class UpgradeStep {
  const UpgradeStep(this.kind, this.command);
  final UpgradeStepKind kind;
  final String command;
}

List<UpgradeStep> upgradeSteps(UpgradePath path, {required bool releaseUpgrader}) => switch (path.id) {
  // Order of the Debian release notes: sources, minimal upgrade, full
  // upgrade.
  'debian' => [
    UpgradeStep(UpgradeStepKind.saveSources, 'cp -a /etc/apt /root/apt-${path.fromCodename}'),
    UpgradeStep(
      UpgradeStepKind.switchSources,
      "find /etc/apt/sources.list /etc/apt/sources.list.d -type f \\( -name '*.list' -o -name '*.sources' \\) "
      "-exec sed -i 's/${path.fromCodename}/${path.toCodename}/g' {} +",
    ),
    const UpgradeStep(UpgradeStepKind.refresh, 'apt-get update'),
    const UpgradeStep(UpgradeStepKind.minimalUpgrade, 'apt-get upgrade --without-new-pkgs'),
    const UpgradeStep(UpgradeStepKind.fullUpgrade, 'apt-get full-upgrade'),
  ],
  'ubuntu' => [
    if (!releaseUpgrader)
      const UpgradeStep(UpgradeStepKind.installUpgrader, 'apt-get install ubuntu-release-upgrader-core'),
    const UpgradeStep(UpgradeStepKind.releaseUpgrade, 'do-release-upgrade'),
  ],
  _ => const [],
};
