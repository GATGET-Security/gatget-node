import 'dart:convert';

import '../../core/docker/docker.dart';
import '../../core/maintenance/maintenance.dart';
import '../storage/stores.dart';
import 'target.dart';

/// The SSH host chosen for the files of a system.
final class FileLink {
  const FileLink({required this.host, required this.place, required this.name, required this.marks, this.confirmedKey});

  /// `null` when the entry cannot be read.
  static FileLink? tryParse(Object? raw) => switch (raw) {
    {
      'host': final String host,
      'place': final String place,
      'name': final String name,
      'marks': final List<dynamic> marks,
    } =>
      FileLink(
        host: host,
        place: place,
        name: name,
        marks: marks.whereType<String>().toSet(),
        confirmedKey: switch (raw['confirmed']) {
          final String key => key,
          _ => null,
        },
      ),
    _ => null,
  };

  /// Id of the host.
  final String host;

  /// The machine it led to (`SshHost.place`). Leading elsewhere ends the
  /// choice.
  final String place;

  /// The name of the system then, for display only.
  final String name;

  /// What identified the system then. Numbers of guests and names of nodes
  /// are used again; without a common mark it counts as another system.
  /// Empty if Proxmox did not tell.
  final Set<String> marks;

  /// Set when nobody could tell whether the host is this system and the
  /// user said so: the fingerprint of the host key at that time. A host that
  /// proved it has to do so each time.
  final String? confirmedKey;

  Map<String, Object> toJson() => {
    'host': host,
    'place': place,
    'name': name,
    'marks': marks.toList(),
    'confirmed': ?confirmedKey,
  };
}

/// What an [UpdateJob] works on.
enum JobKind {
  packages,

  /// New images for a container or Compose project.
  dockerUpdate,

  /// Back to the images from before an update.
  dockerRestore;

  bool get isDocker => this != packages;
}

/// One update the app started. Stored before the request is sent, so it is
/// found again after a lost connection or an app restart.
final class UpdateJob {
  const UpdateJob({
    required this.id,
    required this.targetKey,
    required this.targetName,
    required this.startedAt,
    this.ident,
    this.kind = JobKind.packages,
    this.subject,
    this.packages = 0,
    this.security = 0,
    this.result = JobResult.unknown,
    this.endedAt,
    this.remaining,
    this.failure,
    this.reboot = RebootNeed.unknown,
    this.seen = false,
  });

  /// `null` when the entry cannot be read.
  static UpdateJob? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final j = raw.cast<String, dynamic>();
    final id = j['id'];
    final key = j['key'];
    final at = j['at'];
    if (id is! String || !isJobId(id) || key is! String || at is! int) return null;
    int number(String k) => j[k] is int ? j[k] as int : 0;
    return UpdateJob(
      id: id,
      targetKey: key,
      targetName: '${j['name'] ?? ''}',
      startedAt: DateTime.fromMillisecondsSinceEpoch(at),
      ident: j['ident'] is String ? j['ident'] as String : null,
      kind: JobKind.values.asNameMap()[j['kind']] ?? JobKind.packages,
      subject: j['what'] is String ? j['what'] as String : null,
      packages: number('n'),
      security: number('s'),
      result: JobResult.values.where((r) => r.name == j['result']).firstOrNull ?? JobResult.unknown,
      endedAt: j['end'] is int ? DateTime.fromMillisecondsSinceEpoch(j['end'] as int) : null,
      remaining: j['left'] is int ? j['left'] as int : null,
      failure: JobFailure.values.where((f) => f.name == j['fail']).firstOrNull,
      // Up to 0.4: `true`, or nothing.
      reboot: j['reboot'] == true ? RebootNeed.flagged : RebootNeed.parse(j['reboot']),
      seen: j['seen'] == true,
    );
  }

  final String id;
  final String targetKey;
  final String targetName;
  final DateTime startedAt;

  /// Digest of the system the job was started on.
  final String? ident;
  final JobKind kind;

  /// Name of the container or project.
  final String? subject;

  /// Packages or containers that change.
  final int packages;
  final int security;

  /// [JobResult.unknown] until the system itself reported about the job.
  final JobResult result;
  final DateTime? endedAt;
  final int? remaining;
  final JobFailure? failure;
  final RebootNeed reboot;

  /// The user opened the result.
  final bool seen;

  bool get isOpen => !result.isFinal;

  /// What is remembered of the job, without its output.
  JobStatus get lastStatus => JobStatus(
    result: result,
    startedAt: startedAt,
    endedAt: endedAt,
    remaining: remaining,
    failure: failure,
    reboot: reboot,
    docker: kind.isDocker,
  );

  UpdateJob withStatus(JobStatus s) => UpdateJob(
    id: id,
    targetKey: targetKey,
    targetName: targetName,
    startedAt: startedAt,
    ident: ident,
    // Started from another device: the system knows what it is.
    kind: s.docker && !kind.isDocker ? JobKind.dockerUpdate : kind,
    subject: subject,
    packages: packages,
    security: security,
    result: s.result,
    endedAt: s.endedAt ?? (s.result.isFinal ? DateTime.now() : null),
    remaining: s.remaining,
    failure: s.failure,
    reboot: s.reboot,
    seen: seen,
  );

  UpdateJob copyWith({JobResult? result, bool? seen}) => UpdateJob(
    id: id,
    targetKey: targetKey,
    targetName: targetName,
    startedAt: startedAt,
    ident: ident,
    kind: kind,
    subject: subject,
    packages: packages,
    security: security,
    result: result ?? this.result,
    endedAt: endedAt,
    remaining: remaining,
    failure: failure,
    reboot: reboot,
    seen: seen ?? this.seen,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'key': targetKey,
    'name': targetName,
    'at': startedAt.millisecondsSinceEpoch,
    'ident': ?ident,
    if (kind != JobKind.packages) 'kind': kind.name,
    'what': ?subject,
    'n': packages,
    if (security > 0) 's': security,
    'result': result.name,
    'end': ?endedAt?.millisecondsSinceEpoch,
    'left': ?remaining,
    'fail': ?failure?.name,
    if (reboot != RebootNeed.unknown) 'reboot': reboot.name,
    if (seen) 'seen': true,
  };
}

/// Why the last check of a system did not work.
final class CheckFailure {
  const CheckFailure({required this.at, this.problem, this.message});

  static CheckFailure? tryParse(Object? raw) {
    if (raw is! Map || raw['at'] is! int) return null;
    return CheckFailure(
      at: DateTime.fromMillisecondsSinceEpoch(raw['at'] as int),
      problem: AccessProblem.values.where((p) => p.name == raw['p']).firstOrNull,
    );
  }

  final DateTime at;

  /// `null` for connection and other errors.
  final AccessProblem? problem;

  /// Error object for display in this app run only; never stored.
  final Object? message;

  Map<String, dynamic> toJson() => {'at': at.millisecondsSinceEpoch, 'p': ?problem?.name};
}

/// What the app remembers about one server's systems: last results, update
/// jobs and which SSH host belongs to which system. No secrets, no logs, no
/// addresses.
final class MaintenanceRecords {
  const MaintenanceRecords({
    this.reports = const {},
    this.failures = const {},
    this.jobs = const [],
    this.links = const {},
    this.fileLinks = const {},
    this.docker = const {},
  });

  factory MaintenanceRecords.decode(String? raw) {
    if (raw == null || raw.isEmpty) return const MaintenanceRecords();
    try {
      final j = (jsonDecode(raw) as Map).cast<String, dynamic>();
      final reports = <String, SystemReport>{};
      for (final MapEntry(:key, :value) in (j['reports'] as Map? ?? const {}).cast<String, dynamic>().entries) {
        try {
          reports[key] = SystemReport.fromJson((value as Map).cast<String, dynamic>());
        } on Object {
          // One unreadable entry does not lose the others.
        }
      }
      return MaintenanceRecords(
        reports: reports,
        failures: {
          for (final e in (j['failures'] as Map? ?? const {}).cast<String, dynamic>().entries)
            e.key: ?CheckFailure.tryParse(e.value),
        },
        jobs: [for (final e in j['jobs'] as List? ?? const []) ?UpdateJob.tryParse(e)],
        links: {
          for (final e in (j['links'] as Map? ?? const {}).cast<String, dynamic>().entries)
            if (e.value is String) e.key: e.value as String,
        },
        fileLinks: {
          for (final e in (j['files'] as Map? ?? const {}).cast<String, dynamic>().entries)
            e.key: ?FileLink.tryParse(e.value),
        },
        docker: {
          for (final e in (j['docker'] as Map? ?? const {}).cast<String, dynamic>().entries)
            e.key: ?DockerSummary.tryParse(e.value),
        },
      );
    } on Object {
      return const MaintenanceRecords();
    }
  }

  final Map<String, SystemReport> reports;
  final Map<String, CheckFailure> failures;

  /// Newest first.
  final List<UpdateJob> jobs;

  /// Target key → id of the SSH host that is this system.
  final Map<String, String> links;

  /// Target key → id of the SSH host the user looks at its files with. Kept
  /// apart from [links]: this account needs no root rights and may not have
  /// proved to be the system, so maintenance never uses it.
  final Map<String, FileLink> fileLinks;

  /// Numbers about Docker, for systems that were asked about it.
  final Map<String, DockerSummary> docker;

  /// Finished jobs kept per server. Open jobs are never dropped.
  static const historyLimit = 60;

  UpdateJob? openJobOf(String key) => jobs.where((j) => j.targetKey == key && j.isOpen).firstOrNull;
  UpdateJob? job(String id) => jobs.where((j) => j.id == id).firstOrNull;
  Iterable<UpdateJob> jobsOf(String key) => jobs.where((j) => j.targetKey == key);

  MaintenanceRecords copyWith({
    Map<String, SystemReport>? reports,
    Map<String, CheckFailure>? failures,
    List<UpdateJob>? jobs,
    Map<String, String>? links,
    Map<String, FileLink>? fileLinks,
    Map<String, DockerSummary>? docker,
  }) => MaintenanceRecords(
    reports: reports ?? this.reports,
    failures: failures ?? this.failures,
    jobs: jobs ?? this.jobs,
    links: links ?? this.links,
    fileLinks: fileLinks ?? this.fileLinks,
    docker: docker ?? this.docker,
  );

  MaintenanceRecords putJob(UpdateJob job) {
    final rest = jobs.where((j) => j.id != job.id);
    final all = [job, ...rest]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    var finished = 0;
    return copyWith(
      jobs: [
        for (final j in all)
          if (j.isOpen || ++finished <= historyLimit) j,
      ],
    );
  }

  String encode() => jsonEncode({
    'v': 1,
    'reports': {for (final e in reports.entries) e.key: e.value.toJson()},
    'failures': {for (final e in failures.entries) e.key: e.value.toJson()},
    'jobs': [for (final j in jobs) j.toJson()],
    'links': links,
    if (fileLinks.isNotEmpty) 'files': {for (final e in fileLinks.entries) e.key: e.value.toJson()},
    if (docker.isNotEmpty) 'docker': {for (final e in docker.entries) e.key: e.value.toJson()},
  });
}

/// Persists [MaintenanceRecords], one entry per server. Systems outside
/// Proxmox (`ssh/…`) belong to no server and have their own entry.
final class MaintenanceStore {
  const MaintenanceStore(this._kv);
  final KeyValueStore _kv;

  static const sshScope = 'ssh';
  static String storageKey(String scope) => 'maintenance.$scope';

  MaintenanceRecords load(String scope) => MaintenanceRecords.decode(_kv.getString(storageKey(scope)));

  Future<void> save(String scope, MaintenanceRecords records) => _kv.setString(storageKey(scope), records.encode());

  Future<void> delete(String scope) => _kv.remove(storageKey(scope));
}
