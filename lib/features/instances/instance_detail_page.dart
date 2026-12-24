import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/maintenance_summary.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/metrics.dart';
import '../../ui/widgets/status.dart';
import '../docker/docker_page.dart';
import '../files/file_access.dart';
import '../maintenance/maintenance_page.dart';
import '../maintenance/restart_flow.dart';
import '../manage/manage_providers.dart';
import '../session/session_gate.dart';
import '../tasks/task_runner.dart';
import '../vm_console/open_web_ui.dart';
import 'power_actions.dart';

class InstanceDetailPage extends ConsumerWidget {
  const InstanceDetailPage({super.key, required this.vmid});

  final int vmid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connected = ref.watch(sessionProvider) is SessionConnected;
    final guest = connected ? ref.watch(guestProvider(vmid)).value : null;
    final isFav = ref.watch(favoritesProvider).contains(vmid);
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(guest?.name ?? 'ID $vmid'),
        actions: [
          IconButton(
            tooltip: isFav ? l.removeFavorite : l.addFavorite,
            icon: Icon(isFav ? Icons.star_rounded : LucideIcons.star, color: isFav ? context.colors.warning : null),
            onPressed: () => ref.read(favoritesProvider.notifier).toggle(vmid),
          ),
          if (guest != null)
            IconButton(
              tooltip: l.actions,
              icon: const Icon(Icons.more_vert_rounded),
              onPressed: () => showGuestActions(context, ref, guest),
            ),
        ],
      ),
      body: SessionGate(child: _DetailBody(vmid: vmid)),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.vmid});
  final int vmid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guestAsync = ref.watch(guestProvider(vmid));
    return AsyncView(
      value: guestAsync,
      onRetry: () => ref.invalidate(overviewProvider),
      builder: (context, guest, banner) {
        if (guest == null) {
          return EmptyHint(icon: LucideIcons.searchX, text: context.l10n.instanceNotFound(vmid));
        }
        final details = ref.watch(guestDetailsProvider(vmid));
        final g = details.value?.guest ?? guest;
        return PageList(
          onRefresh: () async {
            ref
              ..invalidate(guestInterfacesProvider(g.ref))
              ..invalidate(guestRrdProvider(g.ref));
            await refreshProvider(ref, guestDetailsProvider(vmid).future);
          },
          children: [
            ?banner,
            if (details.hasError && details.value == null) StaleBanner(error: details.error!),
            RestartCard(target: MaintenanceTarget.guest(g)),
            _Header(guest: g),
            const SizedBox(height: 14),
            _ActionRow(guest: g),
            const SizedBox(height: 14),
            _ResourcesCard(guest: g, details: details.value),
            const SizedBox(height: 14),
            _SectionsCard(guest: g),
            const SizedBox(height: 14),
            _NotesCard(guest: g, description: details.value?.description),
          ],
        );
      },
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.guest});
  final Guest guest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final g = guest;
    final pending = ref.watch(pendingActionsProvider)[g.vmid];
    final ifaces = g.isRunning ? ref.watch(guestInterfacesProvider(g.ref)).value : null;
    final ip = ifaces == null ? null : primaryAddress(ifaces);
    final tone = switch (g.state) {
      GuestState.running => PillTone.success,
      GuestState.paused => PillTone.warning,
      GuestState.stopped => PillTone.neutral,
      GuestState.unknown => PillTone.danger,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (pending != null)
                    Pill(label: context.pendingLabel(pending), tone: PillTone.info)
                  else if (g.template)
                    Pill(label: l.template, tone: PillTone.info)
                  else
                    Pill(label: guestStateLabel(context, g.state), tone: tone, dot: true),
                  if (g.lock != null) Pill(label: l.locked(g.lock!), tone: PillTone.warning, icon: LucideIcons.lock),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${context.guestCode(g)} · ${g.node}',
                textAlign: TextAlign.end,
                style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted),
              ),
            ),
          ],
        ),
        if (ip != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                Clipboard.setData(ClipboardData(text: ip));
                context.showSnack(l.copiedValue(ip));
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    const Icon(LucideIcons.monitor, size: 20),
                    const SizedBox(width: 10),
                    Text('IP ', style: context.text.titleMedium),
                    // Long IPv6 addresses wrap instead of running off-screen.
                    Flexible(child: Text(ip, style: context.text.titleMedium)),
                    const SizedBox(width: 8),
                    Icon(LucideIcons.copy, size: 18, color: context.colors.textMuted),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ActionRow extends ConsumerWidget {
  const _ActionRow({required this.guest});
  final Guest guest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final g = guest;
    final busy = ref.watch(pendingActionsProvider).containsKey(g.vmid);

    final PowerAction? primary = g.template
        ? null
        : switch (g.state) {
            GuestState.running => PowerAction.reboot,
            GuestState.stopped => PowerAction.start,
            GuestState.paused => PowerAction.resume,
            GuestState.unknown => null,
          };

    VoidCallback? console;
    if (supportsTextConsole(g)) {
      console = () => context.go('${Routes.terminal}?target=guest:${g.vmid}');
    } else if (g.type == GuestType.qemu && g.isRunning) {
      console = () => openVmConsole(context, ref, g);
    }

    return Row(
      children: [
        Expanded(
          child: ActionTile(icon: LucideIcons.squareTerminal, label: l.console, onTap: console),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ActionTile(
            icon: primary == null ? LucideIcons.power : powerActionIcon(primary),
            label: primary == null ? l.actionStart : context.powerActionLabel(primary),
            busy: busy,
            color: primary == PowerAction.start ? context.colors.success : null,
            onTap: primary == null ? null : () => confirmAndRunPowerAction(context, ref, g, primary),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ActionTile(
            icon: LucideIcons.ellipsis,
            label: l.actions,
            onTap: () => showGuestActions(context, ref, g),
          ),
        ),
      ],
    );
  }
}

class _ResourcesCard extends ConsumerWidget {
  const _ResourcesCard({required this.guest, required this.details});
  final Guest guest;
  final GuestDetails? details;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final g = guest;
    final rrd = ref.watch(guestRrdProvider(g.ref)).value ?? const <RrdPoint>[];
    final cores = details?.totalCores ?? g.cpus;
    final diskKnown = g.maxdisk > 0 && g.disk > 0;
    return SectionCard(
      title: l.resources,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ResourceBar(
            icon: LucideIcons.cpu,
            label: l.cpu,
            value: '${f.percent(g.cpu)} (${l.coresCount(cores)})',
            fraction: g.cpu,
          ),
          ResourceBar(
            icon: LucideIcons.memoryStick,
            label: l.ram,
            value: f.bytesOf(g.mem, g.maxmem),
            fraction: g.memFraction,
          ),
          ResourceBar(
            icon: LucideIcons.hardDrive,
            label: l.disk,
            value: diskKnown ? f.bytesOf(g.disk, g.maxdisk) : l.allocated(f.bytes(g.maxdisk)),
            fraction: diskKnown ? g.diskFraction : 0,
          ),
          if (g.isRunning && rrd.length > 2) ...[
            const SizedBox(height: 10),
            _HistoryRow(label: l.cpuLastHour, values: [for (final p in rrd) p.cpu ?? 0]),
            _HistoryRow(label: l.ramLastHour, values: [for (final p in rrd) p.memFraction ?? 0]),
          ],
          if (g.isRunning && g.uptime > Duration.zero) ...[
            const SizedBox(height: 8),
            Text(
              l.uptimeLabel(context.uptime(g.uptime)),
              style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.label, required this.values});
  final String label;
  final List<double> values;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
        const SizedBox(height: 4),
        SizedBox(
          height: 36,
          width: double.infinity,
          child: Sparkline(values: values, color: context.theme.colorScheme.primary),
        ),
      ],
    ),
  );
}

class _SectionsCard extends ConsumerWidget {
  const _SectionsCard({required this.guest});
  final Guest guest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final base = Routes.instance(guest.vmid);
    final target = MaintenanceTarget.guest(guest);
    return ListCard(
      children: [
        if (!guest.template)
          MaintenanceRow(target: target, onTap: () => context.go(Routes.instanceUpdates(guest.vmid))),
        if (!guest.template && ref.watch(systemStateProvider(target).select((s) => s.hasDocker)))
          DockerRow(target: target),
        NavRow(icon: LucideIcons.cpu, title: l.hardware, onTap: () => context.go('$base/hardware')),
        NavRow(icon: LucideIcons.network, title: l.network, onTap: () => context.go('$base/network')),
        NavRow(
          icon: LucideIcons.slidersHorizontal,
          title: l.configuration,
          subtitle: l.configurationHint,
          onTap: () => context.go('$base/config'),
        ),
        if (!guest.template)
          NavRow(icon: LucideIcons.camera, title: l.snapshots, onTap: () => context.go('$base/snapshots')),
        NavRow(icon: LucideIcons.archive, title: l.backups, onTap: () => context.go('$base/backups')),
        if (!guest.template) FilesRow(target: target),
        NavRow(icon: LucideIcons.fileText, title: l.taskLog, onTap: () => context.go('$base/log')),
      ],
    );
  }
}

/// Tags and the guest's notes (`description`). Notes can be edited; the
/// config digest read when the editor opens is sent back, so a change made
/// meanwhile elsewhere is refused instead of overwritten.
class _NotesCard extends ConsumerWidget {
  const _NotesCard({required this.guest, this.description});
  final Guest guest;
  final String? description;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final canEdit = hasPrivileges(ref, '/vms/${guest.vmid}', [Privilege.vmConfigOptions]);
    final text = description?.trim() ?? '';
    return SectionCard(
      title: l.notes,
      trailing: IconButton(
        tooltip: l.notesEdit,
        icon: const Icon(LucideIcons.pencil, size: 20),
        onPressed: canEdit && !guest.template ? () => unawaited(editGuestNotes(context, ref, guest)) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (guest.tags.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final t in guest.tags) Pill(label: t, tone: PillTone.info, icon: LucideIcons.tag)],
            ),
          if (guest.tags.isNotEmpty) const SizedBox(height: 10),
          if (text.isNotEmpty)
            SelectableText(text, style: context.text.bodyMedium)
          else
            Text(l.notesEmpty, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
        ],
      ),
    );
  }
}

Future<void> editGuestNotes(BuildContext context, WidgetRef ref, Guest guest) async {
  final l = context.l10n;
  final serverId = activeServerId(ref);
  final EditableConfig config;
  try {
    // Fresh read: the digest belongs to exactly the text being edited.
    config = await ref.read(repositoryProvider).editableConfig(guest.ref);
  } on Object catch (e) {
    if (context.mounted) await showErrorDetails(context, e, title: l.notesEdit);
    return;
  }
  if (!context.mounted) return;
  final original = asText(config.raw['description']);
  final edited = await showAppSheet<String>(
    context: context,
    builder: (_) => _NotesSheet(initial: original, title: guest.name),
  );
  if (edited == null || edited == original || !context.mounted) return;
  final trimmed = edited.trimRight();
  await runTask(
    context,
    ref,
    title: l.notesEdit,
    node: guest.node,
    vmid: guest.vmid,
    serverId: serverId,
    actionKey: 'notes|${guest.vmid}',
    start: (repo) async {
      await repo.updateConfig(
        guest.ref,
        trimmed.isEmpty ? const {} : {'description': trimmed},
        delete: trimmed.isEmpty ? const ['description'] : const [],
        digest: config.digest,
      );
      return null;
    },
    successMessage: l.notesSaved,
    onFinished: (c) => invalidateGuest(c, guest),
  );
}

/// `description` as text (Proxmox returns it URL-decoded already).
String asText(Object? v) => v == null ? '' : '$v';

class _NotesSheet extends StatefulWidget {
  const _NotesSheet({required this.initial, required this.title});
  final String initial;
  final String title;

  @override
  State<_NotesSheet> createState() => _NotesSheetState();
}

class _NotesSheetState extends State<_NotesSheet> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${l.notes} · ${widget.title}', style: context.text.titleLarge),
              const SizedBox(height: 12),
              TextField(
                controller: _controller,
                minLines: 5,
                maxLines: 12,
                maxLength: 8000,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(hintText: l.notesHint, border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(_controller.text),
                      child: Text(l.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
