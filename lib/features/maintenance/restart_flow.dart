import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/restart_providers.dart';
import '../../core/maintenance/maintenance.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/maintenance/target.dart';
import '../../data/ssh/ssh_session.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/labels.dart';
import '../../ui/maintenance_labels.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../provisioning/form_widgets.dart';
import '../terminal/ssh_prompts.dart';

/// Restarts [target]: shows what is affected, asks, sends the request once,
/// and follows it until the system has proven that it restarted. The one way
/// to restart anything in the app; while a restart is under way it shows its
/// progress instead of asking again.
Future<void> confirmAndRestart(BuildContext context, WidgetRef ref, MaintenanceTarget target) async {
  await showAppSheet<void>(
    context: context,
    builder: (_) => _RestartSheet(target: target),
  );
}

/// "Restart now", or the state of a restart under way.
class RestartButton extends ConsumerWidget {
  const RestartButton({super.key, required this.target, this.urgent = true, this.compact = false});
  final MaintenanceTarget target;

  /// Confirmed need, not just a recommendation.
  final bool urgent;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final active = ref.watch(restartProvider.select((r) => r[target.key]?.phase.isActive ?? false));
    void open() => unawaited(confirmAndRestart(context, ref, target));
    final label = Text(active ? l.rstActive : l.rstNow);
    if (compact) return FilledButton.tonal(onPressed: open, child: label);
    final icon = active
        ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.2))
        : const Icon(LucideIcons.rotateCw, size: 18);
    if (!urgent) return OutlinedButton.icon(onPressed: open, icon: icon, label: label);
    final c = context.colors.warning;
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: c,
        side: BorderSide(color: c),
      ),
      onPressed: open,
      icon: icon,
      label: label,
    );
  }
}

/// Restart under way, or how the last one ended; nothing otherwise.
class RestartCard extends ConsumerWidget {
  const RestartCard({super.key, required this.target});
  final MaintenanceTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(restartProvider.select((r) => r[target.key]));
    if (p == null) return const SizedBox.shrink();
    final text = describeRestart(context, p);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ListCard(
        children: [
          NavRow(
            leading: _PhaseIcon(p.phase, size: 21, hangs: p.hangs),
            title: text.title,
            subtitle: p.overdue && !p.hangs ? context.l10n.rstOverdue : text.hint,
            trailing: p.phase.isActive
                ? null
                : IconButton(
                    tooltip: context.l10n.close,
                    icon: const Icon(LucideIcons.x, size: 18),
                    onPressed: () => ref.read(restartProvider.notifier).dismiss(target.key),
                  ),
            showChevron: p.phase.isActive,
            onTap: p.phase == RestartPhase.done ? null : () => unawaited(confirmAndRestart(context, ref, target)),
          ),
        ],
      ),
    );
  }
}

({String title, String hint}) describeRestart(BuildContext context, RestartProgress p) {
  final l = context.l10n;
  final host = p.target.kind == SystemKind.node;
  if (p.hangs) return (title: l.rstHangs, hint: l.rstHangsHint(p.target.name));
  return switch (p.phase) {
    RestartPhase.requesting => (title: l.rstRequesting, hint: l.rstTarget(p.target.name)),
    RestartPhase.stopping => (title: l.rstStopping, hint: host ? l.rstStoppingNodeHint : l.rstStoppingHint),
    RestartPhase.offline => (title: l.rstOffline, hint: l.rstOfflineHint),
    RestartPhase.done => (title: l.rstDone, hint: l.rstDoneHint(p.target.name)),
    RestartPhase.failed => (title: l.rstFailed, hint: _failure(context, p)),
    RestartPhase.withdrawn => (title: l.rstWithdrawn, hint: l.rstWithdrawnHint(p.target.name)),
    RestartPhase.notRestarted => (title: l.rstNotRestarted, hint: l.rstNotRestartedHint),
    RestartPhase.stayedOff => (title: l.rstStayedOff, hint: l.rstStayedOffHint(p.target.name)),
    RestartPhase.unreachable => (title: l.rstUnreachable, hint: l.rstUnreachableHint),
    RestartPhase.signInNeeded => (
      title: l.rstSignIn,
      hint: p.error == null ? l.rstSignInHint : describeError(context, p.error!).title,
    ),
  };
}

String _failure(BuildContext context, RestartProgress p) {
  final l = context.l10n;
  if (p.message case final message? when message.isNotEmpty) return '${l.rstFailedHint} $message';
  return switch (p.error) {
    RestartRefused(outcome: RestartOutcome.busy) => l.rstBlockBusy,
    RestartRefused(outcome: RestartOutcome.wrongSystem) => l.mntProblemWrongMachineHint,
    RestartRefused(outcome: RestartOutcome.notRoot) => l.mntProblemNotRootHint,
    final e? => describeError(context, e).hint,
    null => l.rstFailedHint,
  };
}

class _PhaseIcon extends StatelessWidget {
  const _PhaseIcon(this.phase, {required this.size, this.hangs = false});
  final RestartPhase phase;
  final double size;

  /// Nothing goes on until the user decides.
  final bool hangs;

  @override
  Widget build(BuildContext context) {
    if (hangs) return Icon(LucideIcons.circleAlert, size: size, color: context.colors.warning);
    if (phase.isActive) {
      return SizedBox.square(dimension: size, child: const CircularProgressIndicator(strokeWidth: 2.4));
    }
    final c = context.colors;
    final (icon, color) = switch (phase) {
      RestartPhase.done => (LucideIcons.circleCheck, c.success),
      RestartPhase.failed => (LucideIcons.circleX, c.danger),
      RestartPhase.signInNeeded => (LucideIcons.logIn, c.warning),
      RestartPhase.withdrawn => (LucideIcons.circleSlash, c.textMuted),
      _ => (LucideIcons.circleQuestionMark, c.warning),
    };
    return Icon(icon, size: size, color: color);
  }
}

class _RestartSheet extends ConsumerStatefulWidget {
  const _RestartSheet({required this.target});
  final MaintenanceTarget target;

  @override
  ConsumerState<_RestartSheet> createState() => _RestartSheetState();
}

class _RestartSheetState extends ConsumerState<_RestartSheet> {
  /// The server the user sees; a switch in between stops everything.
  late final String? _serverId = ref.read(activeServerProvider)?.id;
  final _typed = TextEditingController();
  RestartPreflight? _checked;
  Object? _error;
  bool _consent = false;

  /// A second check found something the user has not seen yet.
  bool _changed = false;

  /// The user is being asked whether to switch the container off.
  bool _askForce = false;
  bool _deciding = false;
  Object? _decisionError;

  MaintenanceTarget get _target => widget.target;
  bool get _isNode => _target.kind == SystemKind.node;

  @override
  void initState() {
    super.initState();
    final known = ref.read(restartProvider)[_target.key];
    if (known == null || !(known.phase.isActive || known.phase == RestartPhase.signInNeeded)) unawaited(_check());
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  SshPrompter get _prompter => DialogSshPrompter(() => mounted ? context : null);

  Future<void> _check() async {
    // An old result makes room for a new attempt.
    await Future<void>.value();
    if (!mounted) return;
    ref.read(restartProvider.notifier).dismiss(_target.key);
    setState(() {
      _checked = null;
      _error = null;
      _consent = false;
      _changed = false;
    });
    try {
      final checked = await ref.read(restartProvider.notifier).preflight(_target, prompter: _prompter);
      if (!mounted) return;
      final serverId = _serverId;
      // Proxmox works on a restart already: show it instead of asking again.
      if (checked.waiting != null && serverId != null) {
        ref.read(restartProvider.notifier).follow(_target, checked, serverId: serverId);
      }
      setState(() => _checked = checked);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _restart(RestartPreflight seen) async {
    final serverId = _serverId;
    Haptics.tap(ref);
    var checked = seen;
    if (seen.isOutdated) {
      // The sheet was open for a while; something may have started since.
      setState(() => _checked = null);
      try {
        checked = await ref.read(restartProvider.notifier).preflight(_target, prompter: _prompter);
      } on Object catch (e) {
        if (mounted) setState(() => _error = e);
        return;
      }
      if (!mounted) return;
      if (checked.isWorseThan(seen)) {
        return setState(() {
          _checked = checked;
          _consent = false;
          _changed = true;
        });
      }
    }
    final sent =
        serverId != null &&
        ref.read(restartProvider.notifier).restart(_target, checked, serverId: serverId, prompter: _prompter);
    // The situation changed since the check: look again instead of guessing.
    if (!sent) unawaited(_check());
  }

  Future<void> _decide(Future<void> Function(MaintenanceTarget) decision) async {
    Haptics.tap(ref);
    setState(() {
      _deciding = true;
      _decisionError = null;
    });
    try {
      await decision(_target);
    } on Object catch (e) {
      _decisionError = e;
    }
    if (mounted) {
      setState(() {
        _deciding = false;
        _askForce = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final server = ref.watch(activeServerProvider);
    final progress = ref.watch(restartProvider.select((r) => r[_target.key]));
    final same = server?.id == _serverId;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (progress == null)
                    Icon(LucideIcons.rotateCw, color: _isNode ? c.danger : c.warning)
                  else
                    _PhaseIcon(progress.phase, size: 24, hangs: progress.hangs),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          progress == null ? l.rstTitle(_target.name) : describeRestart(context, progress).title,
                          style: context.text.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            _target.name,
                            context.systemCode(_target),
                            if (_target.kind != SystemKind.ssh) ?server?.name,
                          ].join(' · '),
                          style: context.text.bodySmall?.copyWith(color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (!same)
                FormNotice(text: l.serverChangedAbort, warning: true)
              else if (progress != null && progress.hangs)
                ..._hangs(context)
              else if (progress != null)
                ..._progress(context, progress)
              else if (_error != null)
                ..._failed(context, _error!)
              else if (_checked == null) ...[
                LoadingPanel(message: l.rstChecking),
                OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
              ] else
                ..._confirm(context, _checked!),
            ],
          ),
        ),
      ),
    );
  }

  /// The container ignores the request. It is never switched off by itself:
  /// that takes a decision, and a second look at what it means.
  List<Widget> _hangs(BuildContext context) {
    final l = context.l10n;
    final danger = context.colors.danger;
    final restarts = ref.read(restartProvider.notifier);
    if (_askForce) {
      return [
        FormNotice(text: l.rstForceBody(_target.name), warning: true),
        const SizedBox(height: 8),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: danger, foregroundColor: Colors.white),
          onPressed: _deciding ? null : () => unawaited(_decide(restarts.force)),
          child: Text(l.rstForceNow),
        ),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: _deciding ? null : () => setState(() => _askForce = false), child: Text(l.back)),
      ];
    }
    final error = _decisionError;
    return [
      Text(l.rstHangsHint(_target.name), style: context.text.bodyMedium),
      if (error != null) ...[
        const SizedBox(height: 12),
        FormNotice(text: describeError(context, error).hint, warning: true),
      ],
      const SizedBox(height: 20),
      FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.rstKeepWaiting)),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: _deciding ? null : () => unawaited(_decide(restarts.withdraw)),
        child: Text(l.rstWithdraw),
      ),
      const SizedBox(height: 8),
      TextButton(
        style: TextButton.styleFrom(foregroundColor: danger),
        onPressed: _deciding ? null : () => setState(() => _askForce = true),
        child: Text(l.rstForce),
      ),
    ];
  }

  List<Widget> _progress(BuildContext context, RestartProgress p) {
    final l = context.l10n;
    final text = describeRestart(context, p);
    return [
      Text(text.hint, style: context.text.bodyMedium),
      if (p.overdue) ...[const SizedBox(height: 12), FormNotice(text: l.rstOverdue, warning: true)],
      if (p.phase.isActive) ...[
        const SizedBox(height: 12),
        const LinearProgressIndicator(minHeight: 4),
        const SizedBox(height: 10),
        Text(l.rstCanClose, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
      ],
      const SizedBox(height: 20),
      if (p.phase == RestartPhase.signInNeeded) ...[
        FilledButton(
          onPressed: () => unawaited(ref.read(restartProvider.notifier).look(_target, prompter: _prompter)),
          child: Text(l.mntSignIn),
        ),
        const SizedBox(height: 8),
      ],
      OutlinedButton(
        onPressed: () {
          if (p.phase == RestartPhase.done) ref.read(restartProvider.notifier).dismiss(_target.key);
          Navigator.of(context).pop();
        },
        child: Text(l.close),
      ),
    ];
  }

  List<Widget> _failed(BuildContext context, Object error) {
    final l = context.l10n;
    final text = describeError(context, error);
    return [
      FormNotice(text: '${text.title}\n${text.hint}', warning: true),
      FilledButton.tonal(onPressed: () => unawaited(_check()), child: Text(l.retry)),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
    ];
  }

  List<Widget> _confirm(BuildContext context, RestartPreflight p) {
    final l = context.l10n;
    final c = context.colors;
    String names(List<Guest> guests) => guests.map((g) => '${g.name} (${g.vmid})').join(', ');

    Widget line(IconData icon, String text, {Color? color}) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color ?? c.textMuted),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: context.text.bodyMedium)),
        ],
      ),
    );

    final need = restartPrivilege(_target);
    final blockers = [
      if (p.access == Access.denied)
        _target.kind == SystemKind.ssh ? l.mntProblemNotRootHint : l.rstBlockAccess(need.privilege, need.path),
      if (p.stopped) l.rstBlockStopped,
      if (p.otherRestart) l.rstBlockOther,
      if (p.updating.isNotEmpty) l.rstBlockUpdate(p.updating.join(', ')),
      if (p.busyWith != null && p.updating.isEmpty) l.rstBlockBusy,
      if (p.lock != null) l.rstBlockLock(p.lock!),
    ];
    if (p.blocked) {
      return [
        for (final b in blockers) FormNotice(text: b, warning: true),
        FilledButton.tonal(onPressed: () => unawaited(_check()), child: Text(l.rstCheckAgain)),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.close)),
      ];
    }

    final ready = (!p.needsConsent || _consent) && (!_isNode || _typed.text.trim() == _target.name);
    return [
      if (_changed) FormNotice(text: l.rstRecheck, warning: true),
      Text(switch (_target.kind) {
        SystemKind.node => l.rstNodeBody,
        SystemKind.lxc => l.rstBodyCt,
        _ => l.rstBody,
      }, style: context.text.bodyMedium),
      if (_isNode) ...[
        line(LucideIcons.layers, l.nodeRunningGuests(p.running.length), color: p.running.isEmpty ? null : c.warning),
        if (p.running.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 28, top: 2),
            child: Text(names(p.running), style: context.text.bodySmall?.copyWith(color: c.textMuted)),
          ),
        if (p.staysOff.isNotEmpty) line(LucideIcons.powerOff, l.rstStaysOff(names(p.staysOff)), color: c.warning),
        if (p.startUnknown.isNotEmpty)
          line(LucideIcons.circleQuestionMark, l.rstStaysOffUnknown(names(p.startUnknown)), color: c.warning),
        if (p.managed.isNotEmpty) line(LucideIcons.shieldCheck, l.rstManaged(names(p.managed))),
        if (p.quorumAtRisk) line(LucideIcons.triangleAlert, l.rstQuorum, color: c.danger),
        if (p.losesConnection) line(LucideIcons.wifiOff, l.nodeConnectionLost),
      ],
      if (p.tasks.isNotEmpty)
        line(
          LucideIcons.triangleAlert,
          l.rstTasks(
            [
              for (final t in p.tasks) [context.taskTitle(t.type), if (t.id?.isNotEmpty ?? false) t.id!].join(' '),
            ].join(', '),
          ),
          color: c.danger,
        ),
      if (p.blockedBy != null) line(LucideIcons.triangleAlert, l.rstInhibited(p.blockedBy!), color: c.danger),
      if (p.guestsBusy) line(LucideIcons.triangleAlert, l.rstGuestsBusy, color: c.danger),
      if (!p.tasksComplete) line(LucideIcons.circleQuestionMark, l.rstTasksPartly, color: c.warning),
      if (p.access == Access.unknown) line(LucideIcons.shieldQuestion, l.permissionUnknownNote),
      if (p.needsConsent) ...[
        const SizedBox(height: 10),
        SwitchRow(title: l.rstConsent, value: _consent, onChanged: (v) => setState(() => _consent = v)),
      ],
      if (_isNode) ...[
        const SizedBox(height: 16),
        TextField(
          controller: _typed,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: l.typeToConfirm(_target.name)),
        ),
      ],
      const SizedBox(height: 20),
      FilledButton(
        style: FilledButton.styleFrom(backgroundColor: _isNode ? c.danger : c.warning, foregroundColor: Colors.white),
        onPressed: ready ? () => unawaited(_restart(p)) : null,
        child: Text(l.rstNow),
      ),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
    ];
  }
}
