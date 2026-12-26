import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/proxmox/proxmox.dart';
import '../core/vpn/vpn.dart';
import '../data/servers/server_profile.dart';
import '../data/vpn/vpn_platform.dart';
import '../data/vpn/vpn_profile.dart';
import '../features/terminal/terminal_sessions.dart';
import 'data_providers.dart';
import 'file_transfers.dart';
import 'sync_providers.dart';
import 'diagnostics.dart';
import 'maintenance_providers.dart';
import 'providers.dart';
import 'restart_providers.dart';
import 'vpn_profiles.dart';

// The automatic connection to the active server (docs/adr/0024).
//
// The own VPN always comes last: a server that answers directly, or through
// the VPN of another app, is used that way. "Answers" means that the server
// proved itself with its certificate, so a stranger at the same private
// address in another network never counts as home.

/// How the active server is reached right now.
enum ServerPath {
  /// Nothing to say: the demo, or a server without a VPN profile.
  none,
  checking,
  local,

  /// Without a VPN, over the internet.
  direct,

  /// The own tunnel is being set up.
  starting,
  tunnel,

  /// Through the VPN of another app.
  otherVpn,

  /// Another VPN is running, and the server is not behind it.
  blocked,
  unreachable;

  bool get usable => this == local || this == direct || this == tunnel || this == otherVpn;
  bool get pending => this == checking || this == starting;
}

/// Why the server is not reached.
enum PathProblem {
  offline,
  otherVpn,

  /// The same for a server without an own VPN profile.
  otherVpnOnly,

  /// Another VPN took the place of the own one.
  displaced,

  /// Android wants to ask the user before the VPN may start.
  consent,

  /// The user disconnected by hand, here or in the settings of Android.
  paused,

  /// The automatic connection is turned off.
  autoOff,
  keysMissing,
  config,
  dns,
  service,

  /// The VPN server does not answer.
  handshake,

  /// The VPN works, but the server does not answer behind it.
  behindTunnel,

  /// Something else has the address of the server, here or behind the VPN.
  foreign,
  foreignBehindTunnel,
}

/// The server cannot be reached now, and nothing was sent to it.
final class ServerPathException implements Exception {
  const ServerPathException(this.problem);

  /// `null`: it simply does not answer.
  final PathProblem? problem;

  @override
  String toString() => 'ServerPathException(${problem?.name ?? 'unreachable'})';
}

final class RemoteAccess {
  const RemoteAccess({
    this.path = ServerPath.none,
    this.problem,
    this.network = const NetworkSnapshot(),
    this.serverId,
    this.vpnId,
    this.route = 0,
    this.tunnelSince,
  });

  final ServerPath path;
  final PathProblem? problem;
  final NetworkSnapshot network;

  /// The server [path] is about.
  final String? serverId;

  /// The VPN profile the user connected without a Proxmox server.
  final String? vpnId;

  /// Increases when connections have to be made anew.
  final int route;
  final DateTime? tunnelSince;
}

/// Waiting times. Shorter in tests.
final class RemoteAccessTiming {
  const RemoteAccessTiming({
    this.settle = const Duration(milliseconds: 1500),
    this.probe = const Duration(milliseconds: 2500),
    this.retry = const Duration(milliseconds: 700),
    this.tunnelUp = const Duration(seconds: 12),
    this.hold = const Duration(seconds: 4),
    this.flapHold = const Duration(seconds: 30),
    this.flapWindow = const Duration(minutes: 2),
    this.busyRecheck = const Duration(seconds: 20),
    this.retries = const [Duration(seconds: 20), Duration(seconds: 60)],
    this.serverRecheck = const Duration(seconds: 15),
    this.serverRechecks = 40,
    this.blockedPoll = const Duration(seconds: 5),
    this.otherGone = const Duration(seconds: 15),
    this.slowOther = const Duration(minutes: 1),
    this.lost = const [Duration(seconds: 1), Duration(milliseconds: 2500)],
    this.idleStop = const Duration(minutes: 2),
    this.busyStop = const Duration(minutes: 30),
    this.fresh = const Duration(seconds: 5),
  });

  /// Networks come and go in several steps; wait until it is quiet.
  final Duration settle;
  final Duration probe;
  final Duration retry;

  /// How long the tunnel may take until the server answers behind it.
  final Duration tunnelUp;

  /// How long the server must answer directly before the tunnel stops, and
  /// how long shortly after it had to start.
  final Duration hold;
  final Duration flapHold;
  final Duration flapWindow;
  final Duration busyRecheck;

  /// Further attempts after a failed one. Then only a change of the network
  /// or the user leads to another.
  final List<Duration> retries;
  final Duration serverRecheck;
  final int serverRechecks;
  final Duration blockedPoll;

  /// How long another VPN must be gone before the own one may start by
  /// itself. One that only connects again would otherwise lose its place.
  final Duration otherGone;

  /// How long after the end of the tunnel another VPN still explains it.
  final Duration slowOther;

  /// When to look what ended the tunnel.
  final List<Duration> lost;

  /// How long the tunnel stays while the app is in the background.
  final Duration idleStop;
  final Duration busyStop;
  final Duration fresh;
}

final remoteAccessTimingProvider = Provider<RemoteAccessTiming>((_) => const RemoteAccessTiming());

/// Asks who answers at a server's address on the current route.
typedef RouteProbe = Future<ServerAnswer> Function(ServerProfile server, Duration timeout);

final routeProbeProvider = Provider<RouteProbe>((ref) {
  final connector = ref.watch(serverConnectorProvider);
  return (server, timeout) async {
    try {
      final cert = await connector.probeCertificate(server.endpoint).timeout(timeout);
      final pin = server.pinnedFingerprint;
      final known = pin == null ? cert.systemTrusted : normalizeFingerprint(pin) == cert.sha256;
      return known ? ServerAnswer.match : ServerAnswer.foreign;
    } on TlsException {
      return ServerAnswer.foreign;
    } on Object {
      return ServerAnswer.unreachable;
    }
  };
});

/// Whether something is going on that a change of the route would break.
final connectionBusyProvider = Provider<bool Function()>(
  (ref) =>
      () =>
          ref.read(terminalSessionsProvider).tabs.any((t) => t.session != null) ||
          ref.read(openConsolesProvider) > 0 ||
          ref.read(pendingActionsProvider).isNotEmpty ||
          ref.read(restartProvider).values.any((r) => r.phase.isActive) ||
          ref.read(maintenanceProvider).checking.isNotEmpty ||
          ref.read(maintenanceProvider).starting.isNotEmpty ||
          ref.read(fileTransfersProvider).any((t) => t.status.isActive) ||
          ref.read(syncProvider).values.any((v) => v.isBusy),
);

/// Number of VM consoles on the screen.
final openConsolesProvider = NotifierProvider<OpenConsoles, int>(OpenConsoles.new);

class OpenConsoles extends Notifier<int> {
  @override
  int build() => 0;
  void opened() => state++;
  void closed() => state--;
}

/// Outcome of a connection test.
final class VpnTestResult {
  const VpnTestResult({this.start = TunnelStart.up, this.answer, this.handshake = false, this.problem});
  final TunnelStart start;
  final ServerAnswer? answer;
  final bool handshake;
  final PathProblem? problem;

  bool get ok => answer == ServerAnswer.match;
}

enum _Trigger { session, network, resume, user, timer }

final class _Outdated implements Exception {
  const _Outdated();
}

/// The way to the server for the screens. The controller says nothing about
/// servers without a VPN profile; for them the state of the session and of
/// the network tells the same.
final connectionStatusProvider = Provider.autoDispose<({ServerPath path, PathProblem? problem})>((ref) {
  final access = ref.watch(remoteAccessProvider);
  if (access.path != ServerPath.none) return (path: access.path, problem: access.problem);
  final session = ref.watch(sessionProvider);
  final server = session.profile;
  const nothing = (path: ServerPath.none, problem: null);
  if (server == null || server.isDemo || !ref.watch(vpnPlatformProvider).supported) return nothing;
  final net = access.network;
  switch (session) {
    case SessionConnected():
      if (net.otherVpnCoversApp) return (path: ServerPath.otherVpn, problem: null);
      return (path: net.near && looksLocal(server.host) ? ServerPath.local : ServerPath.direct, problem: null);
    case SessionFailed(:final error) when error is ProxmoxConnectionException:
      if (!net.online) return (path: ServerPath.unreachable, problem: PathProblem.offline);
      if (net.otherVpn) return (path: ServerPath.blocked, problem: PathProblem.otherVpnOnly);
      return (path: ServerPath.unreachable, problem: null);
    default:
      return nothing;
  }
});

final remoteAccessProvider = NotifierProvider<RemoteAccessController, RemoteAccess>(RemoteAccessController.new);

/// Decides how to reach the active server, and runs the tunnel for it.
///
/// One check at a time. Whatever changes meanwhile makes the running check
/// outdated, and another one follows.
class RemoteAccessController extends Notifier<RemoteAccess> {
  StreamSubscription<VpnEvent>? _events;
  Timer? _timer, _settle, _background;
  Future<void>? _running;

  /// Set while it is unclear who ended the tunnel.
  Future<void>? _lost;
  _Trigger? _next;
  int _epoch = 0, _runEpoch = -1;
  DateTime? _checkedAt;

  /// The user connected by hand: the tunnel stays, even at home.
  bool _forced = false;

  /// The profile the user connected without a Proxmox server. There is
  /// nobody to ask for on the other side, so nothing starts by itself.
  String? _byHand;

  /// The user decided to replace the other VPN, once.
  bool _replaceOther = false;
  bool _displaced = false;
  bool _testing = false, _held = false;

  /// The profile under test, and whether its tunnel was stopped meanwhile.
  VpnProfile? _tested;
  bool _lostInTest = false;

  /// [VpnProfilesController.revision] of what the tunnel was started with.
  int _started = 0;
  bool _isOutdated(VpnProfile vpn) => ref.read(vpnProfilesProvider.notifier).revision(vpn.id) != _started;
  DateTime? _otherGone;

  /// When the end of the tunnel was taken for the wish of the user.
  DateTime? _presumed;
  bool _foreground = true;
  DateTime? _away;
  int _failures = 0, _serverChecks = 0;
  DateTime? _directSince, _leftHome;

  /// Networks on which the server answered directly. If it stops answering
  /// there, it is off, and not the phone away from home.
  final _home = <String>{};

  VpnPlatform get _platform => ref.read(vpnPlatformProvider);
  RemoteAccessTiming get _timing => ref.read(remoteAccessTimingProvider);
  VpnProfile? get _vpn => vpnProfileFor(ref.read(vpnProfilesProvider), ref.read(activeServerProvider));

  @override
  RemoteAccess build() {
    if (!ref.watch(vpnPlatformProvider).supported) return const RemoteAccess();
    ref
      ..listen(activeServerProvider.select((s) => s == null ? null : (s.id, s.host, s.port, s.pinnedFingerprint)), (
        a,
        b,
      ) {
        if (a?.$1 != b?.$1) {
          _forced = false;
          _byHand = null;
        }
        _home.clear();
        _outdate(_Trigger.user);
      })
      ..listen(vpnProfilesProvider, (_, _) => _outdate(_Trigger.user))
      ..onDispose(() {
        _epoch++;
        unawaited(_events?.cancel());
        _timer?.cancel();
        _settle?.cancel();
        _background?.cancel();
      });
    final foreground = ref.read(appForegroundProvider);
    void onForeground() => _setForeground(foreground.value);
    foreground.addListener(onForeground);
    ref.onDispose(() => foreground.removeListener(onForeground));
    _listen();
    scheduleMicrotask(() {
      if (ref.mounted) unawaited(_check(_Trigger.session));
    });
    return const RemoteAccess();
  }

  void _listen() => _events ??= _platform.events.listen(_onEvent);

  // --- What others ask for ---------------------------------------------------

  /// Makes [server] reachable if the app can, before it signs in there.
  /// Throws a [ServerPathException] if it cannot be reached.
  Future<void> prepare(ServerProfile server) async {
    if (!_platform.supported) return;
    if (vpnProfileFor(ref.read(vpnProfilesProvider), server) == null) {
      // The tunnel of another server must not carry this sign-in.
      final active = await _platform.activeTunnel().onError<PlatformException>((_, _) => null);
      if (_running != null || active != null) await _check(_Trigger.session);
      return;
    }
    final at = _checkedAt;
    final fresh = at != null && DateTime.now().difference(at) < _timing.fresh;
    if (!(fresh && state.serverId == server.id && state.path.usable)) await _check(_Trigger.session);
    if (!ref.mounted || state.serverId != server.id || state.path.usable) return;
    switch (state.problem) {
      // The usual sign-in shows the other certificate, and sends nothing.
      case PathProblem.foreign || PathProblem.foreignBehindTunnel:
        return;
      case final problem:
        throw ServerPathException(problem);
    }
  }

  /// Completes when no check is running.
  Future<void> settled() async {
    if (_settle?.isActive ?? false) {
      _settle?.cancel();
      await _check(_Trigger.network);
    }
    await _running;
  }

  /// Looks again, because the user wants to.
  Future<void> check() => _check(_Trigger.user);

  /// Connects by hand. Replaces the VPN of another app only with
  /// [replaceOther], after the user agreed to exactly that.
  ///
  /// [alone] is the profile to use without a Proxmox server.
  Future<VpnConsent> connect({bool replaceOther = false, VpnProfile? alone}) async {
    final vpn = ref.read(noServerProvider) ? alone : _vpn;
    if (vpn == null) return VpnConsent.unsupported;
    final consent = await _platform.requestConsent(replaceOther: replaceOther);
    if (consent != VpnConsent.granted || !ref.mounted) return consent;
    _forced = true;
    _byHand = ref.read(noServerProvider) ? vpn.id : null;
    _replaceOther = replaceOther;
    _epoch++;
    await _setPaused(vpn, false);
    try {
      await _check(_Trigger.user);
    } finally {
      // The user agreed to this attempt, not to later ones.
      _replaceOther = false;
    }
    return consent;
  }

  /// Disconnects by hand. Nothing connects again until the user wants it,
  /// except at home, where there is nothing to hold back.
  Future<void> disconnect() async {
    _forced = false;
    _epoch++;
    final vpn = _vpn;
    if (vpn == null) {
      _byHand = null;
      await _platform.down();
      await _check(_Trigger.user);
      return;
    }
    await _setPaused(vpn, true);
    await _check(_Trigger.user);
    if (ref.mounted && state.path.usable) await _setPaused(vpn, false);
  }

  /// Lets the automatic connection continue, asking Android's question if
  /// there is one. The app never opens that question on its own.
  Future<VpnConsent> resume() async {
    final vpn = _vpn;
    if (vpn == null) return VpnConsent.unsupported;
    final consent = await _platform.requestConsent();
    if (!ref.mounted) return consent;
    if (consent == VpnConsent.granted) await _setPaused(vpn, false);
    await _check(_Trigger.user);
    return consent;
  }

  /// Connects with [vpn] for a server that is not saved yet, until
  /// [release]. The caller checks who answers.
  Future<VpnTestResult> hold(VpnProfile vpn) async {
    if (_testing) return const VpnTestResult(start: TunnelStart.service, problem: PathProblem.service);
    _testing = _held = true;
    _tested = vpn;
    _epoch++;
    var result = const VpnTestResult(start: TunnelStart.service, problem: PathProblem.service);
    try {
      await _running;
      final (start, problem) = await _up(vpn);
      result = VpnTestResult(start: start, problem: problem);
    } on PlatformException {
      // As a service that does not start.
    }
    if (result.start != TunnelStart.up) release();
    return result;
  }

  /// Whether the tunnel of [vpn] is still there since [hold].
  Future<bool> holds(VpnProfile vpn) async => _held && !_lostInTest && await _platform.activeTunnel() == vpn.id;

  void release() {
    if (!_held) return;
    _testing = _held = false;
    _afterTest();
  }

  /// What ended the tunnel during a test counts afterwards as well.
  void _afterTest() {
    final vpn = _tested;
    _tested = null;
    if (_lostInTest) {
      _lostInTest = false;
      _onLost(vpn);
    } else {
      _outdate(_Trigger.user);
    }
  }

  Future<void> _setPaused(VpnProfile vpn, bool paused) {
    _presumed = null;
    return ref.read(vpnProfilesProvider.notifier).change(vpn.id, (p) => p.copyWith(paused: paused));
  }

  void _noteOther(NetworkSnapshot now) {
    if (now.otherVpn) {
      _otherGone = null;
    } else if (state.network.otherVpn) {
      _otherGone = DateTime.now();
    }
  }

  /// Connects with [vpn] and checks that [server] answers behind it. Leaves
  /// everything as it was afterwards.
  Future<VpnTestResult> test(VpnProfile vpn, ServerProfile server) async {
    if (_testing) return const VpnTestResult(start: TunnelStart.service);
    _testing = true;
    _tested = vpn;
    _epoch++;
    try {
      await _running;
      final active = await _platform.activeTunnel();
      if (active != vpn.id || _isOutdated(vpn)) {
        final (start, problem) = await _up(vpn);
        if (start != TunnelStart.up) return VpnTestResult(start: start, problem: problem);
      }
      final answer = await _awaitServer(server, () => ref.mounted);
      final handshake = (await _platform.stats())?.handshake != null;
      return VpnTestResult(answer: answer, handshake: handshake || answer != ServerAnswer.unreachable);
    } on PlatformException {
      return const VpnTestResult(start: TunnelStart.service, problem: PathProblem.service);
    } finally {
      _testing = false;
      if (ref.mounted) {
        // The check takes the tunnel down unless it is needed.
        final linked = _vpn;
        if (linked?.id != vpn.id || !(_forced || linked!.automatic) || !_foreground) {
          await _platform.down().onError<PlatformException>((_, _) {});
        }
        _afterTest();
      }
    }
  }

  // --- Events ------------------------------------------------------------------

  void _onEvent(VpnEvent event) {
    if (!ref.mounted) return;
    switch (event) {
      case NetworkEvent(:final network):
        if (network == state.network) return;
        final moved = network.key != state.network.key || network.online != state.network.online;
        _noteOther(network);
        state = _copy(network: network);
        if (!moved && _tunnelExpected && !network.otherVpn) return;
        _settle?.cancel();
        _settle = Timer(_timing.settle, () => _outdate(_Trigger.network));
      case TunnelLostEvent():
        if (_testing) {
          _lostInTest = true;
        } else {
          _onLost(_vpn);
        }
    }
  }

  bool get _tunnelExpected => state.path == ServerPath.tunnel || state.path == ServerPath.starting;

  /// Another VPN took over, or the user stopped the tunnel in the settings
  /// of Android. The first is waited out, the second respected.
  void _onLost(VpnProfile? vpn) {
    if (!ref.mounted) return;
    _log('the tunnel was stopped from outside');
    _forced = false;
    _byHand = null;
    _epoch++;
    state = _copy(path: ServerPath.checking, clearProblem: true, tunnelDown: true);
    // Checks wait for the answer, whatever else happens meanwhile.
    _lost = _findOutWhy(vpn).whenComplete(() {
      _lost = null;
      _outdate(_Trigger.network);
    });
  }

  Future<void> _findOutWhy(VpnProfile? vpn) async {
    for (final wait in _timing.lost) {
      await Future<void>.delayed(wait);
      // Connected by hand meanwhile: that settles it.
      if (!ref.mounted || _forced) return;
      try {
        if ((await _platform.network()).otherVpn) {
          _displaced = true;
          return;
        }
      } on PlatformException {
        return;
      }
      if (!ref.mounted || _forced) return;
    }
    if (vpn == null) return;
    await _setPaused(vpn, true);
    _presumed = DateTime.now();
  }

  void _setForeground(bool foreground) {
    if (_foreground == foreground) return;
    _foreground = foreground;
    _background?.cancel();
    if (foreground) {
      _away = null;
      _listen();
      unawaited(_check(_Trigger.resume));
      return;
    }
    _away = DateTime.now();
    _timer?.cancel();
    _background = Timer(_timing.idleStop, _stopIdle);
  }

  /// Nobody uses the app: no reason to keep the tunnel, or to watch the
  /// network. Work that is still going on gets more time.
  void _stopIdle() {
    final away = _away;
    if (!ref.mounted || away == null) return;
    if (ref.read(connectionBusyProvider)() && DateTime.now().difference(away) < _timing.busyStop) {
      _background = Timer(_timing.idleStop, _stopIdle);
      return;
    }
    _forced = false;
    _byHand = null;
    _epoch++;
    _settle?.cancel();
    unawaited(_events?.cancel());
    _events = null;
    if (_tunnelExpected || state.tunnelSince != null) {
      _log('stopping the tunnel in the background');
      state = _copy(path: ServerPath.checking, tunnelDown: true);
    }
    unawaited(_platform.down().onError<Object>((_, _) {}));
  }

  // --- The check -----------------------------------------------------------------

  void _outdate(_Trigger trigger) {
    if (!ref.mounted) return;
    _epoch++;
    unawaited(_check(trigger));
  }

  Future<void> _check(_Trigger trigger) {
    final running = _running;
    if (running != null) {
      if (trigger != _Trigger.session || _runEpoch != _epoch) _next = trigger;
      return running;
    }
    return _running = _loop(trigger).whenComplete(() => _running = null);
  }

  Future<void> _loop(_Trigger first) async {
    _Trigger? trigger = first;
    while (trigger != null && ref.mounted) {
      _next = null;
      _timer?.cancel();
      _runEpoch = _epoch;
      if (trigger != _Trigger.timer) _failures = _serverChecks = 0;
      try {
        await _evaluate(trigger, _epoch);
        _checkedAt = DateTime.now();
      } on _Outdated {
        // Another round follows, or the app went to sleep.
        if (_foreground) _next ??= trigger;
      } on PlatformException {
        if (ref.mounted) _emit(ServerPath.unreachable, PathProblem.service);
      } on MissingPluginException {
        return;
      }
      trigger = _next;
    }
  }

  void _alive(int epoch) {
    if (!ref.mounted || epoch != _epoch) throw const _Outdated();
  }

  Future<void> _evaluate(_Trigger trigger, int epoch) async {
    if (_testing) return;
    final server = ref.read(activeServerProvider);
    final vpn = _vpn;
    if (!_forced) await _lost;
    _alive(epoch);
    final net = await _platform.network();
    _alive(epoch);
    var active = await _platform.activeTunnel();
    _alive(epoch);
    _noteOther(net);
    if (server == null) {
      final alone = ref.read(vpnProfilesProvider).where((p) => p.id == _byHand).firstOrNull;
      if (alone != null) return _alone(alone, net, active, epoch);
      _byHand = null;
      _forced = false;
    }
    if (server?.id != state.serverId || state.vpnId != null || state.path == ServerPath.none) {
      final managed = vpn != null && server != null && !server.isDemo;
      state = RemoteAccess(
        network: net,
        serverId: server?.id,
        route: state.route,
        path: managed ? ServerPath.checking : ServerPath.none,
      );
    } else {
      state = _copy(network: net);
    }
    if (active != null && (active != vpn?.id || !(_forced || vpn!.automatic) || _isOutdated(vpn!))) {
      await _platform.down();
      active = null;
      _alive(epoch);
      if (vpn != null) state = _copy(path: ServerPath.checking, tunnelDown: true);
    }
    if (server == null || server.isDemo || vpn == null) {
      state = RemoteAccess(network: net, serverId: server?.id, route: state.route);
      return;
    }
    if (_presumed case final at? when net.otherVpn && vpn.paused) {
      // It was another VPN after all, one that took its time.
      final late = DateTime.now().difference(at) < _timing.slowOther;
      _presumed = null;
      if (late) {
        _displaced = true;
        await _setPaused(vpn, false);
        _alive(epoch);
      }
    }
    if (active != null && await _checkTunnel(server, net, epoch)) return;
    await _checkWithoutTunnel(server, vpn, net, trigger, epoch);
  }

  /// Without a server: the tunnel stays up until the user ends it, leaves the
  /// app for longer, or adds a server. Whether anything answers behind it is
  /// not known, only that it is up.
  Future<void> _alone(VpnProfile vpn, NetworkSnapshot net, String? active, int epoch) async {
    if (state.vpnId != vpn.id) {
      state = RemoteAccess(network: net, vpnId: vpn.id, route: state.route, path: ServerPath.checking);
    } else {
      state = _copy(network: net);
    }
    if (active != null && (active != vpn.id || _isOutdated(vpn))) {
      await _platform.down();
      _alive(epoch);
      active = null;
    }
    if (!net.online) return _emit(ServerPath.unreachable, PathProblem.offline);
    if (active != null) return _emit(ServerPath.tunnel);
    if (net.otherVpn && !_replaceOther) return _blocked();
    if (!_forced && state.path == ServerPath.blocked) {
      // The other VPN is gone. Only the user starts this one.
      _byHand = null;
      state = RemoteAccess(network: net, route: state.route);
      return;
    }
    if (!_foreground || !_forced) return _emit(ServerPath.unreachable, state.problem);
    _emit(ServerPath.starting);
    final (start, problem) = await _up(vpn, replaceOther: _replaceOther);
    _replaceOther = false;
    _alive(epoch);
    switch (start) {
      case TunnelStart.up:
        _emit(ServerPath.tunnel);
      case TunnelStart.otherVpn:
        _forced = false;
        _blocked();
      case TunnelStart.consent || TunnelStart.config || TunnelStart.dns || TunnelStart.service:
        _forced = false;
        _emit(ServerPath.unreachable, problem);
    }
  }

  /// The tunnel is up: is it still needed, and does it still work? Returns
  /// false when it was stopped and the search starts over.
  Future<bool> _checkTunnel(ServerProfile server, NetworkSnapshot net, int epoch) async {
    if (!net.online) {
      _emit(ServerPath.unreachable, PathProblem.offline);
      return true;
    }
    final answers = await Future.wait([
      if (_forced)
        Future.value(ServerAnswer.unreachable)
      else
        _platform
            .probeDirect(server.host, server.port, pin: server.pinnedFingerprint, timeout: _timing.probe)
            .timeout(_timing.probe * 3, onTimeout: () => ServerAnswer.unreachable),
      _probe(server),
    ]);
    _alive(epoch);
    final [direct, behind] = answers;
    if (direct == ServerAnswer.match) {
      if (behind == ServerAnswer.match) {
        // Back home. Wait until that is certain, and nobody is in the
        // middle of something.
        final now = DateTime.now();
        final since = _directSince ??= now;
        final left = _leftHome;
        final hold = left != null && now.difference(left) < _timing.flapWindow ? _timing.flapHold : _timing.hold;
        final rest = hold - now.difference(since);
        final busy = ref.read(connectionBusyProvider)();
        if (rest > Duration.zero || busy) {
          _emit(ServerPath.tunnel);
          _schedule(rest > Duration.zero ? rest : _timing.busyRecheck);
          return true;
        }
      }
      _directSince = null;
      await _platform.down();
      _alive(epoch);
      _log('the server answers directly again');
      return false;
    }
    _directSince = null;
    switch (behind) {
      case ServerAnswer.match:
        _serverChecks = 0;
        _emit(ServerPath.tunnel);
        return true;
      case ServerAnswer.foreign:
        _emit(ServerPath.unreachable, PathProblem.foreignBehindTunnel);
        return true;
      case ServerAnswer.unreachable:
        final handshake = (await _platform.stats())?.handshake;
        _alive(epoch);
        // WireGuard renews it every two minutes.
        if (handshake != null && DateTime.now().difference(handshake) < const Duration(minutes: 3)) {
          _emit(ServerPath.unreachable, PathProblem.behindTunnel);
          if (_serverChecks++ < _timing.serverRechecks) _schedule(_timing.serverRecheck);
          return true;
        }
        // The home router may have a new address by now.
        await _platform.down();
        _alive(epoch);
        return false;
    }
  }

  Future<void> _checkWithoutTunnel(
    ServerProfile server,
    VpnProfile vpn,
    NetworkSnapshot net,
    _Trigger trigger,
    int epoch,
  ) async {
    if (!net.online) return _emit(ServerPath.unreachable, PathProblem.offline);
    if (!_forced) {
      if (!state.path.usable && state.path != ServerPath.blocked) _emit(ServerPath.checking);
      var answer = await _probe(server);
      _alive(epoch);
      // Once more: Wi-Fi needs a moment. Mobile data does not lead home.
      if (answer == ServerAnswer.unreachable && (net.near || net.otherVpn)) {
        await Future<void>.delayed(_timing.retry);
        _alive(epoch);
        answer = await _probe(server);
        _alive(epoch);
      }
      if (answer == ServerAnswer.match) {
        _displaced = false;
        if (!net.otherVpn) _home.add(net.key);
        final local = net.near && looksLocal(server.host);
        return _emit(net.otherVpnCoversApp ? ServerPath.otherVpn : (local ? ServerPath.local : ServerPath.direct));
      }
      if (net.otherVpn) return _blocked();
      _displaced = false;
      if (vpn.paused) return _emit(ServerPath.unreachable, PathProblem.paused);
      final foreign = answer == ServerAnswer.foreign;
      if (!vpn.auto) return _emit(ServerPath.unreachable, foreign ? PathProblem.foreign : PathProblem.autoOff);
      // At home, but the server is off or restarts.
      if (!foreign && _home.contains(net.key)) return _emit(ServerPath.unreachable);
    } else if (net.otherVpn && !_replaceOther) {
      return _blocked();
    }
    // Android allows no start from the background; the return checks again.
    if (!_foreground) return _emit(ServerPath.unreachable);
    if (_otherGone case final gone? when !_forced) {
      final rest = _timing.otherGone - DateTime.now().difference(gone);
      if (rest > Duration.zero) {
        _emit(ServerPath.checking);
        return _schedule(rest);
      }
    }
    await _startTunnel(server, vpn, epoch);
  }

  void _blocked() {
    _emit(ServerPath.blocked, _displaced ? PathProblem.displaced : PathProblem.otherVpn);
    // Android does not report the end of a VPN this app does not go through.
    void poll() => _timer = Timer(_timing.blockedPoll, () async {
      if (!ref.mounted || !_foreground || state.path != ServerPath.blocked) return;
      try {
        final now = await _platform.network();
        if (!ref.mounted || state.path != ServerPath.blocked) return;
        now == state.network ? poll() : _outdate(_Trigger.network);
      } on PlatformException {
        // The next event or the user leads to another check.
      }
    });
    _timer?.cancel();
    poll();
  }

  Future<void> _startTunnel(ServerProfile server, VpnProfile vpn, int epoch) async {
    _emit(ServerPath.starting);
    _log('starting the tunnel');
    final (start, problem) = await _up(vpn, replaceOther: _replaceOther);
    _replaceOther = false;
    // A tunnel that is no longer wanted is stopped by the check that follows.
    _alive(epoch);
    switch (start) {
      case TunnelStart.up:
        break;
      case TunnelStart.otherVpn:
        _forced = false;
        return _blocked();
      case TunnelStart.consent:
        return _emit(ServerPath.unreachable, PathProblem.consent);
      case TunnelStart.config || TunnelStart.dns || TunnelStart.service:
        _emit(ServerPath.unreachable, problem);
        if (start != TunnelStart.config) _retryLater();
        return;
    }
    final answer = await _awaitServer(server, () => ref.mounted && epoch == _epoch);
    _alive(epoch);
    switch (answer) {
      case ServerAnswer.match:
        _failures = 0;
        _leftHome = DateTime.now();
        _emit(ServerPath.tunnel);
      case ServerAnswer.foreign:
        // Stays up, so that the user can look at the other certificate. No
        // sign-in is ever sent there.
        _emit(ServerPath.unreachable, PathProblem.foreignBehindTunnel);
      case ServerAnswer.unreachable:
        final handshake = (await _platform.stats())?.handshake;
        _alive(epoch);
        if (handshake != null) {
          _emit(ServerPath.unreachable, PathProblem.behindTunnel);
          _schedule(_timing.serverRecheck);
          return;
        }
        await _platform.down();
        _alive(epoch);
        _forced = false;
        _emit(ServerPath.unreachable, PathProblem.handshake);
        _retryLater();
    }
  }

  Future<(TunnelStart, PathProblem?)> _up(VpnProfile vpn, {bool replaceOther = false}) async {
    WgSecrets? keys;
    try {
      keys = await ref.read(vpnProfileStoreProvider).readKeys(vpn);
    } on PlatformException {
      // The key store refuses; the same as no keys.
    }
    if (keys == null) return (TunnelStart.config, PathProblem.keysMissing);
    try {
      vpn.config.validate(keys);
    } on WgConfigException {
      return (TunnelStart.config, PathProblem.config);
    }
    final revision = ref.read(vpnProfilesProvider.notifier).revision(vpn.id);
    final start = await _platform.up(vpn.id, vpn.config.toWgQuick(keys), replaceOther: replaceOther);
    if (start == TunnelStart.up) _started = revision;
    return (
      start,
      switch (start) {
        TunnelStart.up => null,
        TunnelStart.otherVpn => PathProblem.otherVpn,
        TunnelStart.consent => PathProblem.consent,
        TunnelStart.config => PathProblem.config,
        TunnelStart.dns => PathProblem.dns,
        TunnelStart.service => PathProblem.service,
      },
    );
  }

  /// Waits until [server] answers through the tunnel that just started.
  Future<ServerAnswer> _awaitServer(ServerProfile server, bool Function() wanted) async {
    final watch = Stopwatch()..start();
    var foreign = false;
    while (true) {
      final answer = await _probe(server);
      // Somebody else is asked twice: the first answer can still have come
      // over the way before.
      if (answer == ServerAnswer.match ||
          (answer == ServerAnswer.foreign && foreign) ||
          watch.elapsed >= _timing.tunnelUp ||
          !wanted()) {
        return answer;
      }
      foreign = answer == ServerAnswer.foreign;
      await Future<void>.delayed(_timing.retry);
      if (!wanted()) return ServerAnswer.unreachable;
    }
  }

  Future<ServerAnswer> _probe(ServerProfile server) => ref.read(routeProbeProvider)(server, _timing.probe);

  void _retryLater() {
    if (_failures < _timing.retries.length) _schedule(_timing.retries[_failures++]);
  }

  void _schedule(Duration wait) {
    _timer?.cancel();
    if (!_foreground) return;
    _timer = Timer(wait, () {
      if (ref.mounted) unawaited(_check(_Trigger.timer));
    });
  }

  // --- State ------------------------------------------------------------------------

  String? _route;

  void _emit(ServerPath path, [PathProblem? problem]) {
    var route = state.route;
    if (path.usable) {
      final now =
          '${path == ServerPath.local ? ServerPath.direct : path}|${state.network.key}|${state.serverId ?? state.vpnId}';
      if (_route != null && _route != now) route++;
      _route = now;
    }
    if (path != state.path || problem != state.problem) {
      _log(problem == null ? path.name : '${path.name}: ${problem.name}');
    }
    final up =
        path == ServerPath.tunnel || problem == PathProblem.behindTunnel || problem == PathProblem.foreignBehindTunnel;
    state = RemoteAccess(
      path: path,
      problem: problem,
      network: state.network,
      serverId: state.serverId,
      vpnId: state.vpnId,
      route: route,
      tunnelSince: up ? state.tunnelSince ?? DateTime.now() : null,
    );
  }

  RemoteAccess _copy({
    ServerPath? path,
    NetworkSnapshot? network,
    bool clearProblem = false,
    bool tunnelDown = false,
  }) => RemoteAccess(
    path: path ?? state.path,
    problem: clearProblem || path != null ? null : state.problem,
    network: network ?? state.network,
    serverId: state.serverId,
    vpnId: state.vpnId,
    route: state.route,
    tunnelSince: tunnelDown ? null : state.tunnelSince,
  );

  void _log(String message) => ref.read(diagnosticsLogProvider).info('vpn', message);
}
