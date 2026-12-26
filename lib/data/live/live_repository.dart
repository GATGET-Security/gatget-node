import 'dart:async';
import 'dart:io';
import 'dart:math';

import '../../core/proxmox/proxmox.dart';
import '../../core/vnc/vnc.dart';
import '../backups/backup_overview.dart';
import '../repository.dart';
import 'termproxy_session.dart';

/// [ProxmoxRepository] backed by the real Proxmox VE API.
final class LiveProxmoxRepository implements ProxmoxRepository {
  LiveProxmoxRepository({required this.client, required this._httpClientFactory, this._newClient, this._onDispose});

  final ProxmoxClient client;
  final HttpClient Function() _httpClientFactory;
  final void Function()? _onDispose;

  /// Another client for the same server, with the same pinned certificate.
  final ProxmoxClient Function()? _newClient;
  ProxmoxClient? _root;
  String? _clusterName;
  bool _clusterNameLoaded = false;

  @override
  bool get isDemo => false;

  @override
  Future<ClusterOverview> overview() async {
    // Awaited later: until then, a failure must not count as unhandled.
    final resources = client.clusterResources()..ignore();
    if (!_clusterNameLoaded) {
      try {
        _clusterName = (await client.clusterInfo()).name;
      } on ProxmoxException {
        // Requires Sys.Audit on /; optional.
      }
      _clusterNameLoaded = true;
    }
    return ClusterOverview.fromResources(await resources, clusterName: _clusterName);
  }

  @override
  Future<NodeStatus> nodeStatus(String node) => client.nodeStatus(node);

  @override
  Future<List<RrdPoint>> nodeRrd(String node, RrdTimeframe timeframe) => client.nodeRrd(node, timeframe);

  @override
  Future<List<NodeInterface>> nodeNetwork(String node) => client.nodeNetwork(node);

  @override
  Future<List<AptUpdate>> aptUpdates(String node) => client.aptUpdates(node);

  @override
  Future<String> aptRefresh(String node) => client.aptRefresh(node);

  @override
  Future<String> aptChangelog(String node, String package, {String? version}) =>
      client.aptChangelog(node, package, version: version);

  @override
  Future<NodePackages> nodePackages(String node) => client.nodePackages(node);

  @override
  Future<AptRepositories> aptRepositories(String node) => client.aptRepositories(node);

  @override
  Future<bool> hasSubscription(String node) => client.hasSubscription(node);

  @override
  Future<List<NodeCertificate>> nodeCertificates(String node) => client.nodeCertificates(node);

  @override
  bool get canUseUpgradeConsole => client.canUseUpgradeConsole;

  @override
  bool get hasRootShell => client.canUseUpgradeConsole || (_root?.canUseUpgradeConsole ?? false);

  @override
  Future<TfaChallenge?> signInRoot(String password) async {
    final create = _newClient;
    if (create == null) throw UnsupportedError('no second sign-in');
    _root?.logout();
    final root = _root = create();
    final outcome = await root.login(PasswordCredentials(username: 'root', realm: 'pam', password: password));
    return outcome is LoginNeedsTfa ? outcome.challenge : null;
  }

  @override
  Future<void> completeRootTfa(TfaChallenge challenge, String code, {TfaMethod method = TfaMethod.totp}) async {
    final root = _root;
    if (root == null) throw const ProxmoxAuthException('Session expired');
    await root.completeTfa(challenge, code, method: method);
  }

  @override
  Future<TerminalSession> openRootShell(String node) async {
    final own = client.canUseUpgradeConsole;
    final root = own ? client : _root;
    if (root == null) throw const ProxmoxAuthException('Session expired');
    try {
      return await TermProxySession.connect(client: root, httpClient: _httpClientFactory(), node: node);
    } on ProxmoxAuthException {
      // The extra sign-in ran out; the user is asked again when needed.
      if (!own) {
        root.logout();
        _root = null;
      }
      rethrow;
    }
  }

  @override
  Future<int> agentExec(GuestRef ref, List<String> command, {String? input}) =>
      client.agentExec(ref, command, input: input);

  @override
  Future<AgentExecStatus> agentExecStatus(GuestRef ref, int pid) => client.agentExecStatus(ref, pid);

  @override
  Future<AgentOsInfo> agentOsInfo(GuestRef ref) => client.agentOsInfo(ref);

  @override
  Future<List<ClusterTask>> nodeTasks(String node) => client.nodeTasks(node);

  @override
  Future<void> nodePower(String node, NodePowerAction action) => client.nodePower(node, action);

  @override
  Future<GuestDetails> guestDetails(Guest guest) async {
    final results = await Future.wait([client.guestStatusRaw(guest.ref), client.guestConfigRaw(guest.ref)]);
    return GuestDetails.fromJson(guest, results[0], results[1]);
  }

  @override
  Future<List<RrdPoint>> guestRrd(GuestRef ref, RrdTimeframe timeframe) => client.guestRrd(ref, timeframe);

  @override
  Future<List<GuestInterface>> guestInterfaces(GuestRef ref) => client.guestInterfaces(ref);

  @override
  Future<String> powerAction(GuestRef ref, PowerAction action) => client.powerAction(ref, action);

  @override
  Future<String> forceContainerReboot(GuestRef ref) => client.forceContainerReboot(ref);

  @override
  Future<void> stopTask(String node, String upid) => client.stopTask(node, upid);

  @override
  Future<TaskStatus> taskStatus(String node, String upid) => client.taskStatus(node, upid);

  @override
  Future<List<TaskLogLine>> taskLog(String node, String upid) => client.taskLog(node, upid);

  @override
  Future<List<ClusterTask>> recentTasks() => client.clusterTasks();

  @override
  Future<List<ClusterTask>> guestTasks(GuestRef ref) => client.guestTasks(ref.node, ref.vmid);

  /// Runs [f]; on API/permission errors returns [fallback]. Used for the
  /// optional parts of composite screens so one missing privilege does not
  /// blank the whole page.
  static Future<T> _optional<T>(Future<T> Function() f, T fallback) async {
    try {
      return await f();
    } on ProxmoxApiException {
      return fallback;
    } on ProxmoxPermissionException {
      return fallback;
    }
  }

  /// SMART temperatures need `smartctl` runs on the node; they change
  /// slowly, so they are read at most every [_temperatureMaxAge].
  static const _temperatureMaxAge = Duration(minutes: 10);
  final _temperatures = <String, (double?, DateTime)>{};

  Future<double?> _temperature(String node, String devPath) async {
    final key = '$node|$devPath';
    final cached = _temperatures[key];
    if (cached != null && DateTime.now().difference(cached.$2) < _temperatureMaxAge) return cached.$1;
    try {
      final t = await client.diskTemperature(node, devPath);
      _temperatures[key] = (t, DateTime.now());
      return t;
    } on ProxmoxException {
      return cached?.$1;
    }
  }

  @override
  Future<StorageOverview> storageOverview(String node) async {
    final storagesF = client.nodeStorages(node)..ignore();
    final zfsF = _optional(() => client.zfsPools(node), const <ZfsPool>[])..ignore();
    final disks = await _optional(() => client.nodeDisks(node), const <PhysicalDisk>[]);
    final withTemps = await Future.wait([for (final d in disks) _temperature(node, d.devPath).then(d.withTemperature)]);
    return StorageOverview(node: node, storages: await storagesF, zfsPools: await zfsF, disks: withTemps);
  }

  @override
  Future<DiskSmart> diskSmart(String node, String devPath) => client.diskSmart(node, devPath);

  @override
  Future<List<BackupEntry>> guestBackups(GuestRef ref) async {
    final storages = await client.nodeStorages(ref.node);
    final lists = await Future.wait([
      for (final s in storages.where((s) => s.active && s.enabled && s.holdsBackups))
        _optional(() => client.backups(ref.node, s.storage, vmid: ref.vmid), const <BackupEntry>[]),
    ]);
    return [for (final l in lists) ...l]..sort((a, b) => b.created.compareTo(a.created));
  }

  @override
  Future<String> createBackup(GuestRef ref, {required String storage}) =>
      client.createBackup(ref.node, ref.vmid, storage: storage);

  // ---------------------------------------------------------------------------
  // Backup management
  // ---------------------------------------------------------------------------

  /// Whether [e] means "not allowed / not readable" rather than a broken
  /// connection (which must surface as an error).
  static bool _unreadable(Object e) => e is ProxmoxApiException || e is ProxmoxPermissionException;

  @override
  Future<BackupOverview> backupOverview() async {
    final nodeItems = await client.clusterResources(type: 'node');
    final nodes = [
      for (final n in nodeItems)
        if (n['status'] == 'online' && n['node'] is String) n['node']! as String,
    ]..sort();

    Future<T?> attempt<T>(Future<T> Function() f) async {
      try {
        return await f();
      } on Object catch (e) {
        if (_unreadable(e)) return null;
        rethrow;
      }
    }

    // Awaited later: one failure ends the overview, the others are the same.
    final jobsF = attempt(client.backupJobs)..ignore();
    final uncoveredF = attempt(client.notBackedUp)..ignore();
    final tasksF = attempt(client.clusterTasks)..ignore();
    final timesF = Future.wait([for (final n in nodes) attempt(() => client.nodeTime(n))])..ignore();
    final storageLists = await Future.wait([for (final n in nodes) attempt(() => client.nodeStorages(n))]);

    // Shared storages are listed once, through the first node that sees
    // them; a node whose storages cannot be read contributes nothing.
    final storages = <BackupStorage>[];
    final seenShared = <String>{};
    for (var i = 0; i < nodes.length; i++) {
      for (final s in storageLists[i] ?? const <NodeStorage>[]) {
        if (!s.enabled || !s.holdsBackups) continue;
        if (s.shared && !seenShared.add(s.storage)) continue;
        storages.add(BackupStorage(node: nodes[i], storage: s, readable: s.active));
      }
    }
    final archiveLists = await Future.wait([
      for (final s in storages)
        s.readable
            ? attempt(() => client.backups(s.node, s.name, storageType: s.storage.type))
            : Future<List<BackupEntry>?>.value(),
    ]);
    final readableStorages = [
      for (var i = 0; i < storages.length; i++)
        archiveLists[i] == null && storages[i].readable
            ? BackupStorage(node: storages[i].node, storage: storages[i].storage, readable: false)
            : storages[i],
    ];
    final times = await timesF;
    final jobs = await jobsF;
    return BackupOverview(
      jobs: jobs ?? const [],
      jobsReadable: jobs != null,
      storages: readableStorages,
      archives: [for (final l in archiveLists) ...?l],
      uncovered: await uncoveredF,
      tasks: [
        for (final t in await tasksF ?? const <ClusterTask>[])
          if (t.type == 'vzdump') t,
      ],
      nodes: nodes,
      nodeTimes: {
        for (var i = 0; i < nodes.length; i++)
          if (times[i] != null) nodes[i]: times[i]!,
      },
    );
  }

  /// Short random job id (Proxmox ids: letter first, then `[a-z0-9_-]`).
  static String _newJobId() {
    final r = Random.secure();
    return 'backup-${List.generate(8, (_) => r.nextInt(16).toRadixString(16)).join()}';
  }

  @override
  Future<void> createBackupJob(BackupJobSpec spec) => client.createBackupJob(_newJobId(), spec);

  @override
  Future<void> updateBackupJob(String id, BackupJobSpec spec) => client.updateBackupJob(id, spec);

  @override
  Future<void> setBackupJobEnabled(String id, {required bool enabled}) =>
      client.setBackupJobEnabled(id, enabled: enabled);

  @override
  Future<BackupJobRun> runBackupJob(String id, List<String> nodes) async {
    final params = vzdumpParamsFromJob(await client.backupJobConfig(id));
    final started = <String, String>{};
    final failed = <String>[];
    for (final n in nodes) {
      try {
        started[n] = await client.vzdump(n, params);
      } on ProxmoxApiException {
        failed.add(n);
      }
    }
    if (started.isEmpty && failed.isNotEmpty) {
      throw ProxmoxApiException('backup job could not be started', statusCode: 500);
    }
    return BackupJobRun(started: started, failed: failed);
  }

  static String _nodeOf(BackupEntry e) {
    final n = e.node;
    if (n == null || n.isEmpty) throw ProxmoxApiException('unknown node for archive', statusCode: 400);
    return n;
  }

  @override
  Future<String?> deleteBackup(BackupEntry entry) async {
    if (entry.protected) throw ProxmoxApiException('backup is protected', statusCode: 400);
    return client.deleteVolume(_nodeOf(entry), entry.storage, entry.volid);
  }

  @override
  Future<void> setBackupProtected(BackupEntry entry, {required bool protected}) =>
      client.setVolumeProtected(_nodeOf(entry), entry.storage, entry.volid, protected: protected);

  @override
  Future<List<PruneCandidate>> pruneSimulation(PruneRequest r) =>
      client.pruneSimulation(r.node, r.storage, policy: r.policy, type: r.type, vmid: r.vmid);

  @override
  Future<String?> prune(PruneRequest r) =>
      client.prune(r.node, r.storage, policy: r.policy, type: r.type, vmid: r.vmid);

  @override
  Future<TerminalSession> openTerminal(TerminalTarget target) => TermProxySession.connect(
    client: client,
    httpClient: _httpClientFactory(),
    node: target.node,
    upgrade: target is NodeUpgradeTarget,
    guest: switch (target) {
      GuestConsoleTarget(:final guest) => guest.ref,
      NodeShellTarget() || NodeUpgradeTarget() => null,
      SshTarget() => throw UnsupportedError('SSH sessions are opened by the SSH connector'),
    },
  );

  @override
  Future<int> nextVmid() => client.nextVmid();

  @override
  Future<bool> isVmidFree(int vmid) => client.isVmidFree(vmid);

  @override
  Future<List<NodeStorage>> storagesFor(String node, String content) => client.storagesFor(node, content);

  @override
  Future<List<StorageContent>> storageContent(String node, String storage, String content) =>
      client.storageContent(node, storage, content);

  @override
  Future<List<NetworkBridge>> bridges(String node) => client.bridges(node);

  @override
  Future<List<ApplianceTemplate>> applianceTemplates(String node) async {
    final results = await Future.wait<Object?>([
      client.applianceTemplates(node),
      _optional(() async => (await client.nodeStatus(node)).machine, null),
    ]);
    return [
      for (final t in results[0]! as List<ApplianceTemplate>)
        if (t.runsOn(results[1] as String?)) t,
    ];
  }

  @override
  Future<String> downloadAppliance(String node, String storage, String template) =>
      client.downloadAppliance(node, storage, template);

  @override
  Future<String> downloadUrl(DownloadSpec spec) => client.downloadUrl(spec);

  @override
  Future<String> createContainer(LxcCreateSpec spec) => client.createContainer(spec);

  @override
  Future<String> createVm(VmCreateSpec spec) => client.createVm(spec);

  @override
  Future<String> cloneGuest(GuestRef ref, CloneSpec spec) => client.cloneGuest(ref, spec);

  @override
  Future<String> deleteGuest(GuestRef ref) => client.deleteGuest(ref);

  @override
  Future<EditableConfig> editableConfig(GuestRef ref) => client.editableConfig(ref);

  @override
  Future<void> updateConfig(
    GuestRef ref,
    Map<String, String> changes, {
    List<String> delete = const [],
    String? digest,
  }) => client.updateConfig(ref, changes, delete: delete, digest: digest);

  @override
  Future<String?> resizeDisk(GuestRef ref, String disk, String size, {String? digest}) =>
      client.resizeDisk(ref, disk, size, digest: digest);

  @override
  Future<List<GuestSnapshot>> snapshots(GuestRef ref) => client.snapshots(ref);

  @override
  Future<String> createSnapshot(GuestRef ref, String name, {String? description, bool includeRam = false}) =>
      client.createSnapshot(ref, name, description: description, includeRam: includeRam);

  @override
  Future<String> deleteSnapshot(GuestRef ref, String name) => client.deleteSnapshot(ref, name);

  @override
  Future<String> rollbackSnapshot(GuestRef ref, String name) => client.rollbackSnapshot(ref, name);

  @override
  Future<String> restoreBackup(RestoreSpec spec) => client.restoreBackup(spec);

  @override
  Future<PermissionSet> permissions(String path) async {
    try {
      return await client.permissions(path);
    } on ProxmoxApiException {
      // Very old servers: unknown – the server decides on each call.
      return PermissionSet.unknown;
    }
  }

  @override
  Future<RfbClient> vmConsole(GuestRef vm) async {
    final ticket = await client.vncProxy(vm);
    // Closed with the console below.
    // ignore: close_sinks
    final socket = await openConsoleSocket(client, _httpClientFactory(), vm.node, ticket, guest: vm);
    // Notices a connection that broke silently, e.g. after a change of the
    // network.
    socket.pingInterval = const Duration(seconds: 20);
    final console = RfbClient(socket.where((m) => m is List<int>).cast<List<int>>(), (bytes) {
      if (socket.readyState == WebSocket.open) socket.add(bytes);
    }, password: ticket.password ?? ticket.ticket);
    unawaited(console.done.whenComplete(socket.close).onError<Object>((_, _) {}));
    try {
      await console.ready.timeout(const Duration(seconds: 15));
    } on VncClosedException {
      throw const ProxmoxConnectionException('Console closed');
    } on TimeoutException {
      await console.close();
      throw const ProxmoxConnectionException('Console did not answer', isTimeout: true);
    } on VncAuthException {
      throw const ProxmoxAuthException('Console refused the ticket');
    } on VncProtocolException {
      throw const ProxmoxProtocolException('Unexpected answer of the console');
    }
    return console;
  }

  @override
  Uri? webUiUri({GuestRef? guest}) {
    final base = client.endpoint.webUri;
    if (guest == null) return base;
    // Opens the web UI's own console for the guest (noVNC / xterm.js).
    return base.replace(
      queryParameters: {
        'console': guest.type == GuestType.qemu ? 'kvm' : 'lxc',
        guest.type == GuestType.qemu ? 'novnc' : 'xtermjs': '1',
        'vmid': '${guest.vmid}',
        'node': guest.node,
      },
    );
  }

  @override
  void resetConnections() => client.resetConnections();

  @override
  void dispose() => _onDispose?.call();
}
