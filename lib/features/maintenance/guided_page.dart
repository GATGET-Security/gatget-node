import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/maintenance_providers.dart';
import '../../app/maintenance_summary.dart';
import '../../app/providers.dart';
import '../../core/maintenance/maintenance.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/maintenance_labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../provisioning/form_widgets.dart';
import '../session/session_gate.dart';
import 'install_flow.dart';
import 'job_view.dart';

/// Whether the app itself can install this system's updates right now.
bool canUpdateInOrder(SystemState s) =>
    s.packageStatus == MaintenanceStatus.updates &&
    (s.known == null || s.needsSetup) &&
    (s.report?.packageManager.installable ?? false);

/// Updates several systems one after the other. Each system is shown and
/// confirmed on its own; the next one starts only when the previous one
/// ended and the user goes on. Closing the page stops the sequence, never
/// a running update.
class GuidedMaintenancePage extends ConsumerStatefulWidget {
  const GuidedMaintenancePage({super.key});

  @override
  ConsumerState<GuidedMaintenancePage> createState() => _GuidedMaintenancePageState();
}

class _GuidedMaintenancePageState extends ConsumerState<GuidedMaintenancePage> {
  late final String? _server = ref.read(activeServerProvider)?.id;
  Set<String>? _deselected = {};
  List<MaintenanceTarget> _queue = const [];
  int _index = 0;

  /// Job per target key; `null` value = skipped.
  final _jobs = <String, String?>{};
  bool _busy = false;

  bool get _selecting => _queue.isEmpty;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final same = ref.watch(activeServerProvider.select((s) => s?.id)) == _server;
    return Scaffold(
      appBar: AppBar(title: Text(l.mntGuidedTitle)),
      body: !same
          ? Center(
              child: EmptyHint(icon: LucideIcons.serverOff, text: l.mntJobOtherServer),
            )
          : SessionGate(proxmox: false, child: _selecting ? _selection(context) : _run(context)),
    );
  }

  Widget _selection(BuildContext context) {
    final l = context.l10n;
    final systems = (ref.watch(maintenanceSummaryProvider).value?.systems ?? const <SystemState>[])
        .where(canUpdateInOrder)
        .toList();
    // Hosts last: their guests are done before the host may need a restart.
    int rank(SystemState s) => s.target.kind == SystemKind.node ? 1 : 0;
    systems.sort((a, b) => rank(a).compareTo(rank(b)));
    final deselected = _deselected ??= {};
    final chosen = [
      for (final s in systems)
        if (!deselected.contains(s.target.key)) s.target,
    ];
    return PageList(
      children: [
        FormNotice(text: l.mntGuidedHint),
        if (systems.isEmpty)
          Card(
            child: EmptyHint(icon: LucideIcons.circleCheck, text: l.mntFilterEmpty),
          )
        else
          ListCard(
            children: [
              for (final s in systems)
                CheckboxListTile(
                  value: !deselected.contains(s.target.key),
                  onChanged: (v) =>
                      setState(() => v ?? false ? deselected.remove(s.target.key) : deselected.add(s.target.key)),
                  title: Text(s.target.name),
                  subtitle: Text(
                    [
                      context.systemCode(s.target),
                      l.updatesCount(s.updateCount),
                      if (s.securityCount > 0) l.mntSecurityCount(s.securityCount),
                    ].join(' · '),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: chosen.isEmpty ? null : () => setState(() => _queue = chosen),
          child: Text(l.mntGuidedStart(chosen.length)),
        ),
      ],
    );
  }

  Widget _run(BuildContext context) {
    final l = context.l10n;
    final records = ref.watch(maintenanceViewProvider);
    final done = _index >= _queue.length;
    final target = done ? null : _queue[_index];
    final jobId = target == null ? null : _jobs[target.key];
    final job = jobId == null ? null : records.job(jobId);
    final finished = job != null && !job.isOpen;
    final failed = finished && job.result != JobResult.succeeded;
    return PageList(
      children: [
        LinearProgressIndicator(value: _index / _queue.length, minHeight: 6, borderRadius: BorderRadius.circular(3)),
        const SizedBox(height: 14),
        ListCard(
          children: [
            for (final (i, t) in _queue.indexed)
              () {
                final id = _jobs[t.key];
                final j = id == null ? null : records.job(id);
                final skipped = _jobs.containsKey(t.key) && id == null;
                return NavRow(
                  leading: Icon(
                    j != null
                        ? jobIcon(j.result)
                        : skipped
                        ? LucideIcons.skipForward
                        : i == _index
                        ? LucideIcons.arrowRight
                        : LucideIcons.circle,
                    size: 21,
                    color: j != null ? jobColor(context, j.result) : (i == _index ? null : context.colors.textMuted),
                  ),
                  title: t.name,
                  subtitle: j != null
                      ? context.jobResult(j.result, failure: j.failure, kind: j.kind).title
                      : skipped
                      ? l.mntGuidedSkipped
                      : context.systemCode(t),
                  showChevron: false,
                );
              }(),
          ],
        ),
        const SizedBox(height: 14),
        if (done) ...[
          SectionCard(
            title: l.mntGuidedDone,
            icon: LucideIcons.circleCheck,
            child: Text(l.mntGuidedDoneHint, style: context.text.bodyMedium),
          ),
          const SizedBox(height: 14),
          FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.close)),
        ] else if (job != null) ...[
          JobProgress(key: ValueKey(job.id), target: target!, job: job, compact: true),
          const SizedBox(height: 14),
          if (failed) FormNotice(text: l.mntGuidedStopped, warning: true),
          FilledButton(
            onPressed: finished ? () => setState(() => _index++) : null,
            child: Text(
              !finished
                  ? l.mntGuidedWaiting
                  : _index == _queue.length - 1
                  ? l.mntGuidedFinish
                  : failed
                  ? l.mntGuidedContinue
                  : l.mntGuidedNext(_queue[_index + 1].name),
            ),
          ),
        ] else ...[
          FilledButton.icon(
            onPressed: _busy ? null : () => unawaited(_install(target!)),
            icon: _busy
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.2))
                : const Icon(LucideIcons.packageCheck, size: 20),
            label: Text(l.mntGuidedInstall(target!.name)),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                    _jobs[target.key] = null;
                    _index++;
                  }),
            child: Text(l.mntGuidedSkip),
          ),
        ],
      ],
    );
  }

  Future<void> _install(MaintenanceTarget target) async {
    setState(() => _busy = true);
    try {
      final job = await confirmAndInstall(context, ref, target);
      if (!mounted) return;
      if (job != null) {
        setState(() => _jobs[target.key] = job.id);
      } else {
        // Nothing left to install after the fresh check: go on.
        final report = ref.read(maintenanceViewProvider).reports[target.key];
        if (report != null && report.updates.isEmpty && report.problems.isEmpty) {
          setState(() {
            _jobs[target.key] = null;
            _index++;
          });
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
