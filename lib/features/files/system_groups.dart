import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_home.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../data/servers/server_profile.dart';
import '../../data/ssh/ssh_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/host_badge.dart';
import '../../ui/widgets/status.dart';
import '../manage/confirm_sheet.dart';
import '../terminal/ssh_host_page.dart';
import 'file_access.dart';
import 'places.dart';
import 'space_page.dart';
import 'system_labels.dart';

/// The nodes and guests of one Proxmox server. Those with an SSH connection
/// come first; the others stay out of the way until they are asked for.
class ServerGroup extends ConsumerStatefulWidget {
  const ServerGroup({super.key, required this.server, required this.active, required this.query});
  final ServerProfile server;
  final bool active;

  /// Lower case; empty without a search.
  final String query;

  @override
  ConsumerState<ServerGroup> createState() => _ServerGroupState();
}

class _ServerGroupState extends ConsumerState<ServerGroup> {
  bool _showRest = false;

  /// [host], if it still is [system]. Numbers of guests and addresses are
  /// used again: when nobody can tell, the user decides.
  Future<SshHost?> _check(KnownSystem system, SshHost host) async {
    if (widget.server.isDemo) return host;
    if (widget.active) return confirmFileHost(context, ref, system.target, host);
    final l = context.l10n;
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.shieldQuestionMark,
      title: l.fmAccessUnprovenTitle(system.target.name),
      body: l.fmOtherServerUnproven(widget.server.name, host.address, system.target.name),
      confirmLabel: l.fmOtherServerOpen,
    );
    return ok ? host : null;
  }

  /// Opens the files of [system], over [host] or one to be chosen.
  Future<void> _open(KnownSystem system, SshHost? host) async {
    final l = context.l10n;
    final demo = widget.server.isDemo;
    if (host == null && demo) return context.showSnack(l.fmAccessDemo);
    if (host == null && !widget.active) {
      final ok = await showConfirmSheet(
        context,
        icon: LucideIcons.arrowLeftRight,
        title: l.fmSwitchServerTitle(widget.server.name),
        body: l.fmSwitchServerBody,
        confirmLabel: l.fmSwitchServer(widget.server.name),
      );
      if (ok) await ref.read(serversProvider.notifier).setActive(widget.server.id);
      return;
    }
    final found = host == null ? await chooseFileHost(context, ref, system.target) : await _check(system, host);
    if (found != null && mounted) context.go(Routes.filesOf(found.id));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final id = widget.server.id;
    final systems = ref.watch(knownSystemsProvider(id));
    final hosts = ref.watch(systemHostsProvider(id));
    final connected = ref.watch(connectedHostsProvider);
    final query = widget.query;
    bool fits(KnownSystem s) =>
        query.isEmpty ||
        '${s.target.name} ${systemCode(context, s)} ${hosts[s.key]?.address ?? ''}'.toLowerCase().contains(query);
    final ready = [
      for (final s in systems)
        if (hosts.containsKey(s.key) && fits(s)) s,
    ];
    final rest = [
      for (final s in systems)
        if (!hosts.containsKey(s.key) && fits(s)) s,
    ];
    if (query.isNotEmpty && ready.isEmpty && rest.isEmpty) return const SizedBox.shrink();
    final toggled = ref.watch(fileHomeProvider.select((h) => h.toggled.contains(id)));
    final open = query.isNotEmpty || widget.active != toggled;
    // With nothing set up yet, the systems are what this is about.
    final showRest = query.isNotEmpty || _showRest || ready.isEmpty;

    Widget row(KnownSystem s) {
      final host = hosts[s.key];
      final off = s.running == false;
      final online = host != null && connected.contains(host.id);
      return SystemRow(
        icon: Icon(systemIcon(s), color: host == null ? context.colors.textMuted : null),
        title: s.target.name,
        subtitle: [
          systemCode(context, s),
          if (host != null) host.address,
          if (online) l.fmStateConnected else if (off) l.fmStateOff,
        ].join(' · '),
        connected: online,
        host: host,
        onTap: () => unawaited(_open(s, host)),
        check: host == null ? null : () => _check(s, host),
        onChange: widget.active && !widget.server.isDemo
            ? () => unawaited(chooseFileHost(context, ref, s.target))
            : null,
      );
    }

    return _Group(
      icon: LucideIcons.server,
      title: widget.server.name,
      subtitle: l.fmGroupCount(hosts.length),
      open: open,
      onToggle: query.isNotEmpty ? null : () => ref.read(fileHomeProvider.notifier).toggleGroup(id),
      children: [
        if (systems.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Text(l.fmSystemsUnknown, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
          ),
        for (final s in ready) row(s),
        if (rest.isNotEmpty && query.isEmpty)
          ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            leading: Icon(LucideIcons.unplug, size: 20, color: context.colors.textMuted),
            title: Text(l.fmNotSetUp(rest.length), style: context.text.bodyMedium),
            trailing: ready.isEmpty ? null : Icon(showRest ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 20),
            onTap: ready.isEmpty ? null : () => setState(() => _showRest = !_showRest),
          ),
        if (showRest)
          for (final s in rest) row(s),
      ],
    );
  }
}

/// SSH hosts that belong to no known system: other servers, a NAS, a VPS.
class ExternalGroup extends ConsumerWidget {
  const ExternalGroup({super.key, required this.hosts, required this.query});
  final List<SshHost> hosts;
  final String query;

  static const _id = 'external';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final connected = ref.watch(connectedHostsProvider);
    final found = [
      for (final h in hosts)
        if ('${h.displayName} ${h.address}'.toLowerCase().contains(query)) h,
    ];
    if (found.isEmpty) return const SizedBox.shrink();
    final closed = ref.watch(fileHomeProvider.select((h) => h.toggled.contains(_id)));
    return _Group(
      icon: LucideIcons.globe,
      title: l.fmExternal,
      subtitle: l.fmGroupCount(hosts.length),
      open: query.isNotEmpty || !closed,
      onToggle: query.isNotEmpty ? null : () => ref.read(fileHomeProvider.notifier).toggleGroup(_id),
      children: [
        for (final h in found)
          SystemRow(
            icon: HostBadge(h, size: 24),
            title: h.displayName,
            subtitle: [
              h.address,
              if (h.hostKeyFingerprint == null) l.sshHostKeyUnknown,
              if (connected.contains(h.id)) l.fmStateConnected,
            ].join(' · '),
            connected: connected.contains(h.id),
            host: h,
            onTap: () => context.go(Routes.filesOf(h.id)),
          ),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.open,
    required this.onToggle,
    required this.children,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final bool open;
  final VoidCallback? onToggle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            expanded: open,
            child: ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: Icon(icon, size: 21),
              title: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleMedium?.copyWith(fontSize: 16),
              ),
              subtitle: open ? null : Text(subtitle),
              trailing: onToggle == null
                  ? null
                  : Icon(open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 20),
              onTap: onToggle,
            ),
          ),
          if (open) ...children,
        ],
      ),
    ),
  );
}

/// A system or SSH host, with what can be done with it.
class SystemRow extends ConsumerWidget {
  const SystemRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.connected,
    required this.host,
    required this.onTap,
    this.check,
    this.onChange,
  });
  final Widget icon;
  final String title;
  final String subtitle;
  final bool connected;
  final SshHost? host;
  final VoidCallback onTap;

  /// Whether [host] still is the system of this row, before anything is
  /// opened under its name. Returns the host to use.
  final Future<SshHost?> Function()? check;

  /// Chooses another SSH connection for the system.
  final VoidCallback? onChange;

  Future<void> _checked(BuildContext context, SshHost host, FutureOr<void> Function(SshHost) open) async {
    final found = check == null ? host : await check!();
    if (found != null && context.mounted) await open(found);
  }

  Future<void> _places(BuildContext context, SshHost host) async {
    final path = await showPlacesSheet(context, host);
    if (path != null && context.mounted) context.go(Routes.filesOf(host.id, path: path));
  }

  Future<void> _space(BuildContext context, SshHost host) async {
    final path = await openSpacePage(context, host, '/');
    if (path != null && context.mounted) context.go(Routes.filesOf(host.id, path: path));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final h = host;
    final pinned = h != null && ref.watch(fileHomeProvider.select((f) => f.pinned.contains(h.id)));
    PopupMenuItem<void> item(IconData icon, String label, VoidCallback onTap) => PopupMenuItem(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 14),
          Expanded(child: Text(label)),
        ],
      ),
    );
    return ListTile(
      contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 4),
      leading: icon,
      title: Row(
        children: [
          Flexible(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (connected) ...[const SizedBox(width: 8), StatusDot(color: context.colors.success)],
        ],
      ),
      subtitle: Text(
        subtitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
      ),
      trailing: h == null
          ? Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(
                l.fmSetUp,
                style: context.text.labelLarge?.copyWith(color: context.theme.colorScheme.primary),
              ),
            )
          : PopupMenuButton<void>(
              tooltip: l.fmActionsFor(title),
              icon: Icon(Icons.more_vert_rounded, color: context.colors.textMuted),
              itemBuilder: (_) => [
                item(
                  LucideIcons.folderHeart,
                  l.fmPlaces,
                  () => unawaited(_checked(context, h, (h) => _places(context, h))),
                ),
                item(
                  LucideIcons.squareTerminal,
                  l.fmTerminalOf(title),
                  () => unawaited(_checked(context, h, (h) => context.go(Routes.sshTerminal(h.id)))),
                ),
                item(
                  LucideIcons.chartPie,
                  l.fmFindSpace,
                  () => unawaited(_checked(context, h, (h) => _space(context, h))),
                ),
                item(
                  pinned ? LucideIcons.pinOff : LucideIcons.pin,
                  pinned ? l.fmUnpin : l.fmPin,
                  () => ref.read(fileHomeProvider.notifier).togglePin(h.id),
                ),
                if (onChange case final change?) item(LucideIcons.arrowLeftRight, l.fmAccessChange, change),
                if (!h.demo)
                  item(LucideIcons.pencil, l.sshEditHost, () => unawaited(openSshHostPage(context, host: h))),
              ],
            ),
      onTap: onTap,
    );
  }
}
