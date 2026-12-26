import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/ssh_providers.dart';
import '../../data/ssh/ssh_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/host_badge.dart';
import '../files/add_connection.dart';
import 'ssh_delete.dart';
import 'ssh_diagnosis_page.dart';
import 'ssh_host_page.dart';

/// The files of [host] above the tabs, so that going back leads here. Also
/// from the sheet for a new session, which closes then.
void openFilesAbove(BuildContext context, SshHost host, {String? path}) {
  final router = GoRouter.of(context);
  if (ModalRoute.of(context) is PopupRoute) Navigator.of(context).pop();
  unawaited(router.push(Routes.filesAbove(host.id, path: path)));
}

/// The saved SSH hosts plus "add", for the terminal. The files use the same
/// connections and credentials, and each leads to the other.
class SshHostList extends ConsumerWidget {
  const SshHostList({super.key, required this.onOpen});

  final void Function(SshHost host) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final hosts = ref.watch(sshHostsProvider);
    final demo = ref.watch(demoModeProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final h in hosts) ...[
          NavRow(
            leading: h.demo ? const Icon(LucideIcons.flaskConical, size: 22) : HostBadge(h, size: 24),
            title: h.displayName,
            subtitle: [h.address, if (h.hostKeyFingerprint == null) l.sshHostKeyUnknown].join(' · '),
            showChevron: false,
            end: 2,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l.fmFilesOf(h.displayName),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(LucideIcons.folderOpen, size: 20),
                  onPressed: () => openFilesAbove(context, h),
                ),
                if (!h.demo)
                  // The same entries as in the files, in the same order.
                  PopupMenuButton<void Function()>(
                    tooltip: l.more,
                    style: IconButton.styleFrom(visualDensity: VisualDensity.compact),
                    icon: Icon(Icons.more_vert_rounded, color: context.colors.textMuted),
                    onSelected: (action) => action(),
                    itemBuilder: (_) => [
                      for (final (icon, label, danger, action) in [
                        (LucideIcons.stethoscope, l.dgTitle, false, () => unawaited(openSshDiagnosis(context, h))),
                        (LucideIcons.pencil, l.sshEditHost, false, () => unawaited(openSshHostPage(context, host: h))),
                        (LucideIcons.trash2, l.sshDelete, true, () => unawaited(deleteSshHost(context, ref, h))),
                      ])
                        PopupMenuItem(
                          value: action,
                          child: Row(
                            children: [
                              Icon(icon, size: 20, color: danger ? context.colors.danger : null),
                              const SizedBox(width: 14),
                              Expanded(child: Text(label)),
                            ],
                          ),
                        ),
                    ],
                  ),
              ],
            ),
            onTap: () => onOpen(h),
          ),
          const Divider(indent: 14, endIndent: 14),
        ],
        if (demo)
          NavRow(icon: LucideIcons.flaskConical, title: l.sshDemoOnlyTitle, subtitle: l.sshDemoOnlyHint)
        else
          NavRow(
            icon: LucideIcons.plus,
            title: l.sshAddHost,
            subtitle: l.sshAddHostHint,
            showChevron: false,
            onTap: () async {
              final host = await addConnection(context, ref, shell: true);
              if (host is SshHost) onOpen(host);
            },
          ),
      ],
    );
  }
}
