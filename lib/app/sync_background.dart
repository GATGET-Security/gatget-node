import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/ssh/ssh_host.dart';
import '../data/storage/stores.dart';
import '../data/sync/sync_pair.dart';
import '../data/sync/sync_platform.dart';
import 'container_files.dart';
import 'file_connections.dart';
import 'providers.dart';
import 'ssh_providers.dart';
import 'sync_providers.dart';
import 'sync_runner.dart';

/// One scheduled run. There is no screen: nobody confirms a host key, enters
/// a password or decides a conflict, so all of that is left alone. No Proxmox
/// server is contacted, and the tunnel of the app is not started (ADR 0024):
/// containers and servers behind it are synchronised while the app is open.
Future<void> runScheduledSync(KeyValueStore store) async {
  const platform = AndroidSyncPlatform();
  var again = false;
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      keyValueStoreProvider.overrideWithValue(store),
      leftoversStoreProvider.overrideWithValue(null),
      demoModeProvider.overrideWithValue(false),
      containerHostsProvider.overrideWithBuild((_, _) => const <SshHost>[]),
    ],
  );
  try {
    final id = await platform.job();
    final pair = id == null ? null : container.read(syncPairsProvider.notifier).byId(id);
    final every = pair?.schedule.every;
    if (pair == null || every == null) return;
    final stopper = SyncStopper();
    platform.onStop(stopper.stop);
    final runs = await container.read(syncFilesProvider).runs(pair.id);
    // The open app may have done it already.
    if (!SyncController.isDue(runs, every * 0.8, DateTime.now())) return;
    final run = await container.read(syncRunnerProvider).run(pair, scheduled: true, prompter: null, stopper: stopper);
    again = run.stop == SyncStop.lost;
  } on SyncBusyException {
    again = true;
  } on Object {
    // Without a screen there is nobody to tell. The history has it.
  } finally {
    container.dispose();
    await platform.done(again: again);
  }
}
