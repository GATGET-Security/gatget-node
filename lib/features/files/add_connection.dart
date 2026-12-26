import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_home.dart';
import '../../data/files/file_host.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/app_sheet.dart';
import '../tasks/task_runner.dart';
import '../terminal/ssh_host_page.dart';
import 'file_access.dart';
import 'share_page.dart';
import 'system_labels.dart';

/// Sets up a connection: first what it leads to, so that everything Proxmox
/// knows is filled in. Returns the host that is ready to use.
///
/// With [shell] only what has a terminal is offered.
Future<FileHost?> addConnection(BuildContext context, WidgetRef ref, {bool shell = false}) async {
  final picked = await showAppSheet<_Pick>(
    context: context,
    showDragHandle: true,
    builder: (_) => ConnectionKindSheet(shell: shell),
  );
  if (picked == null || !context.mounted) return null;
  if (picked.target case final target?) return chooseFileHost(context, ref, target);
  return switch (picked.kind!) {
    FileHostKind.device => addDeviceFolder(context, ref),
    final kind when kind.isShare => openSharePage(context, kind: kind),
    _ => openSshHostPage(context),
  };
}

/// A system of the server, or something else.
final class _Pick {
  const _Pick.system(MaintenanceTarget this.target) : kind = null;
  const _Pick.own(FileHostKind this.kind) : target = null;
  final MaintenanceTarget? target;
  final FileHostKind? kind;
}

/// What a new connection leads to.
class ConnectionKindSheet extends ConsumerStatefulWidget {
  const ConnectionKindSheet({super.key, this.shell = false});
  final bool shell;

  @override
  ConsumerState<ConnectionKindSheet> createState() => _ConnectionKindSheetState();
}

class _ConnectionKindSheetState extends ConsumerState<ConnectionKindSheet> {
  bool _systems = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final serverId = activeServerId(ref);
    final systems = serverId == null ? const <KnownSystem>[] : ref.watch(knownSystemsProvider(serverId));
    const padding = EdgeInsets.symmetric(horizontal: 24);
    Widget choice(IconData icon, String title, String hint, VoidCallback onTap) => ListTile(
      contentPadding: padding,
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(hint),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
    void own(FileHostKind kind) => Navigator.of(context).pop(_Pick.own(kind));
    return PopScope(
      canPop: !_systems,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _systems = false);
      },
      child: SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(_systems ? l.shKindProxmox : l.shWhat, style: context.text.titleLarge),
            ),
            if (_systems)
              for (final s in systems)
                ListTile(
                  contentPadding: padding,
                  leading: Icon(systemIcon(s)),
                  title: Text(s.target.name),
                  subtitle: Text(systemCode(context, s)),
                  onTap: () => Navigator.of(context).pop(_Pick.system(s.target)),
                )
            else ...[
              if (systems.isNotEmpty)
                choice(LucideIcons.server, l.shKindProxmox, l.shKindProxmoxHint, () => setState(() => _systems = true)),
              choice(LucideIcons.squareTerminal, l.shKindSsh, l.shKindSshHint, () => own(FileHostKind.ssh)),
              if (!widget.shell) ...[
                choice(LucideIcons.hardDrive, l.shKindSmb, l.shKindSmbHint, () => own(FileHostKind.smb)),
                choice(LucideIcons.cloud, l.shKindDav, l.shKindDavHint, () => own(FileHostKind.webdav)),
                choice(LucideIcons.smartphone, l.shKindDevice, l.shKindDeviceHint, () => own(FileHostKind.device)),
              ],
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
