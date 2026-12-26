import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'credentials.dart';
import 'endpoint.dart';
import 'errors.dart';
import 'json.dart';
import 'models/backup.dart';
import 'models/guest.dart';
import 'models/maintenance.dart';
import 'models/node.dart';
import 'models/provisioning.dart';
import 'models/resources.dart';
import 'models/schedule.dart';
import 'models/specs.dart';
import 'models/storage.dart';
import 'models/tasks.dart';
import 'termproxy.dart';
import 'tls.dart';
import 'transport.dart';

typedef Clock = DateTime Function();

sealed class LoginOutcome {
  const LoginOutcome();
}

final class LoginSucceeded extends LoginOutcome {
  const LoginSucceeded();
}

final class LoginNeedsTfa extends LoginOutcome {
  const LoginNeedsTfa(this.challenge);
  final TfaChallenge challenge;
}

/// Thin, typed client for the Proxmox VE REST API (`/api2/json`).
///
/// Pure Dart (no Flutter imports) so it can be extracted into its own package
/// later. Transport is injected as an [http.Client]; production code passes an
/// `IOClient` built by [PinnedHttpClientFactory], tests pass a `MockClient`.
final class ProxmoxClient {
  ProxmoxClient({
    required this.endpoint,
    required http.Client httpClient,
    this.pinnedFingerprint,
    CertificateObserver? certificateObserver,
    Clock? clock,
    this.timeout = const Duration(seconds: 20),
  }) : _http = httpClient,
       _observer = certificateObserver,
       _clock = clock ?? DateTime.now;

  final ProxmoxEndpoint endpoint;
  final String? pinnedFingerprint;
  final Duration timeout;
  final http.Client _http;
  final CertificateObserver? _observer;
  final Clock _clock;

  ApiTokenCredentials? _token;
  ProxmoxTicket? _ticket;
  Future<void>? _renewal;

  bool get isAuthenticated => _token != null || _ticket != null;

  /// Drops pooled connections after a network change (see
  /// [ResettableHttpClient]); a no-op for other transports.
  void resetConnections() {
    if (_http case final ResettableHttpClient transport) transport.reset();
  }

  ProxmoxTicket? get ticket => _ticket;

  /// User (or token) id the session acts as.
  String? get userId => _token?.tokenId ?? _ticket?.userId;

  // ---------------------------------------------------------------------------
  // Authentication
  // ---------------------------------------------------------------------------

  /// Authenticates with a token or password. Tokens are verified with a cheap
  /// `/version` call; passwords go through `/access/ticket` and may require a
  /// second factor.
  Future<LoginOutcome> login(ProxmoxCredentials credentials) async {
    switch (credentials) {
      case ApiTokenCredentials():
        _token = credentials;
        _ticket = null;
        try {
          await version();
        } catch (_) {
          _token = null;
          rethrow;
        }
        return const LoginSucceeded();
      case PasswordCredentials():
        _token = null;
        _ticket = null;
        final data = await _postTicket({
          'username': credentials.userId,
          'password': credentials.password,
          'new-format': '1',
        });
        if (asInt(data['NeedTFA']) == 1) {
          return LoginNeedsTfa(_parseChallenge(credentials.userId, data));
        }
        _ticket = _ticketFrom(data, credentials.userId);
        return const LoginSucceeded();
    }
  }

  /// Answers a [TfaChallenge] with a TOTP / recovery / Yubico code.
  Future<void> completeTfa(TfaChallenge challenge, String code, {TfaMethod method = TfaMethod.totp}) async {
    final data = await _postTicket({
      'username': challenge.userId,
      'tfa-challenge': challenge.ticket,
      'password': '${method.wireName}:${code.trim()}',
      'new-format': '1',
    });
    if (asInt(data['NeedTFA']) == 1) {
      throw const ProxmoxAuthException('Second factor rejected');
    }
    _ticket = _ticketFrom(data, challenge.userId);
  }

  /// Restores a ticket kept in memory (e.g. after re-creating the client).
  void restoreTicket(ProxmoxTicket ticket) {
    _token = null;
    _ticket = ticket;
  }

  void logout() {
    _token = null;
    _ticket = null;
  }

  /// Renews the ticket by presenting it as password. Works without the
  /// original password and without repeating the second factor.
  Future<void> renewTicket() {
    final current = _ticket;
    if (current == null) return Future.value();
    return _renewal ??= () async {
      try {
        final data = await _postTicket({'username': current.userId, 'password': current.ticket});
        _ticket = _ticketFrom(data, current.userId);
      } finally {
        _renewal = null;
      }
    }();
  }

  Future<void> _ensureFreshTicket() async {
    final t = _ticket;
    if (t == null) return;
    final now = _clock();
    if (t.isExpired(now)) {
      throw const ProxmoxAuthException('Session expired');
    }
    if (t.shouldRenew(now)) await renewTicket();
  }

  Future<JsonMap> _postTicket(Map<String, String> fields) async {
    final data = await _send('POST', '/access/ticket', body: fields, auth: false);
    final map = asMap(data);
    if (asString(map['ticket']) == null) {
      throw const ProxmoxProtocolException('No ticket in login response');
    }
    return map;
  }

  ProxmoxTicket _ticketFrom(JsonMap data, String fallbackUser) => ProxmoxTicket(
    userId: asString(data['username']) ?? fallbackUser,
    ticket: asString(data['ticket'])!,
    csrfToken: asString(data['CSRFPreventionToken']) ?? '',
    issuedAt: _clock(),
  );

  static TfaChallenge _parseChallenge(String userId, JsonMap data) {
    final ticket = asString(data['ticket'])!;
    var totp = true;
    var recovery = true;
    var webauthn = false;
    var yubico = false;
    // Partial ticket: `PVE:!tfa!<url-encoded JSON>:…`. Parse best-effort; the
    // challenge itself is opaque and sent back unchanged.
    final marker = ticket.indexOf('!tfa!');
    if (marker >= 0) {
      final rest = ticket.substring(marker + 5);
      final end = rest.indexOf(':');
      final encoded = end < 0 ? rest : rest.substring(0, end);
      try {
        final j = asMap(jsonDecode(Uri.decodeComponent(encoded)));
        totp = asBool(j['totp']);
        recovery = j['recovery'] != null && j['recovery'] != false;
        webauthn = j['webauthn'] != null;
        yubico = asBool(j['yubico']);
        if (!totp && !recovery && !yubico) totp = true;
      } catch (_) {
        // Keep defaults: offer TOTP and recovery codes.
      }
    }
    return TfaChallenge(
      userId: userId,
      ticket: ticket,
      totp: totp,
      recovery: recovery,
      webauthn: webauthn,
      yubico: yubico,
    );
  }

  /// Headers authenticating a request (also used for WebSocket upgrades).
  Map<String, String> authHeaders({bool includeCsrf = false}) {
    final token = _token;
    if (token != null) return {'Authorization': token.authorizationHeader};
    final t = _ticket;
    if (t == null) return const {};
    return {
      'Cookie': 'PVEAuthCookie=${Uri.encodeComponent(t.ticket)}',
      if (includeCsrf && t.csrfToken.isNotEmpty) 'CSRFPreventionToken': t.csrfToken,
    };
  }

  // ---------------------------------------------------------------------------
  // Transport
  // ---------------------------------------------------------------------------

  Future<Object?> get(String path, {Map<String, String>? query}) => _send('GET', path, query: query);

  Future<Object?> post(String path, {Map<String, String>? body}) => _send('POST', path, body: body ?? const {});

  Future<Object?> put(String path, {Map<String, String>? body}) => _send('PUT', path, body: body ?? const {});

  Future<Object?> delete(String path, {Map<String, String>? query}) => _send('DELETE', path, query: query);

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, String>? body,
    Map<String, List<String>> lists = const {},
    bool auth = true,
  }) async {
    if (auth) {
      if (!isAuthenticated) throw const ProxmoxAuthException('Not logged in');
      await _ensureFreshTicket();
    }
    final request = http.Request(method, endpoint.api(path, query))
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    if (auth) request.headers.addAll(authHeaders(includeCsrf: method != 'GET'));
    if (body != null) {
      request.bodyFields = body;
      // Array parameters are repeated form fields.
      if (lists.isNotEmpty) {
        request.body = [
          if (request.body.isNotEmpty) request.body,
          for (final MapEntry(:key, :value) in lists.entries)
            for (final v in value) '${Uri.encodeQueryComponent(key)}=${Uri.encodeQueryComponent(v)}',
        ].join('&');
      }
    }

    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(timeout);
      response = await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException {
      // Pooled sockets may be bound to a network that is gone (Wi-Fi to
      // mobile data, VPN): start the next request on fresh connections.
      resetConnections();
      throw const ProxmoxConnectionException('Request timed out', isTimeout: true);
    } on TlsException catch (e) {
      final presented = _observer?.lastRejected;
      if (presented == null && !isCertificateFailure(e)) {
        resetConnections();
        throw ProxmoxConnectionException(e.message);
      }
      throw _certificateError(e);
    } on SocketException catch (e) {
      resetConnections();
      throw ProxmoxConnectionException(e.message.isEmpty ? e.toString() : e.message);
    } on http.ClientException catch (e) {
      resetConnections();
      throw ProxmoxConnectionException(e.message);
    }
    return _decode(response);
  }

  ProxmoxCertificateException _certificateError(Object e) {
    final presented = _observer?.lastRejected;
    return ProxmoxCertificateException(
      e.toString(),
      presented: presented,
      pinnedFingerprint: pinnedFingerprint == null ? null : normalizeFingerprint(pinnedFingerprint!),
    );
  }

  Object? _decode(http.Response res) {
    JsonMap body = const {};
    if (res.body.isNotEmpty) {
      try {
        body = asMap(jsonDecode(res.body));
      } on FormatException {
        if (res.statusCode == 200) {
          throw const ProxmoxProtocolException('Response is not JSON');
        }
      }
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return body['data'];
    }
    final reason = (res.reasonPhrase ?? '').trim();
    final message = asString(body['message'])?.trim();
    final text = (message != null && message.isNotEmpty) ? message : reason;
    switch (res.statusCode) {
      case 401:
        throw ProxmoxAuthException(text.isEmpty ? 'Authentication failed' : text);
      case 403:
        throw ProxmoxPermissionException(text.isEmpty ? 'Permission denied' : text);
    }
    final errors = asMap(body['errors']).map((k, v) => MapEntry(k, asString(v)?.trim() ?? ''));
    throw ProxmoxApiException(
      text.isEmpty ? 'HTTP ${res.statusCode}' : text,
      statusCode: res.statusCode,
      fieldErrors: errors,
    );
  }

  static String _node(String node) => '/nodes/${pathSegment(node)}';

  // ---------------------------------------------------------------------------
  // Typed endpoints
  // ---------------------------------------------------------------------------

  Future<ProxmoxVersion> version() async => ProxmoxVersion.fromJson(asMap(await get('/version')));

  Future<ClusterInfo> clusterInfo() async => ClusterInfo.fromStatus(asMapList(await get('/cluster/status')));

  Future<List<JsonMap>> clusterResources({String? type}) async =>
      asMapList(await get('/cluster/resources', query: type == null ? null : {'type': type}));

  Future<NodeStatus> nodeStatus(String node) async =>
      NodeStatus.fromJson(node, asMap(await get('${_node(node)}/status')));

  Future<List<RrdPoint>> nodeRrd(String node, RrdTimeframe timeframe) async =>
      _rrd('${_node(node)}/rrddata', timeframe);

  Future<List<RrdPoint>> guestRrd(GuestRef ref, RrdTimeframe timeframe) async => _rrd('${ref.path}/rrddata', timeframe);

  Future<List<RrdPoint>> _rrd(String path, RrdTimeframe timeframe) async {
    final data = await get(path, query: {'timeframe': timeframe.apiName, 'cf': 'AVERAGE'});
    return [for (final j in asMapList(data)) RrdPoint.fromJson(j)]..sort((a, b) => a.time.compareTo(b.time));
  }

  Future<JsonMap> guestStatusRaw(GuestRef ref) async => asMap(await get('${ref.path}/status/current'));

  Future<JsonMap> guestConfigRaw(GuestRef ref) async => asMap(await get('${ref.path}/config'));

  /// IP addresses: LXC via `/interfaces`, VMs via the QEMU guest agent.
  /// Returns an empty list when the agent is not installed/running.
  Future<List<GuestInterface>> guestInterfaces(GuestRef ref) async {
    try {
      if (ref.type == GuestType.lxc) {
        final data = await get('${ref.path}/interfaces');
        return [for (final j in asMapList(data)) GuestInterface.fromLxc(j)];
      }
      final data = asMap(await get('${ref.path}/agent/network-get-interfaces'));
      return [for (final j in asMapList(data['result'])) GuestInterface.fromAgent(j)];
    } on ProxmoxApiException {
      return const [];
    }
  }

  /// Triggers a power action and returns the task id (UPID).
  ///
  /// For a reboot, Proxmox switches a container off that has not shut down
  /// in time, and offers no way to turn that off. Nobody agreed to it, so the
  /// app asks for [lxcRebootTimeout], which is as good as never: the task
  /// waits, and only [forceContainerReboot] switches off.
  Future<String> powerAction(GuestRef ref, PowerAction action) async => _upid(
    await post(
      '${ref.path}/status/${action.apiName}',
      body: {if (action == PowerAction.reboot && ref.type == GuestType.lxc) 'timeout': '${lxcRebootTimeout.inSeconds}'},
    ),
  );

  /// About 23 days. Milliseconds of it still fit into 32 bits.
  static const lxcRebootTimeout = Duration(seconds: 2000000);

  /// How long a container still gets when the user chose to switch it off.
  static const lxcForcedRebootTimeout = Duration(seconds: 5);

  /// Switches a container off and starts it again. Only after the user
  /// explicitly agreed to exactly that.
  Future<String> forceContainerReboot(GuestRef ref) async {
    if (ref.type != GuestType.lxc) throw ArgumentError.value(ref.type, 'ref', 'containers only');
    return _upid(await post('${ref.path}/status/reboot', body: {'timeout': '${lxcForcedRebootTimeout.inSeconds}'}));
  }

  /// Ends a running task. What it already did stays done.
  Future<void> stopTask(String node, String upid) => delete('${_node(node)}/tasks/${pathSegment(upid)}');

  Future<TaskStatus> taskStatus(String node, String upid) async =>
      TaskStatus.fromJson(asMap(await get('${_node(node)}/tasks/${pathSegment(upid)}/status')));

  Future<List<TaskLogLine>> taskLog(String node, String upid, {int limit = 500}) async {
    final data = await get('${_node(node)}/tasks/${pathSegment(upid)}/log', query: {'start': '0', 'limit': '$limit'});
    return [for (final j in asMapList(data)) TaskLogLine.fromJson(j)];
  }

  Future<List<ClusterTask>> clusterTasks() async {
    final data = await get('/cluster/tasks');
    return [for (final j in asMapList(data)) ClusterTask.fromJson(j)]
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
  }

  Future<List<ClusterTask>> guestTasks(String node, int vmid, {int limit = 50}) async {
    final data = await get('${_node(node)}/tasks', query: {'vmid': '$vmid', 'limit': '$limit'});
    return [for (final j in asMapList(data)) ClusterTask.fromJson(j)]
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
  }

  Future<List<NodeStorage>> nodeStorages(String node) async {
    final data = await get('${_node(node)}/storage');
    return [for (final j in asMapList(data)) NodeStorage.fromJson(j)]..sort((a, b) => a.storage.compareTo(b.storage));
  }

  Future<List<PhysicalDisk>> nodeDisks(String node) async {
    final data = await get('${_node(node)}/disks/list');
    return [for (final j in asMapList(data)) PhysicalDisk.fromJson(j)];
  }

  Future<double?> diskTemperature(String node, String devPath) async {
    try {
      final data = await get('${_node(node)}/disks/smart', query: {'disk': devPath});
      return parseSmartTemperature(asMap(data));
    } on ProxmoxApiException {
      return null;
    }
  }

  Future<DiskSmart> diskSmart(String node, String devPath) async =>
      DiskSmart.fromJson(asMap(await get('${_node(node)}/disks/smart', query: {'disk': devPath})));

  Future<List<ZfsPool>> zfsPools(String node) async {
    try {
      final data = await get('${_node(node)}/disks/zfs');
      return [for (final j in asMapList(data)) ZfsPool.fromJson(j)];
    } on ProxmoxApiException {
      // Nodes without ZFS answer with an error on some versions.
      return const [];
    }
  }

  Future<List<BackupEntry>> backups(String node, String storage, {int? vmid, String? storageType}) async {
    final data = await get(
      '${_storagePath(node, storage)}/content',
      query: {'content': 'backup', if (vmid != null) 'vmid': '$vmid'},
    );
    return [for (final j in asMapList(data)) BackupEntry.fromJson(storage, j, storageType: storageType, node: node)];
  }

  static String _storagePath(String node, String storage) => '${_node(node)}/storage/${pathSegment(storage)}';

  /// The node's time zone and UTC offset; backup schedules are evaluated in
  /// it.
  Future<NodeTime> nodeTime(String node) async {
    final j = asMap(await get('${_node(node)}/time'));
    return NodeTime.fromEpochs(
      timezone: asString(j['timezone']) ?? 'UTC',
      time: asInt(j['time']) ?? 0,
      localtime: asInt(j['localtime']) ?? asInt(j['time']) ?? 0,
    );
  }

  Future<List<BackupJob>> backupJobs() async {
    final data = await get('/cluster/backup');
    return [for (final j in asMapList(data)) BackupJob.fromJson(j)];
  }

  /// The full stored configuration of one job (all fields, for "run now").
  Future<JsonMap> backupJobConfig(String id) async => asMap(await get('/cluster/backup/${pathSegment(id)}'));

  Future<void> createBackupJob(String id, BackupJobSpec spec) async =>
      post('/cluster/backup', body: spec.toParams(id: id));

  /// Replaces the job's settings with [spec]; fields that no longer apply
  /// are deleted.
  Future<void> updateBackupJob(String id, BackupJobSpec spec) async {
    final deletions = spec.deletions;
    await put(
      '/cluster/backup/${pathSegment(id)}',
      body: {...spec.toParams(), if (deletions.isNotEmpty) 'delete': deletions.join(',')},
    );
  }

  Future<void> setBackupJobEnabled(String id, {required bool enabled}) async =>
      put('/cluster/backup/${pathSegment(id)}', body: {'enabled': enabled ? '1' : '0'});

  /// Guests no backup job includes; `null` on servers without the endpoint.
  Future<List<UncoveredGuest>?> notBackedUp() async {
    try {
      final data = await get('/cluster/backup-info/not-backed-up');
      return [for (final j in asMapList(data)) UncoveredGuest.fromJson(j)];
    } on ProxmoxApiException catch (e) {
      if (e.statusCode == 501 || e.statusCode == 404) return null;
      rethrow;
    }
  }

  /// Starts `vzdump` on [node] with [params] and returns the task id.
  Future<String> vzdump(String node, Map<String, String> params) async =>
      asString(await post('${_node(node)}/vzdump', body: params)) ?? '';

  /// Deletes one archive. Proxmox refuses protected archives.
  /// Returns a task id when the storage deletes asynchronously.
  Future<String?> deleteVolume(String node, String storage, String volid) async {
    final data = await delete('${_storagePath(node, storage)}/content/${pathSegment(volid)}');
    final upid = asString(data);
    return upid != null && upid.startsWith('UPID:') ? upid : null;
  }

  Future<void> setVolumeProtected(String node, String storage, String volid, {required bool protected}) async =>
      put('${_storagePath(node, storage)}/content/${pathSegment(volid)}', body: {'protected': protected ? '1' : '0'});

  static Map<String, String> _pruneQuery(RetentionPolicy? policy, {String? type, int? vmid}) => {
    if (policy != null) 'prune-backups': policy.format(),
    'type': ?type,
    if (vmid != null) 'vmid': '$vmid',
  };

  /// Simulates pruning: which archives the rules would keep or remove.
  /// Nothing is deleted.
  Future<List<PruneCandidate>> pruneSimulation(
    String node,
    String storage, {
    RetentionPolicy? policy,
    String? type,
    int? vmid,
  }) async {
    final data = await get(
      '${_storagePath(node, storage)}/prunebackups',
      query: _pruneQuery(policy, type: type, vmid: vmid),
    );
    return [for (final j in asMapList(data)) PruneCandidate.fromJson(j)];
  }

  /// Prunes with the same arguments as a previewed [pruneSimulation].
  Future<String?> prune(String node, String storage, {RetentionPolicy? policy, String? type, int? vmid}) async {
    final data = await delete(
      '${_storagePath(node, storage)}/prunebackups',
      query: _pruneQuery(policy, type: type, vmid: vmid),
    );
    final upid = asString(data);
    return upid != null && upid.startsWith('UPID:') ? upid : null;
  }

  /// Starts a `vzdump` backup of one guest and returns the task id.
  Future<String> createBackup(
    String node,
    int vmid, {
    required String storage,
    String mode = 'snapshot',
    String compress = 'zstd',
  }) async {
    final data = await post(
      '${_node(node)}/vzdump',
      body: {'vmid': '$vmid', 'storage': storage, 'mode': mode, 'compress': compress},
    );
    return asString(data) ?? '';
  }

  // ---------------------------------------------------------------------------
  // Provisioning and management
  // ---------------------------------------------------------------------------

  /// Next free VMID suggested by the cluster.
  Future<int> nextVmid() async {
    final id = asInt(await get('/cluster/nextid'));
    if (id == null) throw const ProxmoxProtocolException('No VMID in response');
    return id;
  }

  /// Whether [vmid] is still free. PVE answers 400 when it is taken.
  Future<bool> isVmidFree(int vmid) async {
    try {
      await get('/cluster/nextid', query: {'vmid': '$vmid'});
      return true;
    } on ProxmoxApiException catch (e) {
      if (e.statusCode == 400) return false;
      rethrow;
    }
  }

  /// Storages of a node that are enabled and accept [content]
  /// (`images`, `rootdir`, `iso`, `vztmpl`, `backup`).
  Future<List<NodeStorage>> storagesFor(String node, String content) async {
    final data = await get('${_node(node)}/storage', query: {'content': content, 'enabled': '1'});
    return [for (final j in asMapList(data)) NodeStorage.fromJson(j)]
        .where((s) => s.active && s.content.contains(content))
        .toList()
      ..sort((a, b) => a.storage.compareTo(b.storage));
  }

  Future<List<StorageContent>> storageContent(String node, String storage, String content) async {
    final data = await get('${_node(node)}/storage/${pathSegment(storage)}/content', query: {'content': content});
    return [for (final j in asMapList(data)) StorageContent.fromJson(j)]
      ..sort((a, b) => a.fileName.toLowerCase().compareTo(b.fileName.toLowerCase()));
  }

  /// All configured interfaces of [node] (bridges, bonds, VLANs, ports).
  Future<List<NodeInterface>> nodeNetwork(String node) async {
    final data = await get('${_node(node)}/network');
    return [for (final j in asMapList(data)) NodeInterface.fromJson(j)]
      ..sort((a, b) => a.rank != b.rank ? a.rank.compareTo(b.rank) : a.iface.compareTo(b.iface));
  }

  /// Updates from the node's last package index refresh. Reading does not
  /// refresh the index and installs nothing.
  Future<List<AptUpdate>> aptUpdates(String node) async {
    final data = await get('${_node(node)}/apt/update');
    return [for (final j in asMapList(data)) AptUpdate.fromJson(j)]..sort((a, b) => a.package.compareTo(b.package));
  }

  /// Refreshes the node's package index (`apt-get update`). Installs
  /// nothing. Returns the task id.
  Future<String> aptRefresh(String node) async => _upid(await post('${_node(node)}/apt/update'));

  Future<String> aptChangelog(String node, String package, {String? version}) async =>
      asString(await get('${_node(node)}/apt/changelog', query: {'name': package, 'version': ?version})) ?? '';

  Future<NodePackages> nodePackages(String node) async =>
      NodePackages.fromJson(asMapList(await get('${_node(node)}/apt/versions')));

  Future<AptRepositories> aptRepositories(String node) async =>
      AptRepositories.fromJson(asMap(await get('${_node(node)}/apt/repositories')));

  /// Whether the node has an active subscription (needed for the enterprise
  /// repository).
  Future<bool> hasSubscription(String node) async =>
      asString(asMap(await get('${_node(node)}/subscription'))['status']) == 'active';

  Future<List<NodeCertificate>> nodeCertificates(String node) async => [
    for (final j in asMapList(await get('${_node(node)}/certificates/info'))) NodeCertificate.fromJson(j),
  ];

  /// Runs [command] in a VM through the guest agent, with [input] on its
  /// standard input. Returns the process id for [agentExecStatus].
  Future<int> agentExec(GuestRef ref, List<String> command, {String? input}) async {
    final data = await _send(
      'POST',
      '${ref.path}/agent/exec',
      body: {'input-data': ?input},
      lists: {'command': command},
    );
    final pid = asInt(asMap(data)['pid']);
    if (pid == null) throw const ProxmoxProtocolException('No process id in response');
    return pid;
  }

  Future<AgentExecStatus> agentExecStatus(GuestRef ref, int pid) async =>
      AgentExecStatus.fromJson(asMap(await get('${ref.path}/agent/exec-status', query: {'pid': '$pid'})));

  Future<AgentOsInfo> agentOsInfo(GuestRef ref) async =>
      AgentOsInfo.fromJson(asMap(asMap(await get('${ref.path}/agent/get-osinfo'))['result']));

  /// Recent tasks of one node (all guests and node-level tasks).
  Future<List<ClusterTask>> nodeTasks(String node, {int limit = 50}) async {
    final data = await get('${_node(node)}/tasks', query: {'limit': '$limit'});
    return [for (final j in asMapList(data)) ClusterTask.fromJson(j)]
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
  }

  /// Reboots or shuts down [node]. Needs Sys.PowerMgmt on `/nodes/{node}`.
  Future<void> nodePower(String node, NodePowerAction action) async =>
      post('${_node(node)}/status', body: {'command': action.apiName});

  Future<List<NetworkBridge>> bridges(String node) async {
    final data = await get('${_node(node)}/network', query: {'type': 'any_bridge'});
    return [for (final j in asMapList(data)) NetworkBridge.fromJson(j)]..sort((a, b) => a.iface.compareTo(b.iface));
  }

  Future<List<ApplianceTemplate>> applianceTemplates(String node) async {
    final data = await get('${_node(node)}/aplinfo');
    return [for (final j in asMapList(data)) ApplianceTemplate.fromJson(j)]
        .where((t) => t.type == null || t.type == 'lxc')
        .toList()
      ..sort((a, b) {
        if (a.isSystem != b.isSystem) return a.isSystem ? -1 : 1;
        return a.headline.toLowerCase().compareTo(b.headline.toLowerCase());
      });
  }

  /// Downloads an appliance template into [storage]. Returns the task id.
  Future<String> downloadAppliance(String node, String storage, String template) async =>
      _upid(await post('${_node(node)}/aplinfo', body: {'storage': storage, 'template': template}));

  /// Lets the node download an ISO image or template. Returns the task id.
  Future<String> downloadUrl(DownloadSpec spec) async =>
      _upid(await post('${_node(spec.node)}/storage/${pathSegment(spec.storage)}/download-url', body: spec.toParams()));

  Future<String> createContainer(LxcCreateSpec spec) async =>
      _upid(await post('${_node(spec.node)}/lxc', body: spec.toParams()));

  Future<String> createVm(VmCreateSpec spec) async =>
      _upid(await post('${_node(spec.node)}/qemu', body: spec.toParams()));

  Future<String> cloneGuest(GuestRef ref, CloneSpec spec) async =>
      _upid(await post('${ref.path}/clone', body: spec.toParams(ref.type)));

  /// Deletes a guest including its disks, backup job entries, replication
  /// jobs and HA configuration. The guest must be stopped.
  Future<String> deleteGuest(GuestRef ref) async =>
      _upid(await delete(ref.path, query: {'purge': '1', 'destroy-unreferenced-disks': '1'}));

  Future<EditableConfig> editableConfig(GuestRef ref) async {
    // Awaited one after the other: until then, a failure is not unhandled.
    final config = guestConfigRaw(ref)..ignore();
    final pending = get('${ref.path}/pending')..ignore();
    return EditableConfig(type: ref.type, raw: await config, pending: parsePendingKeys(asMapList(await pending)));
  }

  /// Applies configuration changes synchronously. [digest] makes the call
  /// fail when someone else changed the configuration in the meantime.
  Future<void> updateConfig(
    GuestRef ref,
    Map<String, String> changes, {
    List<String> delete = const [],
    String? digest,
  }) async {
    await put(
      '${ref.path}/config',
      body: {...changes, if (delete.isNotEmpty) 'delete': delete.join(','), 'digest': ?digest},
    );
  }

  /// Grows a disk, e.g. `size: '+8G'`. Returns the task id (PVE 8+).
  Future<String?> resizeDisk(GuestRef ref, String disk, String size, {String? digest}) async {
    final data = await put('${ref.path}/resize', body: {'disk': disk, 'size': size, 'digest': ?digest});
    final upid = asString(data);
    return upid != null && upid.startsWith('UPID:') ? upid : null;
  }

  Future<List<GuestSnapshot>> snapshots(GuestRef ref) async {
    final data = await get('${ref.path}/snapshot');
    return [for (final j in asMapList(data)) GuestSnapshot.fromJson(j)];
  }

  Future<String> createSnapshot(GuestRef ref, String name, {String? description, bool includeRam = false}) async =>
      _upid(
        await post(
          '${ref.path}/snapshot',
          body: {
            'snapname': name,
            if (description != null && description.trim().isNotEmpty) 'description': description.trim(),
            if (ref.type == GuestType.qemu && includeRam) 'vmstate': '1',
          },
        ),
      );

  Future<String> deleteSnapshot(GuestRef ref, String name) async =>
      _upid(await delete('${ref.path}/snapshot/${pathSegment(name)}'));

  Future<String> rollbackSnapshot(GuestRef ref, String name) async =>
      _upid(await post('${ref.path}/snapshot/${pathSegment(name)}/rollback'));

  Future<String> restoreBackup(RestoreSpec spec) async =>
      _upid(await post('${_node(spec.node)}/${spec.type.apiName}', body: spec.toParams()));

  /// Effective privileges of the current user or token on [path].
  Future<PermissionSet> permissions(String path) async =>
      PermissionSet.fromJson(path, asMap(await get('/access/permissions', query: {'path': path})));

  static String _upid(Object? data) {
    final upid = asString(data);
    if (upid == null || !upid.startsWith('UPID:')) {
      throw const ProxmoxProtocolException('No task id in response');
    }
    return upid;
  }

  /// Opens a terminal proxy for a node shell (`guest == null`) or a guest.
  /// [upgrade] starts the official upgrade console instead of a shell;
  /// Proxmox does that only for `root@pam` signed in with a password.
  Future<TermProxyTicket> termProxy(String node, {GuestRef? guest, bool upgrade = false}) async {
    final path = guest == null ? '${_node(node)}/termproxy' : '${guest.path}/termproxy';
    return TermProxyTicket.fromJson(asMap(await post(path, body: {if (guest == null && upgrade) 'cmd': 'upgrade'})));
  }

  /// Opens the graphical console of a VM.
  Future<TermProxyTicket> vncProxy(GuestRef guest) async {
    final path = '${guest.path}/vncproxy';
    try {
      return TermProxyTicket.fromJson(asMap(await post(path, body: {'websocket': '1', 'generate-password': '1'})));
    } on ProxmoxApiException catch (e) {
      // Versions before 6.2 do not know the second one and start nothing.
      if (e.statusCode != 400) rethrow;
      return TermProxyTicket.fromJson(asMap(await post(path, body: {'websocket': '1'})));
    }
  }

  /// Whether Proxmox starts the upgrade console for this sign-in.
  bool get canUseUpgradeConsole => _token == null && _ticket?.userId == 'root@pam';

  /// WebSocket URL for an opened [TermProxyTicket].
  Uri termProxySocketUri(String node, TermProxyTicket ticket, {GuestRef? guest}) {
    final base = guest == null ? _node(node) : guest.path;
    return endpoint.websocket('$base/vncwebsocket', {'port': '${ticket.port}', 'vncticket': ticket.ticket});
  }
}
