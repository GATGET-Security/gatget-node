import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/docker_providers.dart';
import '../../app/maintenance_summary.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/docker_labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../session/session_gate.dart';
import 'docker_page.dart';

/// Every system with Docker. From remembered numbers; systems nobody asked
/// yet are looked at on request.
class DockerAreaPage extends ConsumerStatefulWidget {
  const DockerAreaPage({super.key});

  @override
  ConsumerState<DockerAreaPage> createState() => _DockerAreaPageState();
}

class _DockerAreaPageState extends ConsumerState<DockerAreaPage> {
  int _left = 0;

  /// Two at a time, like the checks. Asks for no passwords.
  Future<void> _look(List<MaintenanceTarget> targets) async {
    setState(() => _left = targets.length);
    final queue = [...targets];
    Future<void> worker() async {
      while (mounted && queue.isNotEmpty) {
        await ref.read(dockerProvider.notifier).load(queue.removeAt(0));
        if (mounted) setState(() => _left--);
      }
    }

    await Future.wait([worker(), worker()]);
    if (mounted) setState(() => _left = 0);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: const Text('Docker')),
      body: SessionGate(
        proxmox: false,
        child: Consumer(
          builder: (context, ref, _) => AsyncView(
            value: ref.watch(maintenanceSummaryProvider),
            onRetry: () => ref.invalidate(overviewProvider),
            builder: (context, summary, banner) {
              final found = summary.withDocker.toList()
                ..sort((a, b) {
                  final byUpdates = b.imageUpdates.compareTo(a.imageUpdates);
                  return byUpdates != 0 ? byUpdates : compareSystems(a, b);
                });
              final unasked = [
                for (final s in summary.systems)
                  if (s.docker == null && s.known == null) s.target,
              ];
              return PageList(
                children: [
                  ?banner,
                  if (found.isEmpty)
                    Card(
                      child: EmptyHint(icon: dockerIcon, text: l.dkAreaNone),
                    )
                  else
                    ListCard(children: [for (final s in found) DockerRow(target: s.target, showName: true)]),
                  if (unasked.isNotEmpty || _left > 0) ...[
                    const SizedBox(height: 14),
                    Text(l.dkLookHint, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
                    const SizedBox(height: 10),
                    FilledButton.tonalIcon(
                      onPressed: _left > 0 ? null : () => unawaited(_look(unasked)),
                      icon: _left > 0
                          ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.2))
                          : const Icon(LucideIcons.search, size: 18),
                      label: Text(l.dkLook(_left > 0 ? _left : unasked.length)),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
