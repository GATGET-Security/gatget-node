import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/docker/docker.dart';
import '../data/demo/demo_docker.dart';
import '../data/demo/demo_repository.dart';
import '../data/docker/backend.dart';
import '../data/maintenance/live_backend.dart';
import '../data/maintenance/target.dart';
import '../data/ssh/ssh_session.dart';
import 'maintenance_providers.dart';
import 'providers.dart';

/// Docker uses the ways the maintenance backend has to a system.
final dockerBackendProvider = Provider<DockerBackend>((ref) {
  final repo = ref.watch(noServerProvider) ? null : ref.watch(repositoryProvider);
  final maintenance = ref.watch(maintenanceBackendProvider);
  if (repo is DemoProxmoxRepository) return DemoDockerBackend(repo, maintenance);
  if (maintenance is LiveMaintenanceBackend) return LiveDockerBackend(maintenance.runner, reader: maintenance.reader);
  throw UnsupportedError('no way to Docker');
});

/// Docker on one system: what was seen last, and what goes on right now.
final class DockerView {
  const DockerView({this.inventory, this.loading = false, this.checking = false, this.error, this.busy = const {}});

  /// Kept in memory only.
  final DockerInventory? inventory;
  final bool loading;

  /// The registries are being asked.
  final bool checking;

  /// Why the last look did not work; [inventory] is older then.
  final Object? error;

  /// Containers and projects that are being started or stopped.
  final Set<DockerUnit> busy;

  DockerView copyWith({
    DockerInventory? inventory,
    bool? loading,
    bool? checking,
    Object? Function()? error,
    Set<DockerUnit>? busy,
  }) => DockerView(
    inventory: inventory ?? this.inventory,
    loading: loading ?? this.loading,
    checking: checking ?? this.checking,
    error: error == null ? this.error : error(),
    busy: busy ?? this.busy,
  );
}

/// Views by target key. Rebuilt with the active server: what a server's
/// systems answered never shows up under another one.
final dockerProvider = NotifierProvider<DockerController, Map<String, DockerView>>(DockerController.new);

final dockerViewProvider = Provider.autoDispose.family<DockerView, String>(
  (ref, key) => ref.watch(dockerProvider.select((m) => m[key])) ?? const DockerView(),
);

class DockerController extends Notifier<Map<String, DockerView>> {
  @override
  Map<String, DockerView> build() {
    ref.watch(activeServerProvider.select((s) => s?.id));
    ref.watch(sessionConnectedProvider);
    return const {};
  }

  final _running = <String, Future<void>>{};

  /// Empty without a Proxmox server.
  String get _serverId => ref.read(activeServerProvider)?.id ?? '';
  DockerView _view(String key) => state[key] ?? const DockerView();

  void _put(String server, String key, DockerView Function(DockerView) f) {
    if (ref.mounted && _serverId == server) state = {...state, key: f(_view(key))};
  }

  /// Looks at Docker on [target]; with [updates] the system asks the
  /// registries. Never throws: a problem is kept in the view. A second call
  /// waits for the first; it only looks again if that did not ask for updates.
  Future<void> load(MaintenanceTarget target, {bool updates = false, SshPrompter? prompter}) async {
    final server = _serverId;
    final id = '$server|${target.key}';
    if (_running[id] case final running?) {
      final enough = !updates || _view(target.key).checking;
      await running;
      if (enough || !ref.mounted || _serverId != server) return;
    }
    final future = _load(server, target, updates: updates, prompter: prompter);
    _running[id] = future;
    try {
      await future;
    } finally {
      if (identical(_running[id], future)) unawaited(_running.remove(id));
    }
  }

  Future<void> _load(String server, MaintenanceTarget target, {required bool updates, SshPrompter? prompter}) async {
    final key = target.key;
    final records = ref.read(maintenanceRecordsProvider(recordsScope(server, key)).notifier);
    _put(server, key, (v) => v.copyWith(loading: true, checking: updates));
    try {
      final seen = await ref.read(dockerBackendProvider).inventory(target, updates: updates, prompter: prompter);
      final inventory = seen.withChecksOf(_serverId == server ? _view(key).inventory : null);
      _put(server, key, (v) => v.copyWith(inventory: inventory, loading: false, checking: false, error: () => null));
      await records.change((r) {
        var summary = inventory.summary;
        // A look without asking the registries does not know less than before.
        if (summary.updates == null && inventory.state == DockerState.ok) {
          if (r.docker[key] case final old?) summary = summary.withUpdatesOf(old);
        }
        return r.copyWith(docker: {...r.docker, key: summary});
      });
    } on Object catch (e) {
      _put(server, key, (v) => v.copyWith(loading: false, checking: false, error: () => e));
    }
  }

  /// Starts, stops or restarts [unit], or removes a kept container. Sent
  /// once. Afterwards the state is read again, whatever the answer was.
  /// Whether containers there are being started, stopped or removed.
  bool isBusy(MaintenanceTarget target) => _view(target.key).busy.isNotEmpty;

  Future<DockerActionResult> act(
    MaintenanceTarget target,
    DockerUnit unit,
    DockerAction action, {
    required String serverId,
    SshPrompter? prompter,
  }) async {
    if (serverId != _serverId) throw const ServerChangedException();
    final view = _view(target.key);
    final ident = view.inventory?.ident;
    if (ident == null) throw const UpdateNotStarted(NotStartedReason.checkAgain);
    if (view.busy.contains(unit) ||
        ref.read(maintenanceViewProvider).openJobOf(target.key) != null ||
        ref.read(maintenanceProvider).starting.contains(target.key)) {
      return const DockerActionResult(DockerActionOutcome.busy);
    }
    _put(serverId, target.key, (v) => v.copyWith(busy: {...v.busy, unit}));
    try {
      final result = await ref.read(dockerBackendProvider).act(target, unit, action, ident: ident, prompter: prompter);
      if (ref.mounted && _serverId == serverId) await load(target);
      return result;
    } finally {
      _put(serverId, target.key, (v) => v.copyWith(busy: {...v.busy}..remove(unit)));
    }
  }
}

/// CPU and memory of the running containers, renewed while it is shown.
final dockerStatsProvider = FutureProvider.autoDispose.family<Map<String, DockerStats>, MaintenanceTarget>((
  ref,
  target,
) async {
  final foreground = ref.read(appForegroundProvider);
  final timer = Timer(dockerStatsInterval, () {
    if (foreground.value) ref.invalidateSelf();
  });
  ref.onDispose(timer.cancel);
  void resumed() {
    if (foreground.value && !timer.isActive) ref.invalidateSelf();
  }

  foreground.addListener(resumed);
  ref.onDispose(() => foreground.removeListener(resumed));
  return ref.watch(dockerBackendProvider).stats(target);
}, retry: (_, _) => null);

const dockerStatsInterval = Duration(seconds: 15);

final dockerLogsProvider = FutureProvider.autoDispose
    .family<List<String>, ({MaintenanceTarget target, String containerId, int lines})>(
      (ref, a) => ref.watch(dockerBackendProvider).logs(a.target, a.containerId, lines: a.lines),
      retry: (_, _) => null,
    );
