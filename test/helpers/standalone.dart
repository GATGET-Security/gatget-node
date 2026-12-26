import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/data/maintenance/records.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';

const webHost = SshHost(id: 'h1', name: 'Webserver', host: 'web.invalid', username: 'root');
const mediaHost = SshHost(id: 'h2', name: 'Media', host: 'media.invalid', username: 'tv');
const nasShare = ShareHost(
  id: 'n1',
  name: 'Diskstation im Keller',
  kind: FileHostKind.smb,
  host: 'nas.invalid',
  username: 'me',
);

/// Stored by an app that was never connected to Proxmox VE.
Map<String, String> standalonePrefs({
  String lang = 'en',
  String theme = 'dark',
  List<SshHost> hosts = const [webHost, mediaHost],
  List<ShareHost> shares = const [nasShare],
  int updates = 3,
}) => {
  'settings': '{"lang":"$lang","theme":"$theme","refresh":0,"standalone":true}',
  if (hosts.isNotEmpty) 'ssh.hosts': SshHost.encodeList(hosts),
  if (shares.isNotEmpty) 'files.shares': ShareHost.encodeList(shares),
  if (hosts.isNotEmpty)
    MaintenanceStore.storageKey(MaintenanceStore.sshScope): MaintenanceRecords(
      reports: {
        'ssh/${hosts.first.id}': SystemReport(
          checkedAt: DateTime.now().subtract(const Duration(minutes: 3)),
          ident: 'a' * 64,
          os: const OsRelease(id: 'debian', version: '13', name: 'Debian GNU/Linux'),
          packageManager: PackageManager.apt,
          updates: [for (var i = 0; i < updates; i++) PackageUpdate(name: 'p$i', from: '1', to: '2')],
        ),
      },
    ).encode(),
};
