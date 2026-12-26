import 'dart:convert';

import '../../core/files/files.dart';
import '../../core/sync/sync.dart';

/// One of the two folders: where it is, and its path there.
final class SyncPlace {
  const SyncPlace(this.hostId, this.path);
  final String hostId;
  final String path;

  Map<String, Object?> toJson() => {'host': hostId, 'path': path};
  static SyncPlace? tryParse(Object? j) => switch (j) {
    {'host': final String host, 'path': final String path} when path.startsWith('/') => SyncPlace(host, path),
    _ => null,
  };

  @override
  bool operator ==(Object other) => other is SyncPlace && other.hostId == hostId && other.path == path;
  @override
  int get hashCode => Object.hash(hostId, path);
}

/// When it happens by itself. Only what the user switched on.
final class SyncSchedule {
  const SyncSchedule({this.every, this.unmetered = true, this.charging = false});

  /// `null` for never. Android allows no less than a quarter of an hour.
  final Duration? every;

  /// Not over mobile data.
  final bool unmetered;
  final bool charging;

  static const choices = [
    Duration(minutes: 15),
    Duration(hours: 1),
    Duration(hours: 6),
    Duration(hours: 12),
    Duration(days: 1),
    Duration(days: 7),
  ];

  SyncSchedule copyWith({Duration? every, bool never = false, bool? unmetered, bool? charging}) => SyncSchedule(
    every: never ? null : every ?? this.every,
    unmetered: unmetered ?? this.unmetered,
    charging: charging ?? this.charging,
  );

  Map<String, Object?> toJson() => {
    'minutes': ?every?.inMinutes,
    'unmetered': unmetered,
    if (charging) 'charging': true,
  };
  factory SyncSchedule.fromJson(Map<String, Object?> j) {
    final minutes = j['minutes'];
    return SyncSchedule(
      every: minutes is int && minutes >= 15 ? Duration(minutes: minutes) : null,
      unmetered: j['unmetered'] != false,
      charging: j['charging'] == true,
    );
  }
}

/// Two folders the user wants to keep the same. Without secrets.
final class SyncPair {
  const SyncPair({
    required this.id,
    required this.name,
    required this.left,
    required this.right,
    this.rules = const SyncRules(),
    this.schedule = const SyncSchedule(),
  });

  final String id;
  final String name;
  final SyncPlace left;
  final SyncPlace right;
  final SyncRules rules;
  final SyncSchedule schedule;

  /// With other folders, what was remembered about the old ones is wrong.
  bool sameFolders(SyncPair other) => left == other.left && right == other.right;

  bool uses(String hostId) => left.hostId == hostId || right.hostId == hostId;

  SyncPair copyWith({String? name, SyncPlace? left, SyncPlace? right, SyncRules? rules, SyncSchedule? schedule}) =>
      SyncPair(
        id: id,
        name: name ?? this.name,
        left: left ?? this.left,
        right: right ?? this.right,
        rules: rules ?? this.rules,
        schedule: schedule ?? this.schedule,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'left': left.toJson(),
    'right': right.toJson(),
    'rules': rules.toJson(),
    'schedule': schedule.toJson(),
  };

  static SyncPair? tryParse(Object? j) {
    if (j case {'id': final String id, 'name': final String name} when RegExp(r'^[a-z0-9-]+$').hasMatch(id)) {
      final left = SyncPlace.tryParse(j['left']), right = SyncPlace.tryParse(j['right']);
      if (left == null || right == null) return null;
      return SyncPair(
        id: id,
        name: name,
        left: left,
        right: right,
        rules: SyncRules.fromJson((j['rules'] as Map? ?? const {}).cast()),
        schedule: SyncSchedule.fromJson((j['schedule'] as Map? ?? const {}).cast()),
      );
    }
    return null;
  }

  static List<SyncPair> decodeList(String? raw) {
    try {
      return [for (final j in jsonDecode(raw ?? '[]') as List) ?tryParse(j)];
    } on Object {
      return const [];
    }
  }

  static String encodeList(List<SyncPair> pairs) => jsonEncode([for (final p in pairs) p.toJson()]);
}

/// Why a run ended before everything was compared or done.
enum SyncStop {
  /// Not reachable right now; quite usual away from home.
  offline,
  signIn,

  /// A host key or certificate is not the one the user confirmed.
  trust,

  /// One of the connections was deleted, or belongs to another server.
  noHost,

  /// A folder is not there any more.
  gone,

  /// The connection broke. The next run goes on.
  lost,
  noSpace,
  permission,
  tooMany,
  cancelled,

  /// Something the user should look at first. See [SyncRun.alarms].
  alarm,
  other;

  static SyncStop? of(FileFailure? f) => switch (f) {
    null => null,
    FileFailure.lost => lost,
    FileFailure.cancelled => cancelled,
    FileFailure.noSpace || FileFailure.deviceFull => noSpace,
    FileFailure.permission || FileFailure.readOnly || FileFailure.protected => permission,
    FileFailure.tooMany => tooMany,
    FileFailure.notFound => gone,
    _ => other,
  };
}

/// One line of the history.
final class SyncRun {
  const SyncRun({
    required this.at,
    this.took = Duration.zero,
    this.scheduled = false,
    this.stop,
    this.alarms = const {},
    this.report,
  });

  final DateTime at;
  final Duration took;
  final bool scheduled;
  final SyncStop? stop;
  final Set<SyncAlarm> alarms;

  /// What was done; `null` if it did not come to that.
  final SyncReport? report;

  bool get isGood => stop == null && (report?.isComplete ?? false);

  /// Nothing worth keeping two of.
  bool isLike(SyncRun other) =>
      scheduled &&
      other.scheduled &&
      stop == other.stop &&
      (report?.didNothing ?? true) &&
      (other.report?.didNothing ?? true) &&
      (report?.open ?? 0) == (other.report?.open ?? 0) &&
      (report?.trouble.length ?? 0) == (other.report?.trouble.length ?? 0);

  Map<String, Object?> toJson() => {
    'at': at.toUtc().toIso8601String(),
    'ms': took.inMilliseconds,
    if (scheduled) 'scheduled': true,
    'stop': ?stop?.name,
    if (alarms.isNotEmpty) 'alarms': [for (final a in alarms) a.name],
    'report': ?report?.toJson(),
  };

  static SyncRun? tryParse(Object? j) {
    if (j is! Map) return null;
    final at = DateTime.tryParse('${j['at']}');
    if (at == null) return null;
    return SyncRun(
      at: at,
      took: Duration(milliseconds: j['ms'] as int? ?? 0),
      scheduled: j['scheduled'] == true,
      stop: SyncStop.values.asNameMap()[j['stop']],
      alarms: {for (final a in j['alarms'] as List? ?? const []) ?SyncAlarm.values.asNameMap()[a]},
      report: j['report'] is Map ? SyncReport.fromJson((j['report'] as Map).cast()) : null,
    );
  }
}
