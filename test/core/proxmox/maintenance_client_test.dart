import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object? data, {int status = 200, String? message}) => http.Response(
  jsonEncode({'data': data, 'message': ?message}),
  status,
  headers: {'content-type': 'application/json;charset=UTF-8'},
);

const _upid = 'UPID:pve:00001:00002:6765A1F0:aptupdate::root@pam!gatget:';

Future<(ProxmoxClient, List<http.Request>)> _client(http.Response Function(http.Request) handler) async {
  final seen = <http.Request>[];
  final client = ProxmoxClient(
    endpoint: const ProxmoxEndpoint(host: 'pve.invalid'),
    httpClient: MockClient((req) async {
      if (req.url.path == '/api2/json/version') return _json({'version': '9.1.2'});
      seen.add(req);
      return handler(req);
    }),
  );
  await client.login(const ApiTokenCredentials(tokenId: 'test@pve!ci', secret: 'not-a-real-secret'));
  return (client, seen);
}

void main() {
  const vm = GuestRef(node: 'pve', type: GuestType.qemu, vmid: 200);

  group('packages of a node', () {
    test('refreshing the lists is a task', () async {
      final (client, seen) = await _client((_) => _json(_upid));
      expect(await client.aptRefresh('pve'), _upid);
      expect(seen.single.method, 'POST');
      expect(seen.single.url.path, '/api2/json/nodes/pve/apt/update');
    });

    test('changelog names package and version as parameters', () async {
      final (client, seen) = await _client((_) => _json('pve-manager (9.1.3) stable'));
      expect(await client.aptChangelog('pve', 'pve-manager', version: '9.1.3'), startsWith('pve-manager'));
      expect(seen.single.url.path, '/api2/json/nodes/pve/apt/changelog');
      expect(seen.single.url.queryParameters, {'name': 'pve-manager', 'version': '9.1.3'});
    });

    test('versions: kernels, running kernel and pve-container', () async {
      final (client, _) = await _client(
        (_) => _json([
          {
            'Package': 'proxmox-ve',
            'OldVersion': '9.1.0',
            'RunningKernel': '6.14.11-4-pve',
            'CurrentState': 'Installed',
          },
          {
            'Package': 'pve-manager',
            'OldVersion': '9.1.2',
            'ManagerVersion': 'pve-manager/9.1.2/abc',
            'CurrentState': 'Installed',
          },
          {'Package': 'proxmox-kernel-6.14.11-5-pve-signed', 'OldVersion': '6.14.11-5', 'CurrentState': 'Installed'},
          {'Package': 'proxmox-kernel-6.14.11-3-pve-signed', 'OldVersion': '6.14.11-3', 'CurrentState': 'ConfigFiles'},
          {'Package': 'pve-container', 'OldVersion': '6.0.18', 'CurrentState': 'Installed'},
        ]),
      );
      final p = await client.nodePackages('pve');
      expect(p.managerVersion, '9.1.2');
      expect(p.runningKernel, '6.14.11-4-pve');
      expect(p.kernels, ['6.14.11-5-pve']);
      expect(p.containerVersion, '6.0.18');
    });

    test('repositories: enterprise source, warnings, no credentials', () async {
      final (client, _) = await _client(
        (_) => _json({
          'files': [
            {
              'path': '/etc/apt/sources.list.d/pve-enterprise.sources',
              'repositories': [
                {
                  'Enabled': 1,
                  'URIs': ['https://enterprise.proxmox.com/debian/pve'],
                  'Suites': ['trixie'],
                  'Components': ['pve-enterprise'],
                },
              ],
            },
            {
              'path': '/etc/apt/sources.list',
              'repositories': [
                {
                  'Enabled': 0,
                  'URIs': ['https://user:pass@mirror.example/debian'],
                  'Suites': ['trixie'],
                  'Components': ['main'],
                },
              ],
            },
          ],
          'infos': [
            {'kind': 'warning', 'message': 'old suite'},
            {'kind': 'origin', 'message': 'Proxmox'},
          ],
          'errors': <Object?>[],
        }),
      );
      final r = await client.aptRepositories('pve');
      expect(r.usesEnterprise, isTrue);
      expect(r.enabled.single.isProxmox, isTrue);
      expect(r.repositories.last.isProxmox, isFalse);
      expect(r.repositories.last.uris.single, 'https://mirror.example/debian');
      expect(r.warnings, ['old suite']);
    });

    test('subscription and certificates', () async {
      final (client, _) = await _client(
        (req) => req.url.path.endsWith('/subscription')
            ? _json({'status': 'notfound'})
            : _json([
                {'filename': 'pve-root-ca.pem', 'fingerprint': 'AA:BB', 'notafter': 2000000000},
                {'filename': 'pveproxy-ssl.pem', 'fingerprint': 'CC:DD', 'notafter': 1800000000},
              ]),
      );
      expect(await client.hasSubscription('pve'), isFalse);
      final certs = await client.nodeCertificates('pve');
      expect(certs.first.isRoot, isTrue);
      expect(certs.last.fingerprint, 'ccdd');
      expect(certs.last.notAfter, DateTime.fromMillisecondsSinceEpoch(1800000000000));
    });
  });

  group('guest agent', () {
    test('the command is an argument list and the script goes to standard input', () async {
      final (client, seen) = await _client(
        (req) => req.method == 'POST'
            ? _json({'pid': 4711})
            : _json({'exited': 1, 'exitcode': 0, 'out-data': 'ok\n', 'out-truncated': 1}),
      );
      const script = 'echo "a & b = c"\n# äöü\n';
      expect(await client.agentExec(vm, const ['/bin/sh', '-s'], input: script), 4711);
      final request = seen.single;
      expect(request.url.path, '/api2/json/nodes/pve/qemu/200/agent/exec');
      final body = Uri.splitQueryString(request.body.replaceAll('command=', 'command[]='));
      expect(body['input-data'], script);
      expect(RegExp('command=').allMatches(request.body), hasLength(2));
      expect(request.body, contains('command=${Uri.encodeQueryComponent('/bin/sh')}&command=-s'));

      final status = await client.agentExecStatus(vm, 4711);
      expect(seen.last.url.queryParameters, {'pid': '4711'});
      expect((status.exited, status.exitCode, status.stdout, status.truncated), (true, 0, 'ok\n', true));
    });

    test('operating system', () async {
      final (client, _) = await _client(
        (_) => _json({
          'result': {'id': 'debian', 'pretty-name': 'Debian GNU/Linux 12 (bookworm)', 'version-id': '12'},
        }),
      );
      final os = await client.agentOsInfo(vm);
      expect((os.id, os.versionId, os.isWindows), ('debian', '12', false));
    });
  });

  group('upgrade console', () {
    Future<Map<String, String>> body({required bool upgrade, GuestRef? guest}) async {
      final (client, seen) = await _client((_) => _json({'port': 5900, 'ticket': 'PVEVNC:x', 'user': 'root@pam'}));
      await client.termProxy('pve', guest: guest, upgrade: upgrade);
      return Uri.splitQueryString(seen.single.body);
    }

    test('is requested by its name only, never with a command', () async {
      expect(await body(upgrade: true), {'cmd': 'upgrade'});
      expect(await body(upgrade: false), isEmpty);
      expect(await body(upgrade: true, guest: vm), isEmpty);
    });
  });

  test('volumes outside the backup', () {
    List<String> excluded(GuestType type, Map<String, Object?> raw) =>
        EditableConfig(type: type, raw: raw).excludedFromBackup;
    expect(
      excluded(GuestType.lxc, {
        'rootfs': 'local-lvm:vm-100-disk-0,size=8G',
        'mp0': 'local-lvm:vm-100-disk-1,mp=/data,size=100G',
        'mp1': 'local-lvm:vm-100-disk-2,mp=/safe,backup=1,size=10G',
        'mp2': '/srv/media,mp=/media,backup=1',
      }),
      ['mp0 (/data)', 'mp2 (/media)'],
    );
    expect(
      excluded(GuestType.qemu, {
        'scsi0': 'local-lvm:vm-200-disk-0,size=32G',
        'scsi1': 'local-lvm:vm-200-disk-1,backup=0,size=500G',
        'ide2': 'local:iso/debian.iso,media=cdrom,backup=0',
        'scsihw': 'virtio-scsi-single',
      }),
      ['scsi1'],
    );
  });

  group('newer templates', () {
    StorageContent have(String file) =>
        StorageContent(volid: 'local:vztmpl/$file', format: 'tzst', size: 1, content: 'vztmpl');
    ApplianceTemplate offered(String file) =>
        ApplianceTemplate(template: file, headline: file, os: 'x', version: '1', section: 'system', type: 'lxc');

    test('same system and architecture, numerically higher version', () {
      final updates = templateUpdates(
        [
          have('debian-13-standard_13.1-2_amd64.tar.zst'),
          have('debian-13-standard_13.0-1_amd64.tar.zst'),
          have('ubuntu-24.04-standard_24.04-2_amd64.tar.zst'),
          have('my-own-image.tar.gz'),
        ],
        [
          offered('debian-13-standard_13.10-1_amd64.tar.zst'),
          offered('debian-13-standard_13.2-1_amd64.tar.zst'),
          offered('debian-13-standard_13.10-1_arm64.tar.zst'),
          offered('ubuntu-24.04-standard_24.04-2_amd64.tar.zst'),
          offered('ubuntu-26.04-standard_26.04-1_amd64.tar.zst'),
        ],
      );
      expect(updates.map((u) => (u.installed, u.available.template, u.storage)), [
        ('debian-13-standard_13.1-2_amd64.tar.zst', 'debian-13-standard_13.10-1_amd64.tar.zst', 'local'),
      ]);
    });
  });
}
