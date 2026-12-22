import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/proxmox/proxmox.dart';
import '../features/terminal/terminal_sessions.dart';
import 'data_providers.dart';
import 'diagnostics.dart';
import 'maintenance_providers.dart';
import 'providers.dart';
import 'remote_access.dart';

/// Describes the device's current network as a set of route identities;
/// an empty set means no network at all.
typedef NetworkProbe = Future<Set<String>> Function();

/// Reads the local interfaces (no traffic, no permission needed).
///
/// IPv4 addresses are used as they are. For IPv6 only the /64 prefix
/// counts, because temporary privacy addresses rotate on the same network.
Future<Set<String>> probeInterfaces() async {
  try {
    final interfaces = await NetworkInterface.list(includeLinkLocal: false);
    return {
      for (final i in interfaces)
        for (final a in i.addresses) '${i.name}|${networkIdentity(a)}',
    };
  } on Object {
    return const {};
  }
}

String networkIdentity(InternetAddress a) {
  if (a.type != InternetAddressType.IPv6) return a.address;
  final raw = a.rawAddress;
  final prefix = StringBuffer();
  for (var i = 0; i < 8; i += 2) {
    prefix.write('${(raw[i] << 8 | raw[i + 1]).toRadixString(16)}:');
  }
  return '$prefix:/64';
}

final networkProbeProvider = Provider<NetworkProbe>((_) => probeInterfaces);

final class NetworkStatus {
  const NetworkStatus({this.online = true, this.changes = 0});

  final bool online;

  /// Counts detected changes (Wi-Fi ↔ mobile data, VPN up/down, offline).
  final int changes;
}

final networkStatusProvider = NotifierProvider<NetworkStatusController, NetworkStatus>(NetworkStatusController.new);

class NetworkStatusController extends Notifier<NetworkStatus> {
  Set<String>? _last;

  @override
  NetworkStatus build() => const NetworkStatus();

  /// Compares the network with the last check; returns whether it changed.
  Future<bool> check() async {
    final now = await ref.read(networkProbeProvider)();
    if (!ref.mounted) return false;
    final before = _last;
    _last = now;
    if (before == null || (before.length == now.length && before.containsAll(now))) return false;
    state = NetworkStatus(online: now.isNotEmpty, changes: state.changes + 1);
    return true;
  }
}

/// Connection errors that are worth retrying once the network is back.
bool isConnectionProblem(Object error) => error is ProxmoxConnectionException || error is ServerPathException;

/// Watches the network while the app is in the foreground and recovers
/// after changes or a longer pause:
///
/// * drops pooled HTTP connections (they would hang on the old route),
/// * reloads the overview, or reconnects a session that failed offline,
/// * probes open terminal sessions and resumes interrupted ones.
class NetworkWatcher extends ConsumerStatefulWidget {
  const NetworkWatcher({super.key, required this.child, this.interval = const Duration(seconds: 5)});

  final Widget child;
  final Duration interval;

  /// Pauses shorter than this need no recovery.
  static const resumeThreshold = Duration(seconds: 30);

  @override
  ConsumerState<NetworkWatcher> createState() => _NetworkWatcherState();
}

class _NetworkWatcherState extends ConsumerState<NetworkWatcher> with WidgetsBindingObserver {
  Timer? _timer;
  DateTime? _pausedAt;
  bool _recovering = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Another way to the server, or the first one after none.
    ref
      ..listenManual(remoteAccessProvider.select((s) => s.route), (_, _) => unawaited(_recover(online: true)))
      ..listenManual(remoteAccessProvider.select((s) => s.path.usable), (_, usable) {
        if (usable) unawaited(_recover(online: true));
      });
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _timer ??= Timer.periodic(widget.interval, (_) => unawaited(_check()));
    unawaited(_check());
  }

  Future<void> _check() async {
    final changed = await ref.read(networkStatusProvider.notifier).check();
    if (changed && mounted) unawaited(_recover(online: ref.read(networkStatusProvider).online));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        _pausedAt ??= DateTime.now();
        ref.read(appForegroundProvider).value = false;
        _timer?.cancel();
        _timer = null;
      case AppLifecycleState.resumed:
        final pausedAt = _pausedAt;
        _pausedAt = null;
        ref.read(appForegroundProvider).value = true;
        if (pausedAt != null && DateTime.now().difference(pausedAt) >= NetworkWatcher.resumeThreshold) {
          final seconds = DateTime.now().difference(pausedAt).inSeconds;
          ref.read(diagnosticsLogProvider).info('app', 'resumed after $seconds s, refreshing connections');
          unawaited(_recover(online: true));
        }
        _start();
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  void _resetConnections() {
    final session = ref.read(sessionProvider);
    if (session is! SessionConnected) return;
    session.repository.resetConnections();
    ref.read(maintenanceBackendProvider).resetConnections();
  }

  Future<void> _recover({required bool online}) async {
    _resetConnections();
    if (_recovering) return;
    if (ref.read(remoteAccessProvider).path != ServerPath.none) {
      // First the way to the server, perhaps through the VPN.
      _recovering = true;
      try {
        await ref.read(remoteAccessProvider.notifier).settled();
      } finally {
        _recovering = false;
      }
      if (!mounted) return;
      _resetConnections();
    }
    final session = ref.read(sessionProvider);
    ref.read(terminalSessionsProvider.notifier).onNetworkChanged(online: online);
    if (!online) return;
    switch (session) {
      // A certificate that did not match may have been somebody else's: the
      // way to the server has identified it by now.
      case SessionFailed(:final error)
          when isConnectionProblem(error) ||
              (error is ProxmoxCertificateException && ref.read(remoteAccessProvider).path.usable):
        unawaited(ref.read(sessionProvider.notifier).reconnect());
      case SessionConnected():
        ref.invalidate(overviewProvider);
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
