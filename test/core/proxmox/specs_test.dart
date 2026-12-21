import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';

void main() {
  group('validation', () {
    test('hostnames follow DNS label rules', () {
      expect(validateHostname('web-01'), isNull);
      expect(validateHostname('db.lab.example'), isNull);
      expect(validateHostname(''), InputProblem.required);
      expect(validateHostname('-web'), InputProblem.invalidHostname);
      expect(validateHostname('web_01'), InputProblem.invalidHostname);
      expect(validateHostname('a..b'), InputProblem.invalidHostname);
      expect(validateHostname('${'a' * 64}.lab'), InputProblem.invalidHostname);
    });

    test('VMIDs are within the Proxmox range', () {
      expect(validateVmid('100'), isNull);
      expect(validateVmid('99'), InputProblem.outOfRange);
      expect(validateVmid('1000000000'), InputProblem.outOfRange);
      expect(validateVmid('abc'), InputProblem.outOfRange);
      expect(validateVmid(' '), InputProblem.required);
    });

    test('addresses and CIDRs', () {
      expect(validateCidr('192.168.1.20/24'), isNull);
      expect(validateCidr('192.168.1.20'), InputProblem.invalidCidr);
      expect(validateCidr('192.168.1.300/24'), InputProblem.invalidCidr);
      expect(validateCidr('fd00::20/64', v6: true), isNull);
      expect(validateCidr('fd00::20/129', v6: true), InputProblem.invalidCidr);
      expect(validateIp(''), isNull);
      expect(validateIp('', optional: false), InputProblem.required);
      expect(validateIp('10.0.0.1'), isNull);
      expect(validateIp('10.0.0'), InputProblem.invalidIp);
      expect(validateIp('fe80::1', v6: true), isNull);
    });

    test('SSH public keys, passwords and snapshot names', () {
      expect(validateSshPublicKeys(''), isNull);
      expect(validateSshPublicKeys('ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIExampleKeyOnly admin@example'), isNull);
      expect(validateSshPublicKeys('ssh-ed25519 AAAA\n# comment\necdsa-sha2-nistp256 AAAAE2Vj'), isNull);
      expect(validateSshPublicKeys('-----BEGIN OPENSSH PRIVATE KEY-----'), InputProblem.invalidSshKey);
      expect(validatePassword('short'), InputProblem.passwordTooShort);
      expect(validatePassword('', optional: true), isNull);
      expect(validatePassword('long-enough'), isNull);
      expect(validateSnapshotName('before-upgrade_1'), isNull);
      expect(validateSnapshotName('1st'), InputProblem.invalidSnapshotName);
      expect(validateSnapshotName('current'), InputProblem.invalidSnapshotName);
      expect(validateSnapshotName('a'), InputProblem.invalidSnapshotName);
      expect(validateSnapshotName('a' * 41), InputProblem.tooLong);
    });

    test('downloads require HTTPS, a sane file name and a well-formed checksum', () {
      expect(validateDownloadUrl('https://images.example/debian.iso'), isNull);
      expect(validateDownloadUrl('http://images.example/debian.iso'), InputProblem.httpsOnly);
      expect(validateDownloadUrl('debian.iso'), InputProblem.invalidUrl);
      expect(validateDownloadFileName('debian-13.iso', DownloadContent.iso), isNull);
      expect(validateDownloadFileName('../etc/passwd.iso', DownloadContent.iso), InputProblem.invalidFileName);
      expect(validateDownloadFileName('debian.tar.zst', DownloadContent.iso), InputProblem.invalidFileName);
      expect(validateDownloadFileName('debian.tar.zst', DownloadContent.vztmpl), isNull);
      expect(validateChecksum('', ChecksumAlgorithm.sha256), isNull);
      expect(validateChecksum('ab' * 32, ChecksumAlgorithm.sha256), isNull);
      expect(validateChecksum('ab' * 31, ChecksumAlgorithm.sha256), InputProblem.invalidChecksum);
      expect(suggestFileName('https://images.example/path/debian-13.iso?x=1'), 'debian-13.iso');
    });
  });

  group('specs', () {
    test('container spec uses safe defaults', () {
      const spec = LxcCreateSpec(
        node: 'pve',
        vmid: 120,
        hostname: 'web',
        template: 'local:vztmpl/debian-13-standard_13.1-2_amd64.tar.zst',
        storage: 'local-zfs',
        diskGiB: 8,
        cores: 2,
        memoryMiB: 1024,
        swapMiB: 512,
        net: NetSpec(bridge: 'vmbr0'),
        sshPublicKeys: 'ssh-ed25519 AAAA admin@example',
      );
      final p = spec.toParams();
      expect(p['rootfs'], 'local-zfs:8');
      expect(p['unprivileged'], '1');
      expect(p['features'], 'nesting=1');
      expect(p['net0'], 'name=eth0,bridge=vmbr0,firewall=1,ip=dhcp,ip6=auto');
      expect(p['ssh-public-keys'], 'ssh-ed25519 AAAA admin@example\n');
      expect(p.containsKey('password'), isFalse);
      expect(p['start'], '0');
    });

    test('static container network', () {
      const net = NetSpec(
        bridge: 'vmbr1',
        vlan: 20,
        firewall: false,
        ipv4: Ipv4Mode.static,
        ipv4Cidr: '10.0.20.5/24',
        gateway4: '10.0.20.1',
        ipv6: Ipv6Mode.none,
      );
      expect(net.lxcProperty(), 'name=eth0,bridge=vmbr1,ip=10.0.20.5/24,gw=10.0.20.1,tag=20');
      expect(net.vmProperty(), 'virtio,bridge=vmbr1,tag=20');
    });

    test('Linux VM follows the Proxmox recommendations', () {
      const spec = VmCreateSpec(
        node: 'pve',
        vmid: 130,
        name: 'debian',
        osType: VmOsType.linux,
        cores: 2,
        memoryMiB: 2048,
        storage: 'local-zfs',
        diskGiB: 32,
        net: NetSpec(bridge: 'vmbr0'),
        iso: 'local:iso/debian-13.iso',
      );
      final p = spec.toParams();
      expect(p['scsi0'], 'local-zfs:32,iothread=1');
      expect(p['scsihw'], 'virtio-scsi-single');
      expect(p['ide2'], 'local:iso/debian-13.iso,media=cdrom');
      expect(p['boot'], 'order=scsi0;ide2;net0');
      expect(p['net0'], 'virtio,bridge=vmbr0,firewall=1');
      expect(p['agent'], '1');
      expect(p.containsKey('efidisk0'), isFalse);
    });

    test('Windows 11 VM gets UEFI, TPM, q35 and installer-friendly devices', () {
      const spec = VmCreateSpec(
        node: 'pve',
        vmid: 131,
        name: 'win11',
        osType: VmOsType.windows11,
        cores: 4,
        memoryMiB: 8192,
        storage: 'local-lvm',
        diskGiB: 64,
        net: NetSpec(bridge: 'vmbr0'),
        bios: VmBios.ovmf,
      );
      final p = spec.toParams();
      expect(p['ide0'], 'local-lvm:64');
      expect(p['ide2'], 'none,media=cdrom');
      expect(p['net0'], startsWith('e1000,'));
      expect(p['efidisk0'], 'local-lvm:1,efitype=4m,pre-enrolled-keys=1');
      expect(p['tpmstate0'], 'local-lvm:1,version=v2.0');
      expect(p['machine'], 'q35');
    });

    test('clone, restore and download parameters', () {
      expect(const CloneSpec(newId: 201, name: 'copy', storage: 'tank').toParams(GuestType.lxc), {
        'newid': '201',
        'hostname': 'copy',
        'full': '1',
        'storage': 'tank',
      });
      expect(const CloneSpec(newId: 202, name: 'linked', full: false, storage: 'x').toParams(GuestType.qemu), {
        'newid': '202',
        'name': 'linked',
        'full': '0',
      });
      expect(
        const RestoreSpec(
          node: 'pve',
          type: GuestType.lxc,
          archive: 'nas:backup/vzdump-lxc-100.tar.zst',
          vmid: 100,
          overwrite: true,
        ).toParams(),
        {'vmid': '100', 'ostemplate': 'nas:backup/vzdump-lxc-100.tar.zst', 'restore': '1', 'force': '1'},
      );
      expect(
        const RestoreSpec(
          node: 'pve',
          type: GuestType.qemu,
          archive: 'nas:backup/vzdump-qemu-101.vma.zst',
          vmid: 150,
          storage: 'local-zfs',
          unique: true,
        ).toParams(),
        {'vmid': '150', 'archive': 'nas:backup/vzdump-qemu-101.vma.zst', 'storage': 'local-zfs', 'unique': '1'},
      );
      final d = DownloadSpec(
        node: 'pve',
        storage: 'local',
        url: 'https://images.example/debian.iso',
        fileName: 'debian.iso',
        content: DownloadContent.iso,
        checksum: 'AB' * 32,
      ).toParams();
      expect(d['verify-certificates'], '1');
      expect(d['checksum'], 'ab' * 32);
      expect(d['checksum-algorithm'], 'sha256');
    });

    test('editing a NIC keeps MAC address and unknown options', () {
      const raw = 'virtio=BC:24:11:00:00:01,bridge=vmbr0,firewall=1,rate=50';
      expect(
        editNetProperty(raw, bridge: 'vmbr1', vlan: '30', firewall: false),
        'virtio=BC:24:11:00:00:01,bridge=vmbr1,rate=50,tag=30',
      );
      expect(
        editNetProperty('name=eth0,bridge=vmbr0,tag=5,ip=dhcp', vlan: '', ip: '10.0.0.5/24', gw: '10.0.0.1'),
        'name=eth0,bridge=vmbr0,ip=10.0.0.5/24,gw=10.0.0.1',
      );
    });

    test('editable config lists networks, resizable disks and pending keys', () {
      final config = EditableConfig(
        type: GuestType.qemu,
        raw: {
          'cores': 2,
          'sockets': 1,
          'memory': '4096',
          'balloon': 1024,
          'digest': 'abc',
          'net1': 'virtio=AA,bridge=vmbr1',
          'net0': 'virtio=BB,bridge=vmbr0',
          'scsi0': 'local-zfs:vm-100-disk-0,iothread=1,size=32G',
          'ide2': 'local:iso/debian.iso,media=cdrom',
          'sata1': '/dev/disk/by-id/ata-PASSTHROUGH,size=1T',
        },
        pending: parsePendingKeys([
          {'key': 'memory', 'value': 4096, 'pending': 8192},
          {'key': 'cores', 'value': 2},
          {'key': 'net1', 'value': 'x', 'delete': 1},
          {'key': 'digest', 'value': 'abc'},
        ]),
      );
      expect(config.networks.keys, ['net0', 'net1']);
      expect(config.disks.map((d) => d.key), ['scsi0']);
      expect(config.disks.single.sizeBytes, 32 * 1024 * 1024 * 1024);
      expect(config.pending, ['memory', 'net1']);
      expect(config.resources.memoryMiB, 4096);
      expect(config.resources.balloonMiB, 1024);
      expect(config.digest, 'abc');
      expect(config.nextNetKey, 'net2');
    });

    test('permissions', () {
      final p = PermissionSet.fromJson('/vms/100', {
        '/vms/100': {'VM.Audit': 1, 'VM.PowerMgmt': 1},
      });
      expect(p.has(Privilege.vmPowerMgmt), isTrue);
      expect(p.has(Privilege.vmAllocate), isFalse);
      expect(PermissionSet.fromJson('/vms/100', const {}).has('VM.Audit'), isFalse);
      expect(PermissionSet.all.has(Privilege.sysModify), isTrue);
    });
  });
}
