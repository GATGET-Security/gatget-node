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
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/async_view.dart';
import '../maintenance/restart_flow.dart';
import '../manage/clone_delete.dart';
import '../tasks/task_runner.dart';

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
  // Restarts are checked before and followed until they have happened.
  if (action == PowerAction.reboot) return confirmAndRestart(context, ref, MaintenanceTarget.guest(guest));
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
    final ok = status.outcome.succeeded;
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

sealed class _GuestAction {
  const _GuestAction();
}

final class _Simple extends _GuestAction {
  const _Simple(this.id);
  final String id;
}

final class _Power extends _GuestAction {
  const _Power(this.action);
  final PowerAction action;
}

/// Bottom sheet with every action available for [guest].
///
/// The sheet only returns the choice; the action runs with the caller's
/// [context] and [ref], which outlive the sheet. (Running it from the sheet's
/// own context silently dropped actions once the sheet was closed.)
Future<void> showGuestActions(BuildContext context, WidgetRef ref, Guest guest) async {
  final choice = await showModalBottomSheet<_GuestAction>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (_) => _GuestActionsSheet(guest: guest),
  );
  if (choice == null || !context.mounted) return;
  final base = Routes.instance(guest.vmid);
  switch (choice) {
    case _Power(:final action):
      await confirmAndRunPowerAction(context, ref, guest, action);
    case _Simple(id: 'console'):
      context.go('${Routes.terminal}?target=guest:${guest.vmid}');
    case _Simple(id: 'backup'):
      await showBackupSheet(context, ref, guest);
    case _Simple(id: 'config'):
      context.go('$base/config');
    case _Simple(id: 'snapshots'):
      context.go('$base/snapshots');
    case _Simple(id: 'clone'):
      await openClonePage(context, guest);
    case _Simple(id: 'favorite'):
      await ref.read(favoritesProvider.notifier).toggle(guest.vmid);
    case _Simple(id: 'browser'):
      final uri = ref.read(repositoryProvider).webUiUri(guest: guest.ref);
      if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
    case _Simple(id: 'delete'):
      await confirmDeleteGuest(context, ref, guest);
    case _Simple():
      break;
  }
}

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
    void choose(_GuestAction a) => Navigator.of(context).pop(a);
    final danger = context.colors.danger;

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
                onTap: () => choose(const _Simple('console')),
              ),
            if (!guest.template)
              for (final a in actions)
                ListTile(
                  enabled: !busy,
                  leading: Icon(powerActionIcon(a), color: a.isForceful ? danger : null),
                  title: Text(context.powerActionLabel(a), style: a.isForceful ? TextStyle(color: danger) : null),
                  subtitle: a.isForceful ? Text(l.actionStopHint) : null,
                  onTap: () => choose(_Power(a)),
                ),
            if (!guest.template)
              ListTile(
                enabled: !busy,
                leading: const Icon(LucideIcons.archive),
                title: Text(l.createBackup),
                onTap: () => choose(const _Simple('backup')),
              ),
            ListTile(
              leading: const Icon(LucideIcons.slidersHorizontal),
              title: Text(l.editConfiguration),
              onTap: () => choose(const _Simple('config')),
            ),
            if (!guest.template)
              ListTile(
                leading: const Icon(LucideIcons.camera),
                title: Text(l.snapshots),
                onTap: () => choose(const _Simple('snapshots')),
              ),
            ListTile(
              enabled: !busy,
              leading: const Icon(LucideIcons.copy),
              title: Text(l.clone),
              subtitle: Text(guest.template ? l.cloneTemplateHint : l.cloneHint),
              onTap: () => choose(const _Simple('clone')),
            ),
            ListTile(
              leading: Icon(isFav ? Icons.star_rounded : LucideIcons.star),
              title: Text(isFav ? l.removeFavorite : l.addFavorite),
              onTap: () => choose(const _Simple('favorite')),
            ),
            if (webUi != null)
              ListTile(
                leading: const Icon(LucideIcons.externalLink),
                title: Text(l.openInBrowser),
                subtitle: Text(guest.type == GuestType.qemu ? l.openInBrowserVmHint : l.openInBrowserHint),
                onTap: () => choose(const _Simple('browser')),
              ),
            const Divider(indent: 16, endIndent: 16),
            ListTile(
              enabled: !busy,
              leading: Icon(LucideIcons.trash2, color: danger),
              title: Text(l.deleteGuest, style: TextStyle(color: danger)),
              subtitle: Text(guest.state == GuestState.stopped ? l.deleteGuestHint : l.deleteNeedsStopShort),
              onTap: () => choose(const _Simple('delete')),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// Picks a backup storage and runs a backup. Returns `true` only once
/// Proxmox reported it as finished successfully.
Future<bool> showBackupSheet(BuildContext context, WidgetRef ref, Guest guest) async {
  final serverId = activeServerId(ref);
  final storage = await showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    builder: (_) => _BackupSheet(guest: guest),
  );
  if (storage == null || !context.mounted) return false;
  final l = context.l10n;
  return runTask(
    context,
    ref,
    serverId: serverId,
    title: l.backupTitle(guest.name),
    node: guest.node,
    vmid: guest.vmid,
    pendingLabel: 'backup',
    start: (repo) => repo.createBackup(guest.ref, storage: storage),
    successMessage: l.backupDone(guest.name),
    onFinished: (c) => c
      ..invalidate(backupOverviewProvider)
      ..invalidate(guestBackupsProvider(guest.ref))
      ..invalidate(guestTasksProvider(guest.ref))
      ..invalidate(overviewProvider),
  );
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
