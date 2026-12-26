import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/ssh_suggestions.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';

SshHost host(String id, String address, {String name = '', String user = 'root', int port = 22}) =>
    SshHost(id: id, name: name, host: address, username: user, port: port);

void main() {
  test('address before name, root before others, the rest stays selectable', () {
    final hosts = [
      host('nas', 'nas.example.invalid'),
      host('byName', '198.51.100.9', name: 'PVE'),
      host('user', '192.0.2.10', user: 'admin'),
      host('root', '192.0.2.10'),
      host('fqdn', 'pve.example.invalid'),
    ];
    final s = suggestSshHosts(hosts, name: 'pve', addresses: ['192.0.2.10', '192.0.2.11']);
    expect(s.matching.map((h) => h.id), ['root', 'user', 'byName', 'fqdn']);
    expect(s.others.map((h) => h.id), ['nas']);
    expect(s.address, '192.0.2.10');
  });

  test('part of a name is no match, and nothing known means no suggestion', () {
    final s = suggestSshHosts([host('a', 'pve2.example.invalid'), host('b', '192.0.2.1')], name: 'pve', addresses: []);
    expect(s.matching, isEmpty);
    expect(s.address, isNull);
  });

  test('bridges for containers inside a system are no way to it', () {
    for (final inner in ['lo', 'docker0', 'br-0123456789ab', 'veth12ab', 'virbr0', 'cni0', 'podman0']) {
      expect(isInnerInterface(inner), isTrue, reason: inner);
    }
    for (final outer in ['eth0', 'ens18', 'enp6s18', 'br-lan', 'br0', 'wg0', 'tailscale0', 'Ethernet']) {
      expect(isInnerInterface(outer), isFalse, reason: outer);
    }
  });

  test('the same account is recognised however it signs in', () {
    final h = host('a', 'PVE.example.invalid');
    expect(h.sameAccount('pve.example.invalid', 22, 'root'), isTrue);
    expect(h.sameAccount('pve.example.invalid', 2222, 'root'), isFalse);
    expect(h.sameAccount('pve.example.invalid', 22, 'admin'), isFalse);
  });
}
