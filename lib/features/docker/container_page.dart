import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/docker_providers.dart';
import '../../app/maintenance_providers.dart';
import '../../app/maintenance_summary.dart';
import '../../app/providers.dart';
import '../../core/docker/docker.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/docker_labels.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/status.dart';
import '../files/open_system.dart';
import '../maintenance/system_page.dart';
import '../provisioning/form_widgets.dart';
import '../session/session_gate.dart';
import 'docker_flow.dart';

Future<void> openContainerPage(BuildContext context, MaintenanceTarget target, DockerContainer c) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ContainerPage(target: target, id: c.id, name: c.name),
      ),
    );

/// One container: state, use, logs and details. Follows the name, because an
/// update replaces the container and so its id.
class ContainerPage extends ConsumerStatefulWidget {
  const ContainerPage({super.key, required this.target, required this.id, required this.name});
  final MaintenanceTarget target;
  final String id;
  final String name;

  @override
  ConsumerState<ContainerPage> createState() => _ContainerPageState();
}

class _ContainerPageState extends ConsumerState<ContainerPage> {
  late final String? _server = ref.read(activeServerProvider)?.id;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final target = widget.target;
    final same = ref.watch(activeServerProvider.select((s) => s?.id)) == _server;
    final view = ref.watch(dockerViewProvider(target.key));
    final i = same ? view.inventory : null;
    final c = i?.containers.where((c) => c.name == widget.name).firstOrNull ?? i?.container(widget.id);
    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: i == null || c == null
          ? Center(
              child: EmptyHint(
                icon: same ? LucideIcons.searchX : LucideIcons.serverOff,
                text: same ? l.dkBlockGone : l.mntJobOtherServer,
              ),
            )
          : SessionGate(
              proxmox: false,
              child: _Body(page: this, target: target, inventory: i, container: c, view: view),
            ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.page,
    required this.target,
    required this.inventory,
    required this.container,
    required this.view,
  });

  /// What an action goes on with, also when this body was exchanged.
  final _ContainerPageState page;
  final MaintenanceTarget target;
  final DockerInventory inventory;
  final DockerContainer container;
  final DockerView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(openJobsProvider);
    final l = context.l10n;
    final c = container;
    final f = context.fmt;
    final colors = context.colors;
    final unit = DockerUnit.container(c.id);
    final project = c.project == null ? null : inventory.project(c.project!);
    final image = inventory.image(c.imageId);
    final kept = inventory.keptOf(c);
    final job = ref.watch(systemStateProvider(target)).openJob;
    final busy = view.busy.contains(unit) || (project != null && view.busy.contains(project.unit));
    final locked = busy || job != null;
    final allStats = c.isRunning ? ref.watch(dockerStatsProvider(target)).value : null;
    final stats = allStats?[c.id];
    final state = context.containerState(c);
    final updateUnit = project?.unit ?? unit;
    final updateName = project?.name ?? c.name;
    void act(DockerAction a) => unawaited(runDockerAction(page.context, page.ref, target, unit, a, name: c.name));
    void change({required bool restore}) =>
        unawaited(changeDockerUnit(page.context, page.ref, target, updateUnit, name: updateName, restore: restore));

    return PageList(
      onRefresh: () => lookAtDocker(context, ref, target),
      children: [
        if (job != null) ...[JobCard(target: target, job: job), const SizedBox(height: 14)],
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Pill(label: state.text, tone: state.tone, dot: true),
                  if (project != null) Pill(label: project.name, tone: PillTone.neutral, icon: LucideIcons.boxes),
                  if (c.manager case final m?) Pill(label: l.dkManaged(m), tone: PillTone.neutral),
                ],
              ),
              if (stats != null) ...[const SizedBox(height: 12), _Stats(stats: stats, limited: c.memoryLimit > 0)],
              if (c.error case final e? when !c.isRunning) ...[
                const SizedBox(height: 10),
                Text(e, style: context.text.bodyMedium?.copyWith(color: colors.danger)),
              ],
              const SizedBox(height: 14),
              if (busy)
                const LinearProgressIndicator(minHeight: 4)
              else if (!c.isKept)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (!c.state.isActive)
                      FilledButton.tonalIcon(
                        onPressed: locked ? null : () => act(DockerAction.start),
                        icon: const Icon(LucideIcons.play, size: 18),
                        label: Text(l.actionStart),
                      )
                    else ...[
                      FilledButton.tonalIcon(
                        onPressed: locked ? null : () => act(DockerAction.restart),
                        icon: const Icon(LucideIcons.rotateCw, size: 18),
                        label: Text(l.dkRestart),
                      ),
                      OutlinedButton.icon(
                        onPressed: locked ? null : () => act(DockerAction.stop),
                        icon: const Icon(LucideIcons.square, size: 18),
                        label: Text(l.dkStop),
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: c.image,
          icon: LucideIcons.layers,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                [?(image?.version), context.imageCheckLabel(c.check)].join(' · '),
                style: context.text.bodyMedium?.copyWith(color: c.hasUpdate ? context.theme.colorScheme.primary : null),
              ),
              if (c.hasUpdate) ...[
                const SizedBox(height: 12),
                if (project != null) ...[
                  Text(l.dkProjectAsWhole, style: context.text.bodySmall?.copyWith(color: colors.textMuted)),
                  const SizedBox(height: 8),
                ],
                FilledButton.icon(
                  onPressed: locked ? null : () => change(restore: false),
                  icon: const Icon(LucideIcons.packageCheck, size: 18),
                  label: Text(
                    project == null ? l.dkUpdate : l.dkUpdateNamed(project.name),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (kept != null) ...[
          const SizedBox(height: 14),
          SectionCard(
            title: l.dkKept,
            icon: LucideIcons.undo2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  [?(inventory.image(kept.imageId)?.version), l.dkKeptHint].join(' · '),
                  style: context.text.bodyMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(onPressed: locked ? null : () => change(restore: true), child: Text(l.dkRestore)),
                    TextButton(
                      onPressed: locked
                          ? null
                          : () => unawaited(
                              runDockerAction(
                                page.context,
                                page.ref,
                                target,
                                DockerUnit.container(kept.id),
                                DockerAction.removeKept,
                                name: kept.name,
                              ),
                            ),
                      child: Text(l.dkRemoveKept),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        ListCard(
          children: [
            NavRow(
              icon: LucideIcons.scrollText,
              title: l.dkLogs,
              onTap: () => unawaited(
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ContainerLogsPage(target: target, id: c.id, name: c.name),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (c.privileged || c.mounts.any((m) => m.isDockerSocket)) ...[
          const SizedBox(height: 14),
          FormNotice(text: c.privileged ? l.dkPrivileged : l.dkSocket, warning: true, icon: LucideIcons.shieldAlert),
        ],
        if (c.ports.isNotEmpty) ...[
          SectionHeading(l.dkPorts),
          ListCard(
            children: [
              // The same port on IPv4 and IPv6 is one entry.
              for (final e in {for (final p in c.ports) '${p.host} → ${p.container}|${p.isPublic}': p}.values)
                NavRow(
                  icon: LucideIcons.plug,
                  title: e.host == null ? e.container : '${e.host} → ${e.container}',
                  subtitle: e.host == null
                      ? l.dkPortInside
                      : e.isPublic
                      ? l.dkPortPublic
                      : l.dkPortLocal,
                ),
            ],
          ),
        ],
        if (c.mounts.isNotEmpty) ...[
          SectionHeading(l.dkMounts),
          ListCard(
            children: [
              for (final m in c.mounts)
                NavRow(
                  icon: m.isVolume ? LucideIcons.database : LucideIcons.folder,
                  title: m.target,
                  subtitle: [
                    m.isVolume ? m.name ?? m.type : m.source ?? m.type,
                    if (!m.writable) l.dkReadOnly,
                  ].join(' · '),
                ),
            ],
          ),
        ],
        if (composeDirectory(c.composeFiles) case final d?) ...[
          const SizedBox(height: 14),
          ListCard(
            children: [
              NavRow(
                icon: LucideIcons.fileCog,
                title: l.fmConfigFiles,
                subtitle: d,
                onTap: () => unawaited(openSystemFiles(page.context, page.ref, target, d)),
              ),
            ],
          ),
        ],
        SectionHeading(l.mntTechnicalDetails),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (label, value) in <(String, String)>[
                if (c.startedAt != null && c.isRunning) (l.dkStartedAt, context.when(c.startedAt!)),
                if (c.finishedAt != null && !c.isRunning) (l.dkStoppedAt, context.when(c.finishedAt!)),
                if (c.restarts > 0) (l.dkRestarts, f.number(c.restarts)),
                (l.dkRestartPolicy, c.restartPolicy),
                if (c.networks.isNotEmpty)
                  (
                    l.dkNetworks,
                    [for (final e in c.networks.entries) e.value.isEmpty ? e.key : '${e.key} (${e.value})'].join(', '),
                  ),
                if (c.memoryLimit > 0) (l.dkMemoryLimit, f.bytes(c.memoryLimit)),
                if (c.cpuLimit > 0) (l.dkCpuLimit, f.number(c.cpuLimit, decimals: 2)),
                if (c.composeFiles.isNotEmpty) (l.dkFiles, c.composeFiles.join('\n')),
                (l.dkContainerId, shortDigest(c.id)),
                (l.dkImageId, shortDigest(c.imageId)),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: context.text.bodySmall?.copyWith(color: colors.textMuted)),
                      SelectableText(value, style: context.text.bodyMedium),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.stats, required this.limited});
  final DockerStats stats;

  /// Without a limit of its own, Docker reports the memory of the system.
  final bool limited;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final s = stats;
    Widget fact(String label, String value) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
        Text(value, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
      ],
    );
    return Wrap(
      spacing: 24,
      runSpacing: 10,
      children: [
        fact(l.cpu, f.percent(s.cpu)),
        fact(l.memory, limited ? f.bytesOf(s.memory, s.memoryLimit) : f.bytes(s.memory)),
        fact(l.network, '↓ ${f.bytes(s.netIn)} · ↑ ${f.bytes(s.netOut)}'),
      ],
    );
  }
}

/// What a container wrote. Read on request; following asks again every few
/// seconds while the page is open.
class ContainerLogsPage extends ConsumerStatefulWidget {
  const ContainerLogsPage({super.key, required this.target, required this.id, required this.name});
  final MaintenanceTarget target;
  final String id;
  final String name;

  @override
  ConsumerState<ContainerLogsPage> createState() => _ContainerLogsPageState();
}

class _ContainerLogsPageState extends ConsumerState<ContainerLogsPage> {
  late final String? _server = ref.read(activeServerProvider)?.id;
  final _scroll = ScrollController();
  Timer? _timer;
  int _lines = 300;
  bool _follow = false;

  ({MaintenanceTarget target, String containerId, int lines}) get _key =>
      (target: widget.target, containerId: widget.id, lines: _lines);

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _setFollow(bool on) {
    _timer?.cancel();
    if (on) {
      _timer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (mounted && ref.read(appForegroundProvider).value && !ref.read(dockerLogsProvider(_key)).isLoading) {
          ref.invalidate(dockerLogsProvider(_key));
        }
      });
      ref.invalidate(dockerLogsProvider(_key));
    }
    setState(() => _follow = on);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    if (ref.watch(activeServerProvider.select((s) => s?.id)) != _server) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.name)),
        body: Center(
          child: EmptyHint(icon: LucideIcons.serverOff, text: l.mntJobOtherServer),
        ),
      );
    }
    final value = ref.watch(dockerLogsProvider(_key));
    final lines = value.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.name),
        actions: [
          IconButton(
            tooltip: l.copy,
            icon: const Icon(LucideIcons.copy),
            onPressed: lines == null || lines.isEmpty
                ? null
                : () {
                    unawaited(Clipboard.setData(ClipboardData(text: lines.join('\n'))));
                    context.showSnack(l.copied);
                  },
          ),
          IconButton(
            tooltip: l.refresh,
            icon: const Icon(LucideIcons.refreshCw),
            onPressed: value.isLoading ? null : () => ref.invalidate(dockerLogsProvider(_key)),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 3, child: value.isLoading ? const LinearProgressIndicator() : null),
            Expanded(
              child: AsyncView(
                value: value,
                onRetry: () => ref.invalidate(dockerLogsProvider(_key)),
                builder: (context, lines, banner) => lines.isEmpty
                    ? Center(
                        child: EmptyHint(icon: LucideIcons.scrollText, text: l.dkLogsEmpty),
                      )
                    : Container(
                        margin: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: c.terminalBackground, borderRadius: BorderRadius.circular(10)),
                        child: SelectionArea(
                          // The newest line is at the bottom and in view.
                          child: ListView.builder(
                            reverse: true,
                            controller: _scroll,
                            padding: const EdgeInsets.all(10),
                            itemCount: lines.length,
                            itemBuilder: (_, i) => Text(
                              _plain(lines[lines.length - 1 - i]),
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                                height: 1.35,
                                color: c.terminalForeground,
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Wrap(
                spacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilterChip(label: Text(l.dkLogsFollow), selected: _follow, onSelected: _setFollow),
                  if (lines != null && lines.length >= _lines && _lines < 2000)
                    TextButton(onPressed: () => setState(() => _lines = 2000), child: Text(l.dkLogsMore)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Without colour codes, and with the time stamp of Docker in local time.
  static String _plain(String line) {
    final text = line.replaceAll(RegExp(r'\x1B\[[0-9;?]*[ -/]*[@-~]'), '');
    final stamp = RegExp(r'^(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d)\S* ').firstMatch(text);
    final at = stamp == null ? null : DateTime.tryParse('${stamp[1]}Z')?.toLocal();
    return at == null ? text : '${'$at'.substring(5, 19)} ${text.substring(stamp!.end)}';
  }
}
