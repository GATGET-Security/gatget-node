import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/container_files.dart';
import '../../app/file_transfers.dart';
import '../../app/maintenance_summary.dart';
import '../../app/router.dart';
import '../../app/ssh_providers.dart';
import '../../app/sync_providers.dart';
import '../../app/vpn_profiles.dart';
import '../../data/files/file_host.dart';
import '../../data/maintenance/target.dart';
import '../../data/ssh/ssh_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/maintenance_labels.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/add_button.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/host_badge.dart';
import '../../ui/widgets/status.dart';
import '../files/add_connection.dart';
import '../maintenance/maintenance_page.dart' show maintenanceHeadline;
import '../vpn/vpn_actions.dart';
import '../vpn/vpn_page.dart' show profileStatus;

// The main views "Overview" and "Systems" for those who use the app without
// Proxmox VE. The other views need no version of their own.

/// Sets up a connection and leads to it.
Future<void> _add(BuildContext context, WidgetRef ref, {bool shell = false}) async {
  final host = await addConnection(context, ref, shell: shell);
  if (host == null || !context.mounted) return;
  context.go(shell ? Routes.sshSystem(host.id) : Routes.filesOf(host.id));
}

class StandaloneAddButton extends ConsumerWidget {
  const StandaloneAddButton({super.key, this.shell = false});
  final bool shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AddButton(
    tooltip: context.l10n.shAdd,
    onPressed: () => unawaited(_add(context, ref, shell: shell)),
  );
}

/// What there is and what goes on: connections, sync, updates, the VPN.
/// Nothing here connects by itself.
class StandaloneOverview extends ConsumerWidget {
  const StandaloneOverview({super.key});

  static const _shown = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final hosts = ref.watch(fileHostsProvider);
    final pairs = ref.watch(syncPairsProvider).length;
    final conflicts = ref.watch(syncWaitingProvider);
    final open = ref.watch(fileTransfersProvider.select((all) => all.where((t) => !t.status.isOver).length));
    final summary = ref.watch(maintenanceSummaryProvider).value;
    final due = summary?.attention ?? 0;
    final vpns = ref.watch(vpnProfilesProvider);
    return PageList(
      storageKey: 'standalone-overview',
      padding: AppTheme.pagePadding.copyWith(bottom: AddButton.clearance),
      children: [
        const ConnectionNotice(),
        if (hosts.isEmpty)
          Card(
            child: EmptyHint(
              icon: LucideIcons.unplug,
              text: l.saEmpty,
              action: FilledButton.icon(
                onPressed: () => unawaited(_add(context, ref)),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(l.shAdd),
              ),
            ),
          )
        else ...[
          SectionHeading(
            l.saConnections,
            dense: true,
            trailing: hosts.length <= _shown
                ? null
                : TextButton(
                    onPressed: () => context.openArea(Routes.files),
                    child: Text('${l.showAll} (${hosts.length})'),
                  ),
          ),
          ListCard(children: [for (final h in hosts.take(_shown)) ConnectionRow(h)]),
          const SizedBox(height: 12),
          ListCard(
            children: [
              if (open > 0)
                NavRow(
                  icon: LucideIcons.arrowUpDown,
                  title: l.fmTransfers,
                  subtitle: l.fmTransfersOpen(open),
                  onTap: () => context.openArea(Routes.files),
                ),
              NavRow(
                icon: LucideIcons.folderSync,
                title: l.syTab,
                subtitle: pairs == 0 ? l.syAdd : l.syPairs(pairs),
                trailing: conflicts > 0 ? Pill(label: l.syConflicts(conflicts), tone: PillTone.warning) : null,
                onTap: () => context.openArea(Routes.sync),
              ),
              if (summary != null && summary.systems.isNotEmpty)
                NavRow(
                  icon: LucideIcons.wrench,
                  title: l.navMaintenance,
                  subtitle: maintenanceHeadline(context, summary),
                  trailing: due > 0 ? StatusDot(color: context.colors.warning) : null,
                  onTap: () => context.go(Routes.maintenance),
                ),
            ],
          ),
        ],
        if (vpns.isNotEmpty) ...[
          const SizedBox(height: 12),
          ListCard(children: [for (final v in vpns) _VpnRow(v.id)]),
        ],
        const SizedBox(height: 12),
        const ConnectProxmoxCard(),
      ],
    );
  }
}

/// The systems with a shell. What Proxmox VE knows about its own comes from
/// the SSH hosts here: the release, and what is due.
class StandaloneSystems extends ConsumerWidget {
  const StandaloneSystems({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final hosts = ref.watch(sshHostsProvider);
    return PageList(
      storageKey: 'standalone-systems',
      padding: AppTheme.pagePadding.copyWith(bottom: AddButton.clearance),
      children: [
        if (hosts.isEmpty)
          Card(
            child: EmptyHint(
              icon: LucideIcons.squareTerminal,
              text: l.saSystemsEmpty,
              action: FilledButton.icon(
                onPressed: () => unawaited(_add(context, ref, shell: true)),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(l.sshAddHost),
              ),
            ),
          )
        else
          ListCard(children: [for (final h in hosts) ConnectionRow(h)]),
        const SizedBox(height: 12),
        const ConnectProxmoxCard(),
      ],
    );
  }
}

/// A connection: a share opens its files, a system what is known about it,
/// with its terminal and files next to that.
class ConnectionRow extends ConsumerWidget {
  const ConnectionRow(this.host, {super.key});
  final FileHost host;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final h = host;
    if (h is! SshHost) {
      return NavRow(
        leading: HostBadge(h, size: 26),
        title: h.displayName,
        subtitle: h.address,
        onTap: () => context.go(Routes.filesOf(h.id)),
      );
    }
    final s = ref.watch(systemStateProvider(MaintenanceTarget.ssh(h)));
    Widget button(IconData icon, String tooltip, VoidCallback onPressed) => IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, size: 20),
      onPressed: onPressed,
    );
    return NavRow(
      leading: HostBadge(h, size: 26),
      title: h.displayName,
      subtitle: [?s.report?.os.displayName, if (s.report != null) context.systemStatusLabel(s), h.address].join(' · '),
      showChevron: false,
      end: 2,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(LucideIcons.squareTerminal, l.fmTerminalOf(h.displayName), () => context.go(Routes.sshTerminal(h.id))),
          button(LucideIcons.folderOpen, l.fmFilesOf(h.displayName), () => context.go(Routes.filesOf(h.id))),
        ],
      ),
      onTap: () => context.go(Routes.sshSystem(h.id)),
    );
  }
}

class _VpnRow extends ConsumerWidget {
  const _VpnRow(this.id);
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vpn = ref.watch(vpnProfilesProvider).where((p) => p.id == id).firstOrNull;
    if (vpn == null) return const SizedBox.shrink();
    final status = profileStatus(context.l10n, ref, vpn);
    return NavRow(
      icon: status.icon,
      title: vpn.name,
      subtitle: status.label,
      onTap: () => unawaited(context.push(Routes.vpnProfile(id))),
    );
  }
}

/// The way to everything else, whenever the user wants it.
class ConnectProxmoxCard extends StatelessWidget {
  const ConnectProxmoxCard({super.key});

  @override
  Widget build(BuildContext context) => ListCard(
    children: [
      NavRow(
        icon: LucideIcons.server,
        title: context.l10n.welcomeProxmox,
        subtitle: context.l10n.saProxmoxHint,
        onTap: () => unawaited(context.push(Routes.addServer)),
      ),
    ],
  );
}
