import 'dart:async';
import 'dart:io';

import '../../core/proxmox/proxmox.dart';
import '../repository.dart';
import 'termproxy_session.dart';

/// [ProxmoxRepository] backed by the real Proxmox VE API.
final class LiveProxmoxRepository implements ProxmoxRepository {
  LiveProxmoxRepository({required this.client, required this._httpClientFactory, this._onDispose});

  final ProxmoxClient client;
  final HttpClient Function() _httpClientFactory;
  final void Function()? _onDispose;
  String? _clusterName;
  bool _clusterNameLoaded = false;

  @override
  bool get isDemo => false;

  @override
  Future<ClusterOverview> overview() async {
    final resources = client.clusterResources();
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

  @override
  Future<StorageOverview> storageOverview(String node) async {
    final storagesF = client.nodeStorages(node);
    final zfsF = _optional(() => client.zfsPools(node), const <ZfsPool>[]);
    final disksF = _optional(() => client.nodeDisks(node), const <PhysicalDisk>[]);
    final jobsF = _optional(() => client.backupJobs(), const <BackupJob>[]);

    final storages = await storagesF;
    final backupStorages = storages.where((s) => s.active && s.enabled && s.holdsBackups);
    final backupLists = await Future.wait([
      for (final s in backupStorages) _optional(() => client.backups(node, s.storage), const <BackupEntry>[]),
    ]);

    final disks = await disksF;
    final withTemps = await Future.wait([
      for (final d in disks)
        client
            .diskTemperature(node, d.devPath)
            .then(d.withTemperature)
            .catchError((Object _) => d, test: (e) => e is ProxmoxException),
    ]);

    return StorageOverview(
      node: node,
      storages: storages,
      zfsPools: await zfsF,
      disks: withTemps,
      backups: [for (final l in backupLists) ...l],
      backupJobs: await jobsF,
    );
  }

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

  @override
  Future<TerminalSession> openTerminal(TerminalTarget target) => TermProxySession.connect(
    client: client,
    httpClient: _httpClientFactory(),
    node: target.node,
    guest: switch (target) {
      GuestConsoleTarget(:final guest) => guest.ref,
      NodeShellTarget() => null,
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
  Future<List<ApplianceTemplate>> applianceTemplates(String node) => client.applianceTemplates(node);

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
