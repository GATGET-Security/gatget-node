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

/// Effective privileges on one ACL path (`GET /access/permissions?path=…`).
final class PermissionSet {
  const PermissionSet(this.privileges);

  /// Grants everything. Used by the demo and as a fallback when the server
  /// is too old to report permissions (the server still enforces them).
  static const all = PermissionSet(null);

  factory PermissionSet.fromJson(String path, JsonMap j) {
    final entry = asMap(j[path]);
    return PermissionSet({for (final e in entry.entries) e.key});
  }

  /// `null` means "unknown, assume allowed".
  final Set<String>? privileges;

  bool has(String privilege) => privileges == null || privileges!.contains(privilege);
  bool hasAll(Iterable<String> required) => required.every(has);
  bool hasAny(Iterable<String> options) => options.any(has);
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
