import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/repository.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/status.dart';

/// Status of one task, polled while it runs.
final taskStatusProvider = FutureProvider.autoDispose.family<TaskStatus, ({String node, String upid})>((ref, t) async {
  final repo = ref.watch(repositoryProvider);
  final status = await repo.taskStatus(t.node, t.upid);
  if (status.running) {
    final timer = Timer(const Duration(milliseconds: 1500), ref.invalidateSelf);
    ref.onDispose(timer.cancel);
  }
  return status;
});

/// Effective privileges on an ACL path, e.g. `/vms/100`.
final permissionsProvider = FutureProvider.autoDispose.family<PermissionSet, String>((ref, path) async {
  final repo = ref.watch(repositoryProvider);
  try {
    return await repo.permissions(path);
  } on ProxmoxException {
    // Unknown: let the server decide when the action is attempted.
    return PermissionSet.all;
  }
});

/// Whether the user may do something on [path]. `true` while loading, so
/// buttons do not flicker; the server enforces permissions in any case.
bool hasPrivileges(WidgetRef ref, String path, List<String> privileges) {
  final p = ref.watch(permissionsProvider(path)).value;
  return p == null || p.hasAll(privileges);
}

/// Starts an action and follows its Proxmox task.
///
/// Returns true only once Proxmox reported the task as finished with `OK`
/// (or `WARNINGS`). Errors before the task starts (validation, permissions,
/// lock) are shown in a dialog with the server's message.
Future<bool> runTask(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required String node,
  required Future<String?> Function(ProxmoxRepository repo) start,
  int? vmid,
  String pendingLabel = 'task',
  String? successMessage,
  void Function(ProviderContainer container)? onFinished,
  bool showProgress = true,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l = context.l10n;
  final navContext = Navigator.of(context, rootNavigator: true).context;
  final repo = container.read(repositoryProvider);
  Haptics.tap(ref);

  final String? upid;
  try {
    upid = await start(repo);
  } on Object catch (e) {
    Haptics.taskFinished(container, ok: false);
    if (navContext.mounted) await showErrorDetails(navContext, e, title: l.taskFailedTitle(title));
    return false;
  }

  void finished() {
    onFinished?.call(container);
    container.invalidate(recentTasksProvider);
  }

  // Some calls (config updates) are synchronous: a 200 response is the
  // confirmation.
  if (upid == null) {
    finished();
    Haptics.taskFinished(container, ok: true);
    messenger?.showSnackBar(SnackBar(content: Text(successMessage ?? l.taskSucceeded(title))));
    return true;
  }

  final pending = container.read(pendingActionsProvider.notifier);
  if (vmid != null) pending.start(vmid, pendingLabel);
  if (showProgress && navContext.mounted) {
    unawaited(showTaskProgress(navContext, node: node, upid: upid, title: title));
  }
  TaskStatus? status;
  Object? error;
  try {
    status = await waitForTask(
      repo,
      node,
      upid,
      interval: const Duration(milliseconds: 1200),
      timeout: const Duration(hours: 6),
    );
  } on Object catch (e) {
    error = e;
  } finally {
    if (vmid != null) pending.finish(vmid);
    finished();
  }

  final ok = status != null && (status.outcome == TaskOutcome.ok || status.outcome == TaskOutcome.warning);
  Haptics.taskFinished(container, ok: ok);
  final String text;
  if (ok) {
    text = successMessage ?? l.taskSucceeded(title);
  } else if (status != null && status.running) {
    text = l.taskStillRunning(title);
  } else if (status != null) {
    text = l.taskFailed(title, status.exitStatus ?? '');
  } else {
    text = l.taskUnknown(title);
  }
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        duration: Duration(seconds: ok ? 4 : 8),
        action: SnackBarAction(
          label: l.taskLog,
          onPressed: () {
            if (navContext.mounted) unawaited(showTaskProgress(navContext, node: node, upid: upid!, title: title));
          },
        ),
      ),
    );
  if (error != null && !ok && navContext.mounted && status == null) {
    // Lost track of the task (e.g. connection gone): say so honestly.
    await showErrorDetails(navContext, error, title: l.taskUnknown(title));
  }
  return ok;
}

/// Dialog with the localized error title, the server's message and any
/// per-field validation errors.
Future<void> showErrorDetails(BuildContext context, Object error, {String? title}) {
  final d = describeError(context, error);
  final fields = error is ProxmoxApiException ? error.fieldErrors : const <String, String>{};
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(errorIcon(error), color: context.colors.danger),
      title: Text(title ?? d.title),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title != null) Text(d.title, style: context.text.titleSmall),
            const SizedBox(height: 6),
            SelectableText(d.hint),
            for (final e in fields.entries) ...[
              const SizedBox(height: 8),
              SelectableText('${e.key}: ${e.value}', style: context.text.bodySmall),
            ],
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.l10n.close))],
    ),
  );
}

Future<void> showTaskProgress(
  BuildContext context, {
  required String node,
  required String upid,
  required String title,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => TaskProgressSheet(node: node, upid: upid, title: title),
);

/// Live view of a running task: status header and the task log, refreshed
/// until Proxmox reports the end.
class TaskProgressSheet extends ConsumerWidget {
  const TaskProgressSheet({super.key, required this.node, required this.upid, required this.title});

  final String node;
  final String upid;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final key = (node: node, upid: upid);
    final status = ref.watch(taskStatusProvider(key));
    final log = ref.watch(taskLogProvider(key));
    final s = status.value;
    final outcome = s?.outcome ?? TaskOutcome.running;
    final statusText = switch (outcome) {
      TaskOutcome.running => l.taskRunning,
      TaskOutcome.ok => l.taskOk,
      TaskOutcome.warning => l.taskWarnings(s?.exitStatus ?? ''),
      TaskOutcome.failed => l.taskFailedStatus(s?.exitStatus ?? ''),
    };
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.95,
      builder: (context, controller) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
                  child: outcome == TaskOutcome.running
                      ? const SizedBox.square(
                          key: ValueKey('spin'),
                          dimension: 26,
                          child: CircularProgressIndicator(strokeWidth: 2.6),
                        )
                      : OutcomeIcon(outcome, key: ValueKey(outcome), size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: context.text.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        statusText,
                        style: context.text.bodySmall?.copyWith(
                          color: outcome == TaskOutcome.failed ? c.danger : c.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (outcome == TaskOutcome.running) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              decoration: BoxDecoration(color: c.terminalBackground, borderRadius: BorderRadius.circular(12)),
              child: AsyncView(
                value: log,
                builder: (context, lines, _) => lines.isEmpty
                    ? Center(
                        child: Text(
                          l.taskLogEmpty,
                          style: TextStyle(color: c.terminalForeground.withValues(alpha: 0.6)),
                        ),
                      )
                    : ListView.builder(
                        controller: controller,
                        padding: const EdgeInsets.all(12),
                        itemCount: lines.length,
                        itemBuilder: (_, i) => SelectableText(
                          lines[i].text,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            height: 1.35,
                            color: lines[i].text.startsWith('TASK ERROR') ? c.danger : c.terminalForeground,
                          ),
                        ),
                      ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      outcome == TaskOutcome.running ? l.taskContinuesInBackground : '',
                      style: context.text.bodySmall?.copyWith(color: c.textMuted),
                    ),
                  ),
                  FilledButton.tonal(onPressed: () => Navigator.of(context).pop(), child: Text(l.close)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small reusable hint shown instead of an action the user may not perform.
class NoPermissionHint extends StatelessWidget {
  const NoPermissionHint({super.key, required this.privilege});
  final String privilege;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(LucideIcons.lock, size: 16, color: context.colors.textMuted),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          context.l10n.missingPrivilege(privilege),
          style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
        ),
      ),
    ],
  );
}

/// Shown as subtitle when an action is disabled for lack of privileges.
String? privilegeHint(BuildContext context, bool allowed, String privilege) =>
    allowed ? null : context.l10n.missingPrivilege(privilege);
