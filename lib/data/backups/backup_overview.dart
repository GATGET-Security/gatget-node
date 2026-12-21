import '../../core/proxmox/proxmox.dart';

/// A storage that can hold backups, as seen from one node.
final class BackupStorage {
  const BackupStorage({required this.node, required this.storage, this.readable = true});

  final String node;
  final NodeStorage storage;

  /// `false` when its content could not be listed (permissions, offline).
  /// Archives on it are then unknown – not absent.
  final bool readable;

  String get name => storage.storage;
  bool get isPbs => storage.type == 'pbs';
  double get fraction => storage.total > 0 ? (storage.used / storage.total).clamp(0, 1) : 0;
}

/// Everything the backup screens show, loaded once for the whole cluster.
///
/// Shared storages appear once (listed through the first node that sees
/// them), so their archives are not counted twice.
final class BackupOverview {
  const BackupOverview({
    this.jobs = const [],
    this.jobsReadable = true,
    this.storages = const [],
    this.archives = const [],
    this.uncovered,
    this.tasks = const [],
    this.nodes = const [],
    this.nodeTimes = const {},
  });

  final List<BackupJob> jobs;

  /// `false` when the job list could not be read (missing Sys.Audit).
  final bool jobsReadable;
  final List<BackupStorage> storages;
  final List<BackupEntry> archives;

  /// Guests no job includes, as Proxmox computes it (pools, exclusions and
  /// node restrictions included); `null` when that is unknown.
  final List<UncoveredGuest>? uncovered;

  /// Recent `vzdump` tasks of the cluster.
  final List<ClusterTask> tasks;

  /// Online nodes (where a job can run now).
  final List<String> nodes;

  /// Time zone per node; schedules are evaluated in it. Missing when the
  /// node's time could not be read.
  final Map<String, NodeTime> nodeTimes;

  /// The time zone a job's schedule runs in: its node's, or – for jobs on
  /// every node – the first online node's.
  NodeTime? timeOf(BackupJob job) => nodeTimes[job.node ?? nodes.firstOrNull];

  /// Nodes "run now" starts the job on: its node if online, else every
  /// online node (empty when the job's node is offline).
  List<String> runNodesOf(BackupJob job) => job.node == null
      ? nodes
      : nodes.contains(job.node)
      ? [job.node!]
      : const [];

  bool get complete => jobsReadable && storages.every((s) => s.readable);

  BackupStorage? storageNamed(String name) => storages.where((s) => s.name == name).firstOrNull;

  /// Newest archive per guest, newest first.
  List<BackupEntry> get latestPerGuest {
    final byVmid = <int, BackupEntry>{};
    for (final b in archives) {
      final id = b.vmid;
      if (id == null) continue;
      final cur = byVmid[id];
      if (cur == null || b.created.isAfter(cur.created)) byVmid[id] = b;
    }
    return byVmid.values.toList()..sort((a, b) => b.created.compareTo(a.created));
  }

  List<BackupEntry> archivesOf(int vmid) =>
      archives.where((a) => a.vmid == vmid).toList()..sort((a, b) => b.created.compareTo(a.created));
}

/// Health of one guest's backups, most urgent first.
enum BackupHealth {
  /// The newest attributable backup task of this guest failed, and no
  /// archive was created since.
  failed,

  /// Included in a job, but the newest archive is much older than the usual
  /// interval.
  overdue,

  /// No job includes the guest.
  notCovered,

  /// Included in a job, but no archive was found.
  noArchive,

  /// Some facts could not be read (permissions, pool jobs, storages that
  /// did not answer): nothing is claimed.
  unknown,
  ok,
}

/// What is known about one guest's backups. Keeps apart: an archive that
/// exists, a backup task that finished successfully, and an archive that
/// Proxmox Backup Server verified.
final class GuestBackupStatus {
  const GuestBackupStatus({
    required this.guest,
    required this.health,
    required this.jobs,
    required this.covered,
    this.latestArchive,
    this.latestTask,
    this.archiveCount = 0,
    this.expectedInterval,
  });

  final Guest guest;
  final BackupHealth health;

  /// Enabled jobs that include the guest.
  final List<BackupJob> jobs;

  /// Included in an enabled job: `true`, `false`, or `null` when unknown.
  final bool? covered;
  final BackupEntry? latestArchive;

  /// Newest `vzdump` task of exactly this guest (multi-guest job runs
  /// carry no guest id and are not attributed).
  final ClusterTask? latestTask;
  final int archiveCount;
  final Duration? expectedInterval;

  /// Newest successful task of this guest, if attributable.
  bool get lastTaskSucceeded => latestTask?.outcome.succeeded ?? false;
}

/// Computes the backup status of every real guest (no templates).
List<GuestBackupStatus> guestBackupStatuses(List<Guest> guests, BackupOverview o, DateTime now) {
  final enabled = o.jobs.where((j) => j.enabled).toList();
  final uncovered = o.uncovered?.map((u) => u.vmid).toSet();
  return [
    for (final g in guests)
      if (!g.template) _status(g, o, enabled, uncovered, now),
  ]..sort((a, b) {
    final byHealth = a.health.index.compareTo(b.health.index);
    return byHealth != 0 ? byHealth : a.guest.vmid.compareTo(b.guest.vmid);
  });
}

GuestBackupStatus _status(Guest g, BackupOverview o, List<BackupJob> enabled, Set<int>? uncovered, DateTime now) {
  final jobs = [
    for (final j in enabled)
      if (j.includes(g.vmid, guestNode: g.node) ?? false) j,
  ];
  final bool? covered;
  if (uncovered != null) {
    covered = !uncovered.contains(g.vmid);
  } else if (!o.jobsReadable) {
    covered = null;
  } else if (jobs.isNotEmpty) {
    covered = true;
  } else {
    // Pool jobs may include it; only Proxmox could tell.
    covered = enabled.any((j) => j.includes(g.vmid, guestNode: g.node) == null) ? null : false;
  }

  final archives = o.archivesOf(g.vmid);
  final latest = archives.firstOrNull;
  final tasks = o.tasks.where((t) => t.type == 'vzdump' && t.vmid == g.vmid && !t.isRunning).toList()
    ..sort((a, b) => b.startTime.compareTo(a.startTime));
  final task = tasks.firstOrNull;
  final interval = expectedBackupInterval([for (final a in archives) a.created]);

  final BackupHealth health;
  if (task != null &&
      task.outcome == TaskOutcome.failed &&
      (latest == null || task.startTime.isAfter(latest.created))) {
    health = BackupHealth.failed;
  } else if (covered == false) {
    health = BackupHealth.notCovered;
  } else if (latest == null) {
    // Without every storage listed, "no archive" cannot be claimed.
    health = o.storages.every((s) => s.readable) && covered == true ? BackupHealth.noArchive : BackupHealth.unknown;
  } else if (covered == true && interval != null && now.difference(latest.created) > overdueThreshold(interval)) {
    health = BackupHealth.overdue;
  } else if (covered == null) {
    health = BackupHealth.unknown;
  } else {
    health = BackupHealth.ok;
  }
  return GuestBackupStatus(
    guest: g,
    health: health,
    jobs: jobs,
    covered: covered,
    latestArchive: latest,
    latestTask: task,
    archiveCount: archives.length,
    expectedInterval: interval,
  );
}

/// How old the newest archive may get before it counts as overdue: 1.5 ×
/// the usual interval, at least the interval plus 6 hours.
Duration overdueThreshold(Duration interval) {
  final a = interval * 1.5;
  final b = interval + const Duration(hours: 6);
  return a > b ? a : b;
}

/// Median gap between the newest archives (newest first); `null` with fewer
/// than two – the interval is then unknown, and nothing is guessed.
Duration? expectedBackupInterval(List<DateTime> newestFirst) {
  if (newestFirst.length < 2) return null;
  final gaps = <Duration>[
    for (var i = 0; i < newestFirst.length - 1 && i < 6; i++) newestFirst[i].difference(newestFirst[i + 1]),
  ]..sort();
  final median = gaps[gaps.length ~/ 2];
  return median < const Duration(hours: 1) ? const Duration(hours: 1) : median;
}

/// Fill level from which a backup target gets a warning, and a critical
/// warning.
const backupStorageWarning = 0.85;
const backupStorageCritical = 0.95;

/// Space problems of a job's target storage.
enum SpaceWarning { none, nearlyFull, full, mayNotFit }

/// Warns when the target is nearly full, or (not for PBS, which
/// deduplicates) when the newest archives of the job's guests would not fit
/// into the free space again.
SpaceWarning spaceWarning(BackupStorage? target, Iterable<BackupEntry> latestOfJobGuests) {
  if (target == null || target.storage.total <= 0) return SpaceWarning.none;
  if (target.fraction >= backupStorageCritical) return SpaceWarning.full;
  if (target.fraction >= backupStorageWarning) return SpaceWarning.nearlyFull;
  if (!target.isPbs) {
    final needed = latestOfJobGuests.fold<int>(0, (sum, b) => sum + b.size);
    if (needed > 0 && needed > target.storage.available) return SpaceWarning.mayNotFit;
  }
  return SpaceWarning.none;
}

/// Tasks started by "run now": node → task id, plus nodes that refused.
final class BackupJobRun {
  const BackupJobRun({this.started = const {}, this.failed = const []});

  final Map<String, String> started;
  final List<String> failed;
}

/// A prune request, frozen when the preview is shown, so the deletion uses
/// exactly the previewed arguments.
final class PruneRequest {
  const PruneRequest({required this.node, required this.storage, this.policy, this.vmid, this.type});

  final String node;
  final String storage;

  /// `null` = the storage's own retention settings.
  final RetentionPolicy? policy;
  final int? vmid;

  /// `qemu` or `lxc`; required by Proxmox together with [vmid].
  final String? type;
}

/// Outcome of a job's latest scheduled run.
enum JobRunState { ok, warning, failed, running, notFound, unknown }

final class JobLastRun {
  const JobLastRun(this.state, {this.scheduled, this.tasks = const []});

  final JobRunState state;

  /// The scheduled time the run belongs to.
  final DateTime? scheduled;
  final List<ClusterTask> tasks;
}

/// How long after its scheduled time a job's `vzdump` task may start and
/// still count as that run.
const jobRunWindow = Duration(minutes: 10);

/// The latest scheduled run of [job], attributed only when it is
/// unambiguous: the schedule can be evaluated, the node's time zone is
/// known, and no other enabled job on an overlapping node was due at nearly
/// the same time. Proxmox does not link tasks to jobs, so anything else is
/// [JobRunState.unknown].
JobLastRun jobLastRun(BackupJob job, BackupOverview o, DateTime now) {
  const unknown = JobLastRun(JobRunState.unknown);
  final schedule = CalendarSchedule.tryParse(job.schedule);
  final time = o.timeOf(job);
  if (schedule == null || time == null) return unknown;
  final due = schedule.previous(now, offset: time.offset);
  if (due == null) return unknown;

  bool overlaps(BackupJob other) => job.node == null || other.node == null || job.node == other.node;
  for (final other in o.jobs) {
    if (other.id == job.id || !other.enabled || !overlaps(other)) continue;
    final s = CalendarSchedule.tryParse(other.schedule);
    final t = o.timeOf(other);
    if (s == null || t == null) return unknown;
    final otherDue = s.previous(now, offset: t.offset);
    if (otherDue != null && otherDue.difference(due).abs() <= jobRunWindow) return unknown;
  }

  final tasks = [
    for (final t in o.tasks)
      if (t.type == 'vzdump' &&
          (job.node == null || t.node == job.node) &&
          !t.startTime.isBefore(due.subtract(const Duration(minutes: 1))) &&
          !t.startTime.isAfter(due.add(jobRunWindow)))
        t,
  ];
  if (tasks.isEmpty) {
    // Too recent to tell, or older than the task list reaches.
    final oldest = o.tasks.map((t) => t.startTime).fold<DateTime?>(null, (a, b) => a == null || b.isBefore(a) ? b : a);
    if (now.difference(due) <= jobRunWindow || oldest == null || due.isBefore(oldest)) {
      return JobLastRun(JobRunState.unknown, scheduled: due);
    }
    return JobLastRun(JobRunState.notFound, scheduled: due);
  }
  final outcomes = tasks.map((t) => t.outcome).toSet();
  final state = outcomes.contains(TaskOutcome.running)
      ? JobRunState.running
      : outcomes.contains(TaskOutcome.failed)
      ? JobRunState.failed
      : outcomes.contains(TaskOutcome.unknown)
      ? JobRunState.unknown
      : outcomes.contains(TaskOutcome.warning)
      ? JobRunState.warning
      : JobRunState.ok;
  return JobLastRun(state, scheduled: due, tasks: tasks);
}
