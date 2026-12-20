import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'credentials.dart';
import 'endpoint.dart';
import 'errors.dart';
import 'json.dart';
import 'models/guest.dart';
import 'models/node.dart';
import 'models/resources.dart';
import 'models/storage.dart';
import 'models/tasks.dart';
import 'termproxy.dart';
import 'tls.dart';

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

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, String>? body,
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
    if (body != null) request.bodyFields = body;

    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(timeout);
      response = await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException {
      throw const ProxmoxConnectionException('Request timed out', isTimeout: true);
    } on HandshakeException catch (e) {
      throw _certificateError(e);
    } on TlsException catch (e) {
      throw _certificateError(e);
    } on SocketException catch (e) {
      throw ProxmoxConnectionException(e.message.isEmpty ? e.toString() : e.message);
    } on http.ClientException catch (e) {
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

  static String _node(String node) => '/nodes/${Uri.encodeComponent(node)}';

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
  Future<String> powerAction(GuestRef ref, PowerAction action) async {
    final data = await post('${ref.path}/status/${action.apiName}');
    return asString(data) ?? '';
  }

  Future<TaskStatus> taskStatus(String node, String upid) async =>
      TaskStatus.fromJson(asMap(await get('${_node(node)}/tasks/${Uri.encodeComponent(upid)}/status')));

  Future<List<TaskLogLine>> taskLog(String node, String upid, {int limit = 500}) async {
    final data = await get(
      '${_node(node)}/tasks/${Uri.encodeComponent(upid)}/log',
      query: {'start': '0', 'limit': '$limit'},
    );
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

  Future<List<ZfsPool>> zfsPools(String node) async {
    try {
      final data = await get('${_node(node)}/disks/zfs');
      return [for (final j in asMapList(data)) ZfsPool.fromJson(j)];
    } on ProxmoxApiException {
      // Nodes without ZFS answer with an error on some versions.
      return const [];
    }
  }

  Future<List<BackupEntry>> backups(String node, String storage, {int? vmid}) async {
    final data = await get(
      '${_node(node)}/storage/${Uri.encodeComponent(storage)}/content',
      query: {'content': 'backup', if (vmid != null) 'vmid': '$vmid'},
    );
    return [for (final j in asMapList(data)) BackupEntry.fromJson(storage, j)];
  }

  Future<List<BackupJob>> backupJobs() async {
    final data = await get('/cluster/backup');
    return [for (final j in asMapList(data)) BackupJob.fromJson(j)];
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

  /// Opens a terminal proxy for a node shell (`guest == null`) or a guest.
  Future<TermProxyTicket> termProxy(String node, {GuestRef? guest}) async {
    final path = guest == null ? '${_node(node)}/termproxy' : '${guest.path}/termproxy';
    return TermProxyTicket.fromJson(asMap(await post(path)));
  }

  /// WebSocket URL for an opened [TermProxyTicket].
  Uri termProxySocketUri(String node, TermProxyTicket ticket, {GuestRef? guest}) {
    final base = guest == null ? _node(node) : guest.path;
    return endpoint.websocket('$base/vncwebsocket', {'port': '${ticket.port}', 'vncticket': ticket.ticket});
  }
}
