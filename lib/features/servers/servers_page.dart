import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../data/servers/server_profile.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/cards.dart';

class ServersPage extends ConsumerWidget {
  const ServersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final state = ref.watch(serversProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.manageServers)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => context.push(Routes.addServer),
        icon: const Icon(LucideIcons.plus),
        label: Text(l.addServer),
      ),
      body: PageList(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          ListCard(
            children: [
              for (final p in state.profiles)
                NavRow(
                  leading: Icon(
                    p.id == state.activeId ? LucideIcons.circleCheck : LucideIcons.server,
                    color: p.id == state.activeId ? context.colors.success : null,
                  ),
                  title: p.displayName,
                  subtitle: p.isDemo ? l.demoServerSubtitle : '${p.endpoint.display} · ${p.userLabel}',
                  showChevron: false,
                  trailing: _ServerMenu(profile: p),
                  onTap: () async {
                    await ref.read(serversProvider.notifier).setActive(p.id);
                    if (context.mounted) context.go(Routes.dashboard);
                  },
                ),
            ],
          ),
          if (!state.hasDemo)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: OutlinedButton.icon(
                onPressed: () => ref.read(serversProvider.notifier).addDemo(),
                icon: const Icon(LucideIcons.flaskConical),
                label: Text(l.addDemoServer),
              ),
            ),
        ],
      ),
    );
  }
}

class _ServerMenu extends ConsumerWidget {
  const _ServerMenu({required this.profile});

  final ServerProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return PopupMenuButton<String>(
      tooltip: l.more,
      icon: const Icon(Icons.more_vert_rounded),
      onSelected: (v) async {
        switch (v) {
          case 'edit':
            unawaited(context.push(Routes.editServer(profile.id)));
          case 'delete':
            final ok = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(l.deleteServerTitle(profile.displayName)),
                content: Text(l.deleteServerBody),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: context.colors.danger),
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(l.delete),
                  ),
                ],
              ),
            );
            if (ok ?? false) await ref.read(serversProvider.notifier).remove(profile.id);
        }
      },
      itemBuilder: (_) => [
        if (!profile.isDemo) PopupMenuItem(value: 'edit', child: Text(l.edit)),
        PopupMenuItem(value: 'delete', child: Text(l.delete)),
      ],
    );
  }
}
