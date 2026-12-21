import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../provisioning/provisioning_providers.dart';
import '../tasks/task_runner.dart';

/// Newer versions of a node's downloaded container templates, compared
/// with the index Proxmox keeps itself.
final templateUpdatesProvider = FutureProvider.autoDispose.family<List<TemplateUpdate>, String>((ref, node) async {
  final own = await ref.watch(nodeContentProvider((node: node, content: 'vztmpl')).future);
  if (own.isEmpty) return const [];
  return templateUpdates(own, await ref.watch(appliancesProvider(node).future));
}, retry: (_, _) => null);

/// Container templates, checked on request only.
class TemplatesCard extends ConsumerStatefulWidget {
  const TemplatesCard({super.key});

  @override
  ConsumerState<TemplatesCard> createState() => _TemplatesCardState();
}

class _TemplatesCardState extends ConsumerState<TemplatesCard> {
  bool _checked = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final nodes = ref.watch(onlineNodesProvider);
    final many = nodes.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l.mntTemplates),
        if (!_checked)
          ListCard(
            children: [
              NavRow(
                icon: LucideIcons.box,
                title: l.mntTemplatesCheck,
                subtitle: l.mntTemplatesHint,
                onTap: () => setState(() => _checked = true),
              ),
            ],
          )
        else
          ListCard(
            children: [
              for (final n in nodes)
                ...switch (ref.watch(templateUpdatesProvider(n.name))) {
                  AsyncValue(:final value?) when value.isEmpty => [
                    NavRow(
                      icon: LucideIcons.circleCheck,
                      title: many ? '${n.name}: ${l.mntTemplatesCurrent}' : l.mntTemplatesCurrent,
                      showChevron: false,
                    ),
                  ],
                  AsyncValue(:final value?) => [
                    for (final t in value)
                      NavRow(
                        icon: LucideIcons.box,
                        title: t.available.headline,
                        subtitle: [
                          if (many) n.name,
                          l.mntTemplateNewer(t.available.version ?? t.available.template),
                        ].join(' · '),
                        trailing: IconButton(
                          tooltip: l.mntTemplateDownload,
                          icon: const Icon(LucideIcons.download, size: 20),
                          onPressed: () => unawaited(_download(n.name, t)),
                        ),
                        showChevron: false,
                      ),
                  ],
                  AsyncValue(:final error?) => [
                    NavRow(
                      icon: LucideIcons.triangleAlert,
                      title: n.name,
                      subtitle: describeError(context, error).title,
                      showChevron: false,
                    ),
                  ],
                  _ => [
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: LoadingPanel()),
                    ),
                  ],
                },
            ],
          ),
      ],
    );
  }

  /// Adds the new file; the old one stays until the user deletes it.
  Future<void> _download(String node, TemplateUpdate t) => runTask(
    context,
    ref,
    serverId: activeServerId(ref),
    title: context.l10n.downloadingFile(t.available.template),
    node: node,
    start: (repo) => repo.downloadAppliance(node, t.storage, t.available.template),
    successMessage: context.l10n.downloadDone(t.available.template),
    onFinished: invalidateContent,
  );
}
