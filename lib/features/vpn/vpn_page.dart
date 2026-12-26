import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../app/remote_access.dart';
import '../../app/router.dart';
import '../../app/vpn_profiles.dart';
import '../../data/vpn/vpn_profile.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/context_ext.dart';
import '../../ui/vpn_labels.dart';
import '../../ui/widgets/add_button.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/status.dart';
import 'vpn_import.dart';

/// Status of one profile: only the one of the active server can be in use.
({String label, PillTone tone, IconData icon}) profileStatus(AppLocalizations l, WidgetRef ref, VpnProfile vpn) {
  final access = ref.watch(remoteAccessProvider);
  final alone = ref.watch(noServerProvider);
  final active = alone
      ? access.vpnId
      : ref.watch(vpnProfilesProvider.select((p) => vpnProfileFor(p, ref.watch(activeServerProvider))?.id));
  final idle = vpn.automatic && !alone
      ? (label: l.vpnStReady, tone: PillTone.neutral, icon: LucideIcons.shield)
      : (label: l.vpnStOff, tone: PillTone.neutral, icon: LucideIcons.shieldOff);
  if (active != vpn.id) return idle;
  return switch (access.path) {
    ServerPath.starting || ServerPath.tunnel || ServerPath.blocked => pathStatus(l, access.path)!,
    // Up, although the server does not answer behind it.
    ServerPath.unreachable when access.tunnelSince != null => (
      label: describePathProblem(l, access.problem).title,
      tone: PillTone.warning,
      icon: LucideIcons.shieldAlert,
    ),
    ServerPath.unreachable when _vpnFault(access.problem) => (
      label: describePathProblem(l, access.problem).title,
      tone: PillTone.danger,
      icon: LucideIcons.shieldAlert,
    ),
    _ => idle,
  };
}

bool _vpnFault(PathProblem? p) => switch (p) {
  PathProblem.consent ||
  PathProblem.keysMissing ||
  PathProblem.config ||
  PathProblem.dns ||
  PathProblem.service ||
  PathProblem.handshake => true,
  _ => false,
};

/// Settings → "Remote access & VPN".
class VpnPage extends ConsumerWidget {
  const VpnPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final profiles = ref.watch(vpnProfilesProvider);
    final supported = ref.watch(vpnPlatformProvider).supported;
    return Scaffold(
      appBar: AppBar(title: Text(l.vpnTitle)),
      floatingActionButton: supported
          ? AddButton(tooltip: l.vpnAdd, onPressed: () => unawaited(addVpnProfile(context, ref)))
          : null,
      body: PageList(
        storageKey: 'vpn',
        padding: const EdgeInsets.fromLTRB(16, 8, 16, AddButton.clearance),
        children: [
          if (!supported)
            _Intro(title: l.vpnTitle, text: l.vpnUnsupported)
          else if (profiles.isEmpty)
            _Intro(title: l.vpnEmptyTitle, text: l.vpnEmptyText)
          else
            ListCard(children: [for (final p in profiles) _ProfileRow(profile: p)]),
          if (supported) ...[
            SectionHeading(l.vpnHowTitle),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Fact(LucideIcons.zap, ref.watch(noServerProvider) ? l.vpnByHandHint : l.vpnAutoHint),
                  _Fact(LucideIcons.smartphone, l.vpnHowOnlyApp),
                  _Fact(LucideIcons.arrowLeftRight, l.vpnHowOne),
                  _Fact(LucideIcons.lock, l.vpnHowKeys),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () => unawaited(showRouterGuide(context)),
                      icon: const Icon(LucideIcons.bookOpen, size: 18),
                      label: Text(l.vpnGuide),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({required this.title, required this.text});
  final String title, text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 28, 16, 12),
    child: Column(
      children: [
        Icon(LucideIcons.shield, size: 44, color: context.theme.colorScheme.primary),
        const SizedBox(height: 14),
        Text(title, textAlign: TextAlign.center, style: context.text.titleLarge),
        const SizedBox(height: 8),
        Text(
          text,
          textAlign: TextAlign.center,
          style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted),
        ),
      ],
    ),
  );
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: context.theme.colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: context.text.bodyMedium)),
      ],
    ),
  );
}

class _ProfileRow extends ConsumerWidget {
  const _ProfileRow({required this.profile});
  final VpnProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final status = profileStatus(l, ref, profile);
    final alone = ref.watch(noServerProvider);
    final names = ref
        .watch(serversProvider)
        .profiles
        .where((s) => profile.serverIds.contains(s.id))
        .map((s) => s.displayName);
    final c = context.colors;
    final color = switch (status.tone) {
      PillTone.success => c.success,
      PillTone.warning => c.warning,
      PillTone.danger => c.danger,
      PillTone.info => context.theme.colorScheme.primary,
      PillTone.neutral => c.textMuted,
    };
    return NavRow(
      leading: Icon(status.icon, color: color),
      title: profile.name,
      subtitle: alone ? status.label : '${status.label} · ${names.isEmpty ? l.vpnNoServer : names.join(', ')}',
      showChevron: false,
      // Nothing starts by itself without a server to look for.
      trailing: alone
          ? null
          : Semantics(
              label: l.vpnAutoFor(profile.name),
              child: Switch(
                value: profile.auto,
                onChanged: (on) => unawaited(
                  ref.read(vpnProfilesProvider.notifier).change(profile.id, (p) => p.copyWith(auto: on, paused: false)),
                ),
              ),
            ),
      onTap: () => unawaited(context.push(Routes.vpnProfile(profile.id))),
    );
  }
}

Future<void> showRouterGuide(BuildContext context) => showAppSheet<void>(
  context: context,
  showDragHandle: true,
  builder: (context) {
    final l = context.l10n;
    final steps = [l.vpnGuide1, l.vpnGuide2, l.vpnGuide3, l.vpnGuide4];
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          Text(l.vpnGuide, style: context.text.titleLarge),
          const SizedBox(height: 16),
          for (final (i, step) in steps.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: context.theme.colorScheme.primary.withValues(alpha: 0.14),
                    child: Text(
                      '${i + 1}',
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: context.theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(step, style: context.text.bodyMedium)),
                ],
              ),
            ),
        ],
      ),
    );
  },
);
