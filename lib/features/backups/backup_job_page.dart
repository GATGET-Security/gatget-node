import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/backups/backup_overview.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/choice_segments.dart';
import '../../ui/widgets/guest_icon.dart';
import '../provisioning/form_widgets.dart';
import '../tasks/task_runner.dart';
import 'backup_labels.dart';
import 'backups_page.dart' show showChoiceList;

Future<void> openBackupJobPage(
  BuildContext context, {
  required BackupOverview data,
  required ClusterOverview cluster,
  BackupJob? job,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute<void>(
    builder: (_) => BackupJobPage(data: data, cluster: cluster, job: job),
  ),
);

/// Schedule presets in Proxmox calendar-event syntax.
const _presets = ['03:00', 'mon..fri 03:00', 'sun 03:00', '*/6:00'];

/// Creates or edits a backup job (`/cluster/backup`).
class BackupJobPage extends ConsumerStatefulWidget {
  const BackupJobPage({super.key, required this.data, required this.cluster, this.job});

  final BackupOverview data;
  final ClusterOverview cluster;
  final BackupJob? job;

  @override
  ConsumerState<BackupJobPage> createState() => _BackupJobPageState();
}

class _BackupJobPageState extends ConsumerState<BackupJobPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _schedule;
  late final TextEditingController _pool;
  late final TextEditingController _comment;
  late final List<TextEditingController> _keep;
  late String? _storage;
  late bool _enabled;
  late BackupSelection _selection;
  late Set<int> _vmids;
  late Set<int> _exclude;
  late String? _node;
  late String _mode;
  late String _compress;
  late bool _ownRetention;
  late bool _keepAll;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final spec = widget.job?.toSpec();
    _schedule = TextEditingController(text: spec?.schedule ?? _presets.first)..addListener(_changed);
    _pool = TextEditingController(text: spec?.pool ?? '');
    _comment = TextEditingController(text: spec?.comment ?? '');
    final r = spec?.retention;
    _keep = [
      for (final v in r?.counts ?? List<int?>.filled(6, null)) TextEditingController(text: v == null ? '' : '$v'),
    ];
    _storage = spec?.storage ?? widget.data.storages.firstOrNull?.name;
    _enabled = spec?.enabled ?? true;
    _selection = spec?.selection ?? BackupSelection.all;
    _vmids = {...?spec?.vmids};
    _exclude = {...?spec?.exclude};
    _node = spec?.node;
    _mode = spec?.mode ?? 'snapshot';
    _compress = spec?.compress ?? 'zstd';
    _ownRetention = r != null;
    _keepAll = r?.keepAll ?? false;
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _schedule.dispose();
    _pool.dispose();
    _comment.dispose();
    for (final c in _keep) {
      c.dispose();
    }
    super.dispose();
  }

  RetentionPolicy? get _retention {
    if (!_ownRetention) return null;
    if (_keepAll) return const RetentionPolicy(keepAll: true);
    int? n(int i) {
      final v = int.tryParse(_keep[i].text.trim());
      return v == null || v <= 0 ? null : v;
    }

    return RetentionPolicy(last: n(0), hourly: n(1), daily: n(2), weekly: n(3), monthly: n(4), yearly: n(5));
  }

  BackupJobSpec get _spec => BackupJobSpec(
    schedule: _schedule.text.trim(),
    storage: _storage ?? '',
    enabled: _enabled,
    selection: _selection,
    vmids: _vmids.toList()..sort(),
    exclude: _exclude.toList()..sort(),
    pool: _pool.text.trim().isEmpty ? null : _pool.text.trim(),
    node: _node,
    mode: _mode,
    compress: _compress,
    retention: _retention,
    comment: _comment.text,
  );

  BackupStorage? get _target => _storage == null ? null : widget.data.storageNamed(_storage!);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final guests = widget.cluster.realGuests.toList()..sort((a, b) => a.vmid.compareTo(b.vmid));
    final schedule = CalendarSchedule.tryParse(_schedule.text);
    final time = widget.data.nodeTimes[_node ?? widget.data.nodes.firstOrNull];
    final now = DateTime.now().toUtc();
    final nextRuns = <DateTime>[];
    if (schedule != null) {
      var t = now;
      for (var i = 0; i < 3; i++) {
        final n = schedule.next(t, offset: time?.offset ?? Duration.zero);
        if (n == null) break;
        nextRuns.add(n);
        t = n;
      }
    }
    final retention = _retention;
    final muted = context.text.bodySmall?.copyWith(color: c.textMuted);

    return Scaffold(
      appBar: AppBar(title: Text(widget.job == null ? l.backupJobNew : l.backupJobEdit)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            FormSection(
              title: l.backupScheduleLabel,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in _presets)
                      ChoiceChip(
                        label: Text(_presetLabel(context, p)),
                        selected: _schedule.text.trim() == p,
                        onSelected: (_) => _schedule.text = p,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _schedule,
                  decoration: InputDecoration(labelText: l.backupScheduleCustom, helperText: l.backupScheduleHelp),
                  style: const TextStyle(fontFamily: 'monospace'),
                  validator: (v) => (v ?? '').trim().isEmpty ? l.required : null,
                ),
                const SizedBox(height: 8),
                if (schedule == null)
                  Text(l.backupSchedulePreviewUnavailable, style: muted)
                else
                  Text(l.backupNextRuns(nextRuns.map((t) => context.when(t.toLocal())).join(' · ')), style: muted),
                if (time != null) Text(l.backupScheduleZone(time.timezone), style: muted),
              ],
            ),
            FormSection(
              title: l.storage,
              children: [
                PickerField(
                  label: l.backupTarget,
                  value: _storage,
                  icon: LucideIcons.hardDrive,
                  helper: _target == null ? null : context.storageKindLabel(_target!),
                  error: _storage == null ? l.required : null,
                  onTap: () async {
                    final picked = await showChoiceList<String>(
                      context,
                      title: l.backupTarget,
                      options: [
                        for (final s in widget.data.storages) (s.name, '${s.name} · ${context.storageKindLabel(s)}'),
                      ],
                      selected: _storage ?? '',
                    );
                    if (picked != null) setState(() => _storage = picked.$1);
                  },
                ),
                if (_target != null && spaceWarning(_target, const []) != SpaceWarning.none)
                  FormNotice(text: context.spaceLabel(spaceWarning(_target, const [])), warning: true),
              ],
            ),
            FormSection(
              title: l.backupSelection,
              children: [
                ChoiceSegments<BackupSelection>(
                  choices: [
                    Choice(BackupSelection.all, l.backupSelectAll),
                    Choice(BackupSelection.include, l.backupSelectInclude),
                    Choice(BackupSelection.pool, l.backupSelectPool),
                  ],
                  selected: _selection,
                  onChanged: (s) => setState(() => _selection = s),
                ),
                const SizedBox(height: 10),
                if (_selection == BackupSelection.pool)
                  TextFormField(
                    controller: _pool,
                    decoration: InputDecoration(labelText: l.backupPoolName),
                    validator: (v) =>
                        _selection == BackupSelection.pool && (v ?? '').trim().isEmpty ? l.required : null,
                  )
                else ...[
                  Text(_selection == BackupSelection.all ? l.backupExcludeHint : l.backupIncludeHint, style: muted),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final g in guests)
                        FilterChip(
                          avatar: GuestIcon(g, size: 18),
                          label: Text('${g.name} (${g.vmid})'),
                          selected: (_selection == BackupSelection.all ? _exclude : _vmids).contains(g.vmid),
                          onSelected: (on) => setState(() {
                            final set = _selection == BackupSelection.all ? _exclude : _vmids;
                            on ? set.add(g.vmid) : set.remove(g.vmid);
                          }),
                        ),
                    ],
                  ),
                  if (_selection == BackupSelection.include && _vmids.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(l.backupPickAtLeastOne, style: TextStyle(color: c.danger)),
                    ),
                ],
                const SizedBox(height: 10),
                PickerField(
                  label: l.node,
                  value: _node ?? l.backupAllNodes,
                  icon: LucideIcons.server,
                  onTap: () async {
                    final nodes = {...widget.data.nodes, ...widget.cluster.nodes.map((n) => n.name)}.toList()..sort();
                    final picked = await showChoiceList<String?>(
                      context,
                      title: l.node,
                      options: [(null, l.backupAllNodes), for (final n in nodes) (n, n)],
                      selected: _node,
                    );
                    if (picked != null) setState(() => _node = picked.$1);
                  },
                ),
              ],
            ),
            FormSection(
              title: l.mode,
              children: [
                ChoiceSegments<String>(
                  choices: [
                    Choice('snapshot', l.backupModeSnapshot),
                    Choice('suspend', l.backupModeSuspend),
                    Choice('stop', l.backupModeStop),
                  ],
                  selected: _mode,
                  onChanged: (m) => setState(() => _mode = m),
                ),
                if (!(_target?.isPbs ?? false)) ...[
                  const SizedBox(height: 10),
                  ChoiceSegments<String>(
                    showSelectedIcon: false,
                    choices: const [
                      Choice('zstd', 'ZSTD'),
                      Choice('lzo', 'LZO'),
                      Choice('gzip', 'GZIP'),
                      Choice('0', '–'),
                    ],
                    selected: _compress,
                    onChanged: (v) => setState(() => _compress = v),
                  ),
                ],
              ],
            ),
            FormSection(
              title: l.retention,
              hint: l.retentionHint,
              children: [
                SwitchRow(
                  title: l.retentionOwn,
                  subtitle: _ownRetention ? null : l.retentionFromStorage,
                  value: _ownRetention,
                  onChanged: (v) => setState(() => _ownRetention = v),
                ),
                if (_ownRetention) ...[
                  SwitchRow(title: l.retentionKeepAll, value: _keepAll, onChanged: (v) => setState(() => _keepAll = v)),
                  if (!_keepAll)
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final (i, label) in [
                          l.keepLast,
                          l.keepHourly,
                          l.keepDaily,
                          l.keepWeekly,
                          l.keepMonthly,
                          l.keepYearly,
                        ].indexed)
                          SizedBox(
                            width: 104,
                            child: TextFormField(
                              controller: _keep[i],
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(labelText: label, isDense: true),
                              onChanged: (_) => setState(() {}),
                              validator: (v) {
                                final t = (v ?? '').trim();
                                if (t.isEmpty) return null;
                                final n = int.tryParse(t);
                                return n == null || n < 0 || n > 9999 ? l.invalidNumber : null;
                              },
                            ),
                          ),
                      ],
                    ),
                  if (!_keepAll && (retention?.isEmpty ?? true))
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(l.retentionEmpty, style: TextStyle(color: c.warning)),
                    ),
                ],
              ],
            ),
            FormSection(
              title: l.backupJobOptions,
              children: [
                SwitchRow(title: l.enabled, value: _enabled, onChanged: (v) => setState(() => _enabled = v)),
                TextFormField(
                  controller: _comment,
                  maxLength: 120,
                  decoration: InputDecoration(labelText: l.backupComment),
                ),
              ],
            ),
            FilledButton.icon(
              onPressed: _busy ? null : () => unawaited(_save()),
              icon: const Icon(LucideIcons.save, size: 20),
              label: Text(l.save),
            ),
          ],
        ),
      ),
    );
  }

  String _presetLabel(BuildContext context, String p) {
    final l = context.l10n;
    return switch (p) {
      '03:00' => l.schedulePresetDaily,
      'mon..fri 03:00' => l.schedulePresetWeekdays,
      'sun 03:00' => l.schedulePresetWeekly,
      _ => l.schedulePresetSixHours,
    };
  }

  Future<void> _save() async {
    if (_busy) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    if (_ownRetention && !_keepAll && (_retention?.isEmpty ?? true)) {
      context.showSnack(context.l10n.retentionEmpty, error: true);
      return;
    }
    // Frozen now: what is sent is exactly what the form showed.
    final spec = _spec;
    if (!spec.isValid) {
      context.showSnack(context.l10n.backupPickAtLeastOne, error: true);
      return;
    }
    final l = context.l10n;
    final job = widget.job;
    final serverId = activeServerId(ref);
    setState(() => _busy = true);
    final ok = await runTask(
      context,
      ref,
      title: job == null ? l.backupJobNew : l.backupJobEdit,
      node: spec.node ?? '',
      serverId: serverId,
      actionKey: 'backupjob|${job?.id ?? 'new'}',
      start: (repo) async {
        if (job == null) {
          await repo.createBackupJob(spec);
        } else {
          await repo.updateBackupJob(job.id, spec);
        }
        return null;
      },
      successMessage: l.backupJobSaved,
      onFinished: invalidateBackups,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop();
  }
}
