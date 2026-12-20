import '../json.dart';
import 'resources.dart';

enum PowerAction {
  start('start'),
  shutdown('shutdown'),
  reboot('reboot'),
  stop('stop'),
  suspend('suspend'),
  resume('resume');

  const PowerAction(this.apiName);
  final String apiName;

  /// Actions that interrupt a running workload and should be confirmed.
  bool get isDisruptive => this == shutdown || this == stop || this == reboot || this == suspend;

  /// Hard stop – may lose data; always confirmed with an explicit warning.
  bool get isForceful => this == stop;

  bool appliesTo(GuestType type, GuestState state) => switch (this) {
    start => state == GuestState.stopped,
    shutdown || reboot || stop => state == GuestState.running || (this == stop && state == GuestState.paused),
    // Container suspend is experimental in PVE (CRIU); offer it for VMs only.
    suspend => type == GuestType.qemu && state == GuestState.running,
    resume => state == GuestState.paused,
  };
}

final class GuestDisk {
  const GuestDisk({required this.key, required this.volume, this.size, this.mountPoint, this.isCdrom = false});

  final String key;
  final String volume;
  final int? size;
  final String? mountPoint;
  final bool isCdrom;
}

final class GuestNetDevice {
  const GuestNetDevice({
    required this.key,
    this.model,
    this.mac,
    this.bridge,
    this.vlan,
    this.firewall = false,
    this.name,
    this.ipConfig,
  });

  final String key;

  /// `virtio`, `e1000`, … (VM) or `veth` (CT).
  final String? model;
  final String? mac;
  final String? bridge;
  final String? vlan;
  final bool firewall;

  /// Interface name inside a container (`eth0`).
  final String? name;

  /// Container IP configuration (`dhcp`, `192.168.1.5/24`, …).
  final String? ipConfig;
}

/// Combined `status/current` + `config` of one guest.
final class GuestDetails {
  const GuestDetails({
    required this.guest,
    this.osType,
    this.cores,
    this.sockets,
    this.memoryMiB,
    this.swapMiB,
    this.disks = const [],
    this.networks = const [],
    this.onBoot = false,
    this.agentEnabled = false,
    this.unprivileged,
    this.arch,
    this.hostname,
    this.description,
    this.machine,
    this.bios,
    this.pid,
  });

  factory GuestDetails.fromJson(Guest base, JsonMap status, JsonMap config) {
    final type = base.type;
    final disks = <GuestDisk>[];
    final nets = <GuestNetDevice>[];
    final diskKey = type == GuestType.qemu
        ? RegExp(r'^(scsi|virtio|sata|ide|efidisk|tpmstate)\d+$')
        : RegExp(r'^(rootfs|mp\d+)$');
    final keys = config.keys.toList()..sort();
    for (final key in keys) {
      final raw = asString(config[key]);
      if (raw == null) continue;
      if (diskKey.hasMatch(key)) {
        final p = parsePropertyString(raw, firstKey: 'volume');
        final volume = p['volume'] ?? p['file'] ?? raw;
        disks.add(
          GuestDisk(
            key: key,
            volume: volume,
            size: parseSize(p['size']),
            mountPoint: key == 'rootfs' ? '/' : p['mp'],
            isCdrom: p['media'] == 'cdrom',
          ),
        );
      } else if (RegExp(r'^net\d+$').hasMatch(key)) {
        final p = parsePropertyString(raw);
        String? model;
        String? mac;
        if (type == GuestType.qemu) {
          for (final m in const ['virtio', 'e1000', 'e1000e', 'rtl8139', 'vmxnet3']) {
            if (p.containsKey(m)) {
              model = m;
              mac = p[m];
              break;
            }
          }
          model ??= p['model'];
          mac ??= p['macaddr'];
        } else {
          model = p['type'] ?? 'veth';
          mac = p['hwaddr'];
        }
        nets.add(
          GuestNetDevice(
            key: key,
            model: model,
            mac: mac,
            bridge: p['bridge'],
            vlan: p['tag'],
            firewall: asBool(p['firewall']),
            name: p['name'],
            ipConfig: p['ip'],
          ),
        );
      }
    }

    final agentRaw = asString(config['agent']);
    final agent = agentRaw == null
        ? false
        : asBool(
            parsePropertyString(agentRaw, firstKey: 'enabled')['enabled'] ?? parsePropertyString(agentRaw)['enabled'],
          );

    // Live values from status/current are fresher than the resource list.
    final live = base.copyWith(
      state: GuestState.fromApi(asString(status['status']), qmpStatus: asString(status['qmpstatus'])),
      cpu: asDouble(status['cpu']),
      mem: asInt(status['mem']),
      disk: asInt(status['disk']),
      uptime: status.containsKey('uptime') ? Duration(seconds: asInt(status['uptime']) ?? 0) : null,
      name: asString(status['name']) ?? asString(config['name']) ?? asString(config['hostname']),
      lock: asString(status['lock']),
      tags: config.containsKey('tags') ? parseTags(config['tags']) : null,
    );

    return GuestDetails(
      guest: live,
      osType: asString(config['ostype']),
      cores: asInt(config['cores']) ?? (type == GuestType.qemu ? 1 : null),
      sockets: asInt(config['sockets']) ?? (type == GuestType.qemu ? 1 : null),
      memoryMiB: asInt(config['memory']),
      swapMiB: asInt(config['swap']),
      disks: disks,
      networks: nets,
      onBoot: asBool(config['onboot']),
      agentEnabled: agent,
      unprivileged: type == GuestType.lxc ? asBool(config['unprivileged']) : null,
      arch: asString(config['arch']),
      hostname: asString(config['hostname']),
      description: asString(config['description']),
      machine: asString(config['machine']),
      bios: asString(config['bios']),
      pid: asInt(status['pid']),
    );
  }

  final Guest guest;
  final String? osType;
  final int? cores;
  final int? sockets;
  final int? memoryMiB;
  final int? swapMiB;
  final List<GuestDisk> disks;
  final List<GuestNetDevice> networks;
  final bool onBoot;
  final bool agentEnabled;
  final bool? unprivileged;
  final String? arch;
  final String? hostname;
  final String? description;
  final String? machine;
  final String? bios;
  final int? pid;

  int? get totalCores => cores == null ? null : cores! * (guest.type == GuestType.qemu ? (sockets ?? 1) : 1);
}

final class GuestInterface {
  const GuestInterface({required this.name, this.mac, this.ipv4 = const [], this.ipv6 = const []});

  /// `/lxc/{vmid}/interfaces`: `[{name, hwaddr, inet, inet6}]`.
  factory GuestInterface.fromLxc(JsonMap j) {
    List<String> split(Object? v) =>
        (asString(v) ?? '').split(RegExp(r'[\s,]+')).where((s) => s.isNotEmpty).toList(growable: false);
    return GuestInterface(
      name: asString(j['name']) ?? '?',
      mac: asString(j['hwaddr'] ?? j['hardware-address']),
      ipv4: split(j['inet']),
      ipv6: split(j['inet6']),
    );
  }

  /// QEMU guest agent `network-get-interfaces` result entry.
  factory GuestInterface.fromAgent(JsonMap j) {
    final v4 = <String>[];
    final v6 = <String>[];
    for (final a in asMapList(j['ip-addresses'])) {
      final ip = asString(a['ip-address']);
      if (ip == null) continue;
      final prefix = asInt(a['prefix']);
      final cidr = prefix == null ? ip : '$ip/$prefix';
      if (asString(a['ip-address-type']) == 'ipv6') {
        v6.add(cidr);
      } else {
        v4.add(cidr);
      }
    }
    return GuestInterface(name: asString(j['name']) ?? '?', mac: asString(j['hardware-address']), ipv4: v4, ipv6: v6);
  }

  final String name;
  final String? mac;
  final List<String> ipv4;
  final List<String> ipv6;

  bool get isLoopback => name == 'lo' || ipv4.any((ip) => ip.startsWith('127.'));
}

/// Picks the address users most likely want to copy: first non-loopback,
/// non-link-local IPv4 (without prefix), falling back to global IPv6.
String? primaryAddress(List<GuestInterface> interfaces) {
  for (final i in interfaces) {
    if (i.isLoopback) continue;
    for (final ip in i.ipv4) {
      final addr = ip.split('/').first;
      if (!addr.startsWith('169.254.')) return addr;
    }
  }
  for (final i in interfaces) {
    if (i.isLoopback) continue;
    for (final ip in i.ipv6) {
      final addr = ip.split('/').first;
      if (!addr.toLowerCase().startsWith('fe80') && addr != '::1') return addr;
    }
  }
  return null;
}
