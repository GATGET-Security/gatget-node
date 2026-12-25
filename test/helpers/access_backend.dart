import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/data/demo/demo_maintenance.dart';
import 'package:gatget_node/data/maintenance/backend.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';

import 'faulty_repository.dart';

/// The demo backend with faults a test can switch on.
base class FaultyBackend implements MaintenanceBackend {
  FaultyBackend(this.inner);
  final DemoMaintenanceBackend inner;

  int starts = 0;
  int checks = 0;
  int statusCalls = 0;
  int readinessCalls = 0;

  /// The request may have arrived, its answer got lost.
  bool loseStartAnswer = false;

  /// Whether there is a root shell on the node.
  bool reachable = true;
  Object? checkError;
  SystemReport Function(SystemReport)? editReport;
  ProxmoxChecklist? proxmoxChecklist;

  @override
  Future<SystemReport> check(MaintenanceTarget target, {required bool refresh, SshPrompter? prompter}) async {
    checks++;
    if (checkError != null) throw checkError!;
    final r = await inner.check(target, refresh: refresh, prompter: prompter);
    return editReport?.call(r) ?? r;
  }

  @override
  Future<StartResult> start(
    MaintenanceTarget target, {
    required String jobId,
    required String ident,
    required String planDigest,
    SshPrompter? prompter,
  }) async {
    starts++;
    if (loseStartAnswer) {
      inner.offline = true;
      return const StartResult(StartOutcome.unknown);
    }
    return inner.start(target, jobId: jobId, ident: ident, planDigest: planDigest, prompter: prompter);
  }

  @override
  Future<JobStatus> status(MaintenanceTarget target, String jobId, {SshPrompter? prompter}) {
    statusCalls++;
    return inner.status(target, jobId, prompter: prompter);
  }

  @override
  Future<ReadinessFacts> readiness(MaintenanceTarget target, {SshPrompter? prompter}) {
    readinessCalls++;
    return inner.readiness(target, prompter: prompter);
  }

  @override
  Future<List<String>> changelog(MaintenanceTarget target, PackageUpdate update) => inner.changelog(target, update);

  @override
  Future<ProxmoxChecklist> checklist(MaintenanceTarget target, {SshPrompter? prompter}) async =>
      proxmoxChecklist ?? await inner.checklist(target, prompter: prompter);

  @override
  Future<void> verifyHost(MaintenanceTarget target, SshHost host, {SshPrompter? prompter}) =>
      inner.verifyHost(target, host, prompter: prompter);

  @override
  Future<bool> nodeNeedsSudo(String node, SshExec exec) => inner.nodeNeedsSudo(node, exec);

  @override
  bool canReachNode(String node) => reachable;

  SshServerFacts? sshFacts;

  @override
  Future<SshServerFacts> sshServer(MaintenanceTarget target, {SshPrompter? prompter}) async =>
      sshFacts ?? await inner.sshServer(target, prompter: prompter);

  @override
  Future<BootState> bootState(MaintenanceTarget target, {SshPrompter? prompter}) =>
      inner.bootState(target, prompter: prompter);

  @override
  Future<RestartOutcome> restart(MaintenanceTarget target, BootState state, {SshPrompter? prompter}) =>
      inner.restart(target, state, prompter: prompter);

  @override
  void dropConnections(MaintenanceTarget target) {}

  @override
  void resetConnections() {}

  @override
  void dispose() {}
}

/// A profile that counts as a real server; nothing ever connects to it.
const testServer = ServerProfile(id: 'one', name: 'Home', host: 'pve.example.invalid', tokenId: 'root@pam!gatget');

/// Reaches nodes like the live backend: through a root session or an
/// assigned SSH host, which has to be the right machine.
final class AccessBackend extends FaultyBackend {
  AccessBackend(super.inner, this.repo, this.host);
  final FaultyRepository repo;
  final SshHost? Function(String key) host;

  /// Signed in as root, but the console gives no usable shell.
  bool noShell = false;

  @override
  bool canReachNode(String node) => (repo.hasRootShell && !noShell) || host(MaintenanceTarget.nodeKey(node)) != null;

  @override
  Future<void> verifyHost(MaintenanceTarget target, SshHost host, {SshPrompter? prompter}) async {
    if (host.name == 'wrong') throw const MaintenanceException(AccessProblem.wrongMachine);
  }
}
