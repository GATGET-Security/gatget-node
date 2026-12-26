import '../json.dart';
import 'backup.dart';

/// `/nodes/{node}/storage` entry.
final class NodeStorage {
  const NodeStorage({
    required this.storage,
    required this.type,
    required this.content,
    this.total = 0,
    this.used = 0,
    this.available = 0,
    this.active = true,
    this.enabled = true,
    this.shared = false,
  });

  factory NodeStorage.fromJson(JsonMap j) => NodeStorage(
    storage: asString(j['storage']) ?? '',
    type: asString(j['type']) ?? '',
    content: (asString(j['content']) ?? '').split(',').where((c) => c.isNotEmpty).toList(growable: false),
    total: asInt(j['total']) ?? 0,
    used: asInt(j['used']) ?? 0,
    available: asInt(j['avail']) ?? 0,
    active: asBool(j['active'], fallback: true),
    enabled: asBool(j['enabled'], fallback: true),
    shared: asBool(j['shared']),
  );

  final String storage;

  /// Plugin type: `dir`, `zfspool`, `lvmthin`, `nfs`, `cifs`, `pbs`, …
  final String type;
  final List<String> content;
  final int total;
  final int used;
  final int available;
  final bool active;
  final bool enabled;
  final bool shared;

  bool get holdsBackups => content.contains('backup');
  double get fraction => total > 0 ? (used / total).clamp(0, 1) : 0;
}

enum DiskKind { nvme, ssd, hdd, unknown }

enum HealthLevel { good, warning, critical, unknown }

/// `/nodes/{node}/disks/list` entry.
final class PhysicalDisk {
  const PhysicalDisk({
    required this.devPath,
    this.model,
    this.serial,
    this.size = 0,
    this.kind = DiskKind.unknown,
    this.health,
    this.lifeRemaining,
    this.usedBy,
    this.temperature,
  });

  factory PhysicalDisk.fromJson(JsonMap j) {
    final dev = asString(j['devpath']) ?? '';
    final type = asString(j['type'])?.toLowerCase();
    final kind = dev.contains('nvme') || type == 'nvme'
        ? DiskKind.nvme
        : switch (type) {
            'ssd' => DiskKind.ssd,
            'hdd' => DiskKind.hdd,
            _ => DiskKind.unknown,
          };
    return PhysicalDisk(
      devPath: dev,
      model: asString(j['model']),
      serial: asString(j['serial']),
      size: asInt(j['size']) ?? 0,
      kind: kind,
      health: asString(j['health']),
      lifeRemaining: parseLifeRemaining(j['wearout']),
      usedBy: asString(j['used']),
    );
  }

  final String devPath;
  final String? model;
  final String? serial;
  final int size;
  final DiskKind kind;

  /// SMART health as reported: `PASSED`, `OK`, `FAILED`, `UNKNOWN`.
  final String? health;

  /// Percentage of rated life *remaining* (100 = new), as Proxmox reports it
  /// in the `wearout` field. `null` when unknown (HDDs, `N/A`, odd values).
  /// Negative values mean the drive is past its rated endurance.
  final int? lifeRemaining;

  /// Percentage of rated life used (0 = new), as the Proxmox web UI shows it
  /// in the "Wearout" column (`100 - wearout`).
  int? get lifeUsed => lifeRemaining == null ? null : 100 - lifeRemaining!;
  final String? usedBy;

  /// °C from SMART data, if it could be read.
  final double? temperature;

  PhysicalDisk withTemperature(double? t) => PhysicalDisk(
    devPath: devPath,
    model: model,
    serial: serial,
    size: size,
    kind: kind,
    health: health,
    lifeRemaining: lifeRemaining,
    usedBy: usedBy,
    temperature: t,
  );

  HealthLevel get healthLevel {
    final h = health?.toUpperCase();
    if (h == 'FAILED') return HealthLevel.critical;
    final used = lifeUsed;
    if (used != null && used >= wearCriticalPercent) return HealthLevel.critical;
    if (used != null && used >= wearWarningPercent) return HealthLevel.warning;
    if (temperature != null && temperature! >= 70) return HealthLevel.warning;
    if (h == 'PASSED' || h == 'OK') return HealthLevel.good;
    return HealthLevel.unknown;
  }
}

/// Life used (percent) from which a drive is shown as a warning or critical.
const wearWarningPercent = 80;
const wearCriticalPercent = 90;

/// Normalizes the `wearout` field of `/nodes/{node}/disks/list`.
///
/// Proxmox fills it with the *remaining* life: for NVMe `100 - Percentage
/// Used`, for SATA the normalized value of attributes such as
/// `Wear_Leveling_Count` or `Media_Wearout_Indicator` (100 = new). The web UI
/// renders `100 - wearout`. Disks without data report the string `N/A`.
/// Values above 100 are vendor quirks and treated as unknown, so they never
/// raise a false alarm. Values below 0 (NVMe drives beyond their rated
/// endurance) are kept.
int? parseLifeRemaining(Object? raw) {
  if (raw is String && raw.trim().toUpperCase() == 'N/A') return null;
  final v = asDouble(raw);
  if (v == null || v.isNaN || v > 100) return null;
  return v.round();
}

/// One SMART value of a drive.
final class SmartAttribute {
  const SmartAttribute({
    required this.id,
    required this.name,
    this.value,
    this.worst,
    this.threshold,
    this.raw,
    this.failing = false,
  });

  factory SmartAttribute.fromJson(JsonMap j) {
    final fail = asString(j['fail'])?.trim() ?? '-';
    return SmartAttribute(
      id: asInt(j['id']),
      name: (asString(j['name']) ?? '').replaceAll('_', ' ').trim(),
      value: asInt(j['value']),
      worst: asInt(j['worst']),
      threshold: asInt(j['threshold']),
      raw: asString(j['raw'])?.trim(),
      // `-` for fine, otherwise when it went below the limit.
      failing: fail.isNotEmpty && fail != '-',
    );
  }

  final int? id;
  final String name;

  /// Normalized by the drive, usually 100 or 200 when new. Smaller is worse.
  final int? value;
  final int? worst;
  final int? threshold;
  final String? raw;
  final bool failing;
}

/// `/nodes/{node}/disks/smart`: a table for ATA drives, plain lines for NVMe
/// and SAS.
final class DiskSmart {
  const DiskSmart({this.health, this.attributes = const [], this.lines = const []});

  factory DiskSmart.fromJson(JsonMap j) => DiskSmart(
    health: asString(j['health']),
    attributes: [
      for (final a in asMapList(j['attributes']))
        if ((asString(a['name']) ?? '').trim().isNotEmpty) SmartAttribute.fromJson(a),
    ],
    lines: _smartLines(asString(j['text']) ?? ''),
  );

  final String? health;
  final List<SmartAttribute> attributes;

  /// Names and values as `smartctl` prints them.
  final List<(String, String)> lines;

  bool get isEmpty => attributes.isEmpty && lines.isEmpty;
}

/// Lines like `Available Spare:   100%`. Headings and explanations are left out.
List<(String, String)> _smartLines(String text) {
  final line = RegExp(r'^\s*([A-Za-z][^:]{1,60}):\s+(\S.*?)\s*$');
  return [
    for (final raw in text.split('\n').take(200))
      if (line.firstMatch(raw) case final m?) (m.group(1)!, m.group(2)!),
  ];
}

/// Extracts the drive temperature from `/nodes/{node}/disks/smart` output.
///
/// NVMe/`text` reports contain a line like `Temperature: 36 Celsius`; ATA
/// reports carry attribute 194 (`Temperature_Celsius`) or 190.
double? parseSmartTemperature(JsonMap smart) {
  for (final a in asMapList(smart['attributes'])) {
    final id = asInt(a['id']);
    final name = asString(a['name'])?.toLowerCase() ?? '';
    if (id == 194 || id == 190 || name.contains('temperature')) {
      final raw = asString(a['raw']) ?? '';
      final m = RegExp(r'^\s*(\d+(?:\.\d+)?)').firstMatch(raw);
      if (m != null) return double.parse(m.group(1)!);
    }
  }
  final text = asString(smart['text']);
  if (text != null) {
    final m = RegExp(
      r'^Temperature:\s+(\d+(?:\.\d+)?)\s*Celsius',
      multiLine: true,
      caseSensitive: false,
    ).firstMatch(text);
    if (m != null) return double.parse(m.group(1)!);
  }
  return null;
}

/// `/nodes/{node}/disks/zfs` entry.
final class ZfsPool {
  const ZfsPool({
    required this.name,
    required this.size,
    required this.alloc,
    required this.free,
    required this.health,
    this.fragmentation,
    this.dedup,
  });

  factory ZfsPool.fromJson(JsonMap j) => ZfsPool(
    name: asString(j['name']) ?? '',
    size: asInt(j['size']) ?? 0,
    alloc: asInt(j['alloc']) ?? 0,
    free: asInt(j['free']) ?? 0,
    health: asString(j['health']) ?? 'UNKNOWN',
    fragmentation: asInt(j['frag']),
    dedup: asDouble(j['dedup']),
  );

  final String name;
  final int size;
  final int alloc;
  final int free;

  /// `ONLINE`, `DEGRADED`, `FAULTED`, …
  final String health;
  final int? fragmentation;
  final double? dedup;

  double get fraction => size > 0 ? (alloc / size).clamp(0, 1) : 0;

  HealthLevel get healthLevel => switch (health.toUpperCase()) {
    'ONLINE' => HealthLevel.good,
    'DEGRADED' => HealthLevel.warning,
    'FAULTED' || 'UNAVAIL' || 'REMOVED' || 'OFFLINE' => HealthLevel.critical,
    _ => HealthLevel.unknown,
  };
}

/// `/nodes/{node}/storage/{storage}/content?content=backup` entry: an
/// archive that exists. Whether it is restorable is only known for archives
/// Proxmox Backup Server verified ([verify]).
final class BackupEntry {
  const BackupEntry({
    required this.volid,
    required this.storage,
    required this.created,
    this.vmid,
    this.size = 0,
    this.format,
    this.notes,
    this.protected = false,
    this.verify = VerifyState.notSupported,
    this.encrypted = false,
    this.node,
  });

  /// [storageType] decides what a missing verification means: "not
  /// verified" on PBS, "not supported" everywhere else.
  factory BackupEntry.fromJson(String storage, JsonMap j, {String? storageType, String? node}) {
    final state = asString(asMap(j['verification'])['state']);
    final pbs = storageType == 'pbs';
    return BackupEntry(
      volid: asString(j['volid']) ?? '',
      storage: storage,
      created: asEpoch(j['ctime']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      vmid: asInt(j['vmid']),
      size: asInt(j['size']) ?? 0,
      format: asString(j['format']),
      notes: asString(j['notes']),
      protected: asBool(j['protected']),
      verify: switch (state) {
        'ok' => VerifyState.ok,
        'failed' => VerifyState.failed,
        _ when pbs => VerifyState.none,
        _ => VerifyState.notSupported,
      },
      encrypted: (asString(j['encrypted']) ?? '').isNotEmpty,
      node: node,
    );
  }

  final String volid;
  final String storage;
  final DateTime created;
  final int? vmid;
  final int size;
  final String? format;
  final String? notes;
  final bool protected;
  final VerifyState verify;
  final bool encrypted;

  /// Node the archive was listed on (shared storages: any node that sees it).
  final String? node;

  /// Confirmed verified (PBS only); `false` for a failed verification;
  /// `null` when unknown or not supported.
  bool? get verified => switch (verify) {
    VerifyState.ok => true,
    VerifyState.failed => false,
    _ => null,
  };

  BackupEntry copyWith({bool? protected, VerifyState? verify, String? node}) => BackupEntry(
    volid: volid,
    storage: storage,
    created: created,
    vmid: vmid,
    size: size,
    format: format,
    notes: notes,
    protected: protected ?? this.protected,
    verify: verify ?? this.verify,
    encrypted: encrypted,
    node: node ?? this.node,
  );
}

/// `/cluster/backup` job.
final class BackupJob {
  const BackupJob({
    required this.id,
    this.schedule,
    this.storage,
    this.enabled = true,
    this.all = false,
    this.vmids = const [],
    this.exclude = const [],
    this.pool,
    this.node,
    this.nextRun,
    this.mode,
    this.compress,
    this.retention,
    this.comment,
  });

  factory BackupJob.fromJson(JsonMap j) => BackupJob(
    id: asString(j['id']) ?? '',
    schedule: asString(j['schedule']) ?? _legacySchedule(j),
    storage: asString(j['storage']),
    enabled: asBool(j['enabled'], fallback: true),
    all: asBool(j['all']),
    vmids: _ids(j['vmid']),
    exclude: _ids(j['exclude']),
    pool: asString(j['pool']),
    node: asString(j['node']),
    nextRun: asEpoch(j['next-run']),
    mode: asString(j['mode']),
    compress: asString(j['compress']),
    retention: RetentionPolicy.tryParse(j['prune-backups']),
    comment: asString(j['comment']),
  );

  static List<int> _ids(Object? raw) =>
      (asString(raw) ?? '').split(',').map((s) => int.tryParse(s.trim())).whereType<int>().toList(growable: false);

  /// Jobs from before PVE 7 store `dow` and `starttime` instead.
  static String? _legacySchedule(JsonMap j) {
    final start = asString(j['starttime']);
    if (start == null) return null;
    final dow = asString(j['dow']);
    return dow == null || dow.isEmpty ? start : '$dow $start';
  }

  final String id;
  final String? schedule;
  final String? storage;
  final bool enabled;
  final bool all;
  final List<int> vmids;
  final List<int> exclude;
  final String? pool;

  /// Runs only on this node; `null` = every node.
  final String? node;
  final DateTime? nextRun;
  final String? mode;
  final String? compress;

  /// `null` = the target storage's retention applies.
  final RetentionPolicy? retention;
  final String? comment;

  BackupSelection get selection => pool != null && pool!.isNotEmpty
      ? BackupSelection.pool
      : all
      ? BackupSelection.all
      : BackupSelection.include;

  /// Whether the job includes [vmid] on [guestNode]: `true`, `false`, or
  /// `null` when only Proxmox can tell (pool members).
  bool? includes(int vmid, {String? guestNode}) {
    if (node != null && guestNode != null && node != guestNode) return false;
    return switch (selection) {
      BackupSelection.all => !exclude.contains(vmid),
      BackupSelection.include => vmids.contains(vmid),
      BackupSelection.pool => null,
    };
  }

  /// Like [includes], counting "unknown" as not covered.
  bool covers(int vmid) => includes(vmid) ?? false;

  BackupJob withEnabled(bool value) => BackupJob(
    id: id,
    schedule: schedule,
    storage: storage,
    enabled: value,
    all: all,
    vmids: vmids,
    exclude: exclude,
    pool: pool,
    node: node,
    nextRun: nextRun,
    mode: mode,
    compress: compress,
    retention: retention,
    comment: comment,
  );

  BackupJobSpec toSpec() => BackupJobSpec(
    schedule: schedule ?? '',
    storage: storage ?? '',
    enabled: enabled,
    selection: selection,
    vmids: vmids,
    exclude: exclude,
    pool: pool,
    node: node,
    mode: mode ?? 'snapshot',
    compress: compress ?? 'zstd',
    retention: retention,
    comment: comment,
  );
}

/// Everything the storage tab shows for one node. Backups are loaded
/// cluster-wide, once, by the backup overview.
final class StorageOverview {
  const StorageOverview({
    required this.node,
    this.storages = const [],
    this.zfsPools = const [],
    this.disks = const [],
  });

  final String node;
  final List<NodeStorage> storages;
  final List<ZfsPool> zfsPools;
  final List<PhysicalDisk> disks;
}
