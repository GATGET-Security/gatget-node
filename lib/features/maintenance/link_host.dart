import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/maintenance_providers.dart';
import '../../app/ssh_providers.dart';
import '../../data/maintenance/target.dart';
import '../../data/ssh/ssh_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/async_view.dart';
import '../tasks/task_runner.dart';
import '../terminal/ssh_host_page.dart';
import '../terminal/ssh_prompts.dart';

/// Lets the user pick the SSH host that is [target]. The choice is stored
/// only after the machine proved it, so a mix-up cannot send updates to
/// the wrong system.
Future<bool> linkSshHost(BuildContext context, WidgetRef ref, MaintenanceTarget target) async {
  final picked = await showModalBottomSheet<SshHost>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (_) => _HostSheet(target: target),
  );
  if (picked == null || !context.mounted) return false;
  final l = context.l10n;
  final prompter = DialogSshPrompter(() => context.mounted ? context : null);
  final busy = showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(content: LoadingPanel(message: l.mntLinkVerifying)),
  );
  final navigator = Navigator.of(context, rootNavigator: true);
  var open = true;
  unawaited(busy.whenComplete(() => open = false));
  Object? error;
  try {
    // Password prompts appear above the progress dialog.
    await ref.read(maintenanceProvider.notifier).link(target, picked, prompter: prompter);
  } on Object catch (e) {
    error = e;
  }
  if (open && navigator.mounted) navigator.pop();
  if (!context.mounted) return error == null;
  if (error != null) {
    await showErrorDetails(context, error, title: l.mntLinkFailed);
    return false;
  }
  context.showSnack(l.mntLinked(picked.displayName, target.name));
  return true;
}

class _HostSheet extends ConsumerWidget {
  const _HostSheet({required this.target});
  final MaintenanceTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final hosts = ref.watch(sshHostsProvider);
    final demo = ref.watch(demoModeProvider);
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(l.mntLinkTitle(target.name), style: context.text.titleLarge),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                target.kind == SystemKind.node ? l.mntLinkNodeHint : l.mntLinkVmHint,
                style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted),
              ),
            ),
            for (final h in hosts)
              ListTile(
                leading: const Icon(LucideIcons.keyRound),
                title: Text(h.displayName),
                subtitle: Text(h.address),
                onTap: () => Navigator.of(context).pop(h),
              ),
            if (!demo)
              ListTile(
                leading: const Icon(LucideIcons.plus),
                title: Text(l.sshAddHost),
                subtitle: Text(l.sshAddHostHint),
                onTap: () => openSshHostPage(context),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
