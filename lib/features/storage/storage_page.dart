import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/guest_icon.dart';
import '../../ui/widgets/metrics.dart';
import '../../ui/widgets/status.dart';
import '../backups/backup_labels.dart';
import '../files/open_system.dart';
import '../instances/power_actions.dart';
import '../session/session_gate.dart';

/// Selected node on the storage page (cluster only).
final selectedStorageNodeProvider = NotifierProvider<_SelectedNode, String?>(_SelectedNode.new);

class _SelectedNode extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(activeServerProvider);
    return null;
  }

  void select(String node) => state = node;
}

/// Pools, disks, storages and backups, reached from the overview.
class StoragePage extends ConsumerWidget {
  const StoragePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.storage)),
      body: const SessionGate(child: _StorageBody()),
    );
  }
}

class _StorageBody extends ConsumerWidget {
  const _StorageBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(overviewProvider);
    return AsyncView(
      value: overview,
      onRetry: () => ref.invalidate(overviewProvider),
      builder: (context, ts, banner) {
        final o = ts.value;
        final online = o.onlineNodes.map((n) => n.name).toList();
        if (online.isEmpty) {
          return EmptyHint(icon: LucideIcons.serverOff, text: context.l10n.noOnlineNodes);
        }
        final selected = ref.watch(selectedStorageNodeProvider);
        final node = (selected != null && online.contains(selected)) ? selected : online.first;
        return Column(
          children: [
            if (online.length > 1)
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final n in online)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          avatar: const Icon(LucideIcons.server, size: 16),
                          label: Text(n),
                          selected: n == node,
                          onSelected: (_) => ref.read(selectedStorageNodeProvider.notifier).select(n),
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: _NodeStorage(node: node, overview: o),
            ),
          ],
        );
      },
    );
  }
}

class _NodeStorage extends ConsumerWidget {
  const _NodeStorage({required this.node, required this.overview});
  final String node;
  final ClusterOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(storageOverviewProvider(node));
    final l = context.l10n;
    return AsyncView(
      value: data,
      onRetry: () => ref.invalidate(storageOverviewProvider(node)),
      builder: (context, s, banner) => PageList(
        storageKey: 'storage-$node',
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        onRefresh: () => refreshProvider(ref, storageOverviewProvider(node).future),
        children: [
          ?banner,
          for (final pool in s.zfsPools) ...[ZfsPoolCard(pool: pool), const SizedBox(height: 14)],
          if (s.disks.isNotEmpty) ...[
            ListCard(
              title: l.physicalDisks,
              icon: LucideIcons.hardDrive,
              children: [for (final d in s.disks) DiskRow(disk: d)],
            ),
            const SizedBox(height: 14),
          ],
          _BackupsCard(overview: overview),
          const SizedBox(height: 14),
          ListCard(
            title: l.storageLocations,
            icon: LucideIcons.hardDrive,
            children: [
              if (s.storages.isEmpty) EmptyHint(icon: LucideIcons.database, text: l.noStorages),
              for (final st in s.storages) _StorageRow(node: node, storage: st),
            ],
          ),
        ],
      ),
    );
  }
}

class ZfsPoolCard extends StatelessWidget {
  const ZfsPoolCard({super.key, required this.pool});
  final ZfsPool pool;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final level = pool.healthLevel;
    return SectionCard(
      title: '${l.zfsPool} · ${pool.name}',
      icon: LucideIcons.database,
      trailing: Pill(
        label: level == HealthLevel.good ? l.healthy : pool.health,
        tone: healthTone(level),
        icon: level == HealthLevel.good ? Icons.check_circle_rounded : LucideIcons.triangleAlert,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.usedOf(f.bytes(pool.alloc), f.bytes(pool.size)), style: context.text.bodyLarge),
          const SizedBox(height: 12),
          UsageBar(fraction: pool.fraction, height: 10),
          if (pool.fragmentation != null) ...[
            const SizedBox(height: 8),
            Text(
              l.fragmentation(f.percent(pool.fragmentation! / 100)),
              style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class DiskRow extends StatelessWidget {
  const DiskRow({super.key, required this.disk});
  final PhysicalDisk disk;

  @override
  Widget build(BuildContext context) {
    final f = context.fmt;
    final l = context.l10n;
    final level = disk.healthLevel;
    return NavRow(
      icon: LucideIcons.hardDrive,
      title: disk.model ?? disk.devPath,
      subtitle: [
        context.diskKindLabel(disk.kind),
        f.bytes(disk.size),
        if (disk.lifeUsed != null) l.wearout(f.percent(disk.lifeUsed! / 100)),
        // In the subtitle rather than next to the pill, so narrow phones keep
        // room for the model name.
        if (disk.temperature != null) '${f.number(disk.temperature!)} °C',
      ].join(' · '),
      trailing: Pill(label: context.healthLabel(level), tone: healthTone(level)),
      showChevron: false,
    );
  }
}

/// Cluster-wide backup summary (loaded once for all nodes) with the way
/// into the backup management.
class _BackupsCard extends ConsumerWidget {
  const _BackupsCard({required this.overview});
  final ClusterOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final backups = ref.watch(backupOverviewProvider);
    final data = backups.value?.value;
    final latest = data?.latestPerGuest.take(6).toList() ?? const <BackupEntry>[];
    final job = data?.jobs.where((j) => j.enabled).firstOrNull;
    return ListCard(
      title: l.backups,
      icon: LucideIcons.calendarClock,
      children: [
        if (data == null && backups.hasError)
          EmptyHint(icon: LucideIcons.eyeOff, text: l.backupIncompleteNote)
        else if (data == null)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: LoadingPanel()),
          ),
        if (job != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              l.backupSchedule(job.schedule ?? '–', job.storage ?? '–'),
              style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
            ),
          ),
        if (data != null && latest.isEmpty) EmptyHint(icon: LucideIcons.archive, text: l.noBackupsYet),
        for (final b in latest)
          () {
            final guest = overview.guestById(b.vmid ?? -1);
            // States what is known: the archive exists; "verified" only when
            // Proxmox Backup Server verified it.
            return NavRow(
              leading: guest == null ? const Icon(LucideIcons.folder, size: 24) : GuestIcon(guest, size: 24),
              title: guest?.name ?? 'ID ${b.vmid}',
              subtitle: '${context.when(b.created)} · ${b.storage}',
              trailing: VerifyPill(b.verify),
              onTap: guest == null ? null : () => context.go('${Routes.instance(guest.vmid)}/backups'),
            );
          }(),
        NavRow(
          icon: LucideIcons.calendarCog,
          title: l.backupManagement,
          subtitle: l.backupManagementHint,
          onTap: () => context.push(Routes.backups),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton.icon(
            onPressed: () => _pickGuestForBackup(context, ref, overview),
            icon: const Icon(LucideIcons.cloudUpload, size: 20),
            label: Text(l.createBackup),
          ),
        ),
      ],
    );
  }

  Future<void> _pickGuestForBackup(BuildContext context, WidgetRef ref, ClusterOverview o) async {
    final guests = o.realGuests.toList();
    final picked = await showAppSheet<Guest>(
      context: context,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (context, controller) => ListView(
          controller: controller,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(context.l10n.backupPickGuest, style: context.text.titleLarge),
            ),
            for (final g in guests)
              ListTile(
                leading: GuestIcon(g, size: 22),
                title: Text(g.name),
                subtitle: Text(context.guestCode(g)),
                onTap: () => Navigator.of(context).pop(g),
              ),
          ],
        ),
      ),
    );
    if (picked != null && context.mounted) unawaited(showBackupSheet(context, ref, picked));
  }
}

class _StorageRow extends ConsumerWidget {
  const _StorageRow({required this.node, required this.storage});
  final String node;
  final NodeStorage storage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = context.fmt;
    final l = context.l10n;
    final s = storage;
    final directory = s.active ? storageDirectory(s.storage, s.type) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(s.shared ? LucideIcons.network : LucideIcons.hardDrive, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(s.storage, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
                    ),
                    if (!s.active)
                      Pill(label: l.inactive, tone: PillTone.warning)
                    else
                      Text(f.percent(s.fraction), style: context.text.bodyMedium),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${context.storageTypeLabel(s.type)} · ${f.bytes(s.total)}',
                  style: context.text.bodySmall?.copyWith(color: context.colors.textMuted, fontSize: 13),
                ),
                if (s.active && s.total > 0) ...[const SizedBox(height: 8), UsageBar(fraction: s.fraction, height: 6)],
              ],
            ),
          ),
          if (directory != null)
            IconButton(
              tooltip: l.fmFindSpace,
              icon: const Icon(LucideIcons.chartPie, size: 20),
              onPressed: () => unawaited(openSystemSpace(context, ref, MaintenanceTarget.node(node), directory)),
            ),
        ],
      ),
    );
  }
}
