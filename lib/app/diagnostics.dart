import 'dart:io' show Platform;
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../data/diagnostics/diagnostics_log.dart';
import '../data/repository.dart';
import '../features/terminal/terminal_sessions.dart';
import 'data_providers.dart';
import 'network_watch.dart';
import 'providers.dart';
import 'ssh_providers.dart';
import 'updates.dart';
import 'vpn_profiles.dart';

/// The local diagnostics log (see [DiagnosticsLog]).
final diagnosticsLogProvider = Provider<DiagnosticsLog>((ref) {
  final log = DiagnosticsLog(ref.watch(keyValueStoreProvider));
  // Every name the app knows is masked in messages, including single-label
  // host names that no pattern would recognise.
  log.knownNames = () sync* {
    for (final p in ref.read(serversProvider).profiles) {
      yield p.name;
      yield p.host;
      if (p.username != null) yield p.username!;
    }
    for (final v in ref.read(vpnProfilesProvider)) {
      yield v.name;
      for (final p in v.config.peers) {
        if (p.endpoint case final e?) yield e.host;
      }
    }
    for (final h in savedSshHosts(ref.read(keyValueStoreProvider))) {
      yield h.name;
      yield h.host;
      yield h.username;
    }
    // Only when already loaded: reading it must not start a request.
    final overview = ref.read(overviewProvider.exists) ? ref.read(overviewProvider).value?.value : null;
    if (overview != null) {
      for (final n in overview.nodes) {
        yield n.name;
      }
      for (final g in overview.guests) {
        yield g.name;
      }
    }
  };
  return log;
});

/// Sends uncaught Flutter and platform errors to [log] as well as to the
/// previous handlers.
void installErrorHooks(DiagnosticsLog log) {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    log.error('flutter', details.exception, details.stack);
    previous?.call(details);
  };
  final platformPrevious = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    log.error('uncaught', error, stack);
    return platformPrevious?.call(error, stack) ?? false;
  };
}

/// Writes state changes of the connection, the network and the terminals to
/// the diagnostics log. Only states and error descriptions: no terminal
/// content, no names (those are masked anyway).
final diagnosticsRecorderProvider = Provider<void>((ref) {
  final log = ref.watch(diagnosticsLogProvider);

  ref.listen(sessionProvider, (previous, next) {
    if (previous.runtimeType == next.runtimeType) return;
    final kind = next.profile?.isDemo ?? false ? 'demo' : 'server';
    switch (next) {
      case SessionConnecting():
        log.info('session', 'connecting to $kind');
      case SessionConnected():
        log.info('session', 'connected to $kind');
      case SessionNeedsPassword(:final error):
        log.info('session', error == null ? 'password needed' : 'password rejected');
      case SessionNeedsTfa():
        log.info('session', 'second factor needed');
      case SessionFailed(:final error):
        log.error('session', error);
      case SessionIdle():
        log.info('session', 'no active server');
    }
  });

  ref.listen(networkStatusProvider, (previous, next) {
    if (previous?.changes == next.changes) return;
    log.info('network', next.online ? 'network changed (online)' : 'network lost (offline)');
  });

  final labels = <String, String>{};
  final states = <String, String>{};
  var counter = 0;
  ref.listen(terminalSessionsProvider, (_, next) {
    final open = <String>{};
    for (final tab in next.tabs) {
      open.add(tab.id);
      // An anonymous label per tab: kind and a running number, no target.
      final label = labels.putIfAbsent(tab.id, () => '${_targetKind(tab.target)} #${++counter}');
      final state = _tabState(tab);
      if (states[tab.id] == state) continue;
      states[tab.id] = state;
      final error = tab.error;
      if (error != null) {
        log.error('terminal', error);
        log.warning('terminal', '$label: failed');
      } else {
        log.add(
          tab.interrupted || tab.gaveUp || tab.quiet ? DiagLevel.warning : DiagLevel.info,
          'terminal',
          '$label: $state',
        );
      }
    }
    for (final id in states.keys.toList()) {
      if (!open.contains(id)) {
        log.info('terminal', '${labels[id]}: tab closed');
        states.remove(id);
        labels.remove(id);
      }
    }
  });
});

String _targetKind(TerminalTarget target) => switch (target) {
  NodeShellTarget() => 'node shell',
  NodeUpgradeTarget() => 'node upgrade console',
  GuestConsoleTarget(:final guest) => '${guest.type.apiName} console',
  SshTarget() => 'ssh',
};

String _tabState(TerminalTab tab) {
  if (tab.error != null) return 'error';
  if (tab.connecting) return tab.interrupted ? 'reconnecting' : 'connecting';
  if (tab.interrupted) return 'connection lost, waiting to reconnect';
  if (tab.gaveUp) return 'gave up reconnecting until the network changes';
  if (tab.closed) return 'session ended';
  if (tab.quiet) {
    final confirmed = tab.session?.confirmed ?? false;
    return confirmed ? 'connected, console silent (no output yet)' : 'connected, console not confirmed by server';
  }
  return 'connected';
}

/// The log entries, refreshed on every change.
final diagnosticEventsProvider = StreamProvider.autoDispose<List<DiagnosticEvent>>((ref) async* {
  final log = ref.watch(diagnosticsLogProvider);
  yield log.events;
  await for (final _ in log.changes) {
    yield log.events;
  }
});

/// The header lines of an exported report: versions and coarse app state,
/// counts only.
Future<Map<String, String>> diagnosticsHeader(
  T Function<T>(ProviderListenable<T> provider) read, {
  required String locale,
}) async {
  final info = await read(packageInfoProvider.future).then<PackageInfo?>((i) => i, onError: (_) => null);
  final system = await read(platformBridgeProvider).systemInfo();
  final servers = read(serversProvider).profiles;
  final session = read(sessionProvider);
  final kind = session.profile?.isDemo ?? false ? 'demo' : 'server';
  return {
    'Created': '${DateTime.now().toUtc().toIso8601String().substring(0, 19).replaceFirst('T', ' ')} Z',
    'App': info == null ? 'unknown' : '${info.version} (build ${info.buildNumber})',
    'System': system ?? Platform.operatingSystem,
    'Language': locale,
    'Servers': '${servers.length} (${servers.where((p) => p.isDemo).length} demo)',
    'Connection': switch (session) {
      SessionIdle() => 'none',
      SessionConnecting() => 'connecting to $kind',
      SessionConnected() => 'connected to $kind',
      SessionNeedsPassword() => 'password needed',
      SessionNeedsTfa() => 'second factor needed',
      SessionFailed() => 'failed',
    },
    'Network': read(networkStatusProvider).online ? 'online' : 'offline',
    'Terminal tabs': '${read(terminalSessionsProvider).tabs.length}',
  };
}
