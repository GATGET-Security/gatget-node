import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/updates.dart';
import '../../app/vpn_profiles.dart';
import '../../core/vpn/vpn.dart';
import '../../data/servers/server_profile.dart';
import '../../data/vpn/vpn_profile.dart';
import '../../ui/context_ext.dart';
import '../../ui/vpn_labels.dart';
import '../provisioning/form_widgets.dart';

/// All WireGuard settings of a profile. Stored keys never come back to the
/// screen: an empty field keeps them.
class VpnEditorPage extends ConsumerStatefulWidget {
  const VpnEditorPage({super.key, this.profile, this.open = true});

  /// Whether a new profile opens afterwards. Otherwise it is only returned.
  final bool open;

  /// `null` for a new one.
  final VpnProfile? profile;

  @override
  ConsumerState<VpnEditorPage> createState() => _VpnEditorPageState();
}

/// The fields of one peer.
class _PeerForm {
  _PeerForm([WgPeer? p])
    : original = p,
      publicKey = TextEditingController(text: p?.publicKey),
      psk = TextEditingController(),
      endpoint = TextEditingController(text: p?.endpoint?.toString()),
      allowed = TextEditingController(text: p?.allowedIps.join(', ')),
      keepalive = TextEditingController(text: p == null ? '25' : (p.keepalive == 0 ? '' : '${p.keepalive}')),
      keepPsk = p?.hasPresharedKey ?? false;

  final WgPeer? original;
  final TextEditingController publicKey, psk, endpoint, allowed, keepalive;
  bool keepPsk;

  void dispose() {
    for (final c in [publicKey, psk, endpoint, allowed, keepalive]) {
      c.dispose();
    }
  }
}

class _VpnEditorPageState extends ConsumerState<VpnEditorPage> {
  final _form = GlobalKey<FormState>();
  late final WgConfig? _old = widget.profile?.config;
  late final _name = TextEditingController(text: widget.profile?.name);
  final _privateKey = TextEditingController();
  late final _addresses = TextEditingController(text: _old?.addresses.join(', '));
  late final _dns = TextEditingController(
    text: [for (final d in _old?.dns ?? const <InternetAddress>[]) d.address, ...?_old?.searchDomains].join(', '),
  );
  late final _port = TextEditingController(text: _old?.listenPort?.toString());
  late final _mtu = TextEditingController(text: _old?.mtu?.toString());
  late final List<_PeerForm> _peers = [for (final p in _old?.peers ?? const <WgPeer>[]) _PeerForm(p)];

  /// The stored keys. They stay here and are never shown.
  WgSecrets? _stored;
  String? _publicKey;
  String? _problem;
  bool _saving = false;

  bool get _new => widget.profile == null;

  @override
  void initState() {
    super.initState();
    if (_peers.isEmpty) _peers.add(_PeerForm());
    if (_new) _name.text = 'WireGuard';
    _privateKey.addListener(_updatePublicKey);
    unawaited(ref.read(platformBridgeProvider).setSecretScreen(enabled: true));
    unawaited(_loadKeys());
  }

  Future<void> _loadKeys() async {
    final profile = widget.profile;
    if (profile == null) return;
    final keys = await ref.read(vpnProfileStoreProvider).readKeys(profile);
    if (!mounted) return;
    _stored = keys;
    _updatePublicKey();
  }

  void _updatePublicKey() {
    final typed = _privateKey.text.trim();
    setState(() => _publicKey = WgKeys.publicOf(typed.isEmpty ? _stored?.privateKey ?? '' : typed));
  }

  @override
  void deactivate() {
    unawaited(ref.read(platformBridgeProvider).setSecretScreen(enabled: false));
    super.deactivate();
  }

  @override
  void dispose() {
    for (final c in [_name, _privateKey, _addresses, _dns, _port, _mtu]) {
      c.dispose();
    }
    for (final p in _peers) {
      p.dispose();
    }
    super.dispose();
  }

  static Iterable<String> _list(String text) => text.split(RegExp(r'[,\s]+')).where((s) => s.isNotEmpty);

  Future<void> _save() async {
    setState(() => _problem = null);
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    final l = context.l10n;
    int? number(TextEditingController c) => int.tryParse(c.text.trim());
    final stored = _stored;
    final dns = _list(_dns.text);
    final psks = <String, String>{
      for (final p in _peers)
        if (p.psk.text.trim().isNotEmpty)
          p.publicKey.text.trim(): p.psk.text.trim()
        else if (p.keepPsk)
          p.publicKey.text.trim(): ?stored?.preshared[p.original!.publicKey],
    };
    final config = WgConfig(
      addresses: [for (final a in _list(_addresses.text)) ?IpNetwork.tryParse(a)],
      dns: [for (final d in dns) ?parseIp(d)],
      searchDomains: [
        for (final d in dns)
          if (parseIp(d) == null) d,
      ],
      listenPort: number(_port),
      mtu: number(_mtu),
      peers: [
        for (final p in _peers)
          WgPeer(
            publicKey: p.publicKey.text.trim(),
            endpoint: WgEndpoint.tryParse(p.endpoint.text),
            allowedIps: [for (final a in _list(p.allowed.text)) ?IpNetwork.tryParse(a)],
            keepalive: number(p.keepalive) ?? 0,
            hasPresharedKey: psks.containsKey(p.publicKey.text.trim()),
          ),
      ],
    );
    final typed = _privateKey.text.trim();
    final keys = WgSecrets(privateKey: typed.isEmpty ? stored?.privateKey ?? '' : typed, preshared: psks);
    try {
      config.validate(keys);
    } on WgConfigException catch (e) {
      setState(() => _problem = wgErrorText(l, e.error));
      return;
    }
    setState(() => _saving = true);
    final controller = ref.read(vpnProfilesProvider.notifier);
    final old = widget.profile;
    // The profile as it is now: its servers may have changed meanwhile.
    final base = old == null ? null : controller.byId(old.id) ?? old;
    final vpn = base == null
        ? VpnProfile(id: ServerProfile.newId(), name: _name.text.trim(), config: config)
        : base.copyWith(name: _name.text.trim(), config: config);
    await controller.save(vpn, keys: keys);
    if (!mounted) return;
    final router = GoRouter.of(context);
    context.showSnack(l.vpnSaved);
    Navigator.of(context).pop(vpn);
    if (_new && widget.open) unawaited(router.push(Routes.vpnProfile(vpn.id)));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(_new ? l.vpnAddManual : l.vpnEditTitle)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            FormSection(
              title: l.vpnThisDevice,
              children: [
                TextFormField(
                  controller: _name,
                  maxLength: 40,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: l.vpnName),
                  validator: (v) => (v ?? '').trim().isEmpty ? l.vRequired : null,
                ),
                const SizedBox(height: 4),
                _SecretField(
                  controller: _privateKey,
                  label: l.vpnPrivateKey,
                  helper: _stored == null ? null : l.vpnKeepSecret,
                  suffix: IconButton(
                    tooltip: l.vpnGenerate,
                    icon: const Icon(LucideIcons.dices, size: 20),
                    onPressed: () => _privateKey.text = WgKeys.generatePrivate(),
                  ),
                  validator: (v) {
                    final key = (v ?? '').trim();
                    if (key.isEmpty) return _stored == null ? l.vpnErPrivateKey : null;
                    return WgKeys.isValid(key) ? null : l.vpnErPrivateKey;
                  },
                ),
                if (_publicKey case final key?)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    title: Text(l.vpnPublicKey),
                    subtitle: Text('$key\n${l.vpnPublicKeyHint}'),
                    trailing: IconButton(
                      tooltip: l.copy,
                      icon: const Icon(LucideIcons.copy, size: 20),
                      onPressed: () {
                        unawaited(Clipboard.setData(ClipboardData(text: key)));
                        context.showSnack(l.copied);
                      },
                    ),
                  ),
                const SizedBox(height: 12),
                _field(
                  _addresses,
                  l.vpnAddresses,
                  hint: '192.168.178.202/24',
                  helper: l.vpnAddressesHint,
                  validator: (v) {
                    final all = _list(v ?? '');
                    return all.isEmpty || all.any((a) => IpNetwork.tryParse(a) == null) ? l.vpnErAddress : null;
                  },
                ),
                const SizedBox(height: 12),
                _field(
                  _dns,
                  l.vpnDns,
                  hint: '192.168.178.1',
                  helper: l.optional,
                  validator: (v) =>
                      _list(v ?? '').any((d) => parseIp(d) == null && !WgEndpoint.isHostName(d)) ? l.vpnErDns : null,
                ),
              ],
            ),
            for (final (i, p) in _peers.indexed) _peer(p, i),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => setState(() => _peers.add(_PeerForm())),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(l.vpnAddPeer),
              ),
            ),
            const SizedBox(height: 8),
            FormSection(
              title: l.vpnAdvanced,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _number(_mtu, l.vpnMtu, 576, 9000)),
                    const SizedBox(width: 12),
                    Expanded(child: _number(_port, l.vpnListenPort, 1, 65535)),
                  ],
                ),
              ],
            ),
            if (_problem case final problem?) FormNotice(text: problem, warning: true),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(LucideIcons.check),
              label: Text(l.save),
            ),
          ],
        ),
      ),
    );
  }

  Widget _peer(_PeerForm p, int index) {
    final l = context.l10n;
    return FormSection(
      key: ObjectKey(p),
      title: _peers.length == 1 ? l.vpnPeer : '${l.vpnPeer} ${index + 1}',
      children: [
        _field(
          p.publicKey,
          l.vpnPublicKey,
          validator: (v) => WgKeys.isValid((v ?? '').trim()) ? null : l.vpnErPublicKey,
        ),
        const SizedBox(height: 12),
        _field(
          p.endpoint,
          l.vpnEndpointField,
          hint: 'home.example.net:51820',
          validator: (v) => WgEndpoint.tryParse(v ?? '') == null && !(_peers.length > 1 && (v ?? '').trim().isEmpty)
              ? l.vpnErEndpoint
              : null,
        ),
        const SizedBox(height: 12),
        _field(
          p.allowed,
          l.vpnAllowedIps,
          hint: '192.168.178.0/24',
          helper: l.vpnAllowedIpsHint,
          validator: (v) {
            final all = _list(v ?? '');
            return all.isEmpty || all.any((a) => IpNetwork.tryParse(a) == null) ? l.vpnErAllowedIps : null;
          },
        ),
        const SizedBox(height: 12),
        _SecretField(
          controller: p.psk,
          label: l.vpnPsk,
          helper: p.keepPsk ? l.vpnKeepSecret : l.optional,
          suffix: p.keepPsk
              ? IconButton(
                  tooltip: l.vpnRemovePsk,
                  icon: const Icon(LucideIcons.x, size: 20),
                  onPressed: () => setState(() => p.keepPsk = false),
                )
              : null,
          validator: (v) => (v ?? '').trim().isEmpty || WgKeys.isValid(v!.trim()) ? null : l.vpnErPsk,
        ),
        const SizedBox(height: 12),
        _number(p.keepalive, l.vpnKeepalive, 0, 65535, empty: '0'),
        if (_peers.length > 1)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () {
                setState(() => _peers.remove(p));
                WidgetsBinding.instance.addPostFrameCallback((_) => p.dispose());
              },
              icon: const Icon(LucideIcons.trash2, size: 18),
              label: Text(l.vpnRemovePeer),
            ),
          ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    String? helper,
    FormFieldValidator<String>? validator,
  }) => TextFormField(
    controller: controller,
    autocorrect: false,
    enableSuggestions: false,
    keyboardType: TextInputType.visiblePassword,
    textInputAction: TextInputAction.next,
    autovalidateMode: AutovalidateMode.onUnfocus,
    validator: validator,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      helperMaxLines: 3,
      errorMaxLines: 3,
    ),
  );

  Widget _number(TextEditingController controller, String label, int min, int max, {String? empty}) {
    final l = context.l10n;
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
      textInputAction: TextInputAction.next,
      autovalidateMode: AutovalidateMode.onUnfocus,
      validator: (v) {
        final n = int.tryParse(v ?? '');
        return (v ?? '').isEmpty || (n != null && n >= min && n <= max) ? null : l.vRange(min, max);
      },
      decoration: InputDecoration(
        labelText: label,
        hintText: empty ?? l.vpnAutomaticValue,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        errorMaxLines: 3,
      ),
    );
  }
}

/// A key: never visible, never offered to the keyboard or autofill.
class _SecretField extends StatelessWidget {
  const _SecretField({required this.controller, required this.label, this.helper, this.suffix, this.validator});

  final TextEditingController controller;
  final String label;
  final String? helper;
  final Widget? suffix;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    obscureText: true,
    autocorrect: false,
    enableSuggestions: false,
    enableIMEPersonalizedLearning: false,
    textInputAction: TextInputAction.next,
    autovalidateMode: AutovalidateMode.onUnfocus,
    validator: validator,
    decoration: InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 3,
      errorMaxLines: 3,
      suffixIcon: suffix,
    ),
  );
}
