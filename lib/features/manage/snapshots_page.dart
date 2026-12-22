import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/validation.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/status.dart';
import '../instances/instance_sections.dart';
import '../provisioning/form_widgets.dart';
import '../tasks/task_runner.dart';
import 'confirm_sheet.dart';
import 'manage_providers.dart';

class SnapshotsPage extends StatelessWidget {
  const SnapshotsPage({super.key, required this.vmid});
  final int vmid;

  @override
  Widget build(BuildContext context) => GuestSubPage(
    vmid: vmid,
    title: context.l10n.snapshots,
    builder: (context, ref, guest) {
      final l = context.l10n;
      final snapshots = ref.watch(snapshotsProvider(guest.ref));
      final parent = ref.watch(currentSnapshotParentProvider(guest.ref)).value;
      final path = '/vms/${guest.vmid}';
      final canCreate = hasPrivileges(ref, path, [Privilege.vmSnapshot]);
      final busy = ref.watch(pendingActionsProvider)[guest.vmid] != null;
      return AsyncView(
        value: snapshots,
        onRetry: () => ref.invalidate(snapshotsProvider(guest.ref)),
        builder: (context, list, banner) => PageList(
          onRefresh: () => refreshProvider(ref, snapshotsProvider(guest.ref).future),
          children: [
            ?banner,
            FilledButton.icon(
              onPressed: guest.template || !canCreate || busy
                  ? null
                  : () => unawaited(takeSnapshot(context, ref, guest)),
              icon: const Icon(LucideIcons.camera, size: 20),
              label: Text(l.takeSnapshot),
            ),
            if (!canCreate) const NoPermissionHint(privilege: Privilege.vmSnapshot),
            const SizedBox(height: 14),
            if (list.isEmpty)
              Card(
                child: EmptyHint(icon: LucideIcons.camera, text: l.noSnapshots),
              )
            else
              ListCard(
                children: [
                  for (final s in list)
                    NavRow(
                      icon: s.includesRam ? LucideIcons.memoryStick : LucideIcons.camera,
                      title: s.name,
                      subtitle: [
                        if (s.time != null) context.when(s.time!),
                        if (s.includesRam) l.withRam,
                        if (s.description != null && s.description!.isNotEmpty) s.description!,
                      ].join(' · '),
                      trailing: s.name == parent ? Pill(label: l.snapshotBase, tone: PillTone.info) : null,
                      onTap: busy ? null : () => unawaited(_snapshotActions(context, ref, guest, s)),
                    ),
                ],
              ),
            const SizedBox(height: 12),
            FormNotice(text: guest.type == GuestType.lxc ? l.lxcSnapshotHint : l.vmSnapshotHint),
          ],
        ),
      );
    },
  );
}

/// Asks for a name and takes a snapshot; `true` once Proxmox finished it.
Future<bool> takeSnapshot(BuildContext context, WidgetRef ref, Guest guest) async {
  final serverId = activeServerId(ref);
  final result = await showAppSheet<({String name, String description, bool ram})>(
    context: context,
    builder: (_) => _CreateSnapshotSheet(guest: guest),
  );
  if (result == null || !context.mounted) return false;
  final l = context.l10n;
  return runTask(
    context,
    ref,
    title: l.snapshotCreateTitle(result.name, guest.name),
    node: guest.node,
    vmid: guest.vmid,
    serverId: serverId,
    start: (repo) =>
        repo.createSnapshot(guest.ref, result.name, description: result.description, includeRam: result.ram),
    successMessage: l.snapshotCreated(result.name),
    onFinished: (c) => invalidateGuest(c, guest),
  );
}

Future<void> _snapshotActions(BuildContext context, WidgetRef ref, Guest guest, GuestSnapshot s) async {
  final l = context.l10n;
  final path = '/vms/${guest.vmid}';
  final serverId = activeServerId(ref);
  final perms = ref.read(permissionsProvider(path)).value ?? PermissionSet.unknown;
  final canRollback = perms.has(Privilege.vmSnapshotRollback);
  final canDelete = perms.has(Privilege.vmSnapshot);
  final action = await showAppSheet<String>(
    context: context,
    isScrollControlled: false,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(s.name, style: context.text.titleLarge),
          ),
          ListTile(
            enabled: canRollback,
            leading: const Icon(LucideIcons.history),
            title: Text(l.rollback),
            subtitle: Text(canRollback ? l.rollbackHint : l.missingPrivilege(Privilege.vmSnapshotRollback)),
            onTap: () => Navigator.of(context).pop('rollback'),
          ),
          ListTile(
            enabled: canDelete,
            leading: Icon(LucideIcons.trash2, color: context.colors.danger),
            title: Text(l.deleteSnapshot, style: TextStyle(color: context.colors.danger)),
            subtitle: Text(canDelete ? l.deleteSnapshotHint : l.missingPrivilege(Privilege.vmSnapshot)),
            onTap: () => Navigator.of(context).pop('delete'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (action == null || !context.mounted) return;
  if (action == 'rollback') {
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.history,
      title: l.rollbackTitle(guest.name, s.name),
      body: l.rollbackBody,
      confirmLabel: l.rollback,
      destructive: true,
      target: actionTarget(context, ref, guest.node),
      access: perms.access(Privilege.vmSnapshotRollback),
    );
    if (!ok || !context.mounted) return;
    await runTask(
      context,
      ref,
      title: l.rollbackTitle(guest.name, s.name),
      node: guest.node,
      vmid: guest.vmid,
      serverId: serverId,
      actionKey: 'snapshot|${guest.node}|${guest.vmid}',
      start: (repo) => repo.rollbackSnapshot(guest.ref, s.name),
      successMessage: l.rollbackDone(s.name),
      onFinished: (c) => invalidateGuest(c, guest),
    );
  } else {
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.trash2,
      title: l.deleteSnapshotTitle(s.name),
      body: l.deleteSnapshotBody,
      confirmLabel: l.deleteSnapshot,
      destructive: true,
      target: actionTarget(context, ref, guest.node, guest: guest),
      access: perms.access(Privilege.vmSnapshot),
    );
    if (!ok || !context.mounted) return;
    await runTask(
      context,
      ref,
      title: l.deleteSnapshotTitle(s.name),
      node: guest.node,
      vmid: guest.vmid,
      serverId: serverId,
      actionKey: 'snapshot|${guest.node}|${guest.vmid}',
      start: (repo) => repo.deleteSnapshot(guest.ref, s.name),
      successMessage: l.snapshotDeleted(s.name),
      onFinished: (c) => invalidateGuest(c, guest),
    );
  }
}

class _CreateSnapshotSheet extends StatefulWidget {
  const _CreateSnapshotSheet({required this.guest});
  final Guest guest;

  @override
  State<_CreateSnapshotSheet> createState() => _CreateSnapshotSheetState();
}

class _CreateSnapshotSheetState extends State<_CreateSnapshotSheet> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  bool _ram = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    _name.text = 'snap-${now.year}${two(now.month)}${two(now.day)}-${two(now.hour)}${two(now.minute)}';
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final g = widget.guest;
    final ramPossible = g.type == GuestType.qemu && g.isRunning;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.takeSnapshotOf(g.name), style: context.text.titleLarge),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _name,
                  autocorrect: false,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: validatorFor(context, validateSnapshotName),
                  decoration: InputDecoration(labelText: l.name),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  minLines: 1,
                  decoration: InputDecoration(labelText: l.descriptionOptional),
                ),
                if (ramPossible)
                  SwitchRow(
                    title: l.includeRam,
                    subtitle: l.includeRamHint,
                    value: _ram,
                    onChanged: (v) => setState(() => _ram = v),
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    if (!_form.currentState!.validate()) return;
                    Navigator.of(
                      context,
                    ).pop((name: _name.text.trim(), description: _description.text.trim(), ram: ramPossible && _ram));
                  },
                  icon: const Icon(LucideIcons.camera, size: 19),
                  label: Text(l.takeSnapshot),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
