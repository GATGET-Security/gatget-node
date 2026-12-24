import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_home.dart';
import '../../data/maintenance/target.dart';
import '../../data/ssh/ssh_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/app_sheet.dart';
import '../tasks/task_runner.dart';
import '../terminal/ssh_host_page.dart';
import 'file_access.dart';
import 'system_labels.dart';

/// Sets up an SSH connection, for the terminal and the files alike: first
/// what it leads to, so that everything Proxmox knows is filled in. Returns
/// the host that is ready to use.
Future<SshHost?> addConnection(BuildContext context, WidgetRef ref) async {
  final picked = await showAppSheet<_Pick>(
    context: context,
    showDragHandle: true,
    builder: (_) => const ConnectionKindSheet(),
  );
  if (picked == null || !context.mounted) return null;
  if (picked.target case final target?) return chooseFileHost(context, ref, target);
  return openSshHostPage(context);
}

/// A system of the server, or something else.
final class _Pick {
  const _Pick(this.target);
  final MaintenanceTarget? target;
}

/// What a new connection leads to.
class ConnectionKindSheet extends ConsumerStatefulWidget {
  const ConnectionKindSheet({super.key});

  @override
  ConsumerState<ConnectionKindSheet> createState() => _ConnectionKindSheetState();
}

class _ConnectionKindSheetState extends ConsumerState<ConnectionKindSheet> {
  SystemKind? _kind;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final serverId = activeServerId(ref);
    final systems = serverId == null ? const <KnownSystem>[] : ref.watch(knownSystemsProvider(serverId));
    List<KnownSystem> of(SystemKind kind) => [
      for (final s in systems)
        if (s.target.kind == kind) s,
    ];
    String label(SystemKind kind) => switch (kind) {
      SystemKind.node => l.sshKindNode,
      SystemKind.qemu => l.sshKindVm,
      SystemKind.lxc => l.sshKindLxc,
      SystemKind.ssh => l.sshKindOther,
    };
    const padding = EdgeInsets.symmetric(horizontal: 24);
    final kind = _kind;
    return PopScope(
      canPop: kind == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _kind = null);
      },
      child: SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(kind == null ? l.sshWhat : label(kind), style: context.text.titleLarge),
            ),
            if (kind == null) ...[
              for (final (k, icon) in const [
                (SystemKind.node, LucideIcons.server),
                (SystemKind.qemu, LucideIcons.monitor),
                (SystemKind.lxc, LucideIcons.box),
              ])
                ListTile(
                  contentPadding: padding,
                  enabled: of(k).isNotEmpty,
                  leading: Icon(icon),
                  title: Text(label(k)),
                  subtitle: Text(of(k).isEmpty ? l.sshKindNone : l.sshKindKnownHint(of(k).length)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  // One of a kind needs no list.
                  onTap: () => of(k).length == 1
                      ? Navigator.of(context).pop(_Pick(of(k).single.target))
                      : setState(() => _kind = k),
                ),
              ListTile(
                contentPadding: padding,
                leading: const Icon(LucideIcons.globe),
                title: Text(l.sshKindOther),
                subtitle: Text(l.sshKindOtherHint),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).pop(const _Pick(null)),
              ),
            ] else
              for (final s in of(kind))
                ListTile(
                  contentPadding: padding,
                  leading: Icon(systemIcon(s)),
                  title: Text(s.target.name),
                  subtitle: Text(systemCode(context, s)),
                  onTap: () => Navigator.of(context).pop(_Pick(s.target)),
                ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
