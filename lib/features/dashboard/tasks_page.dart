import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../session/session_gate.dart';
import 'dashboard_page.dart';

/// All recent tasks of the cluster.
class TasksPage extends ConsumerWidget {
  const TasksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.tasksTitle)),
      body: SessionGate(
        child: Consumer(
          builder: (context, ref, _) {
            final tasks = ref.watch(recentTasksProvider);
            final overview = ref.watch(overviewProvider).value?.value;
            return AsyncView(
              value: tasks,
              onRetry: () => ref.invalidate(recentTasksProvider),
              builder: (context, list, banner) => PageList(
                onRefresh: () => refreshProvider(ref, recentTasksProvider.future),
                children: [
                  ?banner,
                  if (list.isEmpty)
                    EmptyHint(icon: LucideIcons.listChecks, text: context.l10n.noTasks)
                  else
                    ListCard(
                      children: [
                        for (final t in list.take(100))
                          TaskRow(task: t, guestName: overview?.guestById(t.vmid ?? -1)?.name),
                      ],
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
