import 'dart:async';
import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/proxmox/proxmox.dart';
import '../data/files/file_host.dart';
import '../data/files/share_finder.dart';
import '../data/maintenance/target.dart';
import 'data_providers.dart';
import 'file_home.dart';
import 'providers.dart';
import 'ssh_suggestions.dart';

/// How a search is getting on.
enum ShareSearchState {
  /// There is nothing to search: no Proxmox server, or no connection to it.
  off,

  /// Proxmox is not reached at a private address, so the addresses of its
  /// systems could mean others here.
  away,
  running,
  done,
}

final class ShareSearch {
  const ShareSearch(this.state, [this.found = const []]);
  final ShareSearchState state;

  /// Confirmed ones first, by name.
  final List<FoundShare> found;
  bool get isRunning => state == ShareSearchState.running;
}

/// Replaced in tests.
final shareFinderProvider = Provider<ShareFinder>((ref) => const LiveShareFinder());

/// Looks for servers of SMB or WebDAV on the running systems of the active
/// server while somebody watches (ADR 0047). Uses the connection to Proxmox
/// that is there, and starts none.
final shareDiscoveryProvider = NotifierProvider.autoDispose.family<ShareDiscovery, ShareSearch, FileHostKind>(
  ShareDiscovery.new,
);

class ShareDiscovery extends Notifier<ShareSearch> {
  ShareDiscovery(this.kind);
  final FileHostKind kind;

  /// Systems looked at at the same time.
  static const _together = 6;
  int _generation = 0;

  @override
  ShareSearch build() {
    final server = ref.watch(
      activeServerProvider.select((s) => s == null || s.isDemo ? null : (id: s.id, host: s.endpoint.host)),
    );
    final generation = ++_generation;
    if (server == null) return const ShareSearch(ShareSearchState.off);
    if (!ref.read(sessionConnectedProvider)) {
      // Not watched once it runs: a short interruption must not start it anew.
      ref.listen(sessionConnectedProvider, (_, connected) {
        if (connected) ref.invalidateSelf();
      });
      return const ShareSearch(ShareSearchState.off);
    }
    scheduleMicrotask(() => unawaited(_run(generation, server.host)));
    return const ShareSearch(ShareSearchState.running);
  }

  void again() => ref.invalidateSelf();

  bool _stale(int generation) => !ref.mounted || generation != _generation;

  Future<void> _run(int generation, String server) async {
    if (_stale(generation)) return;
    try {
      final finder = ref.read(shareFinderProvider);
      if (!await finder.isNear(server)) {
        if (!_stale(generation)) state = const ShareSearch(ShareSearchState.away);
        return;
      }
      if (_stale(generation)) return;
      // Kept until the end: every system asks for it.
      final held = ref.listen(overviewProvider, (_, _) {});
      try {
        final overview = (await ref.read(overviewProvider.future)).value;
        if (_stale(generation)) return;
        final waiting = Queue.of(_running(overview));
        await Future.wait([for (var i = 0; i < _together; i++) _work(generation, finder, waiting)]);
      } finally {
        if (ref.mounted) held.close();
      }
    } on Object {
      // A missing suggestion is no problem.
    }
    if (!_stale(generation)) state = ShareSearch(ShareSearchState.done, state.found);
  }

  static Iterable<MaintenanceTarget> _running(ClusterOverview o) {
    final nodes = {for (final n in o.nodes) n.name: n.online};
    final guests = {for (final g in o.guests) g.vmid: g.isRunning};
    return SystemInventory.systemsOf(o).where((t) => (t.isGuest ? guests[t.vmid] : nodes[t.node]) ?? false);
  }

  Future<void> _work(int generation, ShareFinder finder, Queue<MaintenanceTarget> waiting) async {
    while (waiting.isNotEmpty && !_stale(generation)) {
      final target = waiting.removeFirst();
      try {
        final held = ref.listen(sshSuggestionsProvider(target), (_, _) {});
        final List<String> addresses;
        try {
          addresses = (await ref.read(sshSuggestionsProvider(target).future)).addresses;
        } finally {
          if (ref.mounted) held.close();
        }
        if (_stale(generation)) return;
        final found = await finder.look(kind, target.name, addresses);
        if (_stale(generation)) return;
        if (found.isNotEmpty) state = ShareSearch(state.state, _with(state.found, found));
      } on Object {
        // This one stays without a suggestion.
      }
    }
  }

  static List<FoundShare> _with(List<FoundShare> a, List<FoundShare> b) {
    final seen = <String>{};
    return [
      for (final f in [...a, ...b])
        // A cloud may be found through a proxy and at its own address.
        if (seen.add(f.address)) f,
    ]..sort((x, y) {
      if (x.confirmed != y.confirmed) return x.confirmed ? -1 : 1;
      return x.system.toLowerCase().compareTo(y.system.toLowerCase());
    });
  }
}
