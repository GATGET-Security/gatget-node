import 'dart:async';
import 'dart:isolate';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/ssh_providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/ssh/ssh_host.dart';
import '../../data/ssh/ssh_session.dart';
import '../../ui/context_ext.dart';
import '../../ui/validation.dart';
import '../../ui/widgets/choice_segments.dart';
import '../manage/confirm_sheet.dart';
import '../provisioning/form_widgets.dart';

/// Known values for a new SSH host. A suggestion to look over, not a reason
/// to trust the machine: its host key is confirmed on the first connection.
typedef SshHostDraft = ({String address, String name, String user});

/// Opens the editor for a saved SSH host, or for a new one. Returns the
/// host that was saved – or the existing one with the same address and user.
Future<SshHost?> openSshHostPage(BuildContext context, {SshHost? host, SshHostDraft? draft}) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<SshHost>(
        builder: (_) => SshHostPage(host: host, draft: draft),
      ),
    );

String _newId() {
  final r = Random.secure();
  return List.generate(12, (_) => r.nextInt(36).toRadixString(36)).join();
}

class SshHostPage extends ConsumerStatefulWidget {
  const SshHostPage({super.key, this.host, this.draft});

  final SshHost? host;
  final SshHostDraft? draft;

  @override
  ConsumerState<SshHostPage> createState() => _SshHostPageState();
}

class _SshHostPageState extends ConsumerState<SshHostPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.host?.name ?? widget.draft?.name ?? '');
  late final _address = TextEditingController(text: widget.host?.host ?? widget.draft?.address ?? '');
  late final _port = TextEditingController(text: '${widget.host?.port ?? 22}');
  late final _user = TextEditingController(text: widget.host?.username ?? widget.draft?.user ?? 'root');
  final _password = TextEditingController();
  final _key = TextEditingController();
  final _passphrase = TextEditingController();
  late SshAuthMethod _auth = widget.host?.auth ?? SshAuthMethod.password;
  late bool _remember = widget.host?.rememberPassword ?? false;
  bool _hasStoredKey = false;
  bool _hasStoredPassword = false;
  bool _saving = false;
  String? _keyError;

  bool get _editing => widget.host != null;

  /// Whether the form still describes the identity the stored secrets were
  /// saved for. Otherwise they are not reused (see [SshHost.credentialBinding]).
  bool get _identityKept {
    final old = widget.host;
    if (old == null) return false;
    return old.host.toLowerCase() == _address.text.trim().toLowerCase() &&
        '${old.port}' == _port.text.trim() &&
        old.username == _user.text.trim() &&
        old.auth == _auth;
  }

  bool get _keepPassword => _hasStoredPassword && _identityKept;
  bool get _keepKey => _hasStoredKey && _identityKept;

  void _onIdentityEdited() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    final host = widget.host;
    if (host != null) unawaited(_loadSecretState(host));
    for (final c in [_address, _port, _user]) {
      c.addListener(_onIdentityEdited);
    }
  }

  /// Only whether secrets exist is read; their values never reach the UI.
  Future<void> _loadSecretState(SshHost host) async {
    final secrets = ref.read(boundSecretsProvider);
    final key = await secrets.has(host.secretKey('key'), host.credentialBinding);
    final password = await secrets.has(host.secretKey('password'), host.credentialBinding);
    if (!mounted) return;
    setState(() {
      _hasStoredKey = key;
      _hasStoredPassword = password;
    });
  }

  @override
  void dispose() {
    for (final c in [_name, _address, _port, _user, _password, _key, _passphrase]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _keyError = null);
    if (!(_form.currentState?.validate() ?? false)) return;
    final l = context.l10n;
    if (!_editing) {
      final same = ref
          .read(sshHostsProvider)
          .where((h) => !h.demo && h.sameAccount(_address.text.trim(), int.parse(_port.text.trim()), _user.text.trim()))
          .firstOrNull;
      if (same != null) {
        // One profile per account is enough; its stored secrets stay as
        // they are.
        Navigator.of(context).pop(same);
        context.showSnack(l.sshHostExists(same.displayName));
        return;
      }
    }
    final pem = _key.text.trim();
    final passphrase = _passphrase.text;
    if (_auth == SshAuthMethod.key && pem.isNotEmpty) {
      setState(() => _saving = true);
      // Parsing an encrypted key runs a deliberately slow KDF: keep it off
      // the UI thread.
      final pp = passphrase.isEmpty ? null : passphrase;
      final problem = await Isolate.run(() => checkPrivateKey(pem, pp));
      if (!mounted) return;
      if (problem != null) {
        setState(() {
          _saving = false;
          _keyError = problem == SshFailure.passphraseRequired ? l.sshPassphraseNeeded : l.sshKeyInvalid;
        });
        return;
      }
    }
    setState(() => _saving = true);
    // The stored state: the host key may have been forgotten on this page.
    final old = widget.host == null ? null : ref.read(sshHostsProvider.notifier).byId(widget.host!.id) ?? widget.host;
    final address = _address.text.trim();
    final port = int.parse(_port.text.trim());
    final user = _user.text.trim();
    final moved = old != null && (old.host != address || old.port != port);
    final base = old ?? SshHost(id: _newId(), name: '', host: address, username: user);
    final host = base.copyWith(
      name: _name.text.trim(),
      host: address,
      port: port,
      username: user,
      auth: _auth,
      rememberPassword: _remember,
      // A different server has a different key: ask again.
      clearHostKey: moved,
    );
    final password = _password.text;
    await ref
        .read(sshHostsProvider.notifier)
        .save(
          host,
          password: _auth == SshAuthMethod.password && _remember ? (password.isEmpty ? null : password) : '',
          privateKey: _auth == SshAuthMethod.key ? (pem.isEmpty ? null : pem) : '',
          passphrase: _auth == SshAuthMethod.key ? (pem.isEmpty && passphrase.isEmpty ? null : passphrase) : '',
        );
    if (!mounted) return;
    Navigator.of(context).pop(host);
    if (widget.draft == null) context.showSnack(l.sshHostSaved);
  }

  Future<void> _delete() async {
    final host = widget.host;
    if (host == null) return;
    final l = context.l10n;
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.trash2,
      title: l.sshDeleteHostTitle(host.displayName),
      body: l.sshDeleteHostBody,
      confirmLabel: l.delete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    await ref.read(sshHostsProvider.notifier).remove(host.id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _forgetKey(SshHost host) async {
    final l = context.l10n;
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.keyRound,
      title: l.sshForgetHostKeyTitle,
      body: l.sshForgetHostKeyBody,
      confirmLabel: l.sshForgetHostKey,
      destructive: true,
    );
    if (ok) await ref.read(sshHostsProvider.notifier).forgetHostKey(host.id);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final id = widget.host?.id;
    final current = id == null ? null : ref.watch(sshHostsProvider).where((h) => h.id == id).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? l.sshEditHost : l.sshAddHost),
        actions: [
          if (_editing)
            IconButton(tooltip: l.delete, icon: const Icon(LucideIcons.trash2), onPressed: _saving ? null : _delete),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            FormSection(
              title: l.sshConnection,
              children: [
                TextFormField(
                  controller: _address,
                  decoration: InputDecoration(labelText: l.sshHostAddress, hintText: 'pve.example.invalid'),
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                  validator: validatorFor(context, validateSshAddress),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _user,
                        decoration: InputDecoration(labelText: l.usernameLabel),
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.next,
                        validator: validatorFor(context, validateSshUser),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _port,
                        decoration: InputDecoration(labelText: l.sshPort),
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        validator: rangeValidator(context, 1, 65535),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  decoration: InputDecoration(labelText: l.sshDisplayName, helperText: l.optional),
                  textInputAction: TextInputAction.next,
                  maxLength: 60,
                ),
              ],
            ),
            FormSection(
              title: l.sshAuthentication,
              children: [
                ChoiceSegments<SshAuthMethod>(
                  choices: [
                    Choice(SshAuthMethod.password, l.password, icon: LucideIcons.rectangleEllipsis),
                    Choice(SshAuthMethod.key, l.sshPrivateKey, icon: LucideIcons.keyRound),
                  ],
                  selected: _auth,
                  onChanged: (v) => setState(() => _auth = v),
                ),
                const SizedBox(height: 12),
                if (_auth == SshAuthMethod.password) ...[
                  SwitchRow(
                    title: l.sshRememberPassword,
                    subtitle: l.sshRememberPasswordHint,
                    value: _remember,
                    onChanged: (v) => setState(() => _remember = v),
                  ),
                  if (_remember) ...[
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _password,
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: l.password,
                        helperText: _keepPassword ? l.sshSecretKeep : null,
                      ),
                      validator: (v) =>
                          (v ?? '').isEmpty && !_keepPassword ? problemText(context, InputProblem.required) : null,
                    ),
                  ],
                ] else ...[
                  TextFormField(
                    controller: _key,
                    minLines: 3,
                    maxLines: 6,
                    autocorrect: false,
                    enableSuggestions: false,
                    keyboardType: TextInputType.multiline,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                    decoration: InputDecoration(
                      labelText: l.sshPrivateKey,
                      hintText: '-----BEGIN OPENSSH PRIVATE KEY-----',
                      helperText: _keepKey ? l.sshSecretKeep : l.sshPrivateKeyHint,
                      helperMaxLines: 3,
                      errorText: _keyError,
                      errorMaxLines: 3,
                    ),
                    validator: (v) {
                      final value = (v ?? '').trim();
                      if (value.isEmpty) return _keepKey ? null : problemText(context, InputProblem.required);
                      return looksLikePrivateKey(value) ? null : l.sshKeyInvalid;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passphrase,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(labelText: l.sshPassphrase, helperText: l.sshPassphraseHint),
                  ),
                ],
                if ((_hasStoredKey || _hasStoredPassword) && !_identityKept) ...[
                  const SizedBox(height: 8),
                  FormNotice(icon: LucideIcons.shieldAlert, text: l.credentialsIdentityChanged),
                ],
                const SizedBox(height: 8),
                FormNotice(icon: LucideIcons.lock, text: l.sshSecretsStored),
              ],
            ),
            if (current != null)
              FormSection(
                title: l.sshHostKey,
                children: [
                  if (current.hostKeyFingerprint == null)
                    Text(l.sshHostKeyNotPinned, style: context.text.bodyMedium?.copyWith(color: c.textMuted))
                  else ...[
                    Text(current.hostKeyType ?? '', style: context.text.labelLarge),
                    const SizedBox(height: 4),
                    SelectableText(
                      current.hostKeyFingerprint!,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: () => _forgetKey(current),
                        icon: const Icon(LucideIcons.rotateCcw, size: 18),
                        label: Text(l.sshForgetHostKey),
                      ),
                    ),
                  ],
                ],
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(LucideIcons.check),
              label: Text(l.save),
            ),
          ],
        ),
      ),
    );
  }
}
