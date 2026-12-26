import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/container_files.dart';
import '../../app/share_providers.dart' show ShareHosts;
import '../../app/sync_providers.dart';
import '../../core/files/files.dart';
import '../../core/sync/sync.dart';
import '../../data/files/file_host.dart';
import '../../data/sync/sync_pair.dart';
import '../../ui/context_ext.dart';
import '../../ui/sync_labels.dart';
import '../../ui/widgets/choice_segments.dart';
import '../../ui/widgets/choice_sheet.dart';
import '../provisioning/form_widgets.dart';
import 'folder_picker_page.dart';

/// Sets up a pair, or changes [pair]. Returns what was saved.
Future<SyncPair?> openSyncEditor(BuildContext context, {SyncPair? pair}) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<SyncPair>(builder: (_) => SyncEditorPage(pair: pair)));

class SyncEditorPage extends ConsumerStatefulWidget {
  const SyncEditorPage({super.key, this.pair});
  final SyncPair? pair;

  @override
  ConsumerState<SyncEditorPage> createState() => _SyncEditorPageState();
}

class _SyncEditorPageState extends ConsumerState<SyncEditorPage> {
  late SyncPlace? _left = widget.pair?.left;
  late SyncPlace? _right = widget.pair?.right;
  late SyncRules _rules = widget.pair?.rules ?? const SyncRules();
  late SyncSchedule _schedule = widget.pair?.schedule ?? const SyncSchedule();
  late final _name = TextEditingController(text: widget.pair?.name);
  late final _exclude = TextEditingController(text: _rules.filter.exclude.join('\n'));
  late final _max = TextEditingController(
    text: _rules.filter.maxBytes == null ? '' : '${_rules.filter.maxBytes! ~/ _mib}',
  );
  static const _mib = 1024 * 1024;

  @override
  void dispose() {
    _name.dispose();
    _exclude.dispose();
    _max.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool right}) async {
    final place = await pickSyncFolder(context, ref, at: right ? _right : _left);
    if (place == null || !mounted) return;
    setState(() => right ? _right = place : _left = place);
  }

  /// One folder in the other would copy itself into itself.
  bool get _nested {
    final hosts = ref.read(fileHostsProvider);
    final a = _left, b = _right;
    if (a == null || b == null) return false;
    final x = hosts.byId(a.hostId), y = hosts.byId(b.hostId);
    if (x == null || y == null) return false;
    var p = a.path, q = b.path;
    if (x.kind == FileHostKind.device && y.kind == FileHostKind.device) {
      // Two folders of the phone that were given to the app on their own.
      p = RemotePath.normalize('/${x.address}/$p');
      q = RemotePath.normalize('/${y.address}/$q');
    } else if (!x.sameIdentity(y)) {
      return false;
    }
    if (!x.traits.caseSensitive) {
      p = p.toLowerCase();
      q = q.toLowerCase();
    }
    return RemotePath.isWithin(p, q) || RemotePath.isWithin(q, p);
  }

  Future<void> _save() async {
    final left = _left!, right = _right!;
    final max = int.tryParse(_max.text.trim());
    final typed = _name.text.trim();
    final name = typed.isNotEmpty
        ? typed
        : RemotePath.name(left.path) == RemotePath.root
        ? ref.read(fileHostsProvider).byId(left.hostId)?.displayName ?? context.l10n.syTab
        : RemotePath.name(left.path);
    final pair = SyncPair(
      id: widget.pair?.id ?? ShareHosts.newId(),
      name: name,
      left: left,
      right: right,
      rules: _rules.copyWith(
        filter: SyncFilter(
          hidden: _rules.filter.hidden,
          exclude: [
            for (final e in _exclude.text.split('\n'))
              if (e.trim().isNotEmpty) e.trim(),
          ],
          maxBytes: max == null || max <= 0 ? null : max * _mib,
        ),
      ),
      schedule: _schedule,
    );
    final navigator = Navigator.of(context);
    await ref.read(syncPairsProvider.notifier).save(pair);
    navigator.pop(pair);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final hosts = ref.watch(fileHostsProvider);
    FileHost? host(SyncPlace? p) => p == null ? null : hosts.byId(p.hostId);
    String? where(SyncPlace? p) =>
        p == null ? null : '${host(p)?.nameAmong(hosts) ?? l.syStopNoHost}\n${shown(p.path)}';
    final a = host(_left), b = host(_right);
    final both = _rules.direction == SyncDirection.both;
    final nested = _nested;
    final rights = (a?.traits.rights ?? false) && (b?.traits.rights ?? false);
    final overwrites = both && (a?.traits.rights ?? false) || (b?.traits.rights ?? false);
    final container = [a, b].nonNulls.where((h) => h.container != null).firstOrNull;
    String conflict(SyncConflict c) => switch (c) {
      SyncConflict.ask => l.syConfAsk,
      SyncConflict.newer => l.syConfNewer,
      SyncConflict.keepBoth => l.syConfBoth,
      SyncConflict.left => l.syConfFrom(a?.nameAmong(hosts) ?? l.syFolderA),
      SyncConflict.right => l.syConfFrom(b?.nameAmong(hosts) ?? l.syFolderB),
    };
    return Scaffold(
      appBar: AppBar(title: Text(widget.pair == null ? l.syAdd : l.syEdit)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: a == null || b == null || nested ? null : () => unawaited(_save()),
            child: Text(l.save),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        children: [
          FormSection(
            children: [
              PickerField(
                label: l.syFolderA,
                value: where(_left),
                icon: LucideIcons.folder,
                onTap: () => unawaited(_pick(right: false)),
              ),
              Row(
                children: [
                  Expanded(
                    child: ChoiceSegments<bool>(
                      choices: [
                        Choice(false, l.syOneWay, icon: LucideIcons.arrowDown),
                        Choice(true, l.syBothWays, icon: LucideIcons.arrowDownUp),
                      ],
                      selected: both,
                      showSelectedIcon: false,
                      onChanged: (v) => setState(() {
                        _rules = _rules.copyWith(direction: v ? SyncDirection.both : SyncDirection.toRight);
                        if (!v && _rules.conflict == SyncConflict.right) {
                          _rules = _rules.copyWith(conflict: SyncConflict.ask);
                        }
                      }),
                    ),
                  ),
                  IconButton(
                    tooltip: l.sySwap,
                    icon: const Icon(LucideIcons.arrowUpDown, size: 20),
                    onPressed: () => setState(() {
                      final was = _left;
                      _left = _right;
                      _right = was;
                    }),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 12),
                child: Text(
                  both ? l.syBothWaysHint : l.syOneWayHint,
                  style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                ),
              ),
              PickerField(
                label: l.syFolderB,
                value: where(_right),
                icon: LucideIcons.folder,
                error: nested ? l.syNested : null,
                onTap: () => unawaited(_pick(right: true)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _name,
                maxLength: 60,
                decoration: InputDecoration(labelText: l.sshDisplayName, helperText: l.optional),
              ),
            ],
          ),
          FormSection(
            children: [
              PickerField(
                label: l.syDeletion,
                value: describeDeletion(l, _rules.deletion),
                onTap: () async {
                  final v = await showChoiceSheet(
                    context,
                    title: l.syDeletion,
                    options: [for (final d in SyncDeletion.values) (d, describeDeletion(l, d))],
                    selected: _rules.deletion,
                  );
                  if (v != null && mounted) setState(() => _rules = _rules.copyWith(deletion: v));
                },
              ),
              const SizedBox(height: 14),
              PickerField(
                label: l.syConflict,
                value: conflict(_rules.conflict),
                helper: _rules.deletion == SyncDeletion.forever ? null : l.syConfKept,
                onTap: () async {
                  final v = await showChoiceSheet(
                    context,
                    title: l.syConflict,
                    options: [
                      for (final c in SyncConflict.values)
                        // In one direction the original never gives way.
                        if (both || c != SyncConflict.right && c != SyncConflict.newer) (c, conflict(c)),
                    ],
                    selected: _rules.conflict,
                  );
                  if (v != null && mounted) setState(() => _rules = _rules.copyWith(conflict: v));
                },
              ),
              SwitchRow(
                title: l.syVerify,
                subtitle: l.syVerifyHint,
                value: _rules.verify,
                onChanged: (v) => setState(() => _rules = _rules.copyWith(verify: v)),
              ),
              if (rights)
                SwitchRow(
                  title: l.syAccess,
                  subtitle: l.syAccessHint,
                  value: _rules.access,
                  onChanged: (v) => setState(() => _rules = _rules.copyWith(access: v)),
                ),
              if (overwrites)
                SwitchRow(
                  title: l.syExchange,
                  subtitle: l.syExchangeHint,
                  value: _rules.exchange,
                  onChanged: (v) => setState(() => _rules = _rules.copyWith(exchange: v)),
                ),
            ],
          ),
          FormSection(
            title: l.syFilter,
            children: [
              SwitchRow(
                title: l.syHidden,
                value: _rules.filter.hidden,
                onChanged: (v) => setState(
                  () => _rules = _rules.copyWith(
                    filter: SyncFilter(hidden: v, exclude: _rules.filter.exclude, maxBytes: _rules.filter.maxBytes),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _exclude,
                minLines: 1,
                maxLines: 6,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(labelText: l.syExclude, helperText: l.syExcludeHelp, helperMaxLines: 2),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _max,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l.syMaxSize, helperText: l.syNoLimit),
              ),
            ],
          ),
          FormSection(
            children: [
              PickerField(
                label: l.sySchedule,
                value: describeEvery(l, _schedule.every),
                icon: LucideIcons.clock,
                onTap: () async {
                  final v = await showChoiceSheet<int>(
                    context,
                    title: l.sySchedule,
                    options: [(0, l.syNever), for (final d in SyncSchedule.choices) (d.inMinutes, describeEvery(l, d))],
                    selected: _schedule.every?.inMinutes ?? 0,
                  );
                  if (v == null || !mounted) return;
                  setState(
                    () => _schedule = _schedule.copyWith(
                      never: v == 0,
                      every: Duration(minutes: v),
                    ),
                  );
                },
              ),
              if (_schedule.every != null) ...[
                SwitchRow(
                  title: l.syUnmetered,
                  value: _schedule.unmetered,
                  onChanged: (v) => setState(() => _schedule = _schedule.copyWith(unmetered: v)),
                ),
                SwitchRow(
                  title: l.syCharging,
                  value: _schedule.charging,
                  onChanged: (v) => setState(() => _schedule = _schedule.copyWith(charging: v)),
                ),
                const SizedBox(height: 8),
                if (container != null)
                  FormNotice(text: l.syOnlyOpen(container.nameAmong(hosts)), warning: true)
                else
                  FormNotice(text: l.syScheduleHint),
                Text(l.syVpnHint, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
