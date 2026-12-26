import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/router.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/metrics.dart';
import '../../ui/widgets/status.dart';

/// A Proxmox node above the instances that run on it: framed in colour, with
/// its own symbol and its kind in words, so nobody takes it for one of them.
class NodeCard extends ConsumerWidget {
  const NodeCard({super.key, required this.node});
  final NodeSummary node;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final c = context.colors;
    final n = node;
    final accent = n.online ? context.theme.colorScheme.primary : c.danger;
    final updates = n.online ? ref.watch(aptUpdatesProvider(n.name)).value?.length ?? 0 : 0;
    final state = [
      n.online ? l.online : l.nodeOffline,
      if (n.online && n.uptime > Duration.zero) l.uptimeLabel(context.uptime(n.uptime)),
    ];
    // Side by side as long as both fit in one line.
    final roomy = MediaQuery.textScalerOf(context).scale(14) <= 19 && MediaQuery.sizeOf(context).width >= 300;
    final metrics = [
      _Metric(label: l.cpu, value: f.percent(n.cpu), fraction: n.cpu),
      _Metric(label: l.ram, value: f.percent(n.memFraction), fraction: n.memFraction),
    ];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: accent.withValues(alpha: 0.55), width: 1.4),
      ),
      child: Semantics(
        button: true,
        label: [
          l.mntKindNode,
          n.name,
          ...state,
          if (updates > 0) l.updatesCount(updates),
          if (n.online) ...['${l.cpu} ${f.percent(n.cpu)}', '${l.ram} ${f.percent(n.memFraction)}'],
        ].join(', '),
        excludeSemantics: true,
        child: InkWell(
          onTap: () => context.go(Routes.node(n.name)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(n.online ? LucideIcons.server : LucideIcons.serverOff, size: 21, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // The kind moves below a long name instead of cutting it.
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(n.name, style: context.text.titleMedium?.copyWith(fontSize: 16, height: 1.25)),
                          Text(
                            l.mntKindNode,
                            style: context.text.labelMedium?.copyWith(color: accent, fontWeight: FontWeight.w600),
                          ),
                          if (updates > 0) Pill(label: l.updatesCount(updates), tone: PillTone.info),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // In the middle of the first line.
                          Padding(
                            padding: EdgeInsets.only(top: MediaQuery.textScalerOf(context).scale(13) * 0.72 - 4),
                            child: StatusDot(color: n.online ? c.success : c.danger, size: 8),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              state.join(' · '),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.bodySmall?.copyWith(color: c.textMuted, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                      if (n.online) ...[
                        const SizedBox(height: 8),
                        if (roomy)
                          Row(
                            children: [
                              Expanded(child: metrics.first),
                              const SizedBox(width: 16),
                              Expanded(child: metrics.last),
                            ],
                          )
                        else ...[
                          metrics.first,
                          const SizedBox(height: 6),
                          metrics.last,
                        ],
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, color: c.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.fraction});
  final String label;
  final String value;
  final double fraction;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(label, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
          ),
          Text(value, style: context.text.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
      const SizedBox(height: 4),
      UsageBar(fraction: fraction, height: 5),
    ],
  );
}
