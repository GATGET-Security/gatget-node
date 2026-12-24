import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/file_browser.dart';
import '../../app/file_links.dart';
import '../../app/file_places.dart';
import '../../app/file_transfers.dart';
import '../../app/recent_files.dart';
import '../../app/router.dart';
import '../../app/ssh_providers.dart';
import '../../core/files/files.dart';
import '../../data/ssh/ssh_host.dart';
import '../../data/ssh/ssh_session.dart';
import '../../ui/context_ext.dart';
import '../../ui/file_labels.dart';
import '../../ui/labels.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../settings/settings_button.dart';
import '../terminal/ssh_host_list.dart';
import '../terminal/ssh_host_page.dart';
import '../terminal/ssh_prompts.dart';
import '../vpn/vpn_actions.dart';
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final hosts = ref.watch(sshHostsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.fmTitle), actions: const [SettingsButton()]),
      body: PageList(
        storageKey: 'files-home',
        padding: AppTheme.pagePadding,
        children: [
          const ConnectionNotice(),
          const _TransfersCard(),
          if (hosts.isEmpty)
            Card(
              child: EmptyHint(
                icon: LucideIcons.folderOpen,
                text: l.fmHomeEmpty,
                action: FilledButton.icon(
                  onPressed: () => openSshHostPage(context),
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: Text(l.sshAddHost),
                ),
              ),
            )
          else ...[
            SectionHeading(l.fmConnections),
            Card(
              clipBehavior: Clip.antiAlias,
              child: SshHostList.files(details: _systems(context), onOpen: (h) => context.go(Routes.filesOf(h.id))),
            ),
            _Places(hosts: hosts),
            _FavoriteFolders(hosts: hosts),
            _RecentFiles(hosts: hosts),
          ],
        ],
      ),
    );
  }

  /// Names of the nodes and guests behind the hosts, as far as known.
  Map<String, String> _systems(BuildContext context) {
    // What other pages loaded: this one asks no server.
    final overview = ref.watch(lastSeenProvider).overview?.value;
    String? label(MapEntry<String, String?> system) {
      final MapEntry(:key, value: chosen) = system;
      if (key.startsWith('node/')) return key.substring(5);
      final guest = overview?.guestById(int.tryParse(key.split('/').last) ?? -1);
      // With another name it may be another guest with the same number. Its
      // page finds out.
      return guest == null || chosen != null && chosen != guest.name ? null : context.guestCode(guest);
    }

    return {
      for (final MapEntry(:key, :value) in ref.watch(fileSystemsProvider).entries)
        if (value.entries.map(label).nonNulls.toList() case final names when names.isNotEmpty) key: names.join(', '),
    };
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
class _Places extends ConsumerStatefulWidget {
  const _Places({required this.hosts});
  final List<SshHost> hosts;

  @override
  ConsumerState<_Places> createState() => _PlacesState();
}

class _PlacesState extends ConsumerState<_Places> {
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final hosts = widget.hosts;
    SshHost? find(String? id) => hosts.where((h) => h.id == id).firstOrNull;
    // Without a choice, where the user worked last.
    final host =
        find(_picked) ?? find(ref.watch(recentFilesProvider.select((r) => r.files.firstOrNull?.hostId))) ?? hosts.first;
    final places = ref.watch(filePlacesProvider(host.id));
    Widget place(IconData icon, String label, String? path) => ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: () => context.go(Routes.filesOf(host.id, path: path)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l.fmPlaces),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hosts.length > 1) ...[
                DropdownButtonFormField<String>(
                  key: ValueKey(host.id),
                  initialValue: host.id,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l.fmPlacesOn),
                  items: [
                    for (final h in hosts)
                      DropdownMenuItem(
                        value: h.id,
                        child: Text(h.displayName, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (id) => setState(() => _picked = id),
                ),
                const SizedBox(height: 12),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 0,
                children: [
                  place(LucideIcons.house, l.fmHomeFolder, null),
                  place(LucideIcons.hardDrive, '/', '/'),
                  for (final p in places) place(placeIcon(p), p, p),
                ],
              ),
              if (places.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(l.fmPlacesHint, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FavoriteFolders extends ConsumerWidget {
  const _FavoriteFolders({required this.hosts});
  final List<SshHost> hosts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final folders = [
      for (final h in hosts)
        for (final path in ref.watch(fileFavoritesProvider(h.id))) (h, path),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l.fmFavorites),
        ListCard(
          children: [
            if (folders.isEmpty) EmptyHint(icon: LucideIcons.star, text: l.fmFavoritesEmpty),
            for (final (host, path) in folders)
              _PathRow(
                icon: LucideIcons.folder,
                title: shown(RemotePath.name(path)),
                subtitle: '${host.displayName} · ${shown(path)}',
                onTap: () => context.go(Routes.filesOf(host.id, path: path)),
                trailing: IconButton(
                  tooltip: l.removeFavorite,
                  icon: Icon(Icons.star_rounded, color: context.colors.warning),
                  onPressed: () => unawaited(ref.read(fileFavoritesProvider(host.id).notifier).toggle(path)),
                ),
              ),
          ],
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
  static const _first = 5;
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
