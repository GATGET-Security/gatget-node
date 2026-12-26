import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/connection/server_connector.dart';
import 'package:gatget_node/data/demo/demo_repository.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:gatget_node/data/servers/server_profile.dart';

/// The demo homelab with conditions a test can set.
base class FaultyRepository extends DemoProxmoxRepository {
  FaultyRepository({super.taskDuration = const Duration(milliseconds: 20)}) : super(latency: Duration.zero);

  PermissionSet granted = PermissionSet.all;
  final extraTasks = <ClusterTask>[];
  bool hideTasks = false;
  bool rootShell = true;

  /// A request sent to the system, whether or not it arrives.
  int nodeRequests = 0;
  int guestRequests = 0;

  /// The answer of the next restart request gets lost; it arrives or not.
  bool loseAnswer = false;
  bool arrives = true;

  /// What a lost answer looks like.
  ProxmoxException lost = const ProxmoxConnectionException('connection reset');

  /// Guests whose configuration cannot be read.
  final unreadable = <int>{};

  /// What Proxmox VE 8 answers for a drive without SMART, seen for real.
  bool noSmart = false;

  @override
  Future<DiskSmart> diskSmart(String node, String devPath) async {
    if (noSmart) throw const ProxmoxApiException('Error getting S.M.A.R.T. data: Exit code: 1', statusCode: 500);
    return super.diskSmart(node, devPath);
  }

  @override
  Future<EditableConfig> editableConfig(GuestRef ref) async {
    if (unreadable.contains(ref.vmid)) throw const ProxmoxConnectionException('timeout');
    return super.editableConfig(ref);
  }

  /// The guest is off although its node still lists it as running.
  bool guestOff = false;
  int failingLooks = 0;

  /// Exit status of guest restarts, e.g. a guest that does not shut down.
  String? rebootFails;

  /// The container does not react to the shutdown: the task of Proxmox runs
  /// until someone ends it.
  bool hangs = false;
  bool stopDenied = false;
  int stoppedTasks = 0;
  int forced = 0;
  ClusterTask? _hanging;

  /// Password the simulated server accepts for `root@pam`.
  String rootPassword = 'example';
  bool askSecondFactor = false;
  final passwords = <String>[];

  @override
  Future<PermissionSet> permissions(String path) async => granted;

  @override
  Future<List<ClusterTask>> recentTasks() async {
    if (hideTasks) throw const ProxmoxPermissionException('no');
    return [...extraTasks, ?_hanging, ...await super.recentTasks()];
  }

  @override
  Future<void> nodePower(String node, NodePowerAction action) async {
    nodeRequests++;
    if (!loseAnswer || arrives) await super.nodePower(node, action);
    if (loseAnswer) throw lost;
  }

  @override
  Future<String> powerAction(GuestRef ref, PowerAction action) async {
    guestRequests++;
    if (rebootFails != null) return 'UPID:pve:00000001:00000001:6765A1F0:vzreboot:${ref.vmid}:root@pam:';
    if (hangs) return (_hanging = runningTask('vzreboot', id: '${ref.vmid}', mark: '#')).upid;
    if (loseAnswer && !arrives) throw const ProxmoxConnectionException('connection reset');
    final upid = await super.powerAction(ref, action);
    if (loseAnswer) throw const ProxmoxConnectionException('connection reset');
    return upid;
  }

  @override
  Future<String> forceContainerReboot(GuestRef ref) {
    forced++;
    return super.powerAction(ref, PowerAction.reboot);
  }

  @override
  Future<void> stopTask(String node, String upid) async {
    if (stopDenied) throw const ProxmoxPermissionException('Permission check failed');
    stoppedTasks++;
    _hanging = null;
  }

  @override
  Future<TaskStatus> taskStatus(String node, String upid) async => upid.contains(':vzreboot:') && upid.endsWith('#')
      ? TaskStatus(
          upid: upid,
          node: node,
          type: 'vzreboot',
          running: _hanging?.upid == upid,
          exitStatus: _hanging?.upid == upid ? null : 'unexpected status',
        )
      : rebootFails != null && upid.contains('vzreboot')
      ? TaskStatus(upid: upid, node: node, type: 'vzreboot', running: false, exitStatus: rebootFails)
      : await super.taskStatus(node, upid);

  @override
  Future<NodeStatus> nodeStatus(String node) async {
    if (nodeRequests > 0 && failingLooks > 0) {
      failingLooks--;
      throw const ProxmoxConnectionException('no route');
    }
    return super.nodeStatus(node);
  }

  @override
  Future<GuestDetails> guestDetails(Guest guest) async {
    final d = await super.guestDetails(guest);
    if (!guestOff || guestRequests == 0) return d;
    return GuestDetails(
      guest: d.guest.copyWith(state: GuestState.stopped, uptime: Duration.zero),
    );
  }

  @override
  bool get hasRootShell => rootShell;

  @override
  Future<TfaChallenge?> signInRoot(String password) async {
    passwords.add(password);
    if (password != rootPassword) throw const ProxmoxAuthException('authentication failure');
    if (askSecondFactor) return const TfaChallenge(userId: 'root@pam', ticket: 't');
    rootShell = true;
    return null;
  }

  @override
  Future<void> completeRootTfa(TfaChallenge challenge, String code, {TfaMethod method = TfaMethod.totp}) async {
    if (code != '123456') throw const ProxmoxAuthException('invalid code');
    rootShell = true;
  }
}

ClusterTask runningTask(String type, {String? id, String node = 'pve', String mark = ''}) =>
    ClusterTask(upid: 'UPID:$node:$type:$id$mark', node: node, type: type, id: id, startTime: DateTime.now());

/// Hands out one [FaultyRepository] for every server.
final class FaultyConnector implements ServerConnector {
  FaultyConnector(this.repository, {this.client});
  final FaultyRepository repository;
  final ProxmoxClient? client;

  @override
  Future<CertificateInfo> probeCertificate(ProxmoxEndpoint endpoint) async =>
      throw const ProxmoxConnectionException('unreachable');

  @override
  ProxmoxClient createClient(ServerProfile profile) => client ?? (throw StateError('no fake client configured'));

  @override
  ProxmoxRepository createRepository(ServerProfile profile, ProxmoxClient? client) => repository;
}

/// The demo homelab as a cluster of three nodes, one of them switched off.
base class ClusterRepository extends DemoProxmoxRepository {
  ClusterRepository() : super(latency: Duration.zero);

  @override
  Future<ClusterOverview> overview() async {
    final o = await super.overview();
    final first = o.nodes.single;
    return ClusterOverview(
      clusterName: 'homelab',
      nodes: [
        first,
        NodeSummary(
          name: 'pve-with-a-rather-long-name',
          online: true,
          cpu: 0.93,
          cpus: 8,
          mem: 30 << 30,
          maxmem: 32 << 30,
          uptime: const Duration(hours: 5),
        ),
        const NodeSummary(name: 'pve3', online: false),
      ],
      guests: o.guests,
      storages: o.storages,
    );
  }

  @override
  Future<List<AptUpdate>> aptUpdates(String node) async => node == 'pve' ? super.aptUpdates(node) : const [];
}
