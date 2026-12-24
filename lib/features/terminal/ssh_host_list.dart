import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/ssh_providers.dart';
import '../../data/ssh/ssh_host.dart';
import '../../ui/context_ext.dart';
import 'ssh_host_page.dart';

/// The files of [host] above the tabs, so that going back leads here. Also
/// from the sheet for a new session, which closes then.
void openFilesAbove(BuildContext context, SshHost host) {
  final router = GoRouter.of(context);
  if (ModalRoute.of(context) is PopupRoute) Navigator.of(context).pop();
  unawaited(router.push(Routes.filesAbove(host.id)));
}

/// The saved SSH hosts plus "add": one list for the terminal and the files,
/// which use the same connections and credentials. Each leads to the other.
class SshHostList extends ConsumerWidget {
  const SshHostList.terminal({super.key, required this.onOpen}) : _files = false, details = const {};
  const SshHostList.files({super.key, required this.onOpen, this.details = const {}}) : _files = true;

  final void Function(SshHost host) onOpen;

  /// More about a host, by its id.
  final Map<String, String> details;
  final bool _files;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final hosts = ref.watch(sshHostsProvider);
    final demo = ref.watch(demoModeProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final h in hosts) ...[
          ListTile(
            leading: Icon(
              h.demo
                  ? LucideIcons.flaskConical
                  : _files
                  ? LucideIcons.folderOpen
                  : LucideIcons.keyRound,
            ),
            title: Text(h.displayName),
            subtitle: Text(
              [h.address, ?details[h.id], if (h.hostKeyFingerprint == null) l.sshHostKeyUnknown].join(' · '),
            ),
            contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 4),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_files)
                  IconButton(
                    tooltip: l.fmTerminalOf(h.displayName),
                    icon: const Icon(LucideIcons.squareTerminal, size: 20),
                    onPressed: () => context.go(Routes.sshTerminal(h.id)),
                  )
                else
                  IconButton(
                    tooltip: l.fmFilesOf(h.displayName),
                    icon: const Icon(LucideIcons.folderOpen, size: 20),
                    onPressed: () => openFilesAbove(context, h),
                  ),
                if (!h.demo)
                  IconButton(
                    tooltip: l.edit,
                    icon: const Icon(LucideIcons.pencil, size: 18),
                    onPressed: () => openSshHostPage(context, host: h),
                  ),
              ],
            ),
            onTap: () => onOpen(h),
          ),
          const Divider(indent: 16, endIndent: 16),
        ],
        if (demo)
          ListTile(
            leading: const Icon(LucideIcons.flaskConical),
            title: Text(l.sshDemoOnlyTitle),
            subtitle: Text(l.sshDemoOnlyHint),
          )
        else
          ListTile(
            leading: const Icon(LucideIcons.plus),
            title: Text(l.sshAddHost),
            subtitle: Text(l.sshAddHostHint),
            onTap: () => openSshHostPage(context),
          ),
      ],
    );
  }
}
