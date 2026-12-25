import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/container_files.dart';
import '../../app/file_links.dart';
import '../../app/router.dart';
import '../../app/ssh_providers.dart';
import '../../core/files/files.dart';
import '../../data/maintenance/target.dart';
import '../../data/ssh/ssh_host.dart';
import '../../ui/context_ext.dart';
import 'container_access.dart';
import 'file_access.dart';
import 'space_page.dart';

/// The SSH host for the files of [target], checked, or chosen by the user.
Future<SshHost?> fileHostOf(BuildContext context, WidgetRef ref, MaintenanceTarget target) async {
  final host = target.kind == SystemKind.ssh
      ? ref.read(sshHostsProvider.notifier).byId(target.sshHostId!)
      : ref.read(fileHostProvider(target.key));
  if (isContainer(target) &&
      (host == null ? ref.read(nodeHostProvider(target.node!)) != null : host.container != null)) {
    return openContainer(context, ref, target);
  }
  if (ref.read(demoModeProvider)) {
    if (host == null) context.showSnack(context.l10n.fmAccessDemo);
    return host;
  }
  if (target.kind == SystemKind.ssh) return host;
  return host == null ? chooseFileHost(context, ref, target) : confirmFileHost(context, ref, target, host);
}

/// Shows [path] of [target] above the page the user is on.
Future<void> openSystemFiles(BuildContext context, WidgetRef ref, MaintenanceTarget target, String path) async {
  final host = await fileHostOf(context, ref, target);
  if (host != null && context.mounted) unawaited(context.push(Routes.filesAbove(host.id, path: path)));
}

/// Looks for what takes the space in [path] of [target].
Future<void> openSystemSpace(BuildContext context, WidgetRef ref, MaintenanceTarget target, String path) async {
  final host = await fileHostOf(context, ref, target);
  if (host == null || !context.mounted) return;
  final to = await openSpacePage(context, host, path);
  if (to != null && context.mounted) unawaited(context.push(Routes.filesAbove(host.id, path: to)));
}

/// Where Proxmox keeps the files of a storage. `null` if there are none, as
/// with ZFS or LVM, or if only its configuration tells.
String? storageDirectory(String storage, String type) => switch (type) {
  'nfs' || 'cifs' || 'cephfs' when RemotePath.isValidName(storage) => '/mnt/pve/$storage',
  'dir' when storage == 'local' => '/var/lib/vz',
  _ => null,
};

/// The directory all [files] of a Compose project lie in, if there is
/// exactly one. Docker knows them as they were called when it started.
String? composeDirectory(List<String> files) {
  // The script cuts long lists, and half a path leads nowhere.
  if (files.isEmpty || files.join(',').length >= 899) return null;
  if (files.any((f) => !f.startsWith('/') || RemotePath.normalize(f) != f)) return null;
  final directories = {for (final f in files) RemotePath.parent(f)};
  return directories.length == 1 ? directories.single : null;
}

/// Leads from something that failed to the logs of the system.
class LogsButton extends ConsumerWidget {
  const LogsButton({super.key, required this.target});
  final MaintenanceTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) => OutlinedButton.icon(
    onPressed: () => unawaited(openSystemFiles(context, ref, target, '/var/log')),
    icon: const Icon(LucideIcons.scrollText, size: 18),
    label: Text(context.l10n.fmLogs),
  );
}
