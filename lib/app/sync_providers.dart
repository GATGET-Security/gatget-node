import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/sync/sync.dart';
import '../data/demo/demo_files.dart';
import '../data/files/file_host.dart';
import '../data/ssh/ssh_session.dart';
import '../data/sync/sync_files.dart';
import '../data/sync/sync_pair.dart';
import '../data/sync/sync_platform.dart';
import 'container_files.dart';
import 'file_connections.dart';
import 'providers.dart';
import 'ssh_providers.dart' show demoModeProvider;
import 'sync_runner.dart';

const _pairsKey = 'sync.pairs';

final syncPlatformProvider = Provider<SyncPlatform>(
  (ref) => Platform.isAndroid && !ref.watch(demoModeProvider) ? const AndroidSyncPlatform() : NoSyncPlatform(),
);

final syncFilesProvider = Provider<SyncFiles>((ref) {
  final platform = ref.watch(syncPlatformProvider);
  return platform is AndroidSyncPlatform ? DiskSyncFiles(platform.directory) : MemorySyncFiles();
});

final syncRunnerProvider = Provider<SyncRunner>(
  (ref) => SyncRunner(
    connections: ref.watch(fileConnectionsProvider),
    host: (id) => ref.read(fileHostsProvider).byId(id),
    files: ref.watch(syncFilesProvider),
    platform: ref.watch(syncPlatformProvider),
  ),
);

/// The folders the user keeps the same. The demo has its own, which are gone
/// with it.
final syncPairsProvider = NotifierProvider<SyncPairs, List<SyncPair>>(SyncPairs.new);

class SyncPairs extends Notifier<List<SyncPair>> {
  bool get _demo => ref.read(demoModeProvider);

  @override
  List<SyncPair> build() => ref.watch(demoModeProvider)
      ? DemoShares.pairs
      : SyncPair.decodeList(ref.read(keyValueStoreProvider).getString(_pairsKey));

  /// How many pairs have a folder on one of [hosts].
  int using(Set<String> hosts) =>
      state.where((p) => hosts.contains(p.left.hostId) || hosts.contains(p.right.hostId)).length;

  SyncPair? byId(String id) => state.where((p) => p.id == id).firstOrNull;

  Future<void> _set(List<SyncPair> pairs) async {
    if (!_demo) await ref.read(keyValueStoreProvider).setString(_pairsKey, SyncPair.encodeList(pairs));
    state = pairs;
    await ref.read(syncPlatformProvider).schedule(pairs);
  }

  /// Android forgets the schedule with an update that did not come from here,
  /// or when the data of the app was moved.
  Future<void> announce() async {
    if (!_demo) await ref.read(syncPlatformProvider).schedule(state);
  }

  Future<void> save(SyncPair pair) async {
    final old = byId(pair.id);
    if (old != null && !old.sameFolders(pair)) await ref.read(syncFilesProvider).forget(pair.id, history: false);
    await _set(old == null ? [...state, pair] : [for (final p in state) p.id == pair.id ? pair : p]);
  }

  /// Forgets the pair. The files on both sides stay as they are.
  Future<void> remove(String id) async {
    ref.read(syncProvider.notifier).stop(id);
    await _set([
      for (final p in state)
        if (p.id != id) p,
    ]);
    await ref.read(syncFilesProvider).forget(id);
  }
}

final syncRunsProvider = FutureProvider.autoDispose.family<List<SyncRun>, String>(
  (ref, id) => ref.watch(syncFilesProvider).runs(id),
);

/// Conflicts of the last runs that nobody has decided yet.
final syncWaitingProvider = Provider<int>(
  (ref) => ref
      .watch(syncPairsProvider)
      .fold(0, (n, p) => n + (ref.watch(syncRunsProvider(p.id)).value?.firstOrNull?.report?.open ?? 0)),
);

enum SyncPhase { idle, comparing, ready, running }

/// What is going on with a pair right now.
final class SyncView {
  const SyncView({
    this.phase = SyncPhase.idle,
    this.left = 0,
    this.right = 0,
    this.progress = const SyncProgress(),
    this.plan,
    this.error,
  });

  final SyncPhase phase;

  /// Entries seen so far on each side.
  final int left;
  final int right;
  final SyncProgress progress;

  /// What would be done, for [SyncPhase.ready].
  final SyncPlan? plan;

  /// Why the last attempt of the user ended.
  final Object? error;

  bool get isBusy => phase == SyncPhase.comparing || phase == SyncPhase.running;
}

final syncProvider = NotifierProvider<SyncController, Map<String, SyncView>>(SyncController.new);

class SyncController extends Notifier<Map<String, SyncView>> {
  final _stoppers = <String, SyncStopper>{};
  DateTime Function() clock = DateTime.now;

  @override
  Map<String, SyncView> build() {
    ref
      ..watch(syncRunnerProvider)
      ..onDispose(() {
        for (final s in _stoppers.values) {
          s.stop();
        }
        _stoppers.clear();
      });
    return const {};
  }

  SyncView of(String id) => state[id] ?? const SyncView();

  void _show(String id, SyncView view) {
    if (ref.mounted) state = {...state, id: view};
  }

  /// Nothing is changed by that, except what a broken run left.
  Future<void> compare(SyncPair pair, {SshPrompter? prompter}) async {
    if (of(pair.id).isBusy) return;
    final stopper = _stoppers[pair.id] = SyncStopper();
    _show(pair.id, const SyncView(phase: SyncPhase.comparing));
    try {
      final plan = await ref
          .read(syncRunnerProvider)
          .compare(
            pair,
            prompter: prompter,
            stopper: stopper,
            onProgress: (l, r) => _show(pair.id, SyncView(phase: SyncPhase.comparing, left: l, right: r)),
          );
      _show(pair.id, SyncView(phase: SyncPhase.ready, plan: plan));
    } on Object catch (e) {
      _show(pair.id, SyncView(error: stopper.isStopped ? null : e));
    } finally {
      _stoppers.remove(pair.id);
    }
  }

  /// Does what the user has [seen], or whatever there is to do unless it is
  /// alarming.
  Future<SyncRun?> run(
    SyncPair pair, {
    SyncPlan? seen,
    Map<String, SyncChoice> choices = const {},
    SshPrompter? prompter,
    bool scheduled = false,
  }) async {
    if (of(pair.id).isBusy) return null;
    final stopper = _stoppers[pair.id] = SyncStopper();
    _show(pair.id, SyncView(phase: seen == null ? SyncPhase.comparing : SyncPhase.running));
    Object? error;
    SyncRun? run;
    try {
      run = await ref
          .read(syncRunnerProvider)
          .run(
            pair,
            seen: seen,
            choices: choices,
            scheduled: scheduled,
            prompter: prompter,
            stopper: stopper,
            onCompare: (l, r) => _show(pair.id, SyncView(phase: SyncPhase.comparing, left: l, right: r)),
            onProgress: (p) => _show(pair.id, SyncView(phase: SyncPhase.running, progress: p)),
            onError: (e) => error = e,
          );
    } on Object catch (e) {
      error = e;
    } finally {
      _stoppers.remove(pair.id);
      _show(pair.id, SyncView(error: scheduled || stopper.isStopped ? null : error));
      if (ref.mounted) ref.invalidate(syncRunsProvider(pair.id));
    }
    return run;
  }

  void stop(String id) => _stoppers[id]?.stop();

  /// Drops a plan nobody wants any more.
  void leave(String id) {
    if (!ref.mounted) return;
    if (of(id).phase == SyncPhase.ready || of(id).error != null) _show(id, const SyncView());
  }

  bool _ticking = false;

  /// While the app is open it keeps to the schedule itself: Android may be
  /// late, and does not know the servers behind the tunnel of the app.
  Future<void> tick() async {
    if (_ticking || ref.read(demoModeProvider)) return;
    _ticking = true;
    try {
      final hosts = ref.read(fileHostsProvider);
      for (final pair in ref.read(syncPairsProvider)) {
        final every = pair.schedule.every;
        if (every == null || of(pair.id).phase != SyncPhase.idle) continue;
        if (hosts.byId(pair.left.hostId) == null || hosts.byId(pair.right.hostId) == null) continue;
        if (!isDue(await ref.read(syncFilesProvider).runs(pair.id), every, clock())) continue;
        final now = await ref.read(syncPlatformProvider).conditions();
        if (pair.schedule.unmetered && !now.unmetered || pair.schedule.charging && !now.charging) continue;
        if (!ref.mounted) return;
        await run(pair, scheduled: true);
      }
    } finally {
      _ticking = false;
    }
  }

  static bool isDue(List<SyncRun> runs, Duration every, DateTime now) {
    if (runs.isEmpty) return true;
    final last = now.difference(runs.first.at);
    // The clock was set back.
    if (last.isNegative) return true;
    final waits = switch (runs.first.stop) {
      SyncStop.offline || SyncStop.lost || SyncStop.noHost || SyncStop.cancelled => const Duration(minutes: 15),
      _ => every,
    };
    return last >= (waits < every ? waits : every);
  }
}
