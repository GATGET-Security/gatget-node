import '../json.dart';
import 'resources.dart';

/// Why an input was rejected. The UI maps each value to a localized message.
enum InputProblem {
  required,
  tooLong,
  outOfRange,
  invalidHostname,
  invalidIp,
  invalidCidr,
  invalidSshKey,
  passwordTooShort,
  passwordMismatch,
  httpsOnly,
  invalidUrl,
  invalidFileName,
  invalidChecksum,
  invalidSnapshotName,
  newlineNotAllowed,
  vmidTaken,
  invalidUserName,
}

/// Smallest and largest VMID Proxmox accepts.
const minVmid = 100;
const maxVmid = 999999999;

/// Minimum root password length. PVE itself accepts 5; we ask for more.
const minPasswordLength = 8;

final _label = RegExp(r'^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$');

/// DNS name as accepted by PVE (`pve-dns-name`): dot-separated labels of
/// letters, digits and inner hyphens, at most 253 characters.
InputProblem? validateHostname(String value) {
  final v = value.trim();
  if (v.isEmpty) return InputProblem.required;
  if (v.length > 253) return InputProblem.tooLong;
  for (final part in v.split('.')) {
    if (!_label.hasMatch(part)) return InputProblem.invalidHostname;
  }
  return null;
}

InputProblem? validateVmid(String value) {
  final v = value.trim();
  if (v.isEmpty) return InputProblem.required;
  final id = int.tryParse(v);
  if (id == null || id < minVmid || id > maxVmid) return InputProblem.outOfRange;
  return null;
}

InputProblem? validateIntRange(String value, int min, int max) {
  final v = value.trim();
  if (v.isEmpty) return InputProblem.required;
  final n = int.tryParse(v);
  if (n == null || n < min || n > max) return InputProblem.outOfRange;
  return null;
}

bool _isIpv4(String v) {
  final parts = v.split('.');
  if (parts.length != 4) return false;
  for (final p in parts) {
    if (p.isEmpty || p.length > 3 || !RegExp(r'^\d+$').hasMatch(p)) return false;
    if (int.parse(p) > 255) return false;
  }
  return true;
}

bool _isIpv6(String v) {
  if (!v.contains(':')) return false;
  try {
    Uri.parseIPv6Address(v);
    return true;
  } on FormatException {
    return false;
  }
}

/// Plain address without prefix. Empty is allowed (optional gateway).
InputProblem? validateIp(String value, {bool v6 = false, bool optional = true}) {
  final v = value.trim();
  if (v.isEmpty) return optional ? null : InputProblem.required;
  return (v6 ? _isIpv6(v) : _isIpv4(v)) ? null : InputProblem.invalidIp;
}

/// Address with prefix length, e.g. `192.168.1.20/24` or `fd00::20/64`.
InputProblem? validateCidr(String value, {bool v6 = false}) {
  final v = value.trim();
  if (v.isEmpty) return InputProblem.required;
  final slash = v.indexOf('/');
  if (slash < 0) return InputProblem.invalidCidr;
  final ip = v.substring(0, slash);
  final prefix = int.tryParse(v.substring(slash + 1));
  final maxPrefix = v6 ? 128 : 32;
  if (prefix == null || prefix < 1 || prefix > maxPrefix) return InputProblem.invalidCidr;
  return (v6 ? _isIpv6(ip) : _isIpv4(ip)) ? null : InputProblem.invalidCidr;
}

final _sshKeyLine = RegExp(
  r'^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp(256|384|521)|sk-ssh-ed25519@openssh\.com|sk-ecdsa-sha2-nistp256@openssh\.com)'
  r'\s+[A-Za-z0-9+/]+={0,3}(\s+.*)?$',
);

/// One or more OpenSSH public keys, one per line. Empty is allowed.
InputProblem? validateSshPublicKeys(String value) {
  for (final line in value.split('\n')) {
    final l = line.trim();
    if (l.isEmpty || l.startsWith('#')) continue;
    if (!_sshKeyLine.hasMatch(l)) return InputProblem.invalidSshKey;
  }
  return null;
}

InputProblem? validatePassword(String value, {bool optional = false}) {
  if (value.isEmpty) return optional ? null : InputProblem.required;
  if (value.length < minPasswordLength) return InputProblem.passwordTooShort;
  return null;
}

/// Snapshot names follow `pve-configid`: a letter, then letters, digits,
/// `-` or `_`, 2 to 40 characters in total.
InputProblem? validateSnapshotName(String value) {
  final v = value.trim();
  if (v.isEmpty) return InputProblem.required;
  if (v.length > 40) return InputProblem.tooLong;
  if (v == 'current' || !RegExp(r'^[a-zA-Z][a-zA-Z0-9_-]+$').hasMatch(v)) {
    return InputProblem.invalidSnapshotName;
  }
  return null;
}

/// Download sources must use HTTPS so the node can verify where the image
/// comes from. The server could fetch plain HTTP, the app refuses to ask it.
InputProblem? validateDownloadUrl(String value) {
  final v = value.trim();
  if (v.isEmpty) return InputProblem.required;
  final uri = Uri.tryParse(v);
  if (uri == null || !uri.hasScheme || uri.host.isEmpty) return InputProblem.invalidUrl;
  if (uri.scheme.toLowerCase() != 'https') return InputProblem.httpsOnly;
  return null;
}

enum DownloadContent {
  iso('iso', ['.iso', '.img']),
  vztmpl('vztmpl', ['.tar.gz', '.tar.xz', '.tar.zst', '.tgz']);

  const DownloadContent(this.apiName, this.extensions);
  final String apiName;
  final List<String> extensions;
}

InputProblem? validateDownloadFileName(String value, DownloadContent content) {
  final v = value.trim();
  if (v.isEmpty) return InputProblem.required;
  if (v.length > 255) return InputProblem.tooLong;
  if (v.contains('/') || v.contains('\\') || v.startsWith('.')) return InputProblem.invalidFileName;
  if (!content.extensions.any((e) => v.toLowerCase().endsWith(e))) return InputProblem.invalidFileName;
  return null;
}

enum ChecksumAlgorithm {
  sha256(64),
  sha512(128),
  sha1(40),
  md5(32);

  const ChecksumAlgorithm(this.hexLength);
  final int hexLength;
}

InputProblem? validateChecksum(String value, ChecksumAlgorithm algorithm) {
  final v = value.trim();
  if (v.isEmpty) return null;
  if (v.length != algorithm.hexLength || !RegExp(r'^[0-9a-fA-F]+$').hasMatch(v)) {
    return InputProblem.invalidChecksum;
  }
  return null;
}

/// Suggests a file name from the last path segment of a download URL.
String suggestFileName(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.pathSegments.isEmpty) return '';
  return uri.pathSegments.lastWhere((s) => s.isNotEmpty, orElse: () => '');
}

// -----------------------------------------------------------------------------
// Network
// -----------------------------------------------------------------------------

enum Ipv4Mode { dhcp, static, none }

enum Ipv6Mode { auto, dhcp, static, none }

enum NicModel {
  virtio('virtio'),
  e1000('e1000'),
  e1000e('e1000e'),
  rtl8139('rtl8139'),
  vmxnet3('vmxnet3');

  const NicModel(this.apiName);
  final String apiName;
}

final class NetSpec {
  const NetSpec({
    required this.bridge,
    this.vlan,
    this.firewall = true,
    this.ipv4 = Ipv4Mode.dhcp,
    this.ipv4Cidr,
    this.gateway4,
    this.ipv6 = Ipv6Mode.auto,
    this.ipv6Cidr,
    this.gateway6,
    this.model = NicModel.virtio,
  });

  final String bridge;
  final int? vlan;
  final bool firewall;
  final Ipv4Mode ipv4;
  final String? ipv4Cidr;
  final String? gateway4;
  final Ipv6Mode ipv6;
  final String? ipv6Cidr;
  final String? gateway6;

  /// VMs only.
  final NicModel model;

  /// `name=eth0,bridge=vmbr0,firewall=1,ip=dhcp,ip6=auto`.
  String lxcProperty({String name = 'eth0'}) {
    final parts = <String>['name=$name', 'bridge=$bridge'];
    if (firewall) parts.add('firewall=1');
    switch (ipv4) {
      case Ipv4Mode.dhcp:
        parts.add('ip=dhcp');
      case Ipv4Mode.static:
        parts.add('ip=${ipv4Cidr!.trim()}');
        final gw = gateway4?.trim() ?? '';
        if (gw.isNotEmpty) parts.add('gw=$gw');
      case Ipv4Mode.none:
        break;
    }
    switch (ipv6) {
      case Ipv6Mode.auto:
        parts.add('ip6=auto');
      case Ipv6Mode.dhcp:
        parts.add('ip6=dhcp');
      case Ipv6Mode.static:
        parts.add('ip6=${ipv6Cidr!.trim()}');
        final gw = gateway6?.trim() ?? '';
        if (gw.isNotEmpty) parts.add('gw6=$gw');
      case Ipv6Mode.none:
        break;
    }
    if (vlan != null) parts.add('tag=$vlan');
    return parts.join(',');
  }

  /// `virtio,bridge=vmbr0,firewall=1`. Proxmox generates the MAC address.
  String vmProperty() {
    final parts = <String>[model.apiName, 'bridge=$bridge'];
    if (firewall) parts.add('firewall=1');
    if (vlan != null) parts.add('tag=$vlan');
    return parts.join(',');
  }
}

/// Changes the editable fields of an existing `netN` property string and
/// keeps everything else (MAC address, rate limits, …) untouched. An empty
/// string removes a key.
String editNetProperty(
  String raw, {
  String? bridge,
  String? vlan,
  bool? firewall,
  String? ip,
  String? gw,
  String? ip6,
  String? gw6,
}) {
  final parts = <MapEntry<String, String?>>[];
  for (final p in raw.split(',')) {
    if (p.isEmpty) continue;
    final eq = p.indexOf('=');
    parts.add(eq < 0 ? MapEntry(p, null) : MapEntry(p.substring(0, eq), p.substring(eq + 1)));
  }
  void put(String key, String? value) {
    if (value == null) return;
    final i = parts.indexWhere((e) => e.key == key);
    if (value.isEmpty) {
      if (i >= 0) parts.removeAt(i);
    } else if (i >= 0) {
      parts[i] = MapEntry(key, value);
    } else {
      parts.add(MapEntry(key, value));
    }
  }

  put('bridge', bridge);
  put('tag', vlan);
  if (firewall != null) put('firewall', firewall ? '1' : '');
  put('ip', ip);
  put('gw', gw);
  put('ip6', ip6);
  put('gw6', gw6);
  return parts.map((e) => e.value == null ? e.key : '${e.key}=${e.value}').join(',');
}

String _flag(bool v) => v ? '1' : '0';

// -----------------------------------------------------------------------------
// Creation
// -----------------------------------------------------------------------------

/// Everything `POST /nodes/{node}/lxc` needs for a new container.
final class LxcCreateSpec {
  const LxcCreateSpec({
    required this.node,
    required this.vmid,
    required this.hostname,
    required this.template,
    required this.storage,
    required this.diskGiB,
    required this.cores,
    required this.memoryMiB,
    required this.swapMiB,
    required this.net,
    this.unprivileged = true,
    this.nesting = true,
    this.password,
    this.sshPublicKeys,
    this.start = false,
    this.onBoot = false,
  });

  final String node;
  final int vmid;
  final String hostname;

  /// Template volume id, e.g. `local:vztmpl/debian-13-standard_13.1-2_amd64.tar.zst`.
  final String template;
  final String storage;
  final int diskGiB;
  final int cores;
  final int memoryMiB;
  final int swapMiB;
  final NetSpec net;

  /// Unprivileged is the safe default. Privileged containers need
  /// `Sys.Modify` on `/`.
  final bool unprivileged;

  /// Needed by systemd in current distributions (PVE GUI default).
  final bool nesting;
  final String? password;
  final String? sshPublicKeys;
  final bool start;
  final bool onBoot;

  Map<String, String> toParams() {
    final keys = sshPublicKeys?.trim() ?? '';
    return {
      'vmid': '$vmid',
      'hostname': hostname.trim(),
      'ostemplate': template,
      'rootfs': '$storage:$diskGiB',
      'cores': '$cores',
      'memory': '$memoryMiB',
      'swap': '$swapMiB',
      'net0': net.lxcProperty(),
      'unprivileged': _flag(unprivileged),
      if (nesting) 'features': 'nesting=1',
      if (password != null && password!.isNotEmpty) 'password': password!,
      if (keys.isNotEmpty) 'ssh-public-keys': '$keys\n',
      'start': _flag(start),
      'onboot': _flag(onBoot),
    };
  }
}

/// Operating system families offered by the VM wizard, with the defaults
/// the Proxmox web UI recommends for each.
enum VmOsType {
  linux('l26'),
  windows11('win11'),
  windows10('win10'),
  other('other');

  const VmOsType(this.apiName);
  final String apiName;

  bool get isWindows => this == windows11 || this == windows10;

  /// Disk bus: Linux ships VirtIO drivers, Windows installers do not.
  String get diskBus => this == linux ? 'scsi' : 'ide';
  NicModel get nicModel => this == linux ? NicModel.virtio : NicModel.e1000;
  bool get defaultUefi => this == windows11;
}

enum VmBios {
  seabios('seabios'),
  ovmf('ovmf');

  const VmBios(this.apiName);
  final String apiName;
}

/// Everything `POST /nodes/{node}/qemu` needs for a new VM.
final class VmCreateSpec {
  const VmCreateSpec({
    required this.node,
    required this.vmid,
    required this.name,
    required this.osType,
    required this.cores,
    required this.memoryMiB,
    required this.storage,
    required this.diskGiB,
    required this.net,
    this.iso,
    this.sockets = 1,
    this.bios = VmBios.seabios,
    this.agent = true,
    this.start = false,
    this.onBoot = false,
    this.bootFromDiskFirst = true,
  });

  final String node;
  final int vmid;
  final String name;
  final VmOsType osType;
  final int cores;
  final int sockets;
  final int memoryMiB;
  final String storage;
  final int diskGiB;
  final NetSpec net;

  /// Installation medium (`local:iso/debian-13.iso`), or none.
  final String? iso;
  final VmBios bios;
  final bool agent;
  final bool start;
  final bool onBoot;

  /// `order=scsi0;ide2;net0`: the empty disk is skipped on first boot, so
  /// the installer starts, and the installed system boots afterwards.
  final bool bootFromDiskFirst;

  String get diskKey => '${osType.diskBus}0';

  Map<String, String> toParams() {
    final bus = osType.diskBus;
    final disk = bus == 'scsi' ? '$storage:$diskGiB,iothread=1' : '$storage:$diskGiB';
    final cdrom = iso == null ? 'none,media=cdrom' : '$iso,media=cdrom';
    final order = bootFromDiskFirst ? '$diskKey;ide2;net0' : 'ide2;$diskKey;net0';
    final uefi = bios == VmBios.ovmf;
    return {
      'vmid': '$vmid',
      'name': name.trim(),
      'ostype': osType.apiName,
      'cores': '$cores',
      'sockets': '$sockets',
      'memory': '$memoryMiB',
      'cpu': 'x86-64-v2-AES',
      'scsihw': 'virtio-scsi-single',
      diskKey: disk,
      'ide2': cdrom,
      'boot': 'order=$order',
      'net0': NetSpec(bridge: net.bridge, vlan: net.vlan, firewall: net.firewall, model: osType.nicModel).vmProperty(),
      'bios': bios.apiName,
      if (uefi) 'efidisk0': '$storage:1,efitype=4m,pre-enrolled-keys=1',
      if (uefi || osType == VmOsType.windows11) 'machine': 'q35',
      if (osType == VmOsType.windows11) 'tpmstate0': '$storage:1,version=v2.0',
      if (agent) 'agent': '1',
      'start': _flag(start),
      'onboot': _flag(onBoot),
    };
  }
}

/// `POST …/{vmid}/clone`.
final class CloneSpec {
  const CloneSpec({required this.newId, required this.name, this.full = true, this.storage, this.targetNode});

  final int newId;
  final String name;

  /// Full copy. Linked clones are only possible from templates.
  final bool full;

  /// Target storage for a full clone; `null` keeps the source storage.
  final String? storage;
  final String? targetNode;

  Map<String, String> toParams(GuestType type) => {
    'newid': '$newId',
    if (name.trim().isNotEmpty) (type == GuestType.lxc ? 'hostname' : 'name'): name.trim(),
    'full': _flag(full),
    if (full && storage != null) 'storage': storage!,
    'target': ?targetNode,
  };
}

/// Restores a backup archive into a new guest or over an existing one.
final class RestoreSpec {
  const RestoreSpec({
    required this.node,
    required this.type,
    required this.archive,
    required this.vmid,
    this.storage,
    this.overwrite = false,
    this.unique = false,
    this.start = false,
  });

  final String node;
  final GuestType type;

  /// Backup volume id.
  final String archive;
  final int vmid;
  final String? storage;

  /// Replace the existing guest with this VMID (`force=1`).
  final bool overwrite;

  /// New MAC addresses (and for containers: no adopted guest ids).
  final bool unique;
  final bool start;

  Map<String, String> toParams() => {
    'vmid': '$vmid',
    if (type == GuestType.qemu) 'archive': archive else ...{'ostemplate': archive, 'restore': '1'},
    'storage': ?storage,
    if (overwrite) 'force': '1',
    if (unique) 'unique': '1',
    if (start) 'start': '1',
  };
}

/// Download of an ISO image or container template to a node's storage.
final class DownloadSpec {
  const DownloadSpec({
    required this.node,
    required this.storage,
    required this.url,
    required this.fileName,
    required this.content,
    this.checksum,
    this.algorithm = ChecksumAlgorithm.sha256,
  });

  final String node;
  final String storage;
  final String url;
  final String fileName;
  final DownloadContent content;
  final String? checksum;
  final ChecksumAlgorithm algorithm;

  Map<String, String> toParams() {
    final sum = checksum?.trim() ?? '';
    return {
      'url': url.trim(),
      'filename': fileName.trim(),
      'content': content.apiName,
      'verify-certificates': '1',
      if (sum.isNotEmpty) ...{'checksum': sum.toLowerCase(), 'checksum-algorithm': algorithm.name},
    };
  }
}

/// Parsed resource limits of an existing guest, as shown in the editor.
final class ResourceConfig {
  const ResourceConfig({
    required this.cores,
    required this.memoryMiB,
    this.sockets,
    this.swapMiB,
    this.balloonMiB,
    this.digest,
  });

  factory ResourceConfig.fromConfig(GuestType type, JsonMap config) => ResourceConfig(
    cores: asInt(config['cores']) ?? 1,
    sockets: type == GuestType.qemu ? (asInt(config['sockets']) ?? 1) : null,
    memoryMiB: asInt(config['memory']) ?? 512,
    swapMiB: type == GuestType.lxc ? (asInt(config['swap']) ?? 0) : null,
    balloonMiB: type == GuestType.qemu ? asInt(config['balloon']) : null,
    digest: asString(config['digest']),
  );

  final int cores;
  final int? sockets;
  final int memoryMiB;
  final int? swapMiB;
  final int? balloonMiB;

  /// Config digest; sent back so a concurrent change is detected.
  final String? digest;
}

/// A disk of an existing guest that can be grown.
final class ResizableDisk {
  const ResizableDisk({required this.key, required this.volume, required this.sizeBytes});

  final String key;
  final String volume;
  final int sizeBytes;
}

/// Raw configuration of a guest plus the keys waiting for a restart.
final class EditableConfig {
  const EditableConfig({required this.type, required this.raw, this.pending = const []});

  final GuestType type;
  final JsonMap raw;

  /// Keys whose new value only applies after the next restart.
  final List<String> pending;

  ResourceConfig get resources => ResourceConfig.fromConfig(type, raw);
  String? get digest => asString(raw['digest']);

  /// `net0` → raw property string, sorted by index.
  Map<String, String> get networks {
    final keys = raw.keys.where((k) => RegExp(r'^net\d+$').hasMatch(k)).toList()
      ..sort((a, b) => int.parse(a.substring(3)).compareTo(int.parse(b.substring(3))));
    return {for (final k in keys) k: asString(raw[k]) ?? ''};
  }

  /// MAC addresses of the network devices, in lower case. Only complete
  /// values: an IPv6 address may contain something similar.
  Set<String> get macAddresses => {
    for (final net in networks.values)
      for (final m in RegExp(r'=((?:[0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2})(?=,|$)').allMatches(net))
        if (m[1] != '00:00:00:00:00:00') m[1]!.toLowerCase(),
  };

  /// What tells this guest from another one that gets its number later: its
  /// addresses and, for VMs, the UUID of the simulated hardware. Neither
  /// depends on the name or the node.
  Set<String> get identityMarks {
    final uuid = (parsePropertyString(asString(raw['smbios1']))['uuid'] ?? '').toLowerCase();
    final valid =
        RegExp(r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$').hasMatch(uuid) && uuid.contains(RegExp('[1-9a-f]'));
    return {...macAddresses, if (valid) uuid};
  }

  List<ResizableDisk> get disks {
    final pattern = type == GuestType.qemu ? RegExp(r'^(scsi|virtio|sata|ide)\d+$') : RegExp(r'^(rootfs|mp\d+)$');
    final result = <ResizableDisk>[];
    final keys = raw.keys.where(pattern.hasMatch).toList()..sort();
    for (final k in keys) {
      final p = parsePropertyString(asString(raw[k]), firstKey: 'volume');
      if (p['media'] == 'cdrom') continue;
      final volume = p['volume'] ?? '';
      // Pass-through devices (`/dev/…`) and bind mounts cannot be resized.
      if (volume.isEmpty || volume.startsWith('/') || volume == 'none') continue;
      result.add(ResizableDisk(key: k, volume: volume, sizeBytes: parseSize(p['size']) ?? 0));
    }
    if (type == GuestType.lxc) {
      result.sort((a, b) => a.key == 'rootfs' ? -1 : (b.key == 'rootfs' ? 1 : a.key.compareTo(b.key)));
    }
    return result;
  }

  /// Container options that decide which systems can run inside.
  bool get unprivileged => asBool(raw['unprivileged']);
  bool get nesting => parsePropertyString(asString(raw['features']))['nesting'] == '1';

  /// Volumes that `vzdump` leaves out, as `mp0 (/srv/share)`.
  ///
  /// Container mount points are only saved with `backup=1`, bind and device
  /// mounts never; VM disks are saved unless they have `backup=0`.
  List<String> get excludedFromBackup {
    final pattern = type == GuestType.qemu ? RegExp(r'^(scsi|virtio|sata|ide)\d+$') : RegExp(r'^mp\d+$');
    return [
      for (final k in raw.keys.where(pattern.hasMatch).toList()..sort())
        if (parsePropertyString(asString(raw[k]), firstKey: 'volume') case final p when p['media'] != 'cdrom')
          if (type == GuestType.qemu ? p['backup'] == '0' : p['backup'] != '1' || (p['volume'] ?? '').startsWith('/'))
            p['mp'] == null ? k : '$k (${p['mp']})',
    ];
  }

  /// Next free `netN` key.
  String get nextNetKey {
    for (var i = 0; i < 32; i++) {
      if (!raw.containsKey('net$i')) return 'net$i';
    }
    return 'net31';
  }
}
