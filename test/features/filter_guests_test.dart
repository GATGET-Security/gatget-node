import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/features/instances/instances_page.dart';

Guest g(
  int vmid,
  String name,
  GuestType type,
  GuestState state, {
  double cpu = 0,
  int mem = 0,
  bool template = false,
}) => Guest(
  ref: GuestRef(node: 'pve', type: type, vmid: vmid),
  name: name,
  state: state,
  cpu: cpu,
  cpus: 2,
  mem: mem,
  template: template,
  tags: vmid == 101 ? const ['dns'] : const [],
);

void main() {
  final guests = [
    g(9000, 'debian-template', GuestType.qemu, GuestState.stopped, template: true),
    g(201, 'Windows 11', GuestType.qemu, GuestState.stopped),
    g(100, 'Fileserver', GuestType.lxc, GuestState.running, cpu: 0.02, mem: 400),
    g(101, 'Pi-hole', GuestType.lxc, GuestState.running, cpu: 0.10, mem: 100),
    g(200, 'Home Assistant', GuestType.qemu, GuestState.running, cpu: 0.05, mem: 2000),
  ];

  List<int> ids(List<Guest> list) => [for (final x in list) x.vmid];

  test('sorts by id with templates last', () {
    expect(ids(filterGuests(guests)), [100, 101, 200, 201, 9000]);
  });

  test('filters by type and state', () {
    expect(ids(filterGuests(guests, type: TypeFilter.lxc)), [100, 101]);
    expect(ids(filterGuests(guests, type: TypeFilter.vm, state: StateFilter.running)), [200]);
    expect(ids(filterGuests(guests, state: StateFilter.stopped)), containsAll([201]));
  });

  test('searches name, id and tags case-insensitively', () {
    expect(ids(filterGuests(guests, query: 'file')), [100]);
    expect(ids(filterGuests(guests, query: '201')), [201]);
    expect(ids(filterGuests(guests, query: 'DNS')), [101]);
  });

  test('sorts by usage descending', () {
    expect(ids(filterGuests(guests, sort: InstanceSort.cpu)).take(3), [101, 200, 100]);
    expect(ids(filterGuests(guests, sort: InstanceSort.memory)).first, 200);
    expect(ids(filterGuests(guests, sort: InstanceSort.name)).first, 100);
  });
}
