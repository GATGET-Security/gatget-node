import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/json.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';

/// Shapes taken from real PVE 8/9 responses (values anonymized).
final _resources = <JsonMap>[
  {
    'id': 'node/pve',
    'type': 'node',
    'node': 'pve',
    'status': 'online',
    'cpu': 0.0812,
    'maxcpu': 16,
    'mem': 28776202240,
    'maxmem': 67314753536,
    'disk': 12884901888,
    'maxdisk': 100861726720,
    'uptime': 1048620,
  },
  {
    'id': 'lxc/100',
    'type': 'lxc',
    'vmid': 100,
    'node': 'pve',
    'name': 'fileserver',
    'status': 'running',
    'cpu': 0.002,
    'maxcpu': 2,
    'mem': 440401920,
    'maxmem': 1073741824,
    'disk': 3435973836,
    'maxdisk': 8589934592,
    'uptime': 1047000,
    'tags': 'nas;storage',
    'template': 0,
  },
  {
    'id': 'qemu/201',
    'type': 'qemu',
    'vmid': 201,
    'node': 'pve',
    'name': 'win11',
    'status': 'stopped',
    'cpu': 0,
    'maxcpu': 4,
    'mem': 0,
    'maxmem': 8589934592,
    'disk': 0,
    'maxdisk': 68719476736,
    'uptime': 0,
    'template': 0,
  },
  {
    'id': 'qemu/9000',
    'type': 'qemu',
    'vmid': 9000,
    'node': 'pve',
    'name': 'debian-13-cloud',
    'status': 'stopped',
    'template': 1,
  },
  {
    'id': 'storage/pve/local-zfs',
    'type': 'storage',
    'node': 'pve',
    'storage': 'local-zfs',
    'plugintype': 'zfspool',
    'content': 'images,rootdir',
    'status': 'available',
    'shared': 0,
    'disk': 2418925581107,
    'maxdisk': 3958241859993,
  },
  {
    'id': 'storage/pve/nas',
    'type': 'storage',
    'node': 'pve',
    'storage': 'nas',
    'plugintype': 'cifs',
    'content': 'backup,iso',
    'status': 'available',
    'shared': 1,
    'disk': 4398046511104,
    'maxdisk': 8796093022208,
  },
];

void main() {
  group('ClusterOverview', () {
    final o = ClusterOverview.fromResources(_resources);

    test('splits resources by type', () {
      expect(o.nodes.single.name, 'pve');
      expect(o.guests.map((g) => g.vmid), [100, 201, 9000]);
      expect(o.storages, hasLength(2));
      expect(o.isCluster, isFalse);
    });

    test('counts exclude templates', () {
      expect(o.runningCount, 1);
      expect(o.stoppedCount, 1);
    });

    test('guest fields and tags', () {
      final fs = o.guestById(100)!;
      expect(fs.type, GuestType.lxc);
      expect(fs.isRunning, isTrue);
      expect(fs.tags, ['nas', 'storage']);
      expect(fs.memFraction, closeTo(0.41, 0.01));
      expect(o.guestById(9000)!.template, isTrue);
    });

    test('storage usage ignores backup-only storages', () {
      expect(o.storageFraction, closeTo(0.611, 0.01));
    });

    test('cpu is weighted by cores', () {
      expect(o.cpuFraction, closeTo(0.0812, 0.0001));
    });
  });

  group('GuestDetails', () {
    final base = Guest.fromResource(_resources[1]);

    test('parses LXC config', () {
      final d = GuestDetails.fromJson(
        base,
        {'status': 'running', 'cpu': 0.004, 'mem': 450000000, 'uptime': 5},
        {
          'hostname': 'fileserver',
          'cores': 2,
          'memory': '1024',
          'swap': 512,
          'ostype': 'debian',
          'arch': 'amd64',
          'unprivileged': 1,
          'onboot': 1,
          'rootfs': 'local-zfs:subvol-100-disk-0,size=8G',
          'mp0': 'local-zfs:subvol-100-disk-1,mp=/srv/share,size=500G,backup=1',
          'net0': 'name=eth0,bridge=vmbr0,firewall=1,hwaddr=BC:24:11:AA:BB:CC,ip=dhcp,type=veth',
          'tags': 'nas',
        },
      );
      expect(d.guest.cpu, 0.004);
      expect(d.cores, 2);
      expect(d.memoryMiB, 1024);
      expect(d.unprivileged, isTrue);
      expect(d.onBoot, isTrue);
      expect(d.disks.map((x) => x.key), ['mp0', 'rootfs']);
      final root = d.disks.firstWhere((x) => x.key == 'rootfs');
      expect(root.size, 8 * 1024 * 1024 * 1024);
      expect(root.mountPoint, '/');
      expect(d.disks.first.mountPoint, '/srv/share');
      final net = d.networks.single;
      expect(net.name, 'eth0');
      expect(net.mac, 'BC:24:11:AA:BB:CC');
      expect(net.bridge, 'vmbr0');
      expect(net.firewall, isTrue);
      expect(net.ipConfig, 'dhcp');
      expect(d.guest.tags, ['nas']);
    });

    test('parses QEMU config with agent and cdrom', () {
      final vm = Guest.fromResource(_resources[2]);
      final d = GuestDetails.fromJson(
        vm,
        {'status': 'running', 'qmpstatus': 'paused'},
        {
          'name': 'win11',
          'cores': 2,
          'sockets': 2,
          'memory': 8192,
          'agent': 'enabled=1,fstrim_cloned_disks=1',
          'ostype': 'win11',
          'scsi0': 'local-zfs:vm-201-disk-1,discard=on,size=64G',
          'ide2': 'local:iso/virtio-win.iso,media=cdrom,size=612M',
          'efidisk0': 'local-zfs:vm-201-disk-0,efitype=4m,size=1M',
          'net0': 'virtio=BC:24:11:12:34:56,bridge=vmbr0,tag=20',
        },
      );
      expect(d.guest.state, GuestState.paused);
      expect(d.agentEnabled, isTrue);
      expect(d.totalCores, 4);
      expect(d.disks.where((x) => x.isCdrom).single.key, 'ide2');
      expect(d.networks.single.model, 'virtio');
      expect(d.networks.single.vlan, '20');
    });
  });

  group('interfaces', () {
    test('LXC interfaces and primary address', () {
      final list = [
        GuestInterface.fromLxc({'name': 'lo', 'inet': '127.0.0.1/8', 'inet6': '::1/128'}),
        GuestInterface.fromLxc({
          'name': 'eth0',
          'hwaddr': 'bc:24:11:aa:bb:cc',
          'inet': '192.168.178.11/24',
          'inet6': 'fe80::be24:11ff:feaa:bbcc/64',
        }),
      ];
      expect(primaryAddress(list), '192.168.178.11');
    });

    test('agent interfaces', () {
      final i = GuestInterface.fromAgent({
        'name': 'Ethernet',
        'hardware-address': 'bc:24:11:12:34:56',
        'ip-addresses': [
          {'ip-address': 'fe80::1', 'ip-address-type': 'ipv6', 'prefix': 64},
          {'ip-address': '10.0.20.5', 'ip-address-type': 'ipv4', 'prefix': 24},
        ],
      });
      expect(i.ipv4, ['10.0.20.5/24']);
      expect(i.ipv6, ['fe80::1/64']);
    });
  });

  group('tasks', () {
    test('UPID parsing', () {
      final u = Upid.tryParse('UPID:pve:0000A1B2:00C3D4E5:6765A1F0:vzdump:100:root@pam!gatget:')!;
      expect(u.node, 'pve');
      expect(u.type, 'vzdump');
      expect(u.id, '100');
      expect(u.user, 'root@pam!gatget');
      expect(u.startTime.millisecondsSinceEpoch, 0x6765A1F0 * 1000);
      expect(Upid.tryParse('nonsense'), isNull);
    });

    test('task outcome', () {
      expect(TaskStatus.fromJson({'status': 'running'}).outcome, TaskOutcome.running);
      expect(TaskStatus.fromJson({'status': 'stopped', 'exitstatus': 'OK'}).outcome, TaskOutcome.ok);
      expect(TaskStatus.fromJson({'status': 'stopped', 'exitstatus': 'WARNINGS: 2'}).outcome, TaskOutcome.warning);
      expect(TaskStatus.fromJson({'status': 'stopped', 'exitstatus': 'command failed'}).outcome, TaskOutcome.failed);
    });

    test('cluster task', () {
      final t = ClusterTask.fromJson({
        'upid': 'UPID:pve:1:2:6765A1F0:vzdump:106:root@pam:',
        'starttime': 0x6765A1F0,
        'endtime': 0x6765A2F0,
        'status': 'OK',
      });
      expect(t.type, 'vzdump');
      expect(t.vmid, 106);
      expect(t.outcome, TaskOutcome.ok);
      expect(t.isRunning, isFalse);
    });
  });

  group('storage', () {
    test('disk health levels', () {
      final nvme = PhysicalDisk.fromJson({
        'devpath': '/dev/nvme0n1',
        'model': 'Samsung SSD 990 PRO 4TB',
        'size': 4000787030016,
        'type': 'nvme',
        'health': 'PASSED',
        'wearout': 98,
      });
      expect(nvme.kind, DiskKind.nvme);
      expect(nvme.lifeRemaining, 98);
      expect(nvme.lifeUsed, 2);
      expect(nvme.healthLevel, HealthLevel.good);
      expect(
        PhysicalDisk.fromJson({'devpath': '/dev/sda', 'type': 'ssd', 'health': 'PASSED', 'wearout': 15}).healthLevel,
        HealthLevel.warning,
      );
      expect(
        PhysicalDisk.fromJson({'devpath': '/dev/sdb', 'type': 'hdd', 'health': 'FAILED'}).healthLevel,
        HealthLevel.critical,
      );
    });

    test('wearout is remaining life, as Proxmox reports it (regression: new 990 Pro shown critical)', () {
      // A brand-new NVMe drive: smartctl "Percentage Used: 0%" -> PVE wearout 100.
      final fresh = PhysicalDisk.fromJson({
        'devpath': '/dev/nvme0n1',
        'type': 'nvme',
        'health': 'PASSED',
        'wearout': 100,
      });
      expect(fresh.lifeUsed, 0);
      expect(fresh.healthLevel, HealthLevel.good);

      // Decimal values are allowed by PVE (100 - 1.5).
      expect(PhysicalDisk.fromJson({'devpath': '/dev/nvme1n1', 'wearout': 98.5}).lifeUsed, anyOf(1, 2));

      // Nearly worn out: 5 % remaining -> 95 % used -> critical.
      expect(
        PhysicalDisk.fromJson({'devpath': '/dev/sdc', 'type': 'ssd', 'health': 'PASSED', 'wearout': 5}).healthLevel,
        HealthLevel.critical,
      );

      // Past rated endurance (Percentage Used 110 %) stays critical.
      expect(PhysicalDisk.fromJson({'devpath': '/dev/nvme2n1', 'wearout': -10}).lifeUsed, 110);
    });

    test('unknown wearout never raises a warning', () {
      for (final raw in <Object?>['N/A', 'n/a', null, '', 'garbage', 140, 255]) {
        final d = PhysicalDisk.fromJson({'devpath': '/dev/sdd', 'type': 'ssd', 'health': 'PASSED', 'wearout': raw});
        expect(d.lifeRemaining, isNull, reason: 'raw=$raw');
        expect(d.healthLevel, HealthLevel.good, reason: 'raw=$raw');
      }
      final hdd = PhysicalDisk.fromJson({'devpath': '/dev/sde', 'type': 'hdd', 'health': 'UNKNOWN', 'wearout': 'N/A'});
      expect(hdd.healthLevel, HealthLevel.unknown);
    });

    test('SMART temperature from NVMe text and ATA attributes', () {
      expect(
        parseSmartTemperature({
          'type': 'text',
          'text': 'SMART/Health Information\nCritical Warning: 0x00\nTemperature: 36 Celsius\n',
        }),
        36,
      );
      expect(
        parseSmartTemperature({
          'type': 'ata',
          'attributes': [
            {'id': 9, 'name': 'Power_On_Hours', 'raw': '12000'},
            {'id': 194, 'name': 'Temperature_Celsius', 'raw': '31 (Min/Max 18/45)'},
          ],
        }),
        31,
      );
      expect(parseSmartTemperature({'type': 'text', 'text': 'nothing'}), isNull);
    });

    test('every SMART value, as a table and as text', () {
      final ata = DiskSmart.fromJson({
        'type': 'ata',
        'health': 'PASSED',
        'attributes': [
          {
            'id': '  5',
            'name': 'Reallocated_Sector_Ct',
            'value': 97,
            'worst': 97,
            'threshold': 140,
            'raw': '12',
            'flags': 'PO--CK',
            'fail': 'NOW',
          },
          {
            'id': '  9',
            'name': 'Power_On_Hours',
            'value': 83,
            'worst': 83,
            'threshold': 0,
            'raw': '12843',
            'fail': '-',
          },
          {'id': ' 10'},
        ],
      });
      expect(ata.attributes, hasLength(2));
      final a = ata.attributes.first;
      expect((a.id, a.name, a.value, a.worst, a.threshold, a.raw), (5, 'Reallocated Sector Ct', 97, 97, 140, '12'));
      expect(ata.attributes.map((a) => a.failing), [true, false]);
      expect(ata.lines, isEmpty);

      final nvme = DiskSmart.fromJson({
        'type': 'text',
        'health': 'PASSED',
        'text':
            '\nSMART/Health Information (NVMe Log 0x02)\nCritical Warning:                   0x00\n'
            'Temperature:                        36 Celsius\nData Units Written:   41,250,118 [21.1 TB]\n\n',
      });
      expect(nvme.lines, [
        ('Critical Warning', '0x00'),
        ('Temperature', '36 Celsius'),
        ('Data Units Written', '41,250,118 [21.1 TB]'),
      ]);
      expect(DiskSmart.fromJson({'health': 'UNKNOWN', 'type': 'text', 'text': ''}).isEmpty, isTrue);
      expect(DiskSmart.fromJson(const {}).isEmpty, isTrue);
    });

    test('zfs pool and latest backup per guest', () {
      final pool = ZfsPool.fromJson({
        'name': 'rpool',
        'size': 3958241859993,
        'alloc': 2418925581107,
        'free': 1539316278886,
        'health': 'ONLINE',
        'frag': 7,
        'dedup': 1.0,
      });
      expect(pool.healthLevel, HealthLevel.good);
      expect(pool.fraction, closeTo(0.611, 0.01));
    });

    test('backup job coverage', () {
      final job = BackupJob.fromJson({'id': 'backup-1', 'vmid': '100,106', 'schedule': '03:00'});
      expect(job.covers(100), isTrue);
      expect(job.covers(101), isFalse);
      expect(BackupJob.fromJson({'id': 'x', 'all': 1}).covers(42), isTrue);
    });
  });

  group('power actions', () {
    test('availability by state and type', () {
      expect(PowerAction.start.appliesTo(GuestType.lxc, GuestState.stopped), isTrue);
      expect(PowerAction.start.appliesTo(GuestType.lxc, GuestState.running), isFalse);
      expect(PowerAction.suspend.appliesTo(GuestType.lxc, GuestState.running), isFalse);
      expect(PowerAction.suspend.appliesTo(GuestType.qemu, GuestState.running), isTrue);
      expect(PowerAction.resume.appliesTo(GuestType.qemu, GuestState.paused), isTrue);
      expect(PowerAction.stop.isForceful, isTrue);
    });
  });

  group('json helpers', () {
    test('lenient conversion', () {
      expect(asInt('2048'), 2048);
      expect(asInt(1.6), 2);
      expect(asDouble('0.06'), 0.06);
      expect(asBool('1'), isTrue);
      expect(asBool(0), isFalse);
      expect(parseSize('32G'), 32 * 1024 * 1024 * 1024);
      expect(parseSize('512M'), 512 * 1024 * 1024);
      expect(parseSize('bogus'), isNull);
      expect(parseTags('a;b, c'), ['a', 'b', 'c']);
    });
  });
}
