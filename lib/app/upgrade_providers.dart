import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/maintenance/maintenance.dart';
import '../core/proxmox/proxmox.dart';
import '../data/backups/backup_overview.dart';
import '../data/maintenance/target.dart';
import 'data_providers.dart';
import 'maintenance_providers.dart';
import 'providers.dart';

/// Backup facts the upgrade checks need, from the backup overview and the
/// guest's configuration.
BackupFacts backupFacts(GuestBackupStatus? status, EditableConfig? config, {required bool complete}) => BackupFacts(
  latest: status?.latestArchive?.created,
  verified: status?.latestArchive?.verified,
  lastRunFailed: status?.health == BackupHealth.failed,
  complete: complete,
  excluded: config?.excludedFromBackup ?? const [],
);

/// State of a release upgrade: what was found and how far it is.
final class UpgradeAssessment {
  const UpgradeAssessment({
    required this.path,
    required this.facts,
    required this.readiness,
    required this.progress,
    this.backup,
    this.backupSpace = SpaceWarning.none,
  });

  final UpgradePath path;
  final ReadinessFacts facts;
  final UpgradeReadiness readiness;
  final UpgradeProgress progress;
  final BackupFacts? backup;

  /// Whether another backup would fit where the last one is.
  final SpaceWarning backupSpace;
}

typedef UpgradeKey = ({MaintenanceTarget target, UpgradePath path});

/// Looks at the system, its backups and its host. Reads only.
final upgradeAssessmentProvider = FutureProvider.autoDispose.family<UpgradeAssessment, UpgradeKey>((ref, key) async {
  final (:target, :path) = key;
  final repo = ref.watch(connectedRepositoryProvider);
  final backend = ref.watch(maintenanceBackendProvider);
  // Both refresh on their own every so often. Read them once instead of
  // watching, or the whole system would be examined again each time.
  if (target.isGuest) {
    ref
      ..listen(overviewProvider, (_, _) {})
      ..listen(backupOverviewProvider, (_, _) {});
  }
  final facts = await backend.readiness(target);

  BackupFacts? backup;
  var space = SpaceWarning.none;
  var unprivileged = false;
  var nesting = false;
  String? container;
  final guestRef = target.guestRef;
  if (guestRef != null && repo != null) {
    EditableConfig? config;
    try {
      config = await repo.editableConfig(guestRef);
    } on ProxmoxException {
      // Unknown excluded volumes are reported as such below.
    }
    if (config != null) {
      unprivileged = config.unprivileged;
      nesting = config.nesting;
    }
    if (target.kind == SystemKind.lxc) {
      try {
        container = (await repo.nodePackages(target.node!)).containerVersion;
      } on ProxmoxException {
        // Reported as unknown.
      }
    }
    final overview = (await ref.read(overviewProvider.future)).value;
    final guest = overview.guestById(guestRef.vmid);
    try {
      final backups = (await ref.read(backupOverviewProvider.future)).value;
      final status = guest == null ? null : guestBackupStatuses([guest], backups, DateTime.now()).firstOrNull;
      backup = backupFacts(status, config, complete: backups.complete);
      if (status?.latestArchive case final latest?) {
        space = spaceWarning(backups.storageNamed(latest.storage), [latest]);
      }
    } on ProxmoxException {
      backup = backupFacts(null, config, complete: false);
    }
  }
  return UpgradeAssessment(
    path: path,
    facts: facts,
    backup: backup,
    backupSpace: space,
    progress: upgradeProgress(path, facts),
    readiness: evaluateUpgrade(
      UpgradeContext(
        path: path,
        facts: facts,
        now: DateTime.now(),
        backup: backup,
        isContainer: target.kind == SystemKind.lxc,
        unprivileged: unprivileged,
        nesting: nesting,
        pveContainerVersion: container,
      ),
    ),
  );
}, retry: (_, _) => null);

/// The official upgrade checklist of a node. Reads only.
final proxmoxChecklistProvider = FutureProvider.autoDispose.family<ProxmoxChecklist, MaintenanceTarget>(
  (ref, target) => ref.watch(maintenanceBackendProvider).checklist(target),
  retry: (_, _) => null,
);

final aptRepositoriesProvider = FutureProvider.autoDispose
    .family<({AptRepositories sources, bool? subscribed}), String>((ref, node) async {
      final repo = ref.watch(repositoryProvider);
      final sources = await repo.aptRepositories(node);
      bool? subscribed;
      try {
        subscribed = await repo.hasSubscription(node);
      } on ProxmoxException {
        // Unknown.
      }
      return (sources: sources, subscribed: subscribed);
    }, retry: (_, _) => null);

/// Certificate the node's API and web interface use, `null` if unknown.
final nodeCertificateProvider = FutureProvider.autoDispose.family<NodeCertificate?, String>((ref, node) async {
  final all = (await ref.watch(repositoryProvider).nodeCertificates(node)).where((c) => !c.isRoot).toList();
  // A certificate of the administrator replaces the automatic one.
  return all.where((c) => c.fileName == 'pveproxy-ssl.pem').firstOrNull ?? all.firstOrNull;
}, retry: (_, _) => null);
