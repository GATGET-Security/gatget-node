import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/remote_access.dart';
import '../../app/router.dart';
import '../../app/vpn_profiles.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/connection/server_connector.dart';
import '../../data/servers/server_profile.dart';
import '../../data/vpn/vpn_profile.dart';
import '../provisioning/form_widgets.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../data/vpn/vpn_platform.dart';
import '../vpn/vpn_actions.dart';
import '../vpn/vpn_import.dart';
import '../../ui/widgets/choice_sheet.dart';
import 'certificate_sheet.dart';
import 'tfa_dialog.dart';

/// Adds a new server or edits an existing one ([editId]).
///
/// The connection is always verified before saving: certificate review
/// (trust on first use for self-signed certificates), login, optional TFA.
class AddServerPage extends ConsumerStatefulWidget {
  const AddServerPage({super.key, this.editId});

  final String? editId;

  @override
  ConsumerState<AddServerPage> createState() => _AddServerPageState();
}

enum _Stage { idle, certificate, login, finishing }

class _AddServerPageState extends ConsumerState<AddServerPage> {
  final _form = GlobalKey<FormState>();
  final _address = TextEditingController();
  final _name = TextEditingController();
  final _tokenId = TextEditingController();
  final _secret = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();

  AuthMethod _auth = AuthMethod.apiToken;
  bool _remember = false;
  bool _obscure = true;
  _Stage _stage = _Stage.idle;
  Object? _error;
  ServerProfile? _existing;

  /// Kept from [initState]: needed when the page is gone.
  late final RemoteAccessController _access = ref.read(remoteAccessProvider.notifier);

  /// The VPN that is up to reach a server for the first time.
  VpnProfile? _via;

  /// The profile a new server is reached with, chosen by the user.
  VpnProfile? _way;

  bool get _busy => _stage != _Stage.idle;
  bool get _editing => _existing != null;

  @override
  void initState() {
    super.initState();
    final id = widget.editId;
    if (id == null) return;
    final p = ref.read(serversProvider).profiles.where((p) => p.id == id).firstOrNull;
    if (p == null || p.isDemo) return;
    _existing = p;
    _address.text = p.endpoint.display;
    _name.text = p.name;
    _auth = p.authMethod;
    _tokenId.text = p.tokenId ?? '';
    _username.text = p.username == null ? '' : PasswordCredentials.joinUserId(p.username!, p.realm);
    _remember = p.savePassword;
    for (final c in [_address, _tokenId, _username]) {
      c.addListener(_onIdentityEdited);
    }
  }

  void _onIdentityEdited() {
    if (mounted) setState(() {});
  }

  /// The profile the form currently describes (without name and pin), or
  /// `null` while the address is invalid.
  ServerProfile? _candidate() {
    final ProxmoxEndpoint endpoint;
    try {
      endpoint = ProxmoxEndpoint.parse(_address.text);
    } on EndpointFormatException {
      return null;
    }
    final (user, realm) = _splitUser();
    return ServerProfile(
      id: _existing?.id ?? '',
      name: '',
      host: endpoint.host,
      port: endpoint.port,
      authMethod: _auth,
      tokenId: _auth == AuthMethod.apiToken ? _tokenId.text.trim() : null,
      username: _auth == AuthMethod.password ? user : null,
      realm: _auth == AuthMethod.password ? realm : 'pam',
    );
  }

  /// Whether the saved secret may be reused: only for the exact identity
  /// (address, port, user, sign-in method) it was entered for.
  bool get _identityKept {
    final existing = _existing;
    final candidate = _candidate();
    return existing != null && candidate != null && existing.sameIdentity(candidate);
  }

  @override
  void dispose() {
    for (final c in [_address, _name, _tokenId, _secret, _username, _password]) {
      c.dispose();
    }
    if (_via != null) scheduleMicrotask(_access.release);
    super.dispose();
  }

  /// Away from home, a new server is only reachable through a VPN.
  Future<void> _connectVia(VpnProfile vpn) async {
    final consent = await ref.read(vpnPlatformProvider).requestConsent();
    if (!mounted || _busy || !reportConsent(context, consent)) return;
    setState(() {
      _stage = _Stage.certificate;
      _error = null;
    });
    final result = await _access.hold(vpn);
    if (!mounted) {
      _access.release();
      return;
    }
    setState(() => _stage = _Stage.idle);
    if (result.start != TunnelStart.up) {
      setState(() => _error = ServerPathException(result.problem));
      return;
    }
    _via = _way = vpn;
    await _submit();
  }

  Future<void> _chooseWay() async {
    final l = context.l10n;
    final profiles = ref.read(vpnProfilesProvider);
    const add = 'add';
    String? picked = add;
    if (profiles.isNotEmpty) {
      picked = await showChoiceSheet<String>(
        context,
        title: l.vpnWay,
        selected: _way?.id ?? '',
        options: [('', l.vpnWayDirect), for (final p in profiles) (p.id, p.name), (add, l.vpnAdd)],
        footer: l.vpnWayHint,
      );
    }
    if (picked == null || !mounted) return;
    final way = picked == add
        ? await addVpnProfile(context, ref, open: false)
        : profiles.where((p) => p.id == picked).firstOrNull;
    if (!mounted || (picked == add && way == null)) return;
    setState(() {
      _way = way;
      _error = null;
    });
    if (_via != null && _via?.id != way?.id) {
      _via = null;
      _access.release();
    }
  }

  /// The profile that belongs to a new server: the chosen one, or the one
  /// whose tunnel was in use while the server was found.
  VpnProfile? _wayUsed(ServerProfile server) {
    if (_via case final via?) return via;
    if (_editing || ref.read(remoteAccessProvider).path != ServerPath.tunnel) return null;
    final active = vpnProfileFor(ref.read(vpnProfilesProvider), ref.read(activeServerProvider));
    return active != null && (serverCovered(active.config, server) ?? false) ? active : null;
  }

  (String user, String realm) _splitUser() {
    final raw = _username.text.trim();
    final at = raw.lastIndexOf('@');
    if (at <= 0 || at == raw.length - 1) return (raw, 'pam');
    return (raw.substring(0, at), raw.substring(at + 1));
  }

  String? _validateAddress(String? v) {
    final l = context.l10n;
    try {
      ProxmoxEndpoint.parse(v ?? '');
      return null;
    } on EndpointFormatException catch (e) {
      return switch (e.error) {
        EndpointFormatError.empty => l.addressRequired,
        EndpointFormatError.insecureScheme => l.addressInsecure,
        EndpointFormatError.invalid => l.addressInvalid,
      };
    }
  }

  /// The certificate of the server. Behind a VPN that just started, the
  /// first attempts can be lost.
  Future<CertificateInfo> _probe(ServerConnector connector, ProxmoxEndpoint endpoint) async {
    if (_via == null) return connector.probeCertificate(endpoint);
    for (var attempt = 1; ; attempt++) {
      try {
        return await connector.probeCertificate(endpoint).timeout(const Duration(seconds: 5));
      } on Object catch (e) {
        final passing = e is SocketException || e is TimeoutException || e is ProxmoxConnectionException;
        if (!passing || attempt == 4 || !mounted) rethrow;
      }
      await Future<void>.delayed(const Duration(milliseconds: 700));
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    // A chosen VPN that ended meanwhile is started again. Without it,
    // another device could have the address of the server.
    if (_via case final via? when !await _access.holds(via)) {
      _access.release();
      _via = null;
    }
    if (!mounted || _busy) return;
    if (_way case final way? when _via == null) return _connectVia(way);
    final l = context.l10n;
    final endpoint = ProxmoxEndpoint.parse(_address.text);
    final existing = _existing;
    final connector = ref.read(serverConnectorProvider);
    final secrets = ref.read(boundSecretsProvider);
    final (user, realm) = _splitUser();

    final sameConnection = existing != null && _identityKept;

    // Renaming only: no need to reach the server.
    if (sameConnection && _secret.text.isEmpty && _password.text.isEmpty && existing.savePassword == _remember) {
      await ref
          .read(serversProvider.notifier)
          .save(
            existing.copyWith(name: _name.text.trim().isEmpty ? existing.name : _name.text.trim()),
            activate: false,
          );
      if (mounted) await _leave(l.serverSaved);
      return;
    }

    setState(() {
      _stage = _Stage.certificate;
      _error = null;
    });
    try {
      // 1. Certificate: system-trusted, previously pinned, or reviewed now.
      final CertificateInfo cert;
      try {
        cert = await _probe(connector, endpoint);
      } on TimeoutException {
        throw const ProxmoxConnectionException('certificate probe timed out', isTimeout: true);
      } on SocketException catch (e) {
        throw ProxmoxConnectionException(e.message);
      } on TlsException catch (e) {
        throw ProxmoxConnectionException(e.message);
      }
      // Everything below relies on this certificate.
      if (_via case final via? when !await _access.holds(via)) throw const ServerPathException(PathProblem.service);
      final known = existing != null && existing.host == endpoint.host && existing.port == endpoint.port;
      final previous = known ? existing.pinnedFingerprint : null;
      String? pin;
      if (previous != null && normalizeFingerprint(previous) == cert.sha256) {
        pin = previous;
      } else if (previous != null || !cert.systemTrusted) {
        // A different certificate than the confirmed one needs a decision,
        // even when a known authority signed it.
        if (!mounted) return;
        final trusted = await showCertificateSheet(
          context,
          info: cert,
          host: endpoint.display,
          review: previous != null
              ? CertificateReview.changed
              : known
              ? CertificateReview.unconfirmed
              : CertificateReview.first,
        );
        if (!trusted) return;
        // A known authority keeps vouching for its successors.
        pin = cert.systemTrusted ? null : cert.sha256;
      }

      // 2. Credentials. A blank field keeps the saved secret, but only for
      // the identity it was entered for: never send it to another target.
      final saved = existing != null && sameConnection
          ? await secrets.read(existing.secretKey, existing.credentialBinding)
          : null;
      final ProxmoxCredentials credentials;
      final String secret;
      if (_auth == AuthMethod.apiToken) {
        secret = _secret.text.trim().isEmpty ? (saved ?? '') : _secret.text.trim();
        credentials = ApiTokenCredentials(tokenId: _tokenId.text.trim(), secret: secret);
      } else {
        secret = _password.text.isEmpty ? (saved ?? '') : _password.text;
        credentials = PasswordCredentials(username: user, realm: realm, password: secret);
      }
      if (secret.isEmpty) {
        setState(() => _error = const ProxmoxAuthException('missing secret'));
        return;
      }

      var profile = ServerProfile(
        id: existing?.id ?? ServerProfile.newId(),
        name: _name.text.trim(),
        host: endpoint.host,
        port: endpoint.port,
        authMethod: _auth,
        tokenId: _auth == AuthMethod.apiToken ? _tokenId.text.trim() : null,
        username: _auth == AuthMethod.password ? user : null,
        realm: _auth == AuthMethod.password ? realm : 'pam',
        savePassword: _auth == AuthMethod.password && _remember,
        pinnedFingerprint: pin,
      );

      // 3. Login (+ second factor).
      if (!mounted) return;
      setState(() => _stage = _Stage.login);
      final client = connector.createClient(profile);
      final outcome = await client.login(credentials);
      if (outcome case LoginNeedsTfa(:final challenge)) {
        var invalid = false;
        while (true) {
          if (!mounted) return;
          final answer = await showTfaDialog(context, challenge: challenge, invalid: invalid);
          if (answer == null) return;
          try {
            await client.completeTfa(challenge, answer.code, method: answer.method);
            break;
          } on ProxmoxAuthException {
            invalid = true;
          }
        }
      }

      // 4. Default name: cluster name, single node name, or host.
      if (!mounted) return;
      setState(() => _stage = _Stage.finishing);
      if (profile.name.isEmpty) {
        profile = profile.copyWith(name: await _suggestName(client) ?? endpoint.host);
      }
      if (!mounted) return;

      final String storeSecret = switch (_auth) {
        AuthMethod.apiToken => secret,
        AuthMethod.password => _remember ? secret : '',
      };
      final via = _wayUsed(profile);
      // The first server opens the main views, which can close this page
      // while it is still saving: nothing below may need it. The VPN comes
      // first, so that the server is never there without its way.
      final servers = ref.read(serversProvider.notifier);
      final session = ref.read(sessionProvider.notifier);
      if (via != null) {
        final id = profile.id;
        await ref.read(vpnProfilesProvider.notifier).change(via.id, (p) => p.copyWith(serverIds: {...p.serverIds, id}));
      }
      session.adopt(profile.id, client);
      await servers.save(profile, secret: storeSecret);
      if (mounted) await _leave(existing == null ? l.serverAdded(profile.name) : l.serverSaved);
    } on ProxmoxException catch (e) {
      if (mounted) setState(() => _error = e);
    } on ServerPathException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _stage = _Stage.idle);
    }
  }

  Future<String?> _suggestName(ProxmoxClient client) async {
    try {
      final info = await client.clusterInfo();
      if (info.name != null && info.name!.isNotEmpty) return info.name;
      final nodes = await client.clusterResources(type: 'node');
      if (nodes.length == 1 && nodes.first['node'] is String) return nodes.first['node'] as String;
    } on ProxmoxException {
      // Name is cosmetic; fall back to the host.
    }
    return null;
  }

  Future<void> _leave(String message) async {
    context.showSnack(message);
    // The first server opens the main views below this page. They have to be
    // there before it can close.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.dashboard);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final error = _error;
    final keepSecret = _editing && _identityKept;
    final secretHint = keepSecret ? l.keepSecretHint : null;

    return Scaffold(
      appBar: AppBar(title: Text(_editing ? l.editServer : l.addServer)),
      body: SafeArea(
        child: Form(
          key: _form,
          child: AutofillGroup(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Text(l.addServerIntro, style: context.text.bodyMedium?.copyWith(color: c.textMuted)),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _address,
                  enabled: !_busy,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                  validator: _validateAddress,
                  decoration: InputDecoration(
                    labelText: l.addressLabel,
                    hintText: '192.168.1.10',
                    helperText: l.addressHelper,
                    prefixIcon: const Icon(LucideIcons.globe),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _name,
                  enabled: !_busy,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l.serverNameLabel,
                    helperText: l.serverNameHelper,
                    prefixIcon: const Icon(LucideIcons.tag),
                  ),
                ),
                if (!_editing && ref.watch(vpnPlatformProvider).supported) ...[
                  const SizedBox(height: 16),
                  ListCard(
                    children: [
                      NavRow(
                        icon: LucideIcons.shield,
                        title: l.vpnWay,
                        value: _way?.name ?? l.vpnWayDirect,
                        onTap: _busy ? null : () => unawaited(_chooseWay()),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                Text(l.authMethodLabel, style: context.text.titleSmall),
                const SizedBox(height: 8),
                SegmentedButton<AuthMethod>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: AuthMethod.apiToken,
                      icon: const Icon(LucideIcons.keyRound, size: 18),
                      label: Text(l.authApiToken),
                    ),
                    ButtonSegment(
                      value: AuthMethod.password,
                      icon: const Icon(LucideIcons.user, size: 18),
                      label: Text(l.authPassword),
                    ),
                  ],
                  selected: {_auth},
                  onSelectionChanged: _busy ? null : (s) => setState(() => _auth = s.first),
                ),
                const SizedBox(height: 16),
                if (_auth == AuthMethod.apiToken)
                  ..._tokenFields(context, secretHint)
                else
                  ..._passwordFields(context, secretHint),
                if (_editing && !keepSecret) ...[
                  const SizedBox(height: 12),
                  FormNotice(icon: LucideIcons.shieldAlert, text: l.credentialsIdentityChanged),
                ],
                if (error != null) ...[const SizedBox(height: 16), _ErrorBox(error: error)],
                if (error is ProxmoxConnectionException && _via == null)
                  for (final vpn in ref.watch(vpnProfilesProvider))
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : () => unawaited(_connectVia(vpn)),
                        icon: const Icon(LucideIcons.shieldCheck, size: 18),
                        label: Text(l.vpnViaProfile(vpn.name)),
                      ),
                    ),
                if (_editing && ref.watch(vpnPlatformProvider).supported) ...[
                  const SizedBox(height: 16),
                  ListCard(
                    children: [
                      NavRow(
                        icon: LucideIcons.shield,
                        title: l.vpnRemoteAccess,
                        value: vpnProfileFor(ref.watch(vpnProfilesProvider), _existing)?.name ?? l.vpnRemoteNone,
                        onTap: () {
                          final vpn = vpnProfileFor(ref.read(vpnProfilesProvider), _existing);
                          unawaited(context.push(vpn == null ? Routes.vpn : Routes.vpnProfile(vpn.id)));
                        },
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _busy ? null : _submit,
                  icon: _busy
                      ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(LucideIcons.plugZap),
                  label: Text(switch (_stage) {
                    _Stage.idle => _editing ? l.saveAndTest : l.connect,
                    _Stage.certificate => l.stageCertificate,
                    _Stage.login => l.stageLogin,
                    _Stage.finishing => l.stageFinishing,
                  }),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(LucideIcons.lock, size: 16, color: c.textMuted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(l.secretsStoredLocally, style: context.text.bodySmall?.copyWith(color: c.textMuted)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _tokenFields(BuildContext context, String? secretHint) {
    final l = context.l10n;
    return [
      TextFormField(
        controller: _tokenId,
        enabled: !_busy,
        autocorrect: false,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        validator: (v) => ApiTokenCredentials.isValidTokenId(v ?? '') ? null : l.tokenIdInvalid,
        decoration: InputDecoration(
          labelText: l.tokenIdLabel,
          hintText: 'root@pam!gatget',
          prefixIcon: const Icon(LucideIcons.idCard),
        ),
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _secret,
        enabled: !_busy,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        obscureText: _obscure,
        validator: (v) => (v ?? '').trim().isEmpty && !_editing ? l.secretRequired : null,
        onFieldSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: l.tokenSecretLabel,
          hintText: 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx',
          helperText: secretHint,
          prefixIcon: const Icon(LucideIcons.keyRound),
          suffixIcon: _obscureToggle(context),
        ),
      ),
      const SizedBox(height: 8),
      Card(
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          leading: const Icon(LucideIcons.circleHelp),
          title: Text(l.tokenHelpTitle),
          shape: const Border(),
          collapsedShape: const Border(),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [Text(l.tokenHelpBody, style: context.text.bodyMedium)],
        ),
      ),
    ];
  }

  List<Widget> _passwordFields(BuildContext context, String? secretHint) {
    final l = context.l10n;
    return [
      TextFormField(
        controller: _username,
        enabled: !_busy,
        autocorrect: false,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.username],
        validator: (v) => (v ?? '').trim().isEmpty ? l.usernameRequired : null,
        decoration: InputDecoration(
          labelText: l.usernameLabel,
          hintText: 'root@pam',
          helperText: l.usernameHelper,
          prefixIcon: const Icon(LucideIcons.user),
        ),
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _password,
        enabled: !_busy,
        obscureText: _obscure,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        autofillHints: const [AutofillHints.password],
        validator: (v) => (v ?? '').isEmpty && !(_editing && _existing!.savePassword) ? l.passwordRequired : null,
        onFieldSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: l.password,
          helperText: _editing && _existing!.savePassword ? secretHint : null,
          prefixIcon: const Icon(LucideIcons.lock),
          suffixIcon: _obscureToggle(context),
        ),
      ),
      const SizedBox(height: 8),
      SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        value: _remember,
        onChanged: _busy ? null : (v) => setState(() => _remember = v),
        title: Text(l.rememberPassword),
        subtitle: Text(l.rememberPasswordHint),
      ),
    ];
  }

  Widget _obscureToggle(BuildContext context) => IconButton(
    tooltip: _obscure ? context.l10n.showPassword : context.l10n.hidePassword,
    icon: Icon(_obscure ? LucideIcons.eye : LucideIcons.eyeOff),
    onPressed: () => setState(() => _obscure = !_obscure),
  );
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final d = describeError(context, error);
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.danger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.danger.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(errorIcon(error), color: c.danger, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.title, style: context.text.titleSmall),
                const SizedBox(height: 2),
                Text(d.hint, style: context.text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
