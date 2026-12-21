import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/metrics.dart';

/// Network throughput of the nodes (sum of all interfaces), from the
/// per-minute averages of the node RRD data.
class NetworkRow extends StatelessWidget {
  const NetworkRow({super.key, required this.rrd, this.onTap});
  final List<RrdPoint> rrd;

  /// Opens the network history.
  final VoidCallback? onTap;

  static bool hasData(List<RrdPoint> rrd) => rrd.any((p) => p.netIn != null && p.netOut != null);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final samples = [
      for (final p in rrd)
        if (p.netIn != null && p.netOut != null) p,
    ];
    final last = samples.last;
    final totals = [for (final p in samples) p.netIn! + p.netOut!];
    final peak = totals.fold<double>(0, (m, v) => v > m ? v : m);
    final history = [for (final v in totals) peak > 0 ? v / peak : 0.0];
    final down = '${f.bytes(last.netIn!.round())}/s';
    final up = '${f.bytes(last.netOut!.round())}/s';
    return TappableRow(
      label: l.networkSemantics(down, up),
      hint: onTap == null ? null : l.historyOpen,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(LucideIcons.arrowDownUp, size: 24, color: context.colors.textMuted),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.network, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 12,
                    children: [
                      _Rate(icon: LucideIcons.arrowDown, text: down),
                      _Rate(icon: LucideIcons.arrowUp, text: up),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 18),
            SizedBox(
              width: 76,
              height: 34,
              child: history.length < 2 ? null : Sparkline(values: history, color: context.theme.colorScheme.primary),
            ),
            if (onTap != null) Icon(Icons.chevron_right_rounded, size: 20, color: context.colors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _Rate extends StatelessWidget {
  const _Rate({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: context.colors.textMuted),
      const SizedBox(width: 3),
      Flexible(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.text.bodyMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    ],
  );
}
