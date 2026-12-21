import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/choice_segments.dart';
import '../backups/backups_page.dart' show showChoiceList;
import '../provisioning/form_widgets.dart';
import '../session/session_gate.dart';
import 'dashboard_page.dart';

enum TaskPeriod { day, week, all }

enum TaskResult { any, ok, warning, failed, running }

/// Filter state of the task center.
final class TaskFilter {
  const TaskFilter({this.node, this.vmid, this.type, this.period = TaskPeriod.all, this.result = TaskResult.any});

  final String? node;
  final int? vmid;
  final String? type;
  final TaskPeriod period;
  final TaskResult result;

  bool matches(ClusterTask t, DateTime now) {
    if (node != null && t.node != node) return false;
    if (vmid != null && t.vmid != vmid) return false;
    if (type != null && t.type != type) return false;
    final since = switch (period) {
      TaskPeriod.day => now.subtract(const Duration(hours: 24)),
      TaskPeriod.week => now.subtract(const Duration(days: 7)),
      TaskPeriod.all => null,
    };
    if (since != null && t.startTime.isBefore(since)) return false;
    return switch (result) {
      TaskResult.any => true,
      TaskResult.ok => t.outcome == TaskOutcome.ok,
      TaskResult.warning => t.outcome == TaskOutcome.warning,
      TaskResult.failed => t.outcome == TaskOutcome.failed,
      TaskResult.running => t.outcome == TaskOutcome.running,
    };
  }
}

/// Cluster tasks, plus the longer history of the filtered node, deduplicated.
List<ClusterTask> mergeTasks(List<ClusterTask> cluster, List<ClusterTask> node) {
  final seen = <String>{};
  return [
    for (final t in [...cluster, ...node])
      if (seen.add(t.upid)) t,
  ]..sort((a, b) => b.startTime.compareTo(a.startTime));
}

/// Task center: recent tasks of the cluster, filterable by node, instance,
/// period, type and result. Every row opens the task log.
class TasksPage extends ConsumerStatefulWidget {
  const TasksPage({super.key, this.node, this.vmid});
  final String? node;
  final int? vmid;

  @override
  ConsumerState<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends ConsumerState<TasksPage> {
  late TaskFilter _filter = TaskFilter(node: widget.node, vmid: widget.vmid);

  void _set(TaskFilter f) => setState(() => _filter = f);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.tasksTitle)),
      body: SessionGate(
        child: Consumer(
          builder: (context, ref, _) {
            final tasks = ref.watch(recentTasksProvider);
            final nodeTasks = _filter.node == null ? null : ref.watch(nodeTasksProvider(_filter.node!)).value;
            final overview = ref.watch(overviewProvider).value?.value;
            return AsyncView(
              value: tasks,
              onRetry: () => ref.invalidate(recentTasksProvider),
              builder: (context, list, banner) {
                final all = mergeTasks(list, nodeTasks ?? const []);
                final now = DateTime.now();
                final shown = all.where((t) => _filter.matches(t, now)).toList();
                final types = {for (final t in all) t.type}.toList()
                  ..sort((a, b) => context.taskTitle(a).compareTo(context.taskTitle(b)));
                final nodes = {...?overview?.nodes.map((n) => n.name), for (final t in all) t.node}.toList()..sort();
                final vmids = {for (final t in all) ?t.vmid}.toList()..sort();
                String guestName(int v) => overview?.guestById(v)?.name ?? 'ID $v';
                return PageList(
                  onRefresh: () async {
                    if (_filter.node != null) ref.invalidate(nodeTasksProvider(_filter.node!));
                    await refreshProvider(ref, recentTasksProvider.future);
                  },
                  children: [
                    ?banner,
                    Row(
                      children: [
                        Expanded(
                          child: PickerField(
                            label: l.node,
                            value: _filter.node ?? l.filterAll,
                            icon: LucideIcons.server,
                            onTap: () async {
                              final p = await showChoiceList<String?>(
                                context,
                                title: l.node,
                                options: [(null, l.filterAll), for (final n in nodes) (n, n)],
                                selected: _filter.node,
                              );
                              if (p != null) {
                                _set(
                                  TaskFilter(
                                    node: p.$1,
                                    vmid: _filter.vmid,
                                    type: _filter.type,
                                    period: _filter.period,
                                    result: _filter.result,
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PickerField(
                            label: l.instance,
                            value: _filter.vmid == null ? l.filterAll : guestName(_filter.vmid!),
                            icon: LucideIcons.box,
                            onTap: () async {
                              final p = await showChoiceList<int?>(
                                context,
                                title: l.instance,
                                options: [(null, l.filterAll), for (final v in vmids) (v, '${guestName(v)} ($v)')],
                                selected: _filter.vmid,
                              );
                              if (p != null) {
                                _set(
                                  TaskFilter(
                                    node: _filter.node,
                                    vmid: p.$1,
                                    type: _filter.type,
                                    period: _filter.period,
                                    result: _filter.result,
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: PickerField(
                            label: l.taskType,
                            value: _filter.type == null ? l.filterAll : context.taskTitle(_filter.type!),
                            icon: LucideIcons.listChecks,
                            onTap: () async {
                              final p = await showChoiceList<String?>(
                                context,
                                title: l.taskType,
                                options: [(null, l.filterAll), for (final t in types) (t, context.taskTitle(t))],
                                selected: _filter.type,
                              );
                              if (p != null) {
                                _set(
                                  TaskFilter(
                                    node: _filter.node,
                                    vmid: _filter.vmid,
                                    type: p.$1,
                                    period: _filter.period,
                                    result: _filter.result,
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PickerField(
                            label: l.taskResult,
                            value: _resultLabel(context, _filter.result),
                            icon: LucideIcons.circleCheck,
                            onTap: () async {
                              final p = await showChoiceList<TaskResult>(
                                context,
                                title: l.taskResult,
                                options: [for (final r in TaskResult.values) (r, _resultLabel(context, r))],
                                selected: _filter.result,
                              );
                              if (p != null) {
                                _set(
                                  TaskFilter(
                                    node: _filter.node,
                                    vmid: _filter.vmid,
                                    type: _filter.type,
                                    period: _filter.period,
                                    result: p.$1,
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    ChoiceSegments<TaskPeriod>(
                      showSelectedIcon: false,
                      choices: [
                        Choice(TaskPeriod.day, l.period24Hours),
                        Choice(TaskPeriod.week, l.period7Days),
                        Choice(TaskPeriod.all, l.filterAll),
                      ],
                      selected: _filter.period,
                      onChanged: (p) => _set(
                        TaskFilter(
                          node: _filter.node,
                          vmid: _filter.vmid,
                          type: _filter.type,
                          period: p,
                          result: _filter.result,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (shown.isEmpty)
                      Card(
                        child: EmptyHint(icon: LucideIcons.listChecks, text: context.l10n.noTasks),
                      )
                    else
                      ListCard(
                        children: [
                          for (final t in shown.take(150))
                            TaskRow(task: t, guestName: overview?.guestById(t.vmid ?? -1)?.name),
                        ],
                      ),
                    const SizedBox(height: 8),
                    Text(l.tasksHistoryNote, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  String _resultLabel(BuildContext context, TaskResult r) {
    final l = context.l10n;
    return switch (r) {
      TaskResult.any => l.filterAll,
      TaskResult.ok => l.outcomeOk,
      TaskResult.warning => l.outcomeWarning,
      TaskResult.failed => l.outcomeFailed,
      TaskResult.running => l.outcomeRunning,
    };
  }
}
