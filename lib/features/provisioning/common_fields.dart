import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import 'form_widgets.dart';
import 'provisioning_providers.dart';

/// Picks a storage of [node] that accepts [content]; selects the one with
/// the most free space when nothing is selected yet.
class StoragePickerField extends ConsumerWidget {
  const StoragePickerField({
    super.key,
    required this.node,
    required this.content,
    required this.selected,
    required this.onChanged,
    required this.label,
    this.helper,
  });

  final String node;
  final String content;
  final String? selected;
  final ValueChanged<String> onChanged;
  final String label;
  final String? helper;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final storages = ref.watch(storagesForProvider((node: node, content: content)));
    final list = storages.value ?? const <NodeStorage>[];
    if (selected == null && list.isNotEmpty) {
      final best = [...list]..sort((a, b) => b.available.compareTo(a.available));
      WidgetsBinding.instance.addPostFrameCallback((_) => onChanged(best.first.storage));
    }
    if (storages.hasError && list.isEmpty) return FormNotice(text: l.loadFailed, warning: true);
    if (storages.isLoading && list.isEmpty) return const LinearProgressIndicator();
    if (list.isEmpty) return FormNotice(text: l.noStorageFor(content), warning: true);
    final current = list.where((s) => s.storage == selected).firstOrNull;
    return PickerField(
      label: label,
      icon: LucideIcons.database,
      value: selected,
      helper: current == null
          ? helper
          : '${context.storageTypeLabel(current.type)} · ${l.freeOf(f.bytes(current.available), f.bytes(current.total))}',
      onTap: () async {
        final s = await showOptionSheet<NodeStorage>(
          context,
          title: label,
          options: list,
          label: (s) => s.storage,
          subtitle: (s) => '${context.storageTypeLabel(s.type)} · ${l.freeOf(f.bytes(s.available), f.bytes(s.total))}',
          selected: current,
        );
        if (s != null) onChanged(s.storage);
      },
    );
  }
}

/// Node picker for clusters; a plain label on single-node setups.
class NodePickerField extends ConsumerWidget {
  const NodePickerField({super.key, required this.selected, required this.onChanged});

  final String? selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final nodes = ref.watch(onlineNodesProvider);
    if (nodes.length <= 1) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PickerField(
        label: l.node,
        icon: LucideIcons.server,
        value: selected,
        onTap: () async {
          final n = await showOptionSheet<NodeSummary>(
            context,
            title: l.node,
            options: nodes,
            label: (n) => n.name,
            subtitle: (n) => '${l.cpu} ${f.percent(n.cpu)} · ${l.freeRam(f.bytes(n.maxmem - n.mem))}',
            selected: nodes.where((n) => n.name == selected).firstOrNull,
          );
          if (n != null) onChanged(n.name);
        },
      ),
    );
  }
}

/// Common RAM presets in MiB.
const memoryPresetsMiB = [512, 1024, 2048, 4096, 8192, 16384];

String mibLabel(BuildContext context, int mib) => mib >= 1024 && mib % 1024 == 0 ? '${mib ~/ 1024} GiB' : '$mib MiB';
