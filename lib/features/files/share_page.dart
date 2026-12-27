import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_tabs.dart';
import '../../app/file_transfers.dart';
import '../../app/providers.dart';
import '../../app/share_discovery.dart';
import '../../app/share_providers.dart';
import '../../app/sync_providers.dart';
import '../../core/proxmox/proxmox.dart' show InputProblem;
import '../../data/files/file_host.dart';
import '../../data/files/share_exception.dart';
import '../../data/files/share_finder.dart';
import '../../data/files/share_setup.dart';
import '../../ui/context_ext.dart';
import '../../ui/file_labels.dart';
import '../../ui/validation.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/secret_field.dart';
import '../../ui/widgets/step_list.dart';
import '../manage/confirm_sheet.dart';
import '../provisioning/form_widgets.dart';
import '../servers/certificate_sheet.dart';
import '../terminal/ssh_prompts.dart';
import 'file_sheets.dart' show HostLine;
import 'found_shares.dart';

/// Sets up a share, or changes [host]. Returns what was saved.
Future<ShareHost?> openSharePage(BuildContext context, {required FileHostKind kind, ShareHost? host}) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<ShareHost>(
        builder: (_) => SharePage(kind: kind, host: host),
      ),
    );

/// Lets the user choose a folder of the phone. The one that was chosen before
/// is returned, not saved twice.
Future<ShareHost?> addDeviceFolder(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final String? folder;
  try {
    folder = await ref.read(deviceFoldersProvider).pick();
  } on ShareException catch (e) {
    if (context.mounted) {
      final other = e.kind == ShareFailure.wrongService;
      context.showSnack(other ? l.shFolderOther : describeShareFailure(l, e.kind).title, error: true);
    }
    return null;
  }
  if (folder == null) return null;
  final same = ref.read(shareHostsProvider).where((h) => h.path == folder).firstOrNull;
  if (same != null) return same;
  final host = ShareHost(id: ShareHosts.newId(), kind: FileHostKind.device, name: '', path: folder);
  final named = host.copyWith(name: _nameOf(l.shGroupDevice, host));
  await ref.read(shareHostsProvider.notifier).save(named);
  return named;
}

/// The last part of the path, or [whole] for the entire storage.
String _nameOf(String whole, ShareHost host) {
  final name = host.address.split('/').last.trim();
  return name.isEmpty ? whole : name;
}

/// Removes the saved connection [host] after a question that says what goes
/// with it. Nothing on the server or the phone is deleted.
Future<bool> deleteShare(BuildContext context, WidgetRef ref, ShareHost host) async {
  if (host.demo) return false;
  final l = context.l10n;
  final device = host.kind == FileHostKind.device;
  final tabs = ref.read(fileTabsProvider).all.where((t) => t.hostId == host.id).length;
  final transfers = ref
      .read(fileTransfersProvider)
      .where((t) => !t.status.isOver && (t.host.id == host.id || t.source?.id == host.id))
      .length;
  final pairs = ref.read(syncPairsProvider.notifier).using({host.id});
  final ok = await showConfirmSheet(
    context,
    icon: LucideIcons.trash2,
    title: l.sshDeleteHostTitle(host.displayName),
    body: device ? l.shDeleteDeviceBody : l.shDeleteBody,
    target: host.address,
    bullets: [
      if (tabs > 0) l.sshDeleteTabs(tabs),
      if (transfers > 0) l.sshDeleteTransfers(transfers),
      if (pairs > 0) l.syUsedBy(pairs),
    ],
    confirmLabel: device ? l.shDeleteDevice : l.shDelete,
    destructive: true,
  );
  if (!ok || !context.mounted) return false;
  final messenger = ScaffoldMessenger.maybeOf(context);
  await ref.read(shareHostsProvider.notifier).remove(host.id);
  messenger?.showSnackBar(SnackBar(content: Text(l.sshDeleted(host.displayName))));
  return true;
}

class SharePage extends ConsumerStatefulWidget {
  const SharePage({super.key, required this.kind, this.host});
  final FileHostKind kind;
  final ShareHost? host;

  @override
  ConsumerState<SharePage> createState() => _SharePageState();
}

class _SharePageState extends ConsumerState<SharePage> {
  final _form = GlobalKey<FormState>();
  late final ShareHost _old = widget.host ?? ShareHost(id: ShareHosts.newId(), kind: widget.kind, name: '');
  late final _address = TextEditingController(text: widget.host == null ? '' : _typed(_old));
  late final _name = TextEditingController(text: _old.name);
  late final _user = TextEditingController(text: _old.username);
  late final _domain = TextEditingController(text: _old.domain);
  late final _shares = TextEditingController(text: _old.shares.join(', '));
  final _password = TextEditingController();
  late bool _encrypted = _old.encrypted;
  late bool _guest = _old.guest;
  late bool _remember = _old.rememberPassword;
  late String? _certificate = _old.certificate;
  late String _folder = _old.path;
  late bool _more = _old.domain.isNotEmpty || _old.shares.isNotEmpty || _old.encrypted || _old.guest;
  bool _hasPassword = false;
  bool _byHand = false;

  /// What answered at the address, for WebDAV. Set anew when it changes.
  DavSite? _site;
  BrowserSignIn? _browser;
  bool _busy = false;
  Object? _error;

  bool get _editing => widget.host != null;
  bool get _smb => widget.kind == FileHostKind.smb;
  bool get _dav => widget.kind == FileHostKind.webdav;

  static String _typed(ShareHost h) {
    final host = h.host.contains(':') ? '[${h.host}]' : h.host;
    final port = h.port == ShareHost.defaultPorts[h.kind] ? '' : ':${h.port}';
    return h.kind == FileHostKind.webdav ? 'https://$host$port${h.path}' : '$host$port';
  }

  @override
  void initState() {
    super.initState();
    if (_editing) unawaited(_look());
    for (final c in [_address, _user, _domain]) {
      c.addListener(_edited);
    }
  }

  /// Only whether there is one; its value never reaches the page.
  Future<void> _look() async {
    final has = await ref.read(boundSecretsProvider).has(_old.secretKey, _old.credentialBinding);
    if (mounted) setState(() => _hasPassword = has);
  }

  late String _lastAddress = _address.text;
  void _edited() {
    if (!mounted) return;
    setState(() {
      if (_lastAddress != _address.text) {
        _lastAddress = _address.text;
        _site = null;
        _stopBrowser();
      }
    });
  }

  void _stopBrowser() {
    _browser?.cancel();
    _browser = null;
  }

  @override
  void dispose() {
    _stopBrowser();
    for (final c in [_address, _name, _user, _domain, _shares, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  /// The name a suggestion filled in. One the user typed stays.
  String _suggested = '';

  /// Fills in where the server is. Whom to sign in as, only the user knows.
  void _choose(FoundShare found) {
    _address.text = found.address;
    if (_name.text.trim().isEmpty || _name.text == _suggested) _name.text = _suggested = found.name;
    FocusScope.of(context).unfocus();
  }

  /// What the page describes now. `null` if the address is none.
  ShareHost? get _host {
    final base = _old.copyWith(
      name: _name.text.trim(),
      username: _guest ? '' : _user.text.trim(),
      rememberPassword: _remember,
    );
    if (_smb) {
      final a = parseSmbAddress(_address.text);
      if (a == null) return null;
      final names = <String>{};
      for (final s in [?a.share, ..._shares.text.split(',')]) {
        if (s.trim().isNotEmpty) names.add(s.trim());
      }
      return base.copyWith(
        host: a.host,
        port: a.port ?? ShareHost.defaultPorts[FileHostKind.smb],
        domain: _guest ? '' : _domain.text.trim(),
        shares: names.toList(),
        encrypted: _encrypted,
        guest: _guest,
      );
    }
    if (_dav) {
      final uri = parseDavAddress(_address.text);
      if (uri == null) return null;
      final site = _site;
      final moved = uri.host != _old.host || uri.port != _old.port;
      // The path of the old address belongs to the old user.
      final path = site?.path ?? uri.path;
      final next = base.copyWith(
        host: uri.host,
        port: uri.port,
        path: path,
        nextcloud: site?.nextcloud ?? _old.nextcloud,
      );
      final pin = site?.pinned ?? (moved ? null : _certificate);
      return pin == null ? next.copyWith(clearCertificate: true) : next.copyWith(certificate: pin);
    }
    return base.copyWith(path: _folder);
  }

  bool get _keepPassword => _hasPassword && (_host?.sameIdentity(_old) ?? false);

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Looks what is at the address, and lets the user judge a certificate
  /// nobody vouches for. Nothing about the user is sent for that.
  Future<DavSite?> _find() async {
    final asked = _address.text;
    final uri = parseDavAddress(asked);
    if (uri == null) return null;
    final setup = ref.read(shareSetupProvider);
    var pin = uri.host == _old.host && uri.port == _old.port ? _certificate : null;
    var site = await setup.find(uri, certificate: pin);
    if (!mounted || _address.text != asked) return null;
    if (site.untrusted case final cert?) {
      final trusted = await showCertificateSheet(
        context,
        info: cert,
        host: uri.authority,
        review: pin == null ? CertificateReview.first : CertificateReview.changed,
      );
      if (!trusted || !mounted) return null;
      pin = cert.sha256;
      site = await setup.find(uri, certificate: pin);
      if (site.untrusted != null) throw const ShareException(ShareFailure.certificate);
    }
    // What was found belongs to the address that was asked, and no other.
    if (!mounted || _address.text != asked) return null;
    setState(() => _site = site);
    return site;
  }

  Future<void> _connect() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    await _run(() async {
      if (_dav && _site == null) {
        final site = await _find();
        // A Nextcloud first offers the way through the browser.
        if (site == null || site.nextcloud && _password.text.isEmpty && !_keepPassword) return;
      }
      // From here on nothing is read from the fields any more: what the user
      // writes there meanwhile is about something else.
      final typed = _password.text;
      final host = typed.isEmpty ? _host! : _host!.copyWith(issued: false);
      final password = typed.isNotEmpty || _guest
          ? typed
          : _keepPassword
          ? await ref.read(boundSecretsProvider).read(_old.secretKey, _old.credentialBinding) ?? ''
          : '';
      if (mounted) await _finish(host, password);
    });
  }

  /// Saves only what was seen to work.
  Future<bool> _finish(ShareHost host, String password) async {
    final settled = _dav ? await ref.read(shareSetupProvider).settle(host, password) : host;
    final connection = await ref.read(shareConnectorProvider).connect(settled, password);
    await connection.close();
    return mounted && await _save(settled, password);
  }

  Future<bool> _save(ShareHost host, String? password) async {
    final l = context.l10n;
    final all = ref.read(shareHostsProvider);
    final same = all.where((h) => h.id != host.id && h.sameIdentity(host)).firstOrNull;
    if (same != null && !_editing) {
      Navigator.of(context).pop(same);
      context.showSnack(l.shExists(same.displayName));
      return false;
    }
    await ref.read(shareHostsProvider.notifier).save(host, password: host.rememberPassword ? password : '');
    if (!mounted) return true;
    Navigator.of(context).pop(host);
    context.showSnack(l.shSaved);
    return true;
  }

  Future<void> _signInBrowser(DavSite site) => _run(() async {
    // The password belongs to the server that makes it. The address may be
    // another one by the time it arrives.
    final host = _host!, asked = _address.text, setup = ref.read(shareSetupProvider);
    final signIn = await setup.signIn(site);
    if (!mounted || _address.text != asked) return signIn.cancel();
    setState(() => _browser = signIn);
    try {
      if (!await ref.read(browserProvider)(signIn.page)) {
        signIn.cancel();
        throw const ShareException(ShareFailure.other);
      }
      final found = await signIn.done;
      final issued = host.copyWith(username: found.user, rememberPassword: true, issued: true);
      var kept = false;
      try {
        if (!mounted || !identical(_browser, signIn)) return;
        _user.text = found.user;
        _remember = true;
        kept = await _finish(issued.copyWith(name: _name.text.trim()), found.password);
      } finally {
        // Nobody would ever use it, and it would stay valid.
        if (!kept) unawaited(setup.revoke(issued, found.password).catchError((Object _) {}));
      }
    } finally {
      if (mounted && identical(_browser, signIn)) setState(() => _browser = null);
    }
  });

  Future<void> _chooseFolder() => _run(() async {
    final folder = await ref.read(deviceFoldersProvider).pick();
    if (folder != null && mounted) setState(() => _folder = folder);
  });

  String? _required(String? v) => (v ?? '').trim().isEmpty ? problemText(context, InputProblem.required) : null;

  String? _checkAddress(String? v) {
    final l = context.l10n;
    final text = (v ?? '').trim();
    if (text.isEmpty) return problemText(context, InputProblem.required);
    if (_smb) return parseSmbAddress(text) == null ? l.shAddressInvalid : null;
    if (text.toLowerCase().startsWith('http://')) return l.shHttpsOnly;
    return parseDavAddress(text) == null ? l.shAddressInvalid : null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final muted = context.text.bodySmall?.copyWith(color: context.colors.textMuted);
    final site = _site;
    // The search goes on while its card is scrolled away.
    if (!_editing && !_isDevice) ref.listen(shareDiscoveryProvider(widget.kind), (_, _) {});
    final cloud = site?.nextcloud ?? (_dav && _old.nextcloud && (_host?.host == _old.host));
    final browserFirst = cloud && !_byHand && !_keepPassword;
    final needsSignIn = _smb || _dav && (site != null || _editing);
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (widget.kind) {
          _ when _editing => l.shEdit,
          FileHostKind.smb => l.shKindSmb,
          FileHostKind.webdav => l.shKindDav,
          _ => l.shKindDevice,
        }),
        actions: [
          if (_editing) ...[
            if (!_isDevice)
              IconButton(
                tooltip: l.shDiagnose,
                icon: const Icon(LucideIcons.stethoscope),
                onPressed: _busy ? null : () => unawaited(openShareDiagnosis(context, _old)),
              ),
            IconButton(
              tooltip: _isDevice ? l.shDeleteDevice : l.shDelete,
              icon: const Icon(LucideIcons.trash2),
              onPressed: _busy
                  ? null
                  : () async {
                      if (await deleteShare(context, ref, _old) && context.mounted) Navigator.of(context).pop();
                    },
            ),
          ],
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (!_editing && !_isDevice)
              FoundShares(kind: widget.kind, chosen: _address.text.trim(), onChosen: _choose),
            FormSection(
              children: [
                if (_isDevice) ...[
                  HostLine(_host!.copyWith(name: _name.text)),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _chooseFolder,
                    icon: const Icon(LucideIcons.folderOpen, size: 18),
                    label: Text(l.shFolderAgain),
                  ),
                ] else
                  TextFormField(
                    controller: _address,
                    decoration: InputDecoration(
                      labelText: _smb ? l.shServer : l.shDavAddress,
                      hintText: _smb ? 'nas.example' : 'https://cloud.example',
                      helperText: _smb ? l.shSmbAddressHelp : l.shDavAddressHelp,
                      helperMaxLines: 5,
                      errorMaxLines: 3,
                    ),
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.next,
                    validator: _checkAddress,
                  ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  decoration: InputDecoration(labelText: l.sshDisplayName, helperText: l.optional),
                  maxLength: 60,
                  onChanged: _isDevice ? (_) => setState(() {}) : null,
                ),
              ],
            ),
            if (needsSignIn && browserFirst && site != null)
              FormSection(
                title: l.sshAuthentication,
                children: [
                  if (_browser == null)
                    FilledButton.icon(
                      onPressed: _busy ? null : () => unawaited(_signInBrowser(site)),
                      icon: const Icon(LucideIcons.globe, size: 18),
                      label: Text(l.shBrowser),
                    )
                  else ...[
                    Row(
                      children: [
                        const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                        const SizedBox(width: 12),
                        Expanded(child: Text(l.shBrowserWaiting)),
                      ],
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(onPressed: _stopBrowser, child: Text(l.cancel)),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(l.shBrowserHint, style: muted),
                  if (site.pinned != null) ...[const SizedBox(height: 8), Text(l.shBrowserPinned, style: muted)],
                  const SizedBox(height: 6),
                  if (_browser == null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(onPressed: () => setState(() => _byHand = true), child: Text(l.shByHand)),
                    ),
                ],
              )
            else if (needsSignIn)
              FormSection(
                title: l.sshAuthentication,
                children: [
                  if (!_guest) ...[
                    TextFormField(
                      controller: _user,
                      decoration: InputDecoration(labelText: l.shUser),
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.next,
                      validator: _required,
                    ),
                    const SizedBox(height: 12),
                    SecretField(
                      controller: _password,
                      label: cloud ? l.shAppPassword : l.shPassword,
                      helper: _keepPassword
                          ? l.sshSecretKeep
                          : cloud
                          ? l.shAppPasswordHelp
                          : null,
                      validator: (v) => (v ?? '').isEmpty && !_keepPassword ? _required(v) : null,
                    ),
                    SwitchRow(
                      title: l.sshRememberPassword,
                      subtitle: '${l.sshRememberPasswordHint} ${l.shNeedsPassword}',
                      value: _remember,
                      onChanged: (v) => setState(() => _remember = v),
                    ),
                  ],
                  if (_smb && !_more)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: () => setState(() => _more = true),
                        icon: const Icon(LucideIcons.chevronDown, size: 18),
                        label: Text(l.shMore),
                      ),
                    ),
                  if (_smb && _more) ..._smbOptions(context),
                  if (_hasPassword && !_keepPassword && !_guest) ...[
                    const SizedBox(height: 8),
                    FormNotice(icon: LucideIcons.shieldAlert, text: l.credentialsIdentityChanged),
                  ],
                  if (!_guest) ...[
                    const SizedBox(height: 8),
                    FormNotice(icon: LucideIcons.lock, text: l.sshSecretsStored),
                  ],
                ],
              ),
            if (_dav && _certificate != null && _editing)
              FormSection(
                title: l.shCertConfirmed,
                children: [
                  SelectableText(_certificate!, style: monoStyle(context).copyWith(fontSize: 13)),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() {
                        _certificate = null;
                        _site = null;
                      }),
                      icon: const Icon(LucideIcons.rotateCcw, size: 18),
                      label: Text(l.shCertForget),
                    ),
                  ),
                ],
              ),
            if (_error case final e?) ...[
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(describeError(context, e).title, style: context.text.titleMedium),
                    const SizedBox(height: 4),
                    Text(describeError(context, e).hint, style: context.text.bodyMedium),
                    // At home the server may answer that cannot be reached now.
                    if (_mayWait(e) && _host != null)
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => unawaited(
                                _password.text.isEmpty
                                    ? _save(_host!, null)
                                    : _save(_host!.copyWith(issued: false), _password.text),
                              ),
                        child: Text(l.shSaveAnyway),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (!(browserFirst && site != null))
              FilledButton.icon(
                onPressed: _busy
                    ? null
                    : _isDevice
                    ? () => unawaited(_save(_host!, null))
                    : () => unawaited(_connect()),
                icon: _busy
                    ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(LucideIcons.check),
                label: Text(
                  _isDevice
                      ? l.save
                      : _dav && !needsSignIn
                      ? l.next
                      : l.shConnectSave,
                ),
              ),
          ],
        ),
      ),
    );
  }

  bool get _isDevice => widget.kind == FileHostKind.device;

  /// A Nextcloud has to answer once, to say where the files begin.
  bool _mayWait(Object e) =>
      e is ShareException &&
      (e.kind == ShareFailure.unreachable || e.kind == ShareFailure.timeout) &&
      (_smb || _editing && (_host?.sameIdentity(_old) ?? false));

  List<Widget> _smbOptions(BuildContext context) {
    final l = context.l10n;
    return [
      if (!_guest) ...[
        const SizedBox(height: 4),
        TextFormField(
          controller: _domain,
          decoration: InputDecoration(labelText: l.shDomain, helperText: l.shDomainHelp, helperMaxLines: 2),
          autocorrect: false,
          enableSuggestions: false,
        ),
      ],
      const SizedBox(height: 12),
      TextFormField(
        controller: _shares,
        decoration: InputDecoration(labelText: l.shShares, helperText: l.shSharesHelp, helperMaxLines: 3),
        autocorrect: false,
        enableSuggestions: false,
      ),
      const SizedBox(height: 4),
      SwitchRow(
        title: l.shEncrypted,
        subtitle: l.shEncryptedHint,
        value: _encrypted,
        onChanged: (v) => setState(() {
          _encrypted = v;
          if (v) _guest = false;
        }),
      ),
      SwitchRow(
        title: l.shGuest,
        subtitle: l.shGuestHint,
        value: _guest,
        onChanged: (v) => setState(() {
          _guest = v;
          if (v) _encrypted = false;
        }),
      ),
    ];
  }
}

/// Looks step by step how far the connection to [host] gets. Only on the
/// user's request, never by itself.
Future<void> openShareDiagnosis(BuildContext context, ShareHost host) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<void>(builder: (_) => ShareDiagnosisPage(host: host)));

class ShareDiagnosisPage extends ConsumerStatefulWidget {
  const ShareDiagnosisPage({super.key, required this.host});
  final ShareHost host;

  @override
  ConsumerState<ShareDiagnosisPage> createState() => _ShareDiagnosisPageState();
}

class _ShareDiagnosisPageState extends ConsumerState<ShareDiagnosisPage> {
  ShareDiagnosis? _state;
  StreamSubscription<ShareDiagnosis>? _run;
  bool _running = false;
  int _generation = 0;

  ShareHost get _host => ref.read(shareHostsProvider.notifier).byId(widget.host.id) ?? widget.host;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_start()));
  }

  @override
  void dispose() {
    _generation++;
    unawaited(_run?.cancel());
    super.dispose();
  }

  Future<void> _start() async {
    if (!mounted) return;
    final generation = ++_generation;
    unawaited(_run?.cancel());
    setState(() {
      _running = true;
      _state = null;
    });
    final host = _host;
    final password =
        await ref
            .read(shareConnectorProvider)
            .passwordOf(host, prompter: DialogSshPrompter(() => mounted ? context : null)) ??
        '';
    if (!mounted || generation != _generation) return;
    _run = ref
        .read(shareSetupProvider)
        .diagnose(host, password)
        .listen(
          (d) {
            if (mounted && generation == _generation) setState(() => _state = d);
          },
          onDone: () {
            if (mounted && generation == _generation) setState(() => _running = false);
          },
        );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final host = ref.watch(shareHostsProvider).byId(widget.host.id) as ShareHost? ?? widget.host;
    final d = _state;
    final next = d?.steps.where((s) => !d.done.contains(s)).firstOrNull;
    String label(ShareStep s) => switch (s) {
      ShareStep.name => l.dgStepName,
      ShareStep.port => l.dgStepPort(host.port),
      ShareStep.safe => l.shStepSafe,
      ShareStep.certificate => l.shStepCertificate,
      ShareStep.service => l.shStepService,
      ShareStep.signIn => host.guest ? l.shGuest : l.dgStepSignIn(host.username),
      ShareStep.files => l.shStepFiles,
    };
    final trouble = d?.failure == null ? null : describeShareFailure(l, d!.failure!);
    return Scaffold(
      appBar: AppBar(title: Text(l.shDiagnose)),
      body: PageList(
        children: [
          HostLine(host),
          const SizedBox(height: 12),
          if (d == null)
            const LoadingPanel()
          else ...[
            SectionCard(
              child: StepList([
                for (final s in d.steps)
                  (
                    label(s),
                    d.done.contains(s)
                        ? StepMark.done
                        : d.failed == s
                        ? StepMark.failed
                        : _running && s == next
                        ? StepMark.running
                        : StepMark.waiting,
                  ),
              ]),
            ),
            const SizedBox(height: 12),
            if (trouble != null || d.isOver) ...[
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (trouble != null) ...[
                      Text(trouble.title, style: context.text.titleMedium),
                      const SizedBox(height: 4),
                      Text(trouble.hint, style: context.text.bodyMedium),
                    ] else
                      Text(l.shAllGood, style: context.text.bodyMedium),
                    if (d.link case final link?) ...[
                      const SizedBox(height: 8),
                      Text(
                        link.encrypted
                            ? l.shFactEncrypted(link.dialect)
                            : link.signed
                            ? l.shFactSigned(link.dialect)
                            : l.shFactOpen(link.dialect),
                        style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
          if (!_running)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(onPressed: () => unawaited(_start()), child: Text(l.dgAgain)),
                ),
                if (!host.demo) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => unawaited(openSharePage(context, kind: host.kind, host: host)),
                      child: Text(l.shEdit),
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}
