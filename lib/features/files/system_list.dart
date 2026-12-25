import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_home.dart';
import '../../app/file_tabs.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/ssh_providers.dart';
import '../../data/servers/server_profile.dart';
import '../../data/ssh/ssh_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/host_badge.dart';
import '../../ui/widgets/status.dart';
import '../manage/confirm_sheet.dart';
import '../terminal/ssh_host_page.dart';
import 'file_access.dart';
import 'places.dart';
import 'space_page.dart';
import 'system_labels.dart';

/// A line of the list: a system of a server, an SSH host, or both.
typedef _Entry = ({ServerProfile? server, KnownSystem? system, SshHost? host});

/// Everything with files, in one list without groups to open first: what has
/// an SSH connection on top, the rest folded up below. Nothing here connects
/// to anything.
class SystemList extends ConsumerStatefulWidget {
  const SystemList({super.key, required this.hosts, required this.query, this.onAdd});
  final List<SshHost> hosts;

  /// Lower case; empty without a search.
  final String query;

  /// Sets up another connection.
  final VoidCallback? onAdd;

  @override
  ConsumerState<SystemList> createState() => _SystemListState();
}

class _SystemListState extends ConsumerState<SystemList> {
  /// Whether those without a connection are unfolded, or folded up while
  /// there is nothing else.
  static const _rest = 'rest', _nothingElse = 'rest-only';

  /// [host], if it still is [system]. Numbers of guests and addresses are
  /// used again: when nobody can tell, the user decides.
  Future<SshHost?> _check(ServerProfile server, KnownSystem system, SshHost host) async {
    if (server.isDemo) return host;
    if (ref.read(activeServerProvider)?.id == server.id) return confirmFileHost(context, ref, system.target, host);
    final l = context.l10n;
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.shieldQuestionMark,
      title: l.fmAccessUnprovenTitle(system.target.name),
      body: l.fmOtherServerUnproven(server.name, host.address, system.target.name),
      confirmLabel: l.fmOtherServerOpen,
    );
    return ok ? host : null;
  }

  /// Opens the files of [system], over [host] or one to be chosen.
  Future<void> _open(ServerProfile server, KnownSystem system, SshHost? host) async {
    final l = context.l10n;
    final active = ref.read(activeServerProvider)?.id == server.id;
    if (host == null && server.isDemo) return context.showSnack(l.fmAccessDemo);
    if (host == null && !active) {
      final ok = await showConfirmSheet(
        context,
        icon: LucideIcons.arrowLeftRight,
        title: l.fmSwitchServerTitle(server.name),
        body: l.fmSwitchServerBody,
        confirmLabel: l.fmSwitchServer(server.name),
      );
      if (ok) await ref.read(serversProvider.notifier).setActive(server.id);
      return;
    }
    final found = host == null ? await chooseFileHost(context, ref, system.target) : await _check(server, system, host);
    if (found != null && mounted) context.go(Routes.filesOf(found.id));
  }

  Widget _row(_Entry e, {bool withServer = false}) {
    final l = context.l10n;
    final (:server, :system, :host) = e;
    final online = host != null && ref.watch(connectedHostsProvider.select((c) => c.contains(host.id)));
    final tabs = host == null
        ? 0
        : ref.watch(fileTabsProvider.select((t) => t.all.where((t) => t.hostId == host.id).length));
    final facts = [
      if (withServer && server != null) server.name,
      if (system != null) systemCode(context, system),
      if (host != null) host.address,
      if (host != null && system == null && host.hostKeyFingerprint == null) l.sshHostKeyUnknown,
      if (!online && system?.running == false) l.fmStateOff,
      if (tabs > 0) l.fmTabCount(tabs),
    ].join(' · ');
    if (system == null) {
      return SystemRow(
        title: host!.nameAmong(widget.hosts),
        subtitle: facts,
        connected: online,
        host: host,
        onTap: () => context.go(Routes.filesOf(host.id)),
      );
    }
    final active = ref.watch(activeServerProvider.select((s) => s?.id)) == server!.id;
    return SystemRow(
      icon: systemIcon(system),
      title: system.target.name,
      subtitle: facts,
      connected: online,
      host: host,
      onTap: () => unawaited(_open(server, system, host)),
      check: host == null ? null : () => _check(server, system, host),
      onChange: active && !server.isDemo ? () => unawaited(chooseFileHost(context, ref, system.target)) : null,
    );
  }

  Widget _caption(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
    child: Semantics(
      header: true,
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.text.labelMedium?.copyWith(color: context.colors.textMuted, fontWeight: FontWeight.w600),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final all = ref.watch(serversProvider);
    final active = all.active;
    // The demo stays among itself, and so do real servers.
    final servers = [
      ?active,
      if (active != null && !active.isDemo)
        for (final s in all.profiles)
          if (s.id != active.id && !s.isDemo) s,
    ];
    final query = widget.query, searching = query.isNotEmpty;
    final home = ref.watch(fileHomeProvider);

    bool fits(_Entry e) =>
        !searching ||
        [
          e.server?.name,
          e.system?.target.name,
          if (e.system case final s?) systemCode(context, s),
          e.host?.displayName,
          e.host?.address,
        ].nonNulls.join(' ').toLowerCase().contains(query);

    final linked = <String>{};
    final unknown = <ServerProfile>[];
    final ready = <_Entry>[], rest = <_Entry>[];
    for (final s in servers) {
      final systems = ref.watch(knownSystemsProvider(s.id));
      final hosts = ref.watch(systemHostsProvider(s.id));
      if (systems.isEmpty) unknown.add(s);
      for (final system in systems) {
        final _Entry e = (server: s, system: system, host: hosts[system.key]);
        if (e.host case final h?) linked.add(h.id);
        if (fits(e)) (e.host == null ? rest : ready).add(e);
      }
    }
    // Assigned by a former version, which left it at "root@…".
    if ([
          for (final e in ready)
            if (!e.host!.hasName && !e.host!.demo) (e.host!.id, e.system!.target.name),
        ]
        case final all when all.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        for (final (id, name) in all) {
          if (mounted) await ref.read(sshHostsProvider.notifier).nameAfter(id, name);
        }
      });
    }
    final external = [
      for (final h in widget.hosts)
        if (!linked.contains(h.id))
          if ((server: null, system: null, host: h) case final e when fits(e)) e,
    ];
    final pinned = [
      for (final id in home.pinned)
        for (final e in [...ready, ...external])
          if (e.host!.id == id) e,
    ];
    ready.removeWhere(pinned.contains);
    external.removeWhere(pinned.contains);

    final none = ready.isEmpty && external.isEmpty && pinned.isEmpty;
    // With nothing set up yet, the others are what this is about.
    final group = none ? _nothingElse : _rest;
    final showRest = searching || none != home.toggled.contains(group);
    // A name above a group only says something if there are others.
    final several = servers.length > 1;
    final groups = <(String, List<Widget>)>[
      for (final s in servers)
        (
          s.name,
          [
            for (final e in ready)
              if (e.server!.id == s.id) _row(e),
            if (unknown.contains(s) && !searching)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                child: Text(
                  l.fmSystemsUnknown,
                  style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                ),
              ),
          ],
        ),
      (l.fmExternal, [for (final e in external) _row(e)]),
    ].where((g) => g.$2.isNotEmpty).toList();
    final captions = several || groups.length > 1;
    if (searching && none && rest.isEmpty) {
      return EmptyHint(icon: LucideIcons.searchX, text: l.fmNothingFound);
    }
    if (pinned.isEmpty && groups.isEmpty && rest.isEmpty && widget.onAdd == null) return const SizedBox.shrink();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pinned.isNotEmpty) _Rows([for (final e in pinned) _row(e, withServer: several)]),
          for (final (name, rows) in groups) ...[if (captions) _caption(name), _Rows(rows)],
          if (rest.isNotEmpty) ...[
            if (!none) const Divider(indent: 16, endIndent: 16),
            if (!searching)
              Semantics(
                expanded: showRest,
                child: _FootRow(
                  icon: LucideIcons.unplug,
                  text: l.fmNotSetUp(rest.length),
                  trailing: showRest ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                  onTap: () => ref.read(fileHomeProvider.notifier).toggleGroup(group),
                ),
              ),
            if (showRest)
              for (final s in servers)
                if (rest.where((e) => e.server!.id == s.id).toList() case final of when of.isNotEmpty) ...[
                  if (several) _caption(s.name),
                  _Rows([for (final e in of) _row(e)]),
                ],
          ],
          if (widget.onAdd case final add? when !searching) ...[
            const Divider(indent: 16, endIndent: 16),
            _FootRow(icon: LucideIcons.plus, text: l.sshAddHost, onTap: add, primary: true),
          ],
        ],
      ),
    );
  }
}

/// Next to each other where there is room, as on a tablet.
class _Rows extends StatelessWidget {
  const _Rows(this.rows);
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns = box.maxWidth >= 640 ? 2 : 1;
      return Wrap(
        children: [
          for (final row in rows) SizedBox(width: row is SystemRow ? box.maxWidth / columns : box.maxWidth, child: row),
        ],
      );
    },
  );
}

/// One line below the systems: something to do or to unfold.
class _FootRow extends StatelessWidget {
  const _FootRow({required this.icon, required this.text, required this.onTap, this.trailing, this.primary = false});
  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final IconData? trailing;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final color = primary ? context.theme.colorScheme.primary : context.colors.textMuted;
    return ListTile(
      dense: true,
      minTileHeight: 48,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: SizedBox(
        width: SystemRow.badge,
        child: Icon(icon, size: 20, color: color),
      ),
      title: Text(
        text,
        style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w500, color: primary ? color : null),
      ),
      trailing: trailing == null ? null : Icon(trailing, size: 20, color: color),
      onTap: onTap,
    );
  }
}

/// A system or SSH host, with what can be done with it.
class SystemRow extends ConsumerWidget {
  const SystemRow({
    super.key,
    this.icon,
    required this.title,
    required this.subtitle,
    required this.connected,
    required this.host,
    required this.onTap,
    this.check,
    this.onChange,
  });

  static const badge = 30.0;

  /// What kind of system it is, if that is known.
  final IconData? icon;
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
    final muted = context.colors.textMuted;
    if (h == null) {
      return ListTile(
        dense: true,
        minTileHeight: 48,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: SizedBox(
          width: badge,
          child: Icon(icon, size: 20, color: muted),
        ),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.bodyMedium),
        subtitle: Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: muted),
        ),
        trailing: Text(l.fmSetUp, style: context.text.labelLarge?.copyWith(color: context.theme.colorScheme.primary)),
        onTap: onTap,
      );
    }
    final pinned = ref.watch(fileHomeProvider.select((f) => f.pinned.contains(h.id)));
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
      minTileHeight: 56,
      minVerticalPadding: 6,
      contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 4),
      // The same color as on the tabs and in the title of the system.
      leading: HostBadge(h, size: badge, icon: icon),
      title: Row(
        children: [
          Flexible(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (connected) ...[
            const SizedBox(width: 8),
            Semantics(
              label: l.fmStateConnected,
              child: StatusDot(color: context.colors.success),
            ),
          ],
          if (pinned) ...[const SizedBox(width: 8), Icon(LucideIcons.pin, size: 14, color: muted)],
        ],
      ),
      subtitle: Text(
        subtitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: context.text.bodySmall?.copyWith(color: muted),
      ),
      trailing: PopupMenuButton<void>(
        tooltip: l.fmActionsFor(title),
        icon: Icon(Icons.more_vert_rounded, color: muted),
        itemBuilder: (_) => [
          item(LucideIcons.folderHeart, l.fmPlaces, () => unawaited(_checked(context, h, (h) => _places(context, h)))),
          item(
            LucideIcons.squareTerminal,
            l.fmTerminalOf(title),
            () => unawaited(_checked(context, h, (h) => context.go(Routes.sshTerminal(h.id)))),
          ),
          item(LucideIcons.chartPie, l.fmFindSpace, () => unawaited(_checked(context, h, (h) => _space(context, h)))),
          item(
            pinned ? LucideIcons.pinOff : LucideIcons.pin,
            pinned ? l.fmUnpin : l.fmPin,
            () => ref.read(fileHomeProvider.notifier).togglePin(h.id),
          ),
          if (onChange case final change?) item(LucideIcons.arrowLeftRight, l.fmAccessChange, change),
          if (!h.demo) item(LucideIcons.pencil, l.sshEditHost, () => unawaited(openSshHostPage(context, host: h))),
        ],
      ),
      onTap: onTap,
    );
  }
}
