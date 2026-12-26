import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/status.dart';

/// Everything Proxmox tells about one drive.
Future<void> showDiskSheet(BuildContext context, {required String node, required PhysicalDisk disk}) =>
    showAppSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => _DiskSheet(node: node, disk: disk),
    );

class _DiskSheet extends ConsumerWidget {
  const _DiskSheet({required this.node, required this.disk});
  final String node;
  final PhysicalDisk disk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final level = disk.healthLevel;
    final smart = ref.watch(diskSmartProvider((node: node, disk: disk.devPath)));
    final facts = [
      (l.diskCapacity, '${context.diskKindLabel(disk.kind)} · ${f.bytes(disk.size)}'),
      if (disk.temperature != null) (l.diskTemperature, '${f.number(disk.temperature!)} °C'),
      if (disk.lifeUsed != null) (l.diskWear, f.percent(disk.lifeUsed! / 100)),
      if (disk.usedBy?.isNotEmpty ?? false) (l.diskUsedAs, disk.usedBy!),
      (l.diskDevice, '$node · ${disk.devPath}'),
      if (disk.serial?.isNotEmpty ?? false) (l.diskSerial, disk.serial!),
    ];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Row(
              children: [
                Expanded(child: Text(disk.model ?? disk.devPath, style: context.text.titleLarge)),
                const SizedBox(width: 12),
                Pill(label: context.healthLabel(level), tone: healthTone(level)),
              ],
            ),
          ),
          ListCard(children: [for (final (label, value) in facts) _Fact(label, value)]),
          SectionHeading(l.smartTitle),
          switch (smart) {
            AsyncValue(:final value?) when !value.isEmpty => ListCard(
              children: [
                for (final a in value.attributes) _Attribute(a),
                for (final (label, text) in value.lines) _Fact(label, text),
              ],
            ),
            AsyncValue(:final error?) when error is! ProxmoxApiException && error is! ProxmoxPermissionException =>
              ErrorPanel(
                error: error,
                onRetry: () => ref.invalidate(diskSmartProvider((node: node, disk: disk.devPath))),
              ),
            AsyncValue(isLoading: true) => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: LoadingPanel()),
            ),
            _ => Card(
              child: EmptyHint(icon: LucideIcons.eyeOff, text: l.smartNone),
            ),
          },
        ],
      ),
    );
  }
}

/// A name and what belongs to it; below each other where the line is short.
class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 16,
        runSpacing: 2,
        children: [
          Text(label, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
          Text(value, style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
        ],
      ),
    ),
  );
}

class _Attribute extends StatelessWidget {
  const _Attribute(this.attribute);
  final SmartAttribute attribute;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final a = attribute;
    final muted = context.text.bodySmall?.copyWith(color: context.colors.textMuted);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text(a.id == null ? a.name : '${a.id} · ${a.name}', style: context.text.bodyMedium),
                Text(a.raw ?? '–', style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
            if (a.value != null)
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(l.smartRow('${a.value}', '${a.worst ?? '–'}', '${a.threshold ?? '–'}'), style: muted),
                  if (a.failing) Pill(label: l.smartFailing, tone: PillTone.danger),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
