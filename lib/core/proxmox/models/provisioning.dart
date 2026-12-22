import '../json.dart';

/// `/nodes/{node}/network?type=any_bridge` entry.
final class NetworkBridge {
  const NetworkBridge({required this.iface, this.active = true, this.cidr, this.comments, this.vlanAware = false});

  factory NetworkBridge.fromJson(JsonMap j) => NetworkBridge(
    iface: asString(j['iface']) ?? '',
    active: asBool(j['active'], fallback: true),
    cidr: asString(j['cidr']),
    comments: asString(j['comments'])?.trim(),
    vlanAware: asBool(j['bridge_vlan_aware']),
  );

  final String iface;
  final bool active;
  final String? cidr;
  final String? comments;
  final bool vlanAware;
}

/// `/nodes/{node}/storage/{storage}/content` entry (ISO images, container
/// templates, …). Backups use the richer `BackupEntry`.
final class StorageContent {
  const StorageContent({required this.volid, required this.content, this.format, this.size = 0, this.created});

  factory StorageContent.fromJson(JsonMap j) => StorageContent(
    volid: asString(j['volid']) ?? '',
    content: asString(j['content']) ?? '',
    format: asString(j['format']),
    size: asInt(j['size']) ?? 0,
    created: asEpoch(j['ctime']),
  );

  /// `local:iso/debian-13.iso`.
  final String volid;

  /// `iso`, `vztmpl`, `images`, …
  final String content;
  final String? format;
  final int size;
  final DateTime? created;

  String get storage => volid.split(':').first;

  /// File name without storage and content folder.
  String get fileName {
    final colon = volid.indexOf(':');
    final rest = colon < 0 ? volid : volid.substring(colon + 1);
    final slash = rest.lastIndexOf('/');
    return slash < 0 ? rest : rest.substring(slash + 1);
  }
}

/// Entry of the appliance index (`GET /nodes/{node}/aplinfo`).
final class ApplianceTemplate {
  const ApplianceTemplate({
    required this.template,
    required this.headline,
    this.package,
    this.os,
    this.version,
    this.section,
    this.type,
    this.description,
    this.infoPage,
  });

  factory ApplianceTemplate.fromJson(JsonMap j) => ApplianceTemplate(
    template: asString(j['template']) ?? '',
    headline: asString(j['headline']) ?? asString(j['package']) ?? '',
    package: asString(j['package']),
    os: asString(j['os']),
    version: asString(j['version']),
    section: asString(j['section']),
    type: asString(j['type']),
    description: asString(j['description']),
    infoPage: asString(j['infopage']),
  );

  /// File name, e.g. `debian-13-standard_13.1-2_amd64.tar.zst`.
  final String template;
  final String headline;
  final String? package;
  final String? os;
  final String? version;

  /// `system`, `turnkeylinux`, `mail`, …
  final String? section;

  /// `lxc` or `openvz`.
  final String? type;
  final String? description;
  final String? infoPage;

  bool get isSystem => section == 'system';

  /// `amd64`, `arm64`, …; `null` when the file name does not say.
  String? get architecture => RegExp(r'_(amd64|arm64|i386|armhf|riscv64)\.tar').firstMatch(template)?[1];

  /// Whether a node of [machine] (`uname -m`) can run it. Since Proxmox VE 9
  /// the index lists templates of all architectures; one of another kind
  /// only fails when the container starts. Unknown counts as yes.
  bool runsOn(String? machine) => switch ((machine, architecture)) {
    ('x86_64', final a?) => a == 'amd64' || a == 'i386',
    ('aarch64', final a?) => a == 'arm64' || a == 'armhf',
    _ => true,
  };
}

/// A downloaded template the index offers in a newer version.
final class TemplateUpdate {
  const TemplateUpdate({required this.installed, required this.available, required this.storage});

  /// File name on the storage.
  final String installed;
  final ApplianceTemplate available;
  final String storage;
}

/// Compares downloaded templates with the index of the node: same system
/// and architecture, higher version. Files that do not follow the naming
/// scheme are ignored.
List<TemplateUpdate> templateUpdates(Iterable<StorageContent> downloaded, Iterable<ApplianceTemplate> index) {
  ({String key, List<int> version})? parse(String file) {
    final m = RegExp(r'^(.+)_([^_]+)_([a-z0-9]+)\.tar\.\w+$').firstMatch(file);
    if (m == null) return null;
    return (key: '${m[1]}_${m[3]}', version: [for (final n in RegExp(r'\d+').allMatches(m[2]!)) int.parse(n[0]!)]);
  }

  int compare(List<int> a, List<int> b) {
    for (var i = 0; i < a.length && i < b.length; i++) {
      if (a[i] != b[i]) return a[i].compareTo(b[i]);
    }
    return a.length.compareTo(b.length);
  }

  // Newest downloaded version per system; older copies next to it are fine.
  final newest = <String, (List<int>, StorageContent)>{};
  for (final c in downloaded) {
    final p = parse(c.fileName);
    if (p == null) continue;
    final current = newest[p.key];
    if (current == null || compare(p.version, current.$1) > 0) newest[p.key] = (p.version, c);
  }
  final result = <String, (List<int>, TemplateUpdate)>{};
  for (final t in index) {
    final p = parse(t.template);
    final own = p == null ? null : newest[p.key];
    if (own == null || compare(p!.version, own.$1) <= 0) continue;
    final best = result[p.key];
    if (best != null && compare(p.version, best.$1) <= 0) continue;
    result[p.key] = (p.version, TemplateUpdate(installed: own.$2.fileName, available: t, storage: own.$2.storage));
  }
  return [for (final r in result.values) r.$2]..sort((a, b) => a.installed.compareTo(b.installed));
}

/// `GET …/{vmid}/snapshot` entry.
final class GuestSnapshot {
  const GuestSnapshot({required this.name, this.description, this.time, this.parent, this.includesRam = false});

  factory GuestSnapshot.fromJson(JsonMap j) => GuestSnapshot(
    name: asString(j['name']) ?? '',
    description: asString(j['description'])?.trim(),
    time: asEpoch(j['snaptime']),
    parent: asString(j['parent']),
    includesRam: asBool(j['vmstate']),
  );

  final String name;
  final String? description;
  final DateTime? time;
  final String? parent;

  /// VM snapshot that includes the RAM state.
  final bool includesRam;

  /// PVE lists the live state as a pseudo snapshot called `current`.
  bool get isCurrent => name == 'current';
}

/// Whether a privilege is known to be granted, known to be missing, or
/// could not be determined (old server, failed query). Unknown is never
/// shown as granted; the server enforces permissions in any case.
enum Access {
  granted,
  denied,
  unknown;

  /// Combines several privileges: one denied → denied, else one unknown →
  /// unknown, else granted.
  static Access all(Iterable<Access> parts) {
    var result = Access.granted;
    for (final a in parts) {
      if (a == Access.denied) return Access.denied;
      if (a == Access.unknown) result = Access.unknown;
    }
    return result;
  }
}

enum _PermissionKind { known, everything, unknown }

/// Effective privileges on one ACL path (`GET /access/permissions?path=…`).
final class PermissionSet {
  const PermissionSet(Set<String> this.privileges) : _kind = _PermissionKind.known;
  const PermissionSet._(this._kind) : privileges = null;

  /// Grants everything: the simulated demo server.
  static const all = PermissionSet._(_PermissionKind.everything);

  /// The privileges could not be determined (server too old, query
  /// failed). Actions stay possible – the server decides – but the UI must
  /// not present them as confirmed.
  static const unknown = PermissionSet._(_PermissionKind.unknown);

  factory PermissionSet.fromJson(String path, JsonMap j) {
    final entry = asMap(j[path]);
    return PermissionSet({for (final e in entry.entries) e.key});
  }

  final _PermissionKind _kind;

  /// The reported privileges; `null` for [all] and [unknown].
  final Set<String>? privileges;

  bool get isKnown => _kind != _PermissionKind.unknown;

  Access access(String privilege) => switch (_kind) {
    _PermissionKind.everything => Access.granted,
    _PermissionKind.unknown => Access.unknown,
    _PermissionKind.known => privileges!.contains(privilege) ? Access.granted : Access.denied,
  };

  Access accessAll(Iterable<String> required) => Access.all(required.map(access));

  /// Whether an attempt makes sense: granted or unknown, not denied.
  bool has(String privilege) => access(privilege) != Access.denied;
  bool hasAll(Iterable<String> required) => required.every(has);
  bool hasAny(Iterable<String> options) => options.any(has);

  /// Confirmed granted (not merely unknown).
  bool grants(String privilege) => access(privilege) == Access.granted;
}

/// Privilege names used by the app (see `pveum role list`).
abstract final class Privilege {
  static const vmAllocate = 'VM.Allocate';
  static const vmClone = 'VM.Clone';
  static const vmConfigCpu = 'VM.Config.CPU';
  static const vmConfigMemory = 'VM.Config.Memory';
  static const vmConfigDisk = 'VM.Config.Disk';
  static const vmConfigNetwork = 'VM.Config.Network';
  static const vmConfigOptions = 'VM.Config.Options';
  static const vmSnapshot = 'VM.Snapshot';
  static const vmSnapshotRollback = 'VM.Snapshot.Rollback';
  static const vmBackup = 'VM.Backup';
  static const vmPowerMgmt = 'VM.PowerMgmt';
  static const vmConsole = 'VM.Console';
  static const datastoreAllocateSpace = 'Datastore.AllocateSpace';
  static const datastoreAllocateTemplate = 'Datastore.AllocateTemplate';
  static const datastoreAudit = 'Datastore.Audit';
  static const datastoreAllocate = 'Datastore.Allocate';
  static const sysPowerMgmt = 'Sys.PowerMgmt';
  static const sysModify = 'Sys.Modify';
  static const sysAudit = 'Sys.Audit';
  static const sysConsole = 'Sys.Console';
  static const sysAccessNetwork = 'Sys.AccessNetwork';
}

/// Pending configuration of a guest (`GET …/{vmid}/pending`).
///
/// A key is pending when it has a new value that is applied on the next
/// restart, or is marked for deletion.
List<String> parsePendingKeys(List<JsonMap> items) => [
  for (final j in items)
    if (j.containsKey('pending') || asBool(j['delete'])) asString(j['key']) ?? '',
]..removeWhere((k) => k.isEmpty || k == 'digest');
