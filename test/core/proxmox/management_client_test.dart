import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response jsonResponse(Object? data, {int status = 200, String? message}) => http.Response(
  jsonEncode({'data': data, 'message': ?message}),
  status,
  headers: {'content-type': 'application/json;charset=UTF-8'},
);

const _upid = 'UPID:pve:00001:00002:6765A1F0:vzcreate:120:root@pam!gatget:';

Future<(ProxmoxClient, List<http.Request>)> _client(http.Response Function(http.Request) handler) async {
  final seen = <http.Request>[];
  final client = ProxmoxClient(
    endpoint: const ProxmoxEndpoint(host: 'pve.invalid'),
    httpClient: MockClient((req) async {
      if (req.url.path == '/api2/json/version') return jsonResponse({'version': '9.1.2'});
      seen.add(req);
      return handler(req);
    }),
  );
  await client.login(const ApiTokenCredentials(tokenId: 'test@pve!ci', secret: 'not-a-real-secret'));
  return (client, seen);
}

void main() {
  const ref = GuestRef(node: 'pve', type: GuestType.qemu, vmid: 100);

  test('next VMID and VMID availability', () async {
    final (client, seen) = await _client((req) {
      if (req.url.queryParameters['vmid'] == '100') {
        return jsonResponse(null, status: 400, message: 'VM 100 already exists');
      }
      return jsonResponse(req.url.queryParameters['vmid'] ?? '104');
    });
    expect(await client.nextVmid(), 104);
    expect(await client.isVmidFree(100), isFalse);
    expect(await client.isVmidFree(200), isTrue);
    expect(seen.first.url.path, '/api2/json/cluster/nextid');
  });

  test('storages are filtered by content and activity', () async {
    final (client, seen) = await _client(
      (_) => jsonResponse([
        {'storage': 'local', 'type': 'dir', 'content': 'iso,vztmpl,backup', 'active': 1, 'enabled': 1},
        {'storage': 'nas', 'type': 'nfs', 'content': 'iso', 'active': 0, 'enabled': 1},
      ]),
    );
    final list = await client.storagesFor('pve', 'iso');
    expect(list.map((s) => s.storage), ['local']);
    expect(seen.single.url.queryParameters, {'content': 'iso', 'enabled': '1'});
  });

  test('templates list keeps LXC entries, system first', () async {
    final (client, _) = await _client(
      (_) => jsonResponse([
        {'template': 'tk.tar.gz', 'headline': 'TurnKey Nextcloud', 'section': 'turnkeylinux', 'type': 'lxc'},
        {'template': 'debian.tar.zst', 'headline': 'Debian 13', 'section': 'system', 'type': 'lxc'},
        {'template': 'old.tar.gz', 'headline': 'Old', 'section': 'system', 'type': 'openvz'},
      ]),
    );
    final list = await client.applianceTemplates('pve');
    expect(list.map((t) => t.template), ['debian.tar.zst', 'tk.tar.gz']);
  });

  test('create, clone and delete return task ids and use the right calls', () async {
    final (client, seen) = await _client((_) => jsonResponse(_upid));
    await client.createVm(
      const VmCreateSpec(
        node: 'pve',
        vmid: 120,
        name: 'vm',
        osType: VmOsType.linux,
        cores: 1,
        memoryMiB: 1024,
        storage: 'local-lvm',
        diskGiB: 16,
        net: NetSpec(bridge: 'vmbr0'),
      ),
    );
    await client.cloneGuest(ref, const CloneSpec(newId: 121, name: 'copy'));
    await client.deleteGuest(ref);
    expect(seen[0].method, 'POST');
    expect(seen[0].url.path, '/api2/json/nodes/pve/qemu');
    expect(seen[0].bodyFields['scsi0'], 'local-lvm:16,iothread=1');
    expect(seen[1].url.path, '/api2/json/nodes/pve/qemu/100/clone');
    expect(seen[2].method, 'DELETE');
    expect(seen[2].url.queryParameters, {'purge': '1', 'destroy-unreferenced-disks': '1'});
  });

  test('a response without task id is a protocol error, never a silent success', () async {
    final (client, _) = await _client((_) => jsonResponse(null));
    await expectLater(client.deleteGuest(ref), throwsA(isA<ProxmoxProtocolException>()));
    await expectLater(client.powerAction(ref, PowerAction.start), throwsA(isA<ProxmoxProtocolException>()));
  });

  test('config update sends digest and deletions', () async {
    final (client, seen) = await _client((_) => jsonResponse(null));
    await client.updateConfig(ref, {'cores': '4'}, delete: ['balloon'], digest: 'd1');
    expect(seen.single.method, 'PUT');
    expect(seen.single.bodyFields, {'cores': '4', 'delete': 'balloon', 'digest': 'd1'});
  });

  test('snapshots: list, create with RAM, rollback, delete', () async {
    final (client, seen) = await _client((req) {
      if (req.method == 'GET') {
        return jsonResponse([
          {'name': 'before-upgrade', 'snaptime': 1766000000, 'vmstate': 1, 'description': 'pre 9.1'},
          {'name': 'current', 'parent': 'before-upgrade', 'running': 1},
        ]);
      }
      return jsonResponse(_upid);
    });
    final snaps = await client.snapshots(ref);
    expect(snaps.where((s) => !s.isCurrent).single.includesRam, isTrue);
    await client.createSnapshot(ref, 'test', includeRam: true);
    await client.rollbackSnapshot(ref, 'test');
    await client.deleteSnapshot(ref, 'test');
    expect(seen[1].bodyFields, {'snapname': 'test', 'vmstate': '1'});
    expect(seen[2].url.path, '/api2/json/nodes/pve/qemu/100/snapshot/test/rollback');
    expect(seen[3].method, 'DELETE');
  });

  test('download-url always verifies certificates', () async {
    final (client, seen) = await _client((_) => jsonResponse(_upid));
    await client.downloadUrl(
      const DownloadSpec(
        node: 'pve',
        storage: 'local',
        url: 'https://images.example/debian.iso',
        fileName: 'debian.iso',
        content: DownloadContent.iso,
      ),
    );
    expect(seen.single.url.path, '/api2/json/nodes/pve/storage/local/download-url');
    expect(seen.single.bodyFields['verify-certificates'], '1');
  });

  test('permissions for a path', () async {
    final (client, seen) = await _client(
      (_) => jsonResponse({
        '/vms/100': {'VM.Audit': 1, 'VM.Snapshot': 0},
      }),
    );
    final p = await client.permissions('/vms/100');
    expect(p.has(Privilege.vmSnapshot), isTrue);
    expect(p.has(Privilege.vmAllocate), isFalse);
    expect(seen.single.url.queryParameters['path'], '/vms/100');
  });

  test('editable config merges pending state', () async {
    final (client, _) = await _client((req) {
      if (req.url.path.endsWith('/pending')) {
        return jsonResponse([
          {'key': 'memory', 'value': 2048, 'pending': 4096},
        ]);
      }
      return jsonResponse({'memory': 2048, 'cores': 2, 'digest': 'x'});
    });
    final c = await client.editableConfig(ref);
    expect(c.pending, ['memory']);
    expect(c.resources.cores, 2);
  });
}
