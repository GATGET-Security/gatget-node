import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/container_files.dart';
import '../../app/data_providers.dart';
import '../../app/file_home.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../data/maintenance/target.dart';
import '../../data/ssh/ssh_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/app_sheet.dart';
import '../manage/confirm_sheet.dart';
import '../tasks/task_runner.dart';
import 'file_access.dart';

/// Whether a container can be opened through its node, or what is missing.
/// Never for the systems of another server than the active one.
bool isContainer(MaintenanceTarget target) => target.kind == SystemKind.lxc;

/// The files of [target] through its node (ADR 0036): what is missing is
/// explained and set up, a container that is switched off is not even tried.
/// Returns the place to open. Nothing connects here; the node looks at the
/// container again before the first file is shown.
Future<SshHost?> openContainer(BuildContext context, WidgetRef ref, MaintenanceTarget target) async {
  final serverId = activeServerId(ref);
  if (serverId == null || !isContainer(target)) return null;
  final l = context.l10n;
  final node = target.node!;

  if (!ref.read(containerFilesProvider(serverId)).enabled) {
    if (!await showContainerAccess(context, serverId) || !context.mounted || !sameServer(context, ref, serverId)) {
      return null;
    }
  }
  if (ref.read(nodeHostProvider(node)) == null) {
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.keyRound,
      title: l.ctNoNodeTitle(node),
      body: l.ctNoNodeBody(node, target.name),
      confirmLabel: l.fmSetUp,
    );
    if (!ok || !context.mounted || !sameServer(context, ref, serverId)) return null;
    if (await chooseFileHost(context, ref, MaintenanceTarget.node(node)) == null ||
        !context.mounted ||
        !sameServer(context, ref, serverId)) {
      return null;
    }
  }

  final now = await _running(ref, serverId, target);
  if (!context.mounted || !sameServer(context, ref, serverId)) return null;
  if (now == false) {
    final go = await showConfirmSheet(
      context,
      icon: LucideIcons.powerOff,
      title: l.ctStoppedTitle(target.name),
      body: l.ctStoppedBody,
      target: _where(context, target),
      confirmLabel: l.ctToContainer,
    );
    if (go && context.mounted) unawaited(context.push(Routes.instance(target.vmid!)));
    return null;
  }

  final known = ref.read(containerFilesProvider(serverId)).known[target.key];
  Set<String> marks;
  try {
    final config = await ref.read(repositoryProvider).editableConfig(target.guestRef!).timeout(_patience);
    marks = containerMarks(config);
  } on Object catch (e) {
    if (!context.mounted || !sameServer(context, ref, serverId)) return null;
    // Without the server the node still compares with what is known.
    if (known == null) {
      await showErrorDetails(context, e, title: l.ctNoConfig);
      return null;
    }
    marks = known.marks;
  }
  if (!context.mounted || !sameServer(context, ref, serverId)) return null;
  if (marks.isEmpty) {
    context.showSnack(l.ctNoMarks, error: true);
    return null;
  }
  final same = known != null && known.marks.any(marks.contains);
  if (!same && marks.every((m) => m.startsWith('rootfs='))) {
    final ok = await showConfirmSheet(
      context,
      icon: LucideIcons.shieldQuestionMark,
      title: l.ctWeakTitle(target.name),
      body: l.ctWeakBody,
      target: _where(context, target),
      confirmLabel: l.fmAccessUnprovenDo,
    );
    if (!ok || !context.mounted || !sameServer(context, ref, serverId)) return null;
  }
  final used = await ref.read(containerFilesProvider(serverId).notifier).use(target, marks);
  if (!context.mounted || !sameServer(context, ref, serverId)) return null;
  if (used.replaced) context.showSnack(l.ctReplaced(target.vmid!));
  return ref.read(containerHostsProvider).byId(used.id);
}

const _patience = Duration(seconds: 8);

String _where(BuildContext context, MaintenanceTarget t) => context.l10n.ctWhere(t.vmid!, t.node!);

/// What the server says now, if the last look said that it is off.
Future<bool?> _running(WidgetRef ref, String serverId, MaintenanceTarget target) async {
  bool? seen() => ref.read(knownSystemsProvider(serverId)).where((s) => s.key == target.key).firstOrNull?.running;
  if (seen() != false) return seen();
  try {
    await ref.refresh(overviewProvider.future).timeout(_patience);
  } on Object {
    // What was seen last has to do.
  }
  return ref.context.mounted ? seen() : null;
}

/// Explains what file access to containers through their node means, and
/// switches it on or off for one server. Returns whether it is on.
Future<bool> showContainerAccess(BuildContext context, String serverId) async {
  final on = await showAppSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (_) => _ContainerAccessSheet(serverId: serverId),
  );
  return on ?? false;
}

class _ContainerAccessSheet extends ConsumerStatefulWidget {
  const _ContainerAccessSheet({required this.serverId});
  final String serverId;

  @override
  ConsumerState<_ContainerAccessSheet> createState() => _ContainerAccessSheetState();
}

class _ContainerAccessSheetState extends ConsumerState<_ContainerAccessSheet> {
  bool _understood = false;

  Future<void> _set({required bool enabled}) async {
    await ref.read(containerFilesProvider(widget.serverId).notifier).setEnabled(enabled: enabled);
    if (mounted) Navigator.of(context).pop(enabled);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final on = ref.watch(containerFilesProvider(widget.serverId).select((s) => s.enabled));
    final server = ref.watch(serversProvider).profiles.where((p) => p.id == widget.serverId).firstOrNull;
    Widget point(IconData icon, String text, {bool danger = false}) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: danger ? c.danger : c.textMuted),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: context.text.bodyMedium)),
        ],
      ),
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.ctAccessTitle, style: context.text.titleLarge),
            if (server != null) ...[
              const SizedBox(height: 4),
              Text(server.name, style: context.text.labelLarge?.copyWith(color: c.textMuted)),
            ],
            const SizedBox(height: 8),
            Text(l.ctAccessBody, style: context.text.bodyMedium),
            point(LucideIcons.shieldCheck, l.ctAccessSafe),
            const SizedBox(height: 16),
            Text(l.ctRiskTitle, style: context.text.titleSmall),
            point(LucideIcons.userCog, l.ctRiskRoot, danger: true),
            point(LucideIcons.fileX, l.ctRiskLoss, danger: true),
            point(LucideIcons.serverOff, l.ctRiskOutage, danger: true),
            point(LucideIcons.archiveRestore, l.ctRiskBackup),
            const SizedBox(height: 12),
            if (on) ...[
              Text(l.ctOffHint, style: context.text.bodySmall?.copyWith(color: c.textMuted)),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => unawaited(_set(enabled: false)),
                icon: const Icon(LucideIcons.powerOff, size: 18),
                label: Text(l.ctTurnOff),
              ),
            ] else ...[
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _understood,
                title: Text(l.ctUnderstood),
                onChanged: (v) => setState(() => _understood = v ?? false),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _understood ? () => unawaited(_set(enabled: true)) : null,
                child: Text(l.ctTurnOn),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
