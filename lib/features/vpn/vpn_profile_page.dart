import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../app/remote_access.dart';
import '../../app/vpn_profiles.dart';
import '../../data/vpn/vpn_platform.dart';
import '../../data/vpn/vpn_profile.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/vpn_labels.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/status.dart';
import '../manage/confirm_sheet.dart';
import '../provisioning/form_widgets.dart';
import 'vpn_actions.dart';
import 'vpn_editor_page.dart';
import 'vpn_import.dart';
import 'vpn_page.dart';
import 'vpn_test_sheet.dart';

/// Numbers of the running tunnel, only while someone looks at them.
final tunnelStatsProvider = StreamProvider.autoDispose<TunnelStats?>((ref) async* {
  final platform = ref.watch(vpnPlatformProvider);
  while (true) {
    yield await platform.stats();
    await Future<void>.delayed(const Duration(seconds: 2));
  }
});

class VpnProfilePage extends ConsumerWidget {
  const VpnProfilePage({super.key, required this.id});
  final String id;

  Future<void> _delete(BuildContext context, WidgetRef ref, VpnProfile vpn) async {
    final l = context.l10n;
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.trash2,
      title: l.vpnDeleteTitle(vpn.name),
      body: l.vpnDeleteBody,
      confirmLabel: l.delete,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    Navigator.of(context).pop();
    await ref.read(vpnProfilesProvider.notifier).remove(vpn.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final vpn = ref.watch(vpnProfilesProvider).where((p) => p.id == id).firstOrNull;
    if (vpn == null) return Scaffold(appBar: AppBar(title: Text(l.vpnProfile)));
    final servers = ref.watch(serversProvider);
    final real = servers.profiles.where((s) => !s.isDemo).toList();
    final linked = real.where((s) => vpn.serverIds.contains(s.id)).toList();
    final target = linked.where((s) => s.id == servers.active?.id).firstOrNull ?? linked.firstOrNull;
    // Without a server there is nobody to test for or to start for.
    final alone = servers.active == null;
    final profiles = ref.read(vpnProfilesProvider.notifier);
    void edit() =>
        unawaited(Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => VpnEditorPage(profile: vpn))));

    return Scaffold(
      appBar: AppBar(
        title: Text(vpn.name),
        actions: [
          IconButton(tooltip: l.edit, icon: const Icon(LucideIcons.pencil), onPressed: edit),
          IconButton(
            tooltip: l.delete,
            icon: const Icon(LucideIcons.trash2),
            onPressed: () => unawaited(_delete(context, ref, vpn)),
          ),
        ],
      ),
      body: PageList(
        storageKey: 'vpn-$id',
        children: [
          _StatusCard(
            vpn: vpn,
            active: alone
                ? ref.watch(remoteAccessProvider).vpnId == id
                : target != null && target.id == servers.active?.id,
          ),
          const SizedBox(height: 12),
          if (!alone)
            OutlinedButton.icon(
              onPressed: target == null
                  ? null
                  : () => unawaited(showVpnTest(rootContext: context, vpn: vpn, server: target)),
              icon: const Icon(LucideIcons.plugZap, size: 18),
              label: Text(l.vpnTest),
            ),
          if (!alone) const SizedBox(height: 12),
          if (!alone)
            ListCard(
              children: [
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                  title: Text(l.vpnAuto),
                  subtitle: Text(l.vpnAutoHint),
                  value: vpn.auto,
                  onChanged: (on) => unawaited(profiles.change(id, (p) => p.copyWith(auto: on, paused: false))),
                ),
              ],
            ),
          SectionHeading(l.vpnForServers),
          if (real.isEmpty)
            FormNotice(text: l.vpnNoServersYet)
          else
            ListCard(
              children: [
                ServerChoice(
                  servers: real,
                  selected: vpn.serverIds,
                  profileId: id,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  // `save` also takes the server from the profile it had.
                  onChanged: (server, on) => unawaited(
                    profiles.save(
                      vpn.copyWith(serverIds: on ? {...vpn.serverIds, server} : ({...vpn.serverIds}..remove(server))),
                    ),
                  ),
                ),
              ],
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
            child: Text(l.vpnForServersHint, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
          ),
          const SizedBox(height: 12),
          for (final w in vpnWarnings(l, vpn.config, linked)) FormNotice(text: w, warning: true),
          SectionHeading(
            l.vpnWgSettings,
            trailing: TextButton(onPressed: edit, child: Text(l.edit)),
          ),
          SectionCard(
            onTap: edit,
            child: Column(
              children: [
                SummaryRow(l.vpnAddresses, vpn.config.addresses.join(', ')),
                if (vpn.config.dns.isNotEmpty) SummaryRow(l.vpnDns, vpn.config.dns.map((d) => d.address).join(', ')),
                for (final p in vpn.config.peers) ...[
                  if (p.endpoint != null) SummaryRow(l.vpnEndpoint, '${p.endpoint}'),
                  SummaryRow(l.vpnNetworks, p.allowedIps.join(', ')),
                ],
              ],
            ),
          ),
          if (vpn.config.routesInternet) ...[const SizedBox(height: 12), FormNotice(text: l.vpnAllTraffic)],
        ],
      ),
    );
  }
}

class _StatusCard extends ConsumerWidget {
  const _StatusCard({required this.vpn, required this.active});
  final VpnProfile vpn;

  /// The active server uses this profile.
  final bool active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final access = ref.watch(remoteAccessProvider);
    final status = profileStatus(l, ref, vpn);
    final up = active && (access.tunnelSince != null || access.path == ServerPath.starting);
    final stats = up ? ref.watch(tunnelStatsProvider).value : null;
    final problem = active && access.path.usable ? null : access.problem;
    final first = ref.watch(serversProvider).profiles.where((s) => vpn.serverIds.contains(s.id)).firstOrNull;
    final String? hint;
    final alone = ref.watch(noServerProvider);
    if (alone && !(active && problem != null)) {
      hint = up ? l.vpnUpHint : l.vpnByHandHint;
    } else if (first == null && !alone) {
      hint = l.vpnAssignFirst;
    } else if (!active) {
      hint = l.vpnSwitches(first!.displayName);
    } else if (problem != null) {
      hint = describePathProblem(l, problem).hint;
    } else {
      // Reached another way: that is why the VPN is off.
      hint = switch (access.path) {
        ServerPath.local ||
        ServerPath.direct ||
        ServerPath.otherVpn ||
        ServerPath.unreachable => pathStatus(l, access.path)!.label,
        _ => null,
      };
    }
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              liveRegion: true,
              child: Pill(label: status.label, tone: status.tone, icon: status.icon),
            ),
          ),
          if (hint != null) ...[const SizedBox(height: 10), Text(hint, style: context.text.bodyMedium)],
          if (stats != null) ...[
            const SizedBox(height: 8),
            SummaryRow(l.vpnHandshake, stats.handshake == null ? '–' : context.when(stats.handshake!)),
            SummaryRow(l.vpnTraffic, '${f.bytes(stats.received)} / ${f.bytes(stats.sent)}'),
          ],
          const SizedBox(height: 14),
          if (up)
            FilledButton.tonalIcon(
              onPressed: () => unawaited(ref.read(remoteAccessProvider.notifier).disconnect()),
              icon: const Icon(LucideIcons.shieldOff, size: 18),
              label: Text(l.vpnDisconnect),
            )
          else
            FilledButton.icon(
              onPressed: first == null && !alone ? null : () => unawaited(connectVpn(context, ref, vpn)),
              icon: const Icon(LucideIcons.shieldCheck, size: 18),
              label: Text(l.vpnConnect),
            ),
        ],
      ),
    );
  }
}
