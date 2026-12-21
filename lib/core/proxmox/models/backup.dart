import '../json.dart';

/// Retention rules (`prune-backups`), e.g. `keep-last=3,keep-daily=7`.
///
/// Proxmox applies them per guest and storage after a backup run (or on an
/// explicit prune). Protected archives never count and are never removed.
final class RetentionPolicy {
  const RetentionPolicy({
    this.keepAll = false,
    this.last,
    this.hourly,
    this.daily,
    this.weekly,
    this.monthly,
    this.yearly,
  });

  static const keys = ['keep-last', 'keep-hourly', 'keep-daily', 'keep-weekly', 'keep-monthly', 'keep-yearly'];

  /// Parses the property string; unknown parts are ignored. `null` for an
  /// empty or missing value (the storage's own setting applies then).
  static RetentionPolicy? tryParse(Object? raw) {
    // The API returns the property either as a string or, parsed, as an
    // object.
    final Map<String, String> p;
    if (raw is Map) {
      p = {for (final e in raw.entries) '${e.key}': '${e.value is bool ? (e.value == true ? 1 : 0) : e.value}'};
    } else {
      final text = asString(raw)?.trim() ?? '';
      if (text.isEmpty) return null;
      p = parsePropertyString(text);
    }
    int? n(String key) => int.tryParse(p[key] ?? '');
    final policy = RetentionPolicy(
      keepAll: p['keep-all'] == '1',
      last: n('keep-last'),
      hourly: n('keep-hourly'),
      daily: n('keep-daily'),
      weekly: n('keep-weekly'),
      monthly: n('keep-monthly'),
      yearly: n('keep-yearly'),
    );
    return policy.isEmpty && !policy.keepAll ? null : policy;
  }

  /// Keep every archive (no pruning).
  final bool keepAll;
  final int? last;
  final int? hourly;
  final int? daily;
  final int? weekly;
  final int? monthly;
  final int? yearly;

  List<int?> get counts => [last, hourly, daily, weekly, monthly, yearly];

  bool get isEmpty => counts.every((c) => c == null || c <= 0);

  /// The value for `prune-backups`.
  String format() {
    if (keepAll) return 'keep-all=1';
    return [
      for (var i = 0; i < keys.length; i++)
        if ((counts[i] ?? 0) > 0) '${keys[i]}=${counts[i]}',
    ].join(',');
  }

  RetentionPolicy copyWith({int? last, int? hourly, int? daily, int? weekly, int? monthly, int? yearly}) =>
      RetentionPolicy(
        last: last ?? this.last,
        hourly: hourly ?? this.hourly,
        daily: daily ?? this.daily,
        weekly: weekly ?? this.weekly,
        monthly: monthly ?? this.monthly,
        yearly: yearly ?? this.yearly,
      );

  @override
  bool operator ==(Object other) => other is RetentionPolicy && other.format() == format();

  @override
  int get hashCode => format().hashCode;
}

/// Which guests a backup job includes.
enum BackupSelection {
  /// Every guest (optionally on one node), minus `exclude`.
  all,

  /// The guests listed in `vmid`.
  include,

  /// The members of a resource pool (resolved by Proxmox at run time).
  pool,
}

/// Fields a backup job (`/cluster/backup/{id}`) stores that are not
/// `vzdump` options. Everything else in a job is passed on unchanged when
/// the job is started by hand.
const backupJobOnlyKeys = {
  'id',
  'type',
  'schedule',
  'enabled',
  'comment',
  'next-run',
  'repeat-missed',
  'starttime',
  'dow',
  'node',
  'digest',
};

/// The `vzdump` parameters equivalent to running the job [raw] (as returned
/// by `GET /cluster/backup/{id}`) once, now. Proxmox has no "run job"
/// endpoint; the web UI does the same.
Map<String, String> vzdumpParamsFromJob(JsonMap raw) => {
  for (final e in raw.entries)
    if (!backupJobOnlyKeys.contains(e.key) && e.value != null) e.key: _paramValue(e.value),
};

/// Booleans as `1`/`0`; objects (parsed property strings such as
/// `prune-backups` or `performance`) back into `key=value,…`.
String _paramValue(Object? v) => switch (v) {
  final bool b => b ? '1' : '0',
  final Map<dynamic, dynamic> m => [for (final e in m.entries) '${e.key}=${_paramValue(e.value)}'].join(','),
  final v => '$v',
};

/// A create or edit request for a backup job.
final class BackupJobSpec {
  const BackupJobSpec({
    required this.schedule,
    required this.storage,
    this.enabled = true,
    this.selection = BackupSelection.all,
    this.vmids = const [],
    this.exclude = const [],
    this.pool,
    this.node,
    this.mode = 'snapshot',
    this.compress = 'zstd',
    this.retention,
    this.comment,
  });

  final String schedule;
  final String storage;
  final bool enabled;
  final BackupSelection selection;
  final List<int> vmids;
  final List<int> exclude;
  final String? pool;

  /// Restricts the job to one node; `null` = all nodes.
  final String? node;
  final String mode;
  final String compress;

  /// `null` = use the storage's retention settings.
  final RetentionPolicy? retention;
  final String? comment;

  /// Parameters for `POST /cluster/backup` (with [id]) or `PUT
  /// /cluster/backup/{id}`. Fields that no longer apply are listed in
  /// [deletions] for an update.
  Map<String, String> toParams({String? id}) => {
    'id': ?id,
    'schedule': schedule.trim(),
    'storage': storage,
    'enabled': enabled ? '1' : '0',
    'mode': mode,
    'compress': compress,
    if (selection == BackupSelection.all) 'all': '1',
    if (selection == BackupSelection.all && exclude.isNotEmpty) 'exclude': exclude.join(','),
    if (selection == BackupSelection.include) 'vmid': vmids.join(','),
    if (selection == BackupSelection.pool && pool != null) 'pool': pool!,
    if (node != null && node!.isNotEmpty) 'node': node!,
    if (retention != null) 'prune-backups': retention!.format(),
    if (comment != null && comment!.trim().isNotEmpty) 'comment': comment!.trim(),
  };

  /// Keys to remove when updating an existing job to this spec.
  List<String> get deletions => [
    if (selection != BackupSelection.all) 'all',
    if (selection != BackupSelection.all || exclude.isEmpty) 'exclude',
    if (selection != BackupSelection.include) 'vmid',
    if (selection != BackupSelection.pool) 'pool',
    if (node == null || node!.isEmpty) 'node',
    if (retention == null) 'prune-backups',
    if (comment == null || comment!.trim().isEmpty) 'comment',
  ];

  bool get isValid =>
      schedule.trim().isNotEmpty &&
      storage.isNotEmpty &&
      switch (selection) {
        BackupSelection.all => true,
        BackupSelection.include => vmids.isNotEmpty,
        BackupSelection.pool => (pool ?? '').isNotEmpty,
      };
}

/// One archive in a prune simulation (`GET …/prunebackups`).
enum PruneMark {
  keep,
  remove,
  protected,

  /// Archives whose name does not follow the vzdump scheme: never touched.
  renamed,
  unknown;

  static PruneMark parse(String? s) => switch (s) {
    'keep' => keep,
    'remove' => remove,
    'protected' => protected,
    'renamed' => renamed,
    _ => unknown,
  };
}

final class PruneCandidate {
  const PruneCandidate({required this.volid, required this.created, required this.mark, this.vmid, this.type});

  factory PruneCandidate.fromJson(JsonMap j) => PruneCandidate(
    volid: asString(j['volid']) ?? '',
    created: asEpoch(j['ctime']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    mark: PruneMark.parse(asString(j['mark'])),
    vmid: asInt(j['vmid']),
    type: asString(j['type']),
  );

  final String volid;
  final DateTime created;
  final PruneMark mark;
  final int? vmid;
  final String? type;
}

/// A guest that no backup job includes (`/cluster/backup-info/not-backed-up`).
final class UncoveredGuest {
  const UncoveredGuest({required this.vmid, this.name, this.type});

  factory UncoveredGuest.fromJson(JsonMap j) =>
      UncoveredGuest(vmid: asInt(j['vmid']) ?? 0, name: asString(j['name']), type: asString(j['type']));

  final int vmid;
  final String? name;
  final String? type;
}

/// Verification of an archive. Only Proxmox Backup Server verifies archives;
/// on other storages the state is [notSupported], which is not the same as
/// "verified".
enum VerifyState {
  ok,
  failed,

  /// PBS archive that was not verified (yet).
  none,

  /// The storage type has no verification.
  notSupported,
}
