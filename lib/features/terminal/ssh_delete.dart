import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/container_files.dart';
import '../../app/file_links.dart';
import '../../app/file_tabs.dart';
import '../../app/file_transfers.dart';
import '../../app/maintenance_providers.dart';
import '../../app/ssh_providers.dart';
import '../../app/sync_providers.dart';
import '../../data/repository.dart';
import '../../data/ssh/ssh_host.dart';
import '../../ui/context_ext.dart';
import '../manage/confirm_sheet.dart';
import 'terminal_sessions.dart';

/// Removes the saved SSH connection [host] after a question that says what
/// goes with it. Nothing on the server changes. The same everywhere: on the
/// start page of the files, in the terminal and on the page of the host.
/// Returns whether it is gone.
Future<bool> deleteSshHost(BuildContext context, WidgetRef ref, SshHost host) async {
  if (host.demo || host.container != null) return false;
  final l = context.l10n;
  // Containers that are reached through this host lose their way as well.
  final through = [
    for (final h in ref.read(containerHostsProvider))
      if (h.container!.nodeHost.id == host.id) h,
  ];
  final ids = {host.id, for (final h in through) h.id};
  final view = ref.read(maintenanceViewProvider);
  final systems = {
    ...?ref.read(fileSystemsProvider)[host.id]?.values.nonNulls,
    for (final e in view.links.entries)
      if (e.value == host.id) e.key.split('/').skip(1).join('/'),
  };
  final tabs = ref.read(fileTabsProvider).all.where((t) => ids.contains(t.hostId)).length;
  final transfers = ref
      .read(fileTransfersProvider)
      .where((t) => !t.status.isOver && (ids.contains(t.host.id) || ids.contains(t.source?.id)))
      .length;
  final sessions = ref
      .read(terminalSessionsProvider)
      .tabs
      .where((t) => !t.closed && (t.target is SshTarget && (t.target as SshTarget).host.id == host.id))
      .length;
  final pairs = ref.read(syncPairsProvider.notifier).using({...ids});
  final ok = await showConfirmSheet(
    context,
    icon: LucideIcons.trash2,
    title: l.sshDeleteHostTitle(host.displayName),
    body: l.sshDeleteOnly,
    target: host.address,
    bullets: [
      l.sshDeleteSecrets,
      if (systems.isNotEmpty) l.sshDeleteSystems(systems.join(', ')),
      if (through.isNotEmpty) l.sshDeleteContainers(through.map((h) => h.displayName).join(', ')),
      if (tabs > 0) l.sshDeleteTabs(tabs),
      if (transfers > 0) l.sshDeleteTransfers(transfers),
      if (sessions > 0) l.sshDeleteSessions(sessions),
      if (pairs > 0) l.syUsedBy(pairs),
    ],
    confirmLabel: l.sshDelete,
    destructive: true,
  );
  if (!ok || !context.mounted) return false;
  final messenger = ScaffoldMessenger.maybeOf(context);
  // Their tabs would keep trying to sign in.
  final terminal = ref.read(terminalSessionsProvider.notifier);
  for (final t in [...ref.read(terminalSessionsProvider).tabs]) {
    if (t.target case SshTarget(host: final h) when h.id == host.id) terminal.close(t.key);
  }
  await ref.read(sshHostsProvider.notifier).remove(host.id);
  messenger?.showSnackBar(SnackBar(content: Text(l.sshDeleted(host.displayName))));
  return true;
}
