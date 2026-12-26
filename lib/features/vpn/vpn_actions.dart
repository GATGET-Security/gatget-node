import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/remote_access.dart';
import '../../app/router.dart';
import '../../app/vpn_profiles.dart';
import '../../data/vpn/vpn_platform.dart';
import '../../data/vpn/vpn_profile.dart';
import '../../ui/context_ext.dart';
import '../../ui/vpn_labels.dart';
import '../manage/confirm_sheet.dart';

/// Says what came of asking Android; true if the VPN may start.
bool reportConsent(BuildContext context, VpnConsent consent) {
  final l = context.l10n;
  switch (consent) {
    case VpnConsent.granted:
      return true;
    case VpnConsent.otherVpn:
      context.showSnack('${l.vpnPrOther}. ${l.vpnPrOtherHint}', error: true);
    case VpnConsent.denied:
      context.showSnack(l.vpnDenied, error: true);
    case VpnConsent.unsupported:
      context.showSnack(l.vpnUnsupported, error: true);
  }
  return false;
}

/// Connects by hand. Another VPN ends only after the user agreed.
Future<void> connectVpn(BuildContext context, WidgetRef ref, VpnProfile vpn) async {
  final servers = ref.read(serversProvider);
  final alone = servers.active == null ? vpn : null;
  final linked = servers.profiles.where((s) => vpn.serverIds.contains(s.id));
  if (linked.isEmpty && alone == null) return;
  if (alone == null && !vpn.serverIds.contains(servers.active?.id)) {
    await ref.read(serversProvider.notifier).setActive(linked.first.id);
  }
  final access = ref.read(remoteAccessProvider.notifier);
  var consent = await access.connect(alone: alone);
  if (!context.mounted) return;
  if (consent == VpnConsent.otherVpn) {
    final l = context.l10n;
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.shieldAlert,
      title: l.vpnReplaceTitle,
      body: l.vpnReplaceBody,
      confirmLabel: l.vpnReplaceDo,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    consent = await access.connect(replaceOther: true, alone: alone);
    if (!context.mounted) return;
  }
  reportConsent(context, consent);
}

/// The way out of a [PathProblem]: at most two buttons, the best one first.
List<Widget> pathActions(BuildContext context, WidgetRef ref, PathProblem? problem) {
  final l = context.l10n;
  final vpn = vpnProfileFor(ref.watch(vpnProfilesProvider), ref.watch(activeServerProvider));
  final platform = ref.read(vpnPlatformProvider);

  Widget button(String label, IconData icon, VoidCallback onPressed) =>
      FilledButton.tonalIcon(onPressed: onPressed, icon: Icon(icon, size: 18), label: Text(label));
  Widget profile() =>
      OutlinedButton(onPressed: () => unawaited(context.push(Routes.vpnProfile(vpn!.id))), child: Text(l.vpnProfile));
  Future<void> allow() async {
    final consent = await ref.read(remoteAccessProvider.notifier).resume();
    if (context.mounted) reportConsent(context, consent);
  }

  return switch (problem) {
    PathProblem.otherVpn || PathProblem.otherVpnOnly || PathProblem.displaced => [
      button(l.vpnOpenSettings, LucideIcons.settings2, () => unawaited(platform.openVpnSettings())),
    ],
    PathProblem.consent => [button(l.vpnAllow, LucideIcons.shieldCheck, allow)],
    PathProblem.paused => [button(l.vpnConnect, LucideIcons.shieldCheck, allow)],
    PathProblem.autoOff || PathProblem.foreign when vpn != null => [
      button(l.vpnConnect, LucideIcons.shieldCheck, () => unawaited(connectVpn(context, ref, vpn))),
    ],
    PathProblem.keysMissing ||
    PathProblem.config ||
    PathProblem.dns ||
    PathProblem.service ||
    PathProblem.handshake ||
    PathProblem.behindTunnel when vpn != null => [profile()],
    _ => const [],
  };
}

/// Shown above the last known data while the server is not reachable.
class ConnectionNotice extends ConsumerWidget {
  const ConnectionNotice({super.key});

  /// Whether there is something to say. The session tells the rest.
  static bool needed(({ServerPath path, PathProblem? problem}) way) =>
      way.path == ServerPath.blocked || way.path == ServerPath.unreachable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final way = ref.watch(connectionStatusProvider);
    if (!needed(way)) return const SizedBox.shrink();
    final l = context.l10n;
    final color = context.colors.warning;
    final d = describePathProblem(l, way.problem);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(pathStatus(l, way.path)!.icon, size: 20, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.title, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(d.hint, style: context.text.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 30, top: 6),
              child: Wrap(
                spacing: 8,
                children: [
                  ...pathActions(context, ref, way.problem),
                  TextButton(
                    onPressed: () => unawaited(ref.read(remoteAccessProvider.notifier).check()),
                    child: Text(l.retry),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
