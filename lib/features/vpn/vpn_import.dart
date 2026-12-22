import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/vpn_profiles.dart';
import '../../core/vpn/vpn.dart';
import '../../data/servers/server_profile.dart';
import '../../data/vpn/vpn_profile.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/context_ext.dart';
import '../../ui/vpn_labels.dart';
import '../../ui/widgets/app_sheet.dart';
import '../provisioning/form_widgets.dart';
import 'vpn_editor_page.dart';
import 'vpn_test_sheet.dart';

enum _Source { file, qr, manual }

/// The "+" of the profile list: where the configuration comes from.
Future<VpnProfile?> addVpnProfile(BuildContext context, WidgetRef ref, {bool open = true}) async {
  final l = context.l10n;
  final source = await showAppSheet<_Source>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(l.vpnAdd, style: context.text.titleLarge),
            ),
            for (final (value, icon, title, hint) in [
              (_Source.file, LucideIcons.folderInput, l.vpnAddFile, l.vpnAddFileHint),
              (_Source.qr, LucideIcons.scanQrCode, l.vpnAddQr, l.vpnAddQrHint),
              (_Source.manual, LucideIcons.pencilLine, l.vpnAddManual, l.vpnAddManualHint),
            ])
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: Icon(icon),
                title: Text(title),
                subtitle: Text(hint),
                onTap: () => Navigator.of(context).pop(value),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    ),
  );
  if (source == null || !context.mounted) return null;
  final platform = ref.read(vpnPlatformProvider);
  try {
    switch (source) {
      case _Source.manual:
        return await Navigator.of(context)
            .push(MaterialPageRoute<VpnProfile>(builder: (_) => VpnEditorPage(open: open)));
      case _Source.qr:
        final text = await platform.scanQr(prompt: l.vpnQrPrompt);
        if (text == null || !context.mounted) return null;
        return await _review(context, parseWgConfig(text), null, open);
      case _Source.file:
        final picked = await platform.pickFile();
        if (picked == null) return null;
        final files = readImportFile(picked.name, picked.bytes);
        if (!context.mounted) return null;
        final file = files.length == 1 ? files.single : await _choose(context, files);
        if (file == null || !context.mounted) return null;
        return await _review(context, parseWgConfig(file.text), file.name, open);
    }
  } on Object catch (e) {
    if (context.mounted) context.showSnack(importErrorText(l, e), error: true);
    return null;
  }
}

Future<WgImportFile?> _choose(BuildContext context, List<WgImportFile> files) =>
    showOptionSheet<WgImportFile>(context, title: context.l10n.vpnChoose, options: files, label: (f) => f.name);

Future<VpnProfile?> _review(BuildContext context, WgImport import, String? name, bool open) => Navigator.of(context)
    .push(
      MaterialPageRoute<VpnProfile>(
        builder: (_) => VpnImportPage(import: import, name: name, open: open),
      ),
    );

/// Whether [server] is behind [config], as far as its address tells.
bool? serverCovered(WgConfig config, ServerProfile server) {
  final ip = parseIp(server.host);
  return ip == null ? null : config.covers(ip);
}

/// What could go wrong with this configuration and these servers.
List<String> vpnWarnings(AppLocalizations l, WgConfig config, Iterable<ServerProfile> servers) => [
  for (final s in servers)
    if (serverCovered(config, s) == false) l.vpnNotCovered(s.host),
  for (final d in config.strayDns) l.vpnStrayDns(d.address),
];

/// Everything that can be decided from an imported configuration is filled
/// in; usually "Save and test" is the only tap.
class VpnImportPage extends ConsumerStatefulWidget {
  const VpnImportPage({super.key, required this.import, this.name, this.open = true});

  /// Whether the new profile opens afterwards. Otherwise it is only returned.
  final bool open;

  final WgImport import;
  final String? name;

  @override
  ConsumerState<VpnImportPage> createState() => _VpnImportPageState();
}

class _VpnImportPageState extends ConsumerState<VpnImportPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: _suggestedName());
  late final Set<String> _servers = _suggestedServers();
  bool _homeOnly = true, _auto = true, _saving = false;

  String _suggestedName() {
    final given = widget.name?.trim() ?? '';
    // "wg_config" is what every FRITZ!Box calls its file.
    if (given.isNotEmpty && !RegExp(r'^wg[_-]?(config|conf|\d+)?( ?\(\d+\))?$').hasMatch(given)) return given;
    final hosts = widget.import.config.peers.map((p) => p.endpoint?.host.toLowerCase() ?? '');
    return hosts.any((h) => h.endsWith('.myfritz.net')) ? 'FRITZ!Box' : 'WireGuard';
  }

  /// Servers in the home network that have no VPN yet.
  Set<String> _suggestedServers() {
    final taken = {for (final p in ref.read(vpnProfilesProvider)) ...p.serverIds};
    final free = ref.read(serversProvider).profiles.where((s) => !s.isDemo && !taken.contains(s.id)).toList();
    final config = widget.import.config;
    final home = config.homeOnly() ?? config;
    final sure = {
      for (final s in free)
        if (serverCovered(home, s) ?? false) s.id,
    };
    if (sure.isNotEmpty || free.length != 1) return sure;
    // The only server, unless its address says that it is somewhere else.
    final only = free.single;
    final elsewhere = config.homeOnly() != null && serverCovered(home, only) == false;
    return looksLocal(only.host) && !elsewhere ? {only.id} : {};
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  WgConfig? _home() => widget.import.config.homeOnly(
    servers: [
      for (final s in ref.read(serversProvider).profiles)
        if (_servers.contains(s.id)) ?parseIp(s.host),
    ],
  );

  Future<void> _save({required bool test}) async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final l = context.l10n;
    final config = _homeOnly ? _home() ?? widget.import.config : widget.import.config;
    final vpn = VpnProfile(
      id: ServerProfile.newId(),
      name: _name.text.trim(),
      config: config,
      serverIds: {..._servers},
      auto: _auto,
    );
    await ref.read(vpnProfilesProvider.notifier).save(vpn, keys: widget.import.secrets);
    if (!mounted) return;
    final router = GoRouter.of(context);
    Navigator.of(context).pop(vpn);
    context.showSnack(l.vpnSaved);
    if (!widget.open) return;
    unawaited(router.push(Routes.vpnProfile(vpn.id)));
    if (test) {
      final server = ref.read(serversProvider).profiles.where((s) => _servers.contains(s.id)).firstOrNull;
      // Above the page that opens, not below it.
      await WidgetsBinding.instance.endOfFrame;
      final root = router.routerDelegate.navigatorKey.currentContext;
      if (server != null && root != null && root.mounted) {
        await showVpnTest(rootContext: root, vpn: vpn, server: server);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final import = widget.import;
    final home = _home();
    final canNarrow = import.config.routesInternet && home != null;
    final config = _homeOnly && home != null ? home : import.config;
    final servers = ref.watch(serversProvider).profiles.where((s) => !s.isDemo).toList();
    final chosen = servers.where((s) => _servers.contains(s.id));
    return Scaffold(
      appBar: AppBar(title: Text(l.vpnImportTitle)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            FormSection(
              children: [
                TextFormField(
                  controller: _name,
                  maxLength: 40,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(labelText: l.vpnName),
                  validator: (v) => (v ?? '').trim().isEmpty ? l.vRequired : null,
                ),
                SummaryRow(l.vpnEndpoint, import.config.peers.map((p) => p.endpoint).nonNulls.join(', ')),
                SummaryRow(l.vpnNetworks, config.allowedIps.join(', ')),
              ],
            ),
            FormSection(
              title: l.vpnForServers,
              hint: servers.isEmpty ? null : l.vpnForServersHint,
              children: [
                if (servers.isEmpty)
                  FormNotice(text: l.vpnNoServersYet)
                else
                  ServerChoice(
                    servers: servers,
                    selected: _servers,
                    onChanged: (id, on) => setState(() => on ? _servers.add(id) : _servers.remove(id)),
                  ),
              ],
            ),
            if (canNarrow)
              SwitchRow(
                title: l.vpnHomeOnly,
                subtitle: l.vpnHomeOnlyHint,
                value: _homeOnly,
                onChanged: (v) => setState(() => _homeOnly = v),
              ),
            SwitchRow(
              title: l.vpnAuto,
              subtitle: l.vpnAutoHint,
              value: _auto,
              onChanged: (v) => setState(() => _auto = v),
            ),
            const SizedBox(height: 12),
            if (config.routesInternet) FormNotice(text: l.vpnAllTraffic),
            for (final w in vpnWarnings(l, config, chosen)) FormNotice(text: w, warning: true),
            if (import.ignored.isNotEmpty) FormNotice(text: l.vpnIgnored(import.ignored.join(', '))),
            FormNotice(icon: LucideIcons.keyRound, text: l.vpnShareKeyNote),
            FormNotice(icon: LucideIcons.smartphone, text: l.vpnConsentNote),
            const SizedBox(height: 4),
            if (chosen.isNotEmpty) ...[
              FilledButton.icon(
                onPressed: _saving ? null : () => _save(test: true),
                icon: const Icon(LucideIcons.plugZap),
                label: Text(l.vpnSaveTest),
              ),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: _saving ? null : () => _save(test: false), child: Text(l.save)),
            ] else
              FilledButton(onPressed: _saving ? null : () => _save(test: false), child: Text(l.save)),
          ],
        ),
      ),
    );
  }
}

/// Which servers use the profile. Choosing one takes it from another.
class ServerChoice extends ConsumerWidget {
  const ServerChoice({
    super.key,
    required this.servers,
    required this.selected,
    required this.onChanged,
    this.profileId,
    this.padding = EdgeInsets.zero,
  });

  final List<ServerProfile> servers;
  final Set<String> selected;
  final void Function(String id, bool on) onChanged;

  /// The profile being changed, if it is saved already.
  final String? profileId;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final profiles = ref.watch(vpnProfilesProvider);
    return Column(
      children: [
        for (final s in servers)
          CheckboxListTile(
            contentPadding: padding,
            title: Text(s.displayName),
            subtitle: Text(switch (profiles.where((p) => p.id != profileId && p.serverIds.contains(s.id)).firstOrNull) {
              final other? => '${s.endpoint.display} · ${l.vpnServerUses(other.name)}',
              null => s.endpoint.display,
            }),
            value: selected.contains(s.id),
            onChanged: (v) => onChanged(s.id, v ?? false),
          ),
      ],
    );
  }
}
