import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/metrics.dart';
import '../../ui/widgets/status.dart';
import '../files/open_system.dart';
import '../session/session_gate.dart';
import 'disk_sheet.dart';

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

/// The half "Storage" of the main view "Data": storages, pools and drives of a
/// node. Backups have their own place in the maintenance.
class StoragePage extends StatelessWidget {
  const StoragePage({super.key});

  @override
  Widget build(BuildContext context) => const SessionGate(child: _StorageBody());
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
            Expanded(child: _NodeStorage(node: node)),
          ],
        );
      },
    );
  }
}

class _NodeStorage extends ConsumerWidget {
  const _NodeStorage({required this.node});
  final String node;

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
          ListCard(
            title: l.storageLocations,
            icon: LucideIcons.database,
            children: [
              if (s.storages.isEmpty) EmptyHint(icon: LucideIcons.database, text: l.noStorages),
              for (final st in s.storages) _StorageRow(node: node, storage: st),
            ],
          ),
          for (final pool in s.zfsPools) ...[const SizedBox(height: 14), ZfsPoolCard(pool: pool)],
          if (s.disks.isNotEmpty) ...[
            const SizedBox(height: 14),
            ListCard(
              title: l.physicalDisks,
              icon: LucideIcons.hardDrive,
              children: [for (final d in s.disks) DiskRow(node: node, disk: d)],
            ),
          ],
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
      icon: LucideIcons.layers,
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
  const DiskRow({super.key, required this.node, required this.disk});
  final String node;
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
      onTap: () => unawaited(showDiskSheet(context, node: node, disk: disk)),
    );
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
                  s.active && s.total > 0
                      ? '${context.storageTypeLabel(s.type)} · ${l.storageFree(f.bytes(s.available), f.bytes(s.total))}'
                      : context.storageTypeLabel(s.type),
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
