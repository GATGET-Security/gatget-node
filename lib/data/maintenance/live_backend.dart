import 'dart:async';

import '../../core/maintenance/maintenance.dart';
import '../../core/proxmox/proxmox.dart';
import '../live/console_exec.dart';
import '../repository.dart';
import '../ssh/ssh_host.dart';
import '../ssh/ssh_session.dart';
import 'backend.dart';
import 'target.dart';

typedef SshExecOpener = Future<SshExec> Function(SshHost host, SshPrompter? prompter);

/// Runs one script on one system and returns its raw output.
typedef ScriptRunner = Future<String> Function(String script, {Duration timeout});

/// [MaintenanceBackend] for real systems.
///
/// | System | Way |
/// |---|---|
/// | Node | the SSH host assigned to it, otherwise a root shell Proxmox opens for `root@pam`; read-only through the API |
/// | Container | the way to its node and `pct exec` |
/// | VM | assigned SSH host, otherwise the QEMU guest agent |
/// | SSH host | SSH |
///
/// Before a connection is used for a node or VM, the machine proves that it
/// is the assigned one. Connections are closed after [idleTimeout].
final class LiveMaintenanceBackend implements MaintenanceBackend {
  LiveMaintenanceBackend({
    required this._repository,
    required this.openSsh,
    required this.hostFor,
    this.idleTimeout = const Duration(seconds: 45),
    this.agentPollInterval = const Duration(seconds: 1),
    this.agentSecondLook = const Duration(seconds: 2),
  });

  /// `null` without a Proxmox server. Then there are only SSH hosts, and
  /// nothing here asks for it.
  final ProxmoxRepository? _repository;
  ProxmoxRepository get repository => _repository ?? (throw StateError('no Proxmox server'));
  final SshExecOpener openSsh;

  /// SSH host assigned to a target key (`node/…`, `guest/…`, `ssh/…`).
  final SshHost? Function(String targetKey) hostFor;
  final Duration idleTimeout;
  final Duration agentPollInterval;

  /// Pause before a reading query asks a guest agent once more.
  final Duration agentSecondLook;

  final _pool = <String, _PooledConnection>{};
  final _opening = <String, Future<_PooledConnection>>{};

  /// Nodes whose console did not turn out to be a usable shell.
  final _noShell = <String, DateTime>{};

  /// How long a node whose console gave no shell is left alone. Not for
  /// good: a slow sign-in on the node looks the same.
  static const _noShellFor = Duration(minutes: 3);

  bool _hasShell(String node) {
    final at = _noShell[node];
    return (_repository?.hasRootShell ?? false) && (at == null || DateTime.now().difference(at).abs() > _noShellFor);
  }

  bool _disposed = false;

  // --- Operations -----------------------------------------------------------

  @override
  Future<SystemReport> check(MaintenanceTarget target, {required bool refresh, SshPrompter? prompter}) async {
    if (target.kind == SystemKind.node && !canReachNode(target.node!)) return _nodeViaApi(target.node!, refresh);
    final ScriptRunner run;
    try {
      // Fetching new package lists changes the system: not repeated.
      run = await (refresh ? runner : reader)(target, prompter);
    } on MaintenanceException catch (e) {
      // Without a shell the API still knows the updates.
      if (target.kind != SystemKind.node || e.problem != AccessProblem.nodeNotLinked) rethrow;
      return _nodeViaApi(target.node!, refresh);
    }
    final raw = await run(
      buildCheckScript(refresh: refresh, mode: target.updateMode),
      timeout: refresh ? const Duration(minutes: 5) : const Duration(minutes: 2),
    );
    return SystemReport.fromOutput(_parse(raw));
  }

  @override
  Future<StartResult> start(
    MaintenanceTarget target, {
    required String jobId,
    required String ident,
    required String planDigest,
    SshPrompter? prompter,
  }) async {
    final script = buildStartScript(jobId: jobId, ident: ident, planDigest: planDigest, mode: target.updateMode);
    // Everything up to here can fail without any effect. From the moment
    // the script is sent, a lost answer means "unknown".
    final run = await runner(target, prompter);
    try {
      return StartResult.fromOutput(ScriptOutput.parse(await run(script, timeout: const Duration(seconds: 60))));
    } on MaintenanceException catch (e) {
      // The script certainly did not run – except when the guest agent only
      // failed to answer in time: the command may have reached the guest.
      if (isTimeout(e.detail)) return const StartResult(StartOutcome.unknown);
      rethrow;
    } on Object {
      return const StartResult(StartOutcome.unknown);
    }
  }

  @override
  Future<JobStatus> status(MaintenanceTarget target, String jobId, {SshPrompter? prompter}) async {
    final run = await reader(target, prompter);
    return JobStatus.fromOutput(_parse(await run(buildStatusScript(jobId), timeout: const Duration(seconds: 45))));
  }

  @override
  Future<List<String>> changelog(MaintenanceTarget target, PackageUpdate update) async {
    if (target.kind == SystemKind.node) {
      return (await repository.aptChangelog(target.node!, update.name, version: update.to)).split('\n');
    }
    final run = await reader(target, null);
    final out = _parse(await run(buildChangelogScript(update.name), timeout: const Duration(seconds: 60)));
    return out.section('changelog');
  }

  @override
  Future<ReadinessFacts> readiness(MaintenanceTarget target, {SshPrompter? prompter}) async {
    final run = await reader(target, prompter);
    return ReadinessFacts.fromOutput(_parse(await run(buildReadinessScript(), timeout: const Duration(minutes: 2))));
  }

  @override
  Future<ProxmoxChecklist> checklist(MaintenanceTarget target, {SshPrompter? prompter}) async {
    final run = await runner(target, prompter);
    return ProxmoxChecklist.fromOutput(
      _parse(await run(buildProxmoxChecklistScript(), timeout: const Duration(minutes: 4))),
    );
  }

  @override
  Future<void> verifyHost(MaintenanceTarget target, SshHost host, {SshPrompter? prompter}) async {
    final connection = await _connection(host, prompter);
    // Asks the machine again: number and address may both belong to another
    // one since the last time.
    final former = connection.identity != null;
    connection
      ..identity = null
      ..proven.remove(target.key);
    try {
      await _prove(connection, target);
    } on SshException catch (e) {
      if (!former || e.kind != SshFailure.connection && e.kind != SshFailure.timeout) rethrow;
      // Maybe only the former connection is dead. It ends by itself; a
      // command may still be waiting for its answer.
      _pool.removeWhere((_, c) => identical(c, connection));
      await _prove(await _connection(host, prompter), target);
    }
  }

  @override
  Future<bool> nodeNeedsSudo(String node, SshExec exec) async {
    final connection = _PooledConnection(exec, idleTimeout);
    try {
      await _prove(connection, MaintenanceTarget.node(node));
      return connection.root == _Root.sudo;
    } finally {
      connection.release();
    }
  }

  @override
  Future<SshServerFacts> sshServer(MaintenanceTarget target, {SshPrompter? prompter}) async {
    final run = await reader(target, prompter);
    return SshServerFacts.fromOutput(_parse(await run(buildSshServerScript(), timeout: const Duration(seconds: 40))));
  }

  static ScriptOutput _parse(String raw) => ScriptOutput.parse(raw);

  @override
  bool canReachNode(String node) => hostFor(MaintenanceTarget.nodeKey(node)) != null || _hasShell(node);

  // --- Ways to a system -----------------------------------------------------

  /// The way to [target], after the machine proved to be it. Also used for
  /// Docker. Nothing is ever sent twice.
  Future<ScriptRunner> runner(MaintenanceTarget target, SshPrompter? prompter) => _runner(target, prompter);

  /// The same, only for scripts that change nothing: a guest agent that is
  /// just too busy to answer is asked once more (ADR 0039).
  Future<ScriptRunner> reader(MaintenanceTarget target, SshPrompter? prompter) =>
      _runner(target, prompter, reads: true);

  Future<ScriptRunner> _runner(MaintenanceTarget target, SshPrompter? prompter, {bool reads = false}) async {
    if (_disposed) throw const ProxmoxConnectionException('server was switched');
    switch (target.kind) {
      case SystemKind.node:
      case SystemKind.lxc:
        final nodeTarget = MaintenanceTarget.node(target.node!);
        if (!canReachNode(target.node!)) throw const MaintenanceException(AccessProblem.nodeNotLinked);
        final host = hostFor(nodeTarget.key);
        final connection = host != null ? await _connection(host, prompter) : await _console(target.node!);
        await _prove(connection, nodeTarget);
        final root = connection.root!;
        if (root == _Root.none) throw const MaintenanceException(AccessProblem.notRoot);
        final again = host == null ? () => runner(target, prompter) : null;
        if (target.kind == SystemKind.node) return _ssh(connection, (_) => '${root.prefix}/bin/sh -s', again: again);
        final vmid = target.vmid!;
        if (vmid < 100 || vmid > 999999999) throw ArgumentError.value(vmid, 'vmid');
        return _ssh(
          connection,
          (limit) =>
              '$_plainEnvironment${root == _Root.direct ? _limited(limit) : root.prefix}'
              '/usr/sbin/pct exec $vmid -- /bin/sh -s',
          onFailure: _pctFailure,
          again: again,
        );
      case SystemKind.qemu:
        final host = hostFor(target.key);
        if (host == null) return _agent(target.guestRef!, reads: reads);
        final connection = await _connection(host, prompter);
        await _prove(connection, target);
        return _ssh(connection, (_) => '${connection.root!.prefix}/bin/sh -s');
      case SystemKind.ssh:
        final host = hostFor(target.key);
        if (host == null) throw const SshException(SshFailure.connection, 'host not available');
        final connection = await _connection(host, prompter);
        await _identify(connection);
        return _ssh(connection, (_) => '${connection.root!.prefix}/bin/sh -s');
    }
  }

  /// `pct exec` hands the environment it finds to the container. What root's
  /// profile on the node exports (a backup password, a token) is none of the
  /// container's business, so it gets a fixed one.
  static const _plainEnvironment =
      '/usr/bin/env -i PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin '
      'HOME=/root USER=root LOGNAME=root SHELL=/bin/sh TERM=dumb ';

  /// Ends a container that does not answer a little before the app gives up:
  /// otherwise the process stays behind on the node, and the shared console
  /// is lost for the systems waiting in line.
  static String _limited(Duration limit) => '/usr/bin/timeout -k 5 ${limit.inSeconds - 10} ';

  /// Several systems share a console. When it breaks before a command was
  /// sent, [again] gets a new one: nothing is repeated that way.
  ScriptRunner _ssh(
    _PooledConnection connection,
    String Function(Duration limit) command, {
    void Function(SshExecResult)? onFailure,
    Future<ScriptRunner> Function()? again,
  }) => (script, {timeout = const Duration(minutes: 2)}) async {
    final SshExecResult result;
    try {
      result = await connection.use((exec) => exec.run(command(timeout), input: script, timeout: timeout));
    } on SshNotSentException {
      if (again == null) rethrow;
      return (await again())(script, timeout: timeout);
    }
    if (onFailure != null && !result.stdout.contains('@@end') && const {124, 137}.contains(result.exitCode)) {
      throw const SshException(SshFailure.timeout);
    }
    // Without a single marker the script did not run in the guest.
    if (!result.stdout.contains('@proto=')) onFailure?.call(result);
    return result.stdout;
  };

  static void _pctFailure(SshExecResult r) {
    final text = r.stderr.toLowerCase();
    if (text.contains('not running')) throw const MaintenanceException(AccessProblem.guestStopped);
    if (text.contains('does not exist')) throw const MaintenanceException(AccessProblem.guestMissing);
    // lxc-attach: 127 = command not found inside the container.
    if (r.exitCode == 127 || text.contains('failed to exec')) {
      throw const MaintenanceException(AccessProblem.noShell);
    }
  }

  ScriptRunner _agent(GuestRef ref, {required bool reads}) => (script, {timeout = const Duration(minutes: 2)}) async {
    Future<int> send() => repository.agentExec(ref, const ['/bin/sh', '-s'], input: script);
    Future<int> sendAgain(ProxmoxApiException e) async {
      if (!reads || !_agentSilent(e)) throw e;
      await Future<void>.delayed(agentSecondLook);
      return send();
    }

    final int pid;
    try {
      pid = await send().onError<ProxmoxApiException>((e, _) => sendAgain(e));
    } on ProxmoxPermissionException catch (e) {
      throw MaintenanceException(AccessProblem.agentForbidden, e.message);
    } on ProxmoxApiException catch (e) {
      throw _agentProblem(e) ?? e;
    }
    final deadline = DateTime.now().add(timeout);
    var errors = 0;
    while (true) {
      try {
        final s = await repository.agentExecStatus(ref, pid);
        errors = 0;
        if (s.exited) {
          if (s.truncated) throw const FormatException('truncated agent output');
          return s.stdout;
        }
      } on ProxmoxConnectionException {
        // Reading the state again is safe; the command keeps running.
        if (++errors > 5) rethrow;
      }
      if (DateTime.now().isAfter(deadline)) {
        throw const ProxmoxConnectionException('guest agent command timed out', isTimeout: true);
      }
      await Future<void>.delayed(agentPollInterval);
    }
  };

  /// Proxmox pings the agent for 3 seconds before it hands over a command. This
  /// answer means that the ping failed and nothing was sent; a busy VM looks
  /// the same as one without a running agent. A timeout of the command itself
  /// is something else: that one may be running.
  static bool _agentSilent(ProxmoxApiException e) => e.message.toLowerCase().contains('guest agent is not running');

  /// Whether the guest agent only failed to answer in time.
  static bool isTimeout(String? text) => text != null && text.toLowerCase().contains('timeout');

  static MaintenanceException? _agentProblem(ProxmoxApiException e) {
    final text = e.message.toLowerCase();
    final problem = text.contains('no qemu guest agent configured')
        ? AccessProblem.agentDisabled
        : text.contains('guest agent is not running') || isTimeout(text)
        ? AccessProblem.agentNotRunning
        : text.contains('has been disabled') || text.contains('not allowed') || text.contains('commandnotfound')
        ? AccessProblem.agentExecDisabled
        : text.contains('not running')
        ? AccessProblem.guestStopped
        // The guest has no /bin/sh: Windows or an appliance.
        : text.contains('failed to execute child process') || text.contains('createprocess')
        ? AccessProblem.noShell
        : null;
    return problem == null ? null : MaintenanceException(problem, e.message);
  }

  // --- Identity -------------------------------------------------------------

  /// Finds out which machine answers and whether root rights are available:
  /// signed in as root, or a `sudo` the administrator already allows
  /// without password. No password is ever sent to `sudo`.
  Future<MachineIdentity> _identify(_PooledConnection connection) async {
    if (connection.identity case final known?) return known;
    Future<MachineIdentity?> attempt(String command) async {
      final r = await connection.use(
        (exec) => exec.run(command, input: buildIdentityScript(), timeout: const Duration(seconds: 60)),
      );
      final o = _parse(r.stdout);
      return o.complete ? MachineIdentity.fromOutput(o) : null;
    }

    final plain = await attempt('/bin/sh -s');
    if (plain == null) throw const MaintenanceException(AccessProblem.noShell);
    if (plain.isRoot) {
      connection.root = _Root.direct;
      return connection.identity = plain;
    }
    final sudo = await attempt('${_Root.sudo.prefix}/bin/sh -s');
    final viaSudo = sudo != null && sudo.isRoot;
    connection.root = viaSudo ? _Root.sudo : _Root.none;
    return connection.identity = viaSudo ? sudo : plain;
  }

  Future<void> _prove(_PooledConnection connection, MaintenanceTarget target) async {
    if (connection.proven.contains(target.key)) return;
    final machine = await _identify(connection);
    switch (target.kind) {
      case SystemKind.node:
        // Without root the certificate files are not readable.
        if (connection.root == _Root.none) throw const MaintenanceException(AccessProblem.notRoot);
        // `pve-ssl.pem` is made for this node alone. A custom certificate may
        // be shared by several servers, so it proves nothing.
        final expected = {
          for (final c in await repository.nodeCertificates(target.node!))
            if (c.fileName == 'pve-ssl.pem' && isSha256(c.fingerprint)) c.fingerprint,
        };
        final name = machine.hostname?.split('.').first.toLowerCase();
        if (name != target.node!.toLowerCase() || !machine.certificates.any(expected.contains)) {
          throw MaintenanceException(AccessProblem.wrongMachine, machine.hostname);
        }
      case SystemKind.qemu || SystemKind.lxc:
        final config = await repository.editableConfig(target.guestRef!);
        final macs = config.macAddresses;
        // Such as BSD, where the script finds no addresses.
        if (machine.macs.isEmpty || macs.isEmpty) throw UnprovenMachineException(machine.hostname);
        if (!machine.macs.any(macs.contains)) {
          throw MaintenanceException(AccessProblem.wrongMachine, machine.hostname);
        }
      case SystemKind.ssh:
        break;
    }
    connection.proven.add(target.key);
  }

  // --- Node without SSH: what the API offers ----------------------------------

  Future<SystemReport> _nodeViaApi(String node, bool refresh) async {
    var refreshFailed = false;
    if (refresh) {
      try {
        final upid = await repository.aptRefresh(node);
        final task = await waitForTask(repository, node, upid);
        refreshFailed = !task.outcome.succeeded;
      } on ProxmoxPermissionException {
        // Without Sys.Modify the known list is still readable.
        refreshFailed = true;
      }
    }
    final List<AptUpdate> updates;
    try {
      updates = await repository.aptUpdates(node);
    } on ProxmoxPermissionException {
      // Proxmox VE 8 shows the list only to those who may change the node
      // (`Sys.Modify`), version 9 also to readers. The root shell is the way.
      throw const MaintenanceException(AccessProblem.nodeNotLinked);
    }
    NodePackages? packages;
    try {
      packages = await repository.nodePackages(node);
    } on ProxmoxException {
      // Optional: restart hint and version stay unknown.
    }
    return nodeReportFromApi(updates, packages, refreshFailed: refreshFailed, refreshed: refresh);
  }

  // --- Connections ------------------------------------------------------------

  Future<_PooledConnection> _connection(SshHost host, SshPrompter? prompter) async {
    // A changed address, user or host key never reuses an old connection.
    final key = '${host.id}|${host.credentialBinding}|${host.hostKeyFingerprint}';
    final pooled = _pool[key];
    // Without a known key, whoever answers next may be another machine.
    if (pooled != null && !pooled.isClosed && host.hostKeyFingerprint != null) return pooled;
    final SshExec exec;
    try {
      exec = await openSsh(host, prompter);
    } on SshException catch (e) {
      final needsUser =
          (e.kind == SshFailure.authFailed && e.detail == 'password required') ||
          e.kind == SshFailure.passphraseRequired;
      if (needsUser) throw const MaintenanceException(AccessProblem.signInNeeded);
      rethrow;
    }
    if (_disposed) {
      unawaited(exec.close());
      throw const ProxmoxConnectionException('server was switched');
    }
    return _pool[key] = _PooledConnection(exec, idleTimeout);
  }

  @override
  Future<BootState> bootState(MaintenanceTarget target, {SshPrompter? prompter}) async {
    final run = await reader(target, prompter);
    return BootState.fromOutput(_parse(await run(buildBootScript(), timeout: const Duration(seconds: 30))));
  }

  @override
  Future<RestartOutcome> restart(MaintenanceTarget target, BootState state, {SshPrompter? prompter}) async {
    if (target.kind != SystemKind.ssh) throw ArgumentError.value(target.key, 'target', 'restarted by Proxmox');
    final script = buildRestartScript(ident: state.ident, boot: state.boot);
    // Up to here nothing can have happened; afterwards no answer means
    // "unknown", and only the system itself can tell.
    final run = await runner(target, prompter);
    try {
      return RestartOutcome.fromOutput(_parse(await run(script, timeout: const Duration(seconds: 30))));
    } on Object {
      return RestartOutcome.unknown;
    }
  }

  /// The root shell of [node]. Checks of several containers share one: each
  /// console is an entry in the Proxmox task log.
  Future<_PooledConnection> _console(String node) async {
    final key = 'console|$node';
    final pooled = _pool[key];
    if (pooled != null && !pooled.isClosed) return pooled;
    return _opening[key] ??= () async {
      try {
        final SshExec exec;
        try {
          exec = await ConsoleExec.open(await repository.openRootShell(node));
        } on ProxmoxAuthException {
          // An extra root sign-in ran out.
          if (repository.hasRootShell) rethrow;
          throw const MaintenanceException(AccessProblem.nodeNotLinked);
        } on SshException catch (e) {
          if (e.detail != ConsoleExec.noShell) rethrow;
          _noShell[node] = DateTime.now();
          throw const MaintenanceException(AccessProblem.nodeNotLinked);
        }
        if (_disposed) {
          unawaited(exec.close());
          throw const ProxmoxConnectionException('server was switched');
        }
        return _pool[key] = _PooledConnection(exec, idleTimeout);
      } finally {
        unawaited(_opening.remove(key));
      }
    }();
  }

  @override
  void dropConnections(MaintenanceTarget target) {
    final host = target.kind == SystemKind.lxc ? null : hostFor(target.key);
    _pool.removeWhere((key, connection) {
      final own =
          (host != null && key.startsWith('${host.id}|')) ||
          (target.kind == SystemKind.node && key == 'console|${target.node}');
      if (own) connection.close();
      return own;
    });
  }

  @override
  void resetConnections() {
    for (final c in _pool.values) {
      c.close();
    }
    _pool.clear();
  }

  @override
  void dispose() {
    _disposed = true;
    resetConnections();
  }
}

/// Report for a node from API data only. It cannot tell security updates
/// or sizes, and carries no plan: installing needs a full check.
SystemReport nodeReportFromApi(
  List<AptUpdate> updates,
  NodePackages? packages, {
  bool refreshFailed = false,
  bool refreshed = false,
}) {
  final running = packages?.runningKernel;
  final newer = running != null && packages!.kernels.any((k) => isNewerKernel(k, running));
  final version = packages?.managerVersion;
  return SystemReport(
    checkedAt: DateTime.now(),
    ident: '',
    os: OsRelease(
      id: 'proxmox',
      version: version == null ? null : RegExp(r'^\d+(\.\d+)*').stringMatch(version),
      name: version == null ? 'Proxmox VE' : 'Proxmox VE $version',
    ),
    packageManager: PackageManager.apt,
    viaApi: true,
    kernel: running,
    updates: [
      for (final u in updates)
        PackageUpdate(name: u.package, from: u.oldVersion, to: u.version, title: u.title, origin: u.origin),
    ],
    indexAge: refreshed && !refreshFailed ? DateTime.now() : null,
    reboot: running == null || packages!.kernels.isEmpty
        ? RebootNeed.unknown
        : newer
        ? RebootNeed.kernelListed
        : RebootNeed.none,
    problems: {if (refreshFailed) CheckProblem.refreshFailed},
  );
}

enum _Root {
  direct(''),
  sudo('/usr/bin/sudo -n '),
  none('');

  const _Root(this.prefix);
  final String prefix;
}

final class _PooledConnection {
  _PooledConnection(this._exec, this._idle) {
    _touch();
  }

  final SshExec _exec;
  final Duration _idle;
  Timer? _timer;
  int _active = 0;

  MachineIdentity? identity;
  _Root? root;
  final proven = <String>{};

  bool _closed = false;
  bool get isClosed => _closed || _exec.isClosed;

  Future<T> use<T>(Future<T> Function(SshExec exec) action) async {
    _timer?.cancel();
    _active++;
    try {
      return await action(_exec);
    } finally {
      if (--_active == 0) _touch();
    }
  }

  void _touch() {
    _timer?.cancel();
    _timer = Timer(_idle, close);
  }

  /// Leaves the connection to whoever opened it.
  void release() => _timer?.cancel();

  void close() {
    _closed = true;
    _timer?.cancel();
    unawaited(_exec.close());
  }
}
