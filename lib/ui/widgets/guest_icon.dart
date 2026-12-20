import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/proxmox/proxmox.dart';

/// Picks a recognizable icon from a guest's name and tags, so lists are
/// scannable at a glance (folder for file servers, shield for Pi-hole …).
/// Falls back to a container/VM icon.
IconData iconForGuest(Guest guest) {
  final hay = '${guest.name} ${guest.tags.join(' ')}'.toLowerCase();
  bool has(List<String> words) => words.any(hay.contains);

  if (guest.template) return LucideIcons.layers2;
  if (has([
    'pihole',
    'pi-hole',
    'adguard',
    'dns',
    'unbound',
    'wireguard',
    'vpn',
    'firewall',
    'opnsense',
    'pfsense',
    'vault',
    'bitwarden',
    'authentik',
    'keycloak',
  ])) {
    return LucideIcons.shield;
  }
  if (has(['jellyfin', 'plex', 'emby', 'media', 'kodi', 'video', 'stream'])) return LucideIcons.circlePlay;
  if (has(['nextcloud', 'owncloud', 'seafile', 'cloud', 'sync'])) return LucideIcons.cloud;
  if (has(['file', 'nas', 'samba', 'smb', 'nfs', 'truenas', 'share', 'storage'])) return LucideIcons.folder;
  if (has(['home assistant', 'homeassistant', 'hass', 'smarthome', 'iobroker', 'openhab', 'zigbee', 'mqtt'])) {
    return LucideIcons.house;
  }
  if (has(['docker', 'portainer', 'podman', 'k3s', 'kube', 'k8s'])) return LucideIcons.boxes;
  if (has(['db', 'postgres', 'mysql', 'maria', 'redis', 'mongo', 'influx'])) return LucideIcons.database;
  if (has(['git', 'gitea', 'forgejo', 'gitlab', 'ci', 'runner'])) return LucideIcons.gitBranch;
  if (has(['grafana', 'prometheus', 'monitor', 'uptime', 'zabbix', 'netdata'])) return LucideIcons.activity;
  if (has(['proxy', 'nginx', 'traefik', 'caddy', 'haproxy'])) return LucideIcons.network;
  if (has(['win', 'windows'])) return LucideIcons.monitor;
  if (has(['backup', 'pbs'])) return LucideIcons.archive;
  return guest.type == GuestType.lxc ? LucideIcons.box : LucideIcons.monitor;
}

class GuestIcon extends StatelessWidget {
  const GuestIcon(this.guest, {super.key, this.size = 26});
  final Guest guest;
  final double size;

  @override
  Widget build(BuildContext context) => Icon(iconForGuest(guest), size: size);
}
