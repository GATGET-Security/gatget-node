import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_home.dart';
import '../../app/file_tabs.dart';
import '../../app/file_transfers.dart';
import '../../app/providers.dart';
import '../../app/recent_files.dart';
import '../../app/router.dart';
import '../../app/ssh_providers.dart';
import '../../core/files/files.dart';
import '../../data/ssh/ssh_host.dart';
import '../../data/ssh/ssh_session.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/host_badge.dart';
import '../../ui/widgets/status.dart';
import '../settings/settings_button.dart';
import '../terminal/ssh_prompts.dart';
import '../vpn/vpn_actions.dart';
import 'add_connection.dart';
import 'file_sheets.dart';
import 'places.dart';
import 'system_groups.dart';
import 'tabs_page.dart';
import 'transfers.dart';

/// Start of the tab "Files": connections, places and files to go on with.
/// Nothing here connects to a server. It works without a session on the
/// Proxmox server as well: SSH may be the only thing that still answers.
class FilesHomePage extends ConsumerStatefulWidget {
  const FilesHomePage({super.key});

  @override
  ConsumerState<FilesHomePage> createState() => _FilesHomePageState();
}

class _FilesHomePageState extends ConsumerState<FilesHomePage> {
  late final SshPrompter _prompter = DialogSshPrompter(() => mounted ? context : null);
  late final FileTransfers _transfers = ref.read(fileTransfersProvider.notifier);

  @override
  void initState() {
    super.initState();
    // Going on with a transfer from here may need the password.
    _transfers.attach(_prompter);
  }

  @override
  void dispose() {
    _transfers.detach(_prompter);
    _query.dispose();
    super.dispose();
  }

  final _query = TextEditingController();
  bool _searching = false;

  void _open(SshHost host, {String? path}) => context.go(Routes.filesOf(host.id, path: path));

  Future<void> _add() async {
    final host = await addConnection(context, ref);
    if (host != null && mounted) _open(host);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final hosts = ref.watch(sshHostsProvider);
    final servers = ref.watch(serversProvider);
    final active = servers.active;
    // The demo stays among itself, and so do real servers.
    final shownServers = [
      ?active,
      if (active != null && !active.isDemo)
        for (final s in servers.profiles)
          if (s.id != active.id && !s.isDemo) s,
    ];
    final linked = {for (final s in shownServers) ...ref.watch(systemHostsProvider(s.id)).values.map((h) => h.id)};
    final external = [
      for (final h in hosts)
        if (!linked.contains(h.id)) h,
    ];
    final query = _searching ? _query.text.trim().toLowerCase() : '';
    final demo = ref.watch(demoModeProvider);
    return PopScope(
      canPop: !_searching,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _searching = false);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.fmTitle),
          actions: [
            IconButton(
              tooltip: l.fmHomeSearch,
              icon: Icon(_searching ? LucideIcons.x : LucideIcons.search),
              onPressed: () => setState(() {
                _searching = !_searching;
                _query.clear();
              }),
            ),
            const SettingsButton(),
          ],
        ),
        body: PageList(
          storageKey: 'files-home',
          padding: AppTheme.pagePadding,
          children: [
            const ConnectionNotice(),
            if (_searching)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextField(
                  controller: _query,
                  autofocus: true,
                  autocorrect: false,
                  decoration: InputDecoration(
                    hintText: l.fmHomeSearch,
                    prefixIcon: const Icon(LucideIcons.search, size: 20),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              )
            else ...[
              const _TransfersCard(),
              if (hosts.isEmpty)
                Card(
                  child: EmptyHint(
                    icon: LucideIcons.folderOpen,
                    text: l.fmHomeEmpty,
                    action: FilledButton.icon(
                      onPressed: () => unawaited(_add()),
                      icon: const Icon(LucideIcons.plus, size: 18),
                      label: Text(l.sshAddHost),
                    ),
                  ),
                ),
              _Continue(hosts: hosts, onOpen: _open),
            ],
            for (final s in shownServers) ServerGroup(server: s, active: s.id == active?.id, query: query),
            ExternalGroup(hosts: external, query: query),
            if (!_searching && hosts.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: demo
                    ? Text(
                        l.sshDemoOnlyHint,
                        textAlign: TextAlign.center,
                        style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                      )
                    : OutlinedButton.icon(
                        onPressed: () => unawaited(_add()),
                        icon: const Icon(LucideIcons.plus, size: 18),
                        label: Text(l.sshAddHost),
                      ),
              ),
              _QuickAccess(hosts: hosts, onOpen: _open),
              _RecentFiles(hosts: hosts),
            ],
          ],
        ),
      ),
    );
  }
}

/// Folders that are open, and the systems used last or pinned: one line, to
/// go on without looking for anything.
class _Continue extends ConsumerWidget {
  const _Continue({required this.hosts, required this.onOpen});
  final List<SshHost> hosts;
  final void Function(SshHost host) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final byId = {for (final h in hosts) h.id: h};
    final tabs = ref.watch(fileTabsProvider).all.where((t) => byId.containsKey(t.hostId)).toList();
    final home = ref.watch(fileHomeProvider);
    final connected = ref.watch(connectedHostsProvider);
    final more = [
      ...home.pinned.where(byId.containsKey),
      ...home.recent.where((id) => byId.containsKey(id) && !home.pinned.contains(id)).take(4),
    ];
    if (tabs.isEmpty && more.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l.fmContinue),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            spacing: 8,
            children: [
              for (final t in tabs)
                Consumer(
                  builder: (context, ref, _) {
                    final title = fileTabTitle(context, ref, t);
                    return ActionChip(
                      avatar: HostBadge(byId[t.hostId]!),
                      label: Text(title),
                      tooltip: l.fmTabOf(title, byId[t.hostId]!.displayName),
                      onPressed: () => showFileTab(context, ref, t),
                    );
                  },
                ),
              for (final id in more)
                ActionChip(
                  avatar: HostBadge(byId[id]!),
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      if (home.pinned.contains(id)) Icon(LucideIcons.pin, size: 14, color: context.colors.textMuted),
                      Text(byId[id]!.displayName),
                      if (connected.contains(id)) StatusDot(color: context.colors.success),
                    ],
                  ),
                  tooltip: connected.contains(id) ? '${byId[id]!.address} · ${l.fmStateConnected}' : byId[id]!.address,
                  onPressed: () => onOpen(byId[id]!),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The first few transfers with their progress; the sheet has all of them.
class _TransfersCard extends ConsumerWidget {
  const _TransfersCard();

  static const _shown = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(fileTransfersProvider);
    if (all.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    // What goes on first, then what ended last.
    final sorted = [...all.where((t) => !t.status.isOver), ...all.reversed.where((t) => t.status.isOver)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(
          l.fmTransfers,
          trailing: TextButton(
            onPressed: () => unawaited(showTransfersSheet(context)),
            child: Text(all.length > _shown ? '${l.showAll} (${all.length})' : l.showAll),
          ),
        ),
        ListCard(children: [for (final t in sorted.take(_shown)) TransferTile(transfer: t)]),
      ],
    );
  }
}

/// One tap to the directories that are needed often, for one host at a time.
class _QuickAccess extends ConsumerStatefulWidget {
  const _QuickAccess({required this.hosts, required this.onOpen});
  final List<SshHost> hosts;
  final void Function(SshHost host, {String? path}) onOpen;

  @override
  ConsumerState<_QuickAccess> createState() => _QuickAccessState();
}

class _QuickAccessState extends ConsumerState<_QuickAccess> {
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final hosts = widget.hosts;
    SshHost? find(String? id) => hosts.where((h) => h.id == id).firstOrNull;
    // Without a choice, where the user worked last.
    final host =
        find(_picked) ??
        find(ref.watch(fileHomeProvider.select((h) => h.recent.firstOrNull))) ??
        find(ref.watch(recentFilesProvider.select((r) => r.files.firstOrNull?.hostId))) ??
        hosts.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(
          l.fmPlaces,
          trailing: TextButton(onPressed: () => unawaited(showPlacesEditor(context, host)), child: Text(l.edit)),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              if (hosts.length == 1)
                Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 4), child: HostLine(host))
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                  child: DropdownButtonFormField<String>(
                    key: ValueKey(host.id),
                    initialValue: host.id,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.fmPlacesOn),
                    items: [
                      for (final h in hosts)
                        DropdownMenuItem(
                          value: h.id,
                          child: Row(
                            children: [
                              HostBadge(h),
                              const SizedBox(width: 10),
                              Expanded(child: Text(h.displayName, overflow: TextOverflow.ellipsis)),
                            ],
                          ),
                        ),
                    ],
                    onChanged: (id) => setState(() => _picked = id),
                  ),
                ),
              PlaceList(
                host: host,
                onOpen: (p) => widget.onOpen(host, path: p),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RecentFiles extends ConsumerStatefulWidget {
  const _RecentFiles({required this.hosts});
  final List<SshHost> hosts;

  @override
  ConsumerState<_RecentFiles> createState() => _RecentFilesState();
}

class _RecentFilesState extends ConsumerState<_RecentFiles> {
  static const _first = 3;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final recent = ref.watch(recentFilesProvider);
    final history = ref.read(recentFilesProvider.notifier);
    final byId = {for (final h in widget.hosts) h.id: h};
    final files = recent.files.where((f) => byId.containsKey(f.hostId)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(
          l.fmRecent,
          trailing: PopupMenuButton<void>(
            tooltip: l.fmRecentOptions,
            icon: const Icon(Icons.more_vert_rounded),
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: files.isNotEmpty,
                onTap: () {
                  unawaited(history.clear());
                  context.showSnack(l.fmRecentCleared);
                },
                child: Text(l.fmRecentClear),
              ),
              CheckedPopupMenuItem(
                checked: recent.enabled,
                onTap: () => unawaited(history.setEnabled(enabled: !recent.enabled)),
                child: Text(l.fmRecentKeep),
              ),
            ],
          ),
        ),
        ListCard(
          children: [
            if (files.isEmpty)
              EmptyHint(icon: LucideIcons.history, text: recent.enabled ? l.fmRecentEmpty : l.fmRecentOff),
            for (final f in _all ? files : files.take(_first))
              _PathRow(
                icon: LucideIcons.fileText,
                title: shown(RemotePath.name(f.path)),
                subtitle: '${byId[f.hostId]!.displayName} · ${shown(RemotePath.parent(f.path))}',
                note: context.when(f.openedAt),
                onTap: () => context.go(Routes.filesOf(f.hostId, path: RemotePath.parent(f.path), file: f.path)),
                trailing: PopupMenuButton<void>(
                  tooltip: l.fmActionsFor(shown(RemotePath.name(f.path))),
                  icon: Icon(Icons.more_vert_rounded, color: context.colors.textMuted),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      onTap: () => context.go(Routes.filesOf(f.hostId, path: RemotePath.parent(f.path))),
                      child: Text(l.fmShowFolder),
                    ),
                    PopupMenuItem(onTap: () => unawaited(history.remove(f)), child: Text(l.fmRecentRemove)),
                  ],
                ),
              ),
            if (!_all && files.length > _first)
              TextButton(onPressed: () => setState(() => _all = true), child: Text('${l.showAll} (${files.length})')),
          ],
        ),
      ],
    );
  }
}

/// A folder or file on some host.
class _PathRow extends StatelessWidget {
  const _PathRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.note,
    required this.onTap,
    required this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? note;
  final VoidCallback onTap;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final muted = context.text.bodySmall?.copyWith(color: context.colors.textMuted, fontSize: 13);
    return ListTile(
      contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 4),
      leading: Icon(icon),
      title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: muted),
          if (note != null) Text(note!, style: muted),
        ],
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
