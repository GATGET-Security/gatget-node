import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/maintenance_providers.dart';
import '../../core/maintenance/maintenance.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/status.dart';

/// One planned package change in a list.
class PackageRow extends StatelessWidget {
  const PackageRow({super.key, required this.target, required this.update, this.fromApi = false});
  final MaintenanceTarget target;
  final PackageUpdate update;
  final bool fromApi;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final u = update;
    return NavRow(
      icon: u.removed ? LucideIcons.packageX : LucideIcons.package,
      danger: u.removed,
      title: u.name,
      subtitle: u.removed
          ? l.mntPackageRemoved
          : u.isNew
          ? l.mntPackageNew(u.to ?? '')
          : [?u.from, ?u.to].join(' → '),
      trailing: u.security ? Pill(label: l.mntSecurity, tone: PillTone.warning) : null,
      onTap: () => unawaited(showPackageSheet(context, target, u)),
    );
  }
}

Future<void> showPackageSheet(BuildContext context, MaintenanceTarget target, PackageUpdate update) =>
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => _PackageSheet(target: target, update: update),
    );

class _PackageSheet extends ConsumerStatefulWidget {
  const _PackageSheet({required this.target, required this.update});
  final MaintenanceTarget target;
  final PackageUpdate update;

  @override
  ConsumerState<_PackageSheet> createState() => _PackageSheetState();
}

class _PackageSheetState extends ConsumerState<_PackageSheet> {
  Future<List<String>>? _changelog;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final u = widget.update;
    // Only apt can print the changelog of a version not yet installed.
    final report = ref.watch(maintenanceViewProvider.select((r) => r.reports[widget.target.key]));
    final canRead = !u.removed && report?.packageManager == PackageManager.apt;
    final rows = <(String, String)>[
      if (u.from != null) (l.mntInstalledVersion, u.from!),
      if (u.to != null) (l.mntNewVersion, u.to!),
      if (u.origin != null) (l.mntOrigin, u.origin!),
    ];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: _changelog == null ? 0.5 : 0.8,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Row(
            children: [
              Expanded(child: Text(u.name, style: context.text.titleLarge)),
              if (u.security) Pill(label: l.mntSecurity, tone: PillTone.warning),
            ],
          ),
          if (u.title != null) ...[
            const SizedBox(height: 6),
            Text(u.title!, style: context.text.bodyMedium?.copyWith(color: c.textMuted)),
          ],
          const SizedBox(height: 12),
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: context.text.bodySmall?.copyWith(color: c.textMuted)),
                  SelectableText(value, style: context.text.bodyMedium),
                ],
              ),
            ),
          if (canRead) ...[
            const SizedBox(height: 14),
            if (_changelog == null)
              OutlinedButton.icon(
                icon: const Icon(LucideIcons.scrollText, size: 18),
                label: Text(l.mntChangelog),
                onPressed: () =>
                    setState(() => _changelog = ref.read(maintenanceBackendProvider).changelog(widget.target, u)),
              )
            else
              FutureBuilder(
                future: _changelog,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Text(
                      '${l.mntChangelogUnavailable}\n${describeError(context, snap.error!).title}',
                      style: context.text.bodyMedium,
                    );
                  }
                  if (!snap.hasData) return const Center(child: LoadingPanel());
                  final text = snap.data!.join('\n').trim();
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: c.terminalBackground, borderRadius: BorderRadius.circular(12)),
                    child: SelectableText(
                      text.isEmpty ? l.mntChangelogUnavailable : text,
                      style: TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.4, color: c.terminalForeground),
                    ),
                  );
                },
              ),
          ],
        ],
      ),
    );
  }
}
