import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/maintenance/target.dart';
import '../data/ssh/ssh_host.dart';
import 'data_providers.dart';
import 'providers.dart';
import 'ssh_providers.dart';

/// Saved SSH hosts that look like a system, and values for a new one.
///
/// Only a suggestion. Neither an address nor a name proves anything: before
/// a host is assigned, the machine has to prove its identity (see
/// `MaintenanceBackend.verifyHost`), and its host key has to be confirmed.
final class SshSuggestions {
  const SshSuggestions({
    this.matching = const [],
    this.others = const [],
    this.addresses = const [],
    this.user = 'root',
  });

  final List<SshHost> matching;
  final List<SshHost> others;

  /// Those the system says it has, the most likely one first.
  final List<String> addresses;
  String? get address => addresses.firstOrNull;
  final String user;
}

/// Splits [hosts] by whether address or name fit. An address counts more
/// than a name.
SshSuggestions suggestSshHosts(List<SshHost> hosts, {required String name, required List<String> addresses}) {
  final known = {for (final a in addresses) a.toLowerCase()};
  final short = name.toLowerCase();
  int score(SshHost h) {
    final host = h.host.toLowerCase();
    if (known.contains(host)) return 2;
    if (host == short || host.startsWith('$short.') || h.name.trim().toLowerCase() == short) return 1;
    return 0;
  }

  int root(SshHost h) => h.username == 'root' ? 1 : 0;
  final matching = hosts.where((h) => score(h) > 0).toList()
    ..sort((a, b) {
      final byScore = score(b).compareTo(score(a));
      return byScore != 0 ? byScore : root(b).compareTo(root(a));
    });
  return SshSuggestions(matching: matching, others: hosts.where((h) => score(h) == 0).toList(), addresses: addresses);
}

/// Bridges for the containers and machines inside a system, by the names Docker,
/// Podman, Kubernetes and libvirt give them. Nobody outside reaches it there.
bool isInnerInterface(String name) =>
    RegExp(r'^(lo|docker\d+|docker_gwbridge|br-[0-9a-f]{12}|veth.*|virbr\d+(-nic)?|podman\d+|cni.*|flannel.*|cali.*)$')
        .hasMatch(name);

final sshSuggestionsProvider = FutureProvider.autoDispose.family<SshSuggestions, MaintenanceTarget>((
  ref,
  target,
) async {
  final hosts = ref.watch(sshHostsProvider);
  final addresses = <String>[];
  if (target.kind == SystemKind.node) {
    final server = ref.read(activeServerProvider);
    final overview = await ref.read(overviewProvider.future);
    // The server address is this node only if there is no other one.
    if (server != null && !server.isDemo && overview.value.nodes.length <= 1) addresses.add(server.endpoint.host);
    try {
      final interfaces = await ref.read(nodeNetworkProvider(target.node!).future);
      // The one with the default route first: that is how it is reached.
      for (final i in [...interfaces.where((i) => i.gateway != null), ...interfaces.where((i) => i.gateway == null)]) {
        if (i.cidr?.split('/').first case final address? when address.isNotEmpty) addresses.add(address);
      }
    } on Object {
      // A missing suggestion is no problem.
    }
  } else if (target.guestRef case final guest?) {
    try {
      final reported = await ref.read(guestInterfacesProvider(guest).future);
      final outside = reported.where((i) => !isInnerInterface(i.name)).toList();
      // Only inner ones: better than nothing.
      final interfaces = outside.any((i) => i.ipv4.isNotEmpty || i.ipv6.isNotEmpty) ? outside : reported;
      for (final i in interfaces) {
        if (i.name == 'lo') continue;
        addresses.addAll(i.ipv4.map((a) => a.split('/').first).where((a) => !a.startsWith('127.')));
      }
      for (final i in interfaces) {
        if (i.name == 'lo') continue;
        // Link-local ones do not work without naming an interface.
        addresses.addAll(
          i.ipv6.map((a) => a.split('/').first.toLowerCase()).where((a) => a != '::1' && !a.startsWith('fe80')),
        );
      }
    } on Object {
      // Not every VM has a guest agent.
    }
  }
  return suggestSshHosts(hosts, name: target.name, addresses: addresses.toSet().toList());
});
