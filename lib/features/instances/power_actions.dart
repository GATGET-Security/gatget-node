import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/async_view.dart';

IconData powerActionIcon(PowerAction a) => switch (a) {
  PowerAction.start => LucideIcons.play,
  PowerAction.shutdown => LucideIcons.power,
  PowerAction.reboot => LucideIcons.rotateCw,
  PowerAction.stop => LucideIcons.octagonX,
  PowerAction.suspend => LucideIcons.pause,
  PowerAction.resume => LucideIcons.play,
};

/// Asks for confirmation (for disruptive actions) and runs the action as a
/// tracked task with feedback.
Future<void> confirmAndRunPowerAction(BuildContext context, WidgetRef ref, Guest guest, PowerAction action) async {
  if (action.isDisruptive) {
    final ok = await _confirm(context, guest, action);
    if (!ok || !context.mounted) return;
  }
  final container = ProviderScope.containerOf(context, listen: false);
  final l = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final failText = l.actionFailed(context.powerActionLabel(action));
  final okText = l.actionDone(context.powerActionLabel(action), guest.name);
  try {
    final status = await runPowerAction(container, guest, action);
    final ok = status.outcome == TaskOutcome.ok || status.outcome == TaskOutcome.warning;
    messenger?.showSnackBar(SnackBar(content: Text(ok ? okText : '$failText: ${status.exitStatus ?? ''}')));
  } on Object catch (e) {
    final detail = context.mounted ? describeError(context, e).hint : e.toString();
    messenger?.showSnackBar(SnackBar(content: Text('$failText: $detail')));
  }
}

Future<bool> _confirm(BuildContext context, Guest guest, PowerAction action) async {
  final l = context.l10n;
  final c = context.colors;
  final label = context.powerActionLabel(action);
  final body = switch (action) {
    PowerAction.shutdown => l.confirmShutdownBody,
    PowerAction.reboot => l.confirmRebootBody,
    PowerAction.stop => l.confirmStopBody,
    PowerAction.suspend => l.confirmSuspendBody,
    _ => '',
  };
  final result = await showModalBottomSheet<bool>(
    context: context,
    useSafeArea: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(powerActionIcon(action), color: action.isForceful ? c.danger : c.warning),
                const SizedBox(width: 12),
                Expanded(child: Text(l.confirmActionTitle(label, guest.name), style: context.text.titleLarge)),
              ],
            ),
            const SizedBox(height: 12),
            Text(body, style: context.text.bodyMedium),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: action.isForceful ? c.danger : null),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(label),
            ),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.cancel)),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}

/// Bottom sheet with every action available for [guest].
Future<void> showGuestActions(BuildContext context, WidgetRef ref, Guest guest) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (_) => _GuestActionsSheet(guest: guest),
);

class _GuestActionsSheet extends ConsumerWidget {
  const _GuestActionsSheet({required this.guest});
  final Guest guest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final isFav = ref.watch(favoritesProvider).contains(guest.vmid);
    final busy = ref.watch(pendingActionsProvider).containsKey(guest.vmid);
    final repo = ref.watch(repositoryProvider);
    final webUi = repo.webUiUri(guest: guest.ref);
    final actions = PowerAction.values.where((a) => a.appliesTo(guest.type, guest.state));
    void close() => Navigator.of(context).pop();

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('${guest.name} · ${context.guestCode(guest)}', style: context.text.titleLarge),
            ),
            if (supportsTextConsole(guest))
              ListTile(
                leading: const Icon(LucideIcons.squareTerminal),
                title: Text(l.console),
                onTap: () {
                  close();
                  context.go('${Routes.terminal}?target=guest:${guest.vmid}');
                },
              ),
            if (!guest.template)
              for (final a in actions)
                ListTile(
                  enabled: !busy,
                  leading: Icon(powerActionIcon(a), color: a.isForceful ? context.colors.danger : null),
                  title: Text(
                    context.powerActionLabel(a),
                    style: a.isForceful ? TextStyle(color: context.colors.danger) : null,
                  ),
                  subtitle: a.isForceful ? Text(l.actionStopHint) : null,
                  onTap: () {
                    close();
                    unawaited(confirmAndRunPowerAction(context, ref, guest, a));
                  },
                ),
            if (!guest.template)
              ListTile(
                enabled: !busy,
                leading: const Icon(LucideIcons.archive),
                title: Text(l.createBackup),
                onTap: () {
                  close();
                  unawaited(showBackupSheet(context, ref, guest));
                },
              ),
            ListTile(
              leading: Icon(isFav ? Icons.star_rounded : LucideIcons.star),
              title: Text(isFav ? l.removeFavorite : l.addFavorite),
              onTap: () {
                unawaited(ref.read(favoritesProvider.notifier).toggle(guest.vmid));
                close();
              },
            ),
            if (webUi != null)
              ListTile(
                leading: const Icon(LucideIcons.externalLink),
                title: Text(l.openInBrowser),
                subtitle: Text(guest.type == GuestType.qemu ? l.openInBrowserVmHint : l.openInBrowserHint),
                onTap: () {
                  close();
                  unawaited(launchUrl(webUi, mode: LaunchMode.externalApplication));
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// Picks a backup storage and starts a backup.
Future<void> showBackupSheet(BuildContext context, WidgetRef ref, Guest guest) async {
  final storage = await showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    builder: (_) => _BackupSheet(guest: guest),
  );
  if (storage == null || !context.mounted) return;
  final container = ProviderScope.containerOf(context, listen: false);
  final l = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger?.showSnackBar(SnackBar(content: Text(l.backupStarted(guest.name))));
  try {
    final status = await runBackup(container, guest, storage);
    final ok = status.outcome == TaskOutcome.ok || status.outcome == TaskOutcome.warning;
    messenger?.showSnackBar(
      SnackBar(content: Text(ok ? l.backupDone(guest.name) : '${l.backupFailed}: ${status.exitStatus ?? ''}')),
    );
  } on Object catch (e) {
    messenger?.showSnackBar(SnackBar(content: Text('${l.backupFailed}: $e')));
  }
}

class _BackupSheet extends ConsumerStatefulWidget {
  const _BackupSheet({required this.guest});
  final Guest guest;

  @override
  ConsumerState<_BackupSheet> createState() => _BackupSheetState();
}

class _BackupSheetState extends ConsumerState<_BackupSheet> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final overview = ref.watch(storageOverviewProvider(widget.guest.node));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: AsyncView(
          value: overview,
          builder: (context, o, _) {
            final targets = o.storages.where((s) => s.holdsBackups && s.active && s.enabled).toList();
            final selected = _selected ?? (targets.isEmpty ? null : targets.first.storage);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.backupTitle(widget.guest.name), style: context.text.titleLarge),
                const SizedBox(height: 8),
                Text(l.backupHint, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
                const SizedBox(height: 12),
                if (targets.isEmpty)
                  Text(l.backupNoStorage)
                else
                  RadioGroup<String>(
                    groupValue: selected,
                    onChanged: (v) => setState(() => _selected = v),
                    child: Column(
                      children: [
                        for (final s in targets)
                          RadioListTile<String>(
                            contentPadding: EdgeInsets.zero,
                            value: s.storage,
                            title: Text(s.storage),
                            subtitle: Text(
                              '${context.storageTypeLabel(s.type)} · ${l.freeOf(context.fmt.bytes(s.available), context.fmt.bytes(s.total))}',
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: selected == null ? null : () => Navigator.of(context).pop(selected),
                  icon: const Icon(LucideIcons.cloudUpload, size: 20),
                  label: Text(l.startBackup),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
