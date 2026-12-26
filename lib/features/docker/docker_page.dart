import 'dart:async';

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
import '../../ui/widgets/choice_segments.dart';
import '../../ui/widgets/status.dart';
import '../files/open_system.dart';
import '../maintenance/system_page.dart';
import '../session/session_gate.dart';
import 'container_page.dart';
import 'docker_flow.dart';

Future<void> openDockerPage(BuildContext context, MaintenanceTarget target) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DockerPage(target: target)));

/// Entry on the pages of a system. Shown only where Docker was found.
class DockerRow extends ConsumerWidget {
  const DockerRow({super.key, required this.target, this.showName = false});
  final MaintenanceTarget target;

  /// In a list of several systems.
  final bool showName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(systemStateProvider(target));
    final docker = s.docker;
    if (docker == null || !docker.isPresent) return const SizedBox.shrink();
    final stopped = s.status == MaintenanceStatus.stopped;
    final updates = s.imageUpdates;
    return NavRow(
      icon: dockerIcon,
      title: showName ? target.name : 'Docker',
      subtitle: stopped ? context.l10n.stateStopped : context.dockerSummaryText(docker),
      trailing: stopped
          ? null
          : docker.problems > 0
          ? StatusDot(color: context.colors.danger)
          : updates > 0
          ? StatusDot(color: context.theme.colorScheme.primary)
          : null,
      onTap: () => unawaited(openDockerPage(context, target)),
    );
  }
}

enum _Section { containers, images, volumes, networks }

/// Docker on one system: containers by Compose project, images, volumes and
/// networks.
class DockerPage extends ConsumerStatefulWidget {
  const DockerPage({super.key, required this.target});
  final MaintenanceTarget target;

  @override
  ConsumerState<DockerPage> createState() => _DockerPageState();
}

class _DockerPageState extends ConsumerState<DockerPage> {
  late final String? _server = ref.read(activeServerProvider)?.id;
  _Section _section = _Section.containers;

  MaintenanceTarget get _target => widget.target;

  @override
  void initState() {
    super.initState();
    // Without a way in, the page offers the setup instead of opening it.
    final node = _target.node;
    final reachable =
        _target.kind == SystemKind.ssh ||
        _target.kind == SystemKind.qemu ||
        ref.read(maintenanceBackendProvider).canReachNode(node!);
    if (reachable && ref.read(knownProblemProvider(_target)) == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_open());
      });
    }
  }

  /// Shows the containers first. Then the answers of the registries come
  /// back, where the user had asked for them before: they are not remembered
  /// per image.
  Future<void> _open() async {
    final asked = ref.read(maintenanceViewProvider).docker[_target.key]?.updates != null;
    await lookAtDocker(context, ref, _target);
    if (!mounted || !asked || ref.read(activeServerProvider)?.id != _server) return;
    final i = ref.read(dockerViewProvider(_target.key)).inventory;
    if (i?.state == DockerState.ok && i!.updatesAt == null) await lookAtDocker(context, ref, _target, updates: true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final same = ref.watch(activeServerProvider.select((s) => s?.id)) == _server;
    return Scaffold(
      appBar: AppBar(title: Text('Docker · ${_target.name}')),
      body: !same
          ? Center(
              child: EmptyHint(icon: LucideIcons.serverOff, text: l.mntJobOtherServer),
            )
          : SessionGate(proxmox: false, child: Consumer(builder: (context, ref, _) => _body(context, ref))),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref) {
    ref.watch(openJobsProvider);
    final l = context.l10n;
    final view = ref.watch(dockerViewProvider(_target.key));
    final i = view.inventory;
    final job = ref.watch(systemStateProvider(_target)).openJob;
    final docker = i?.state == DockerState.ok;
    return PageList(
      onRefresh: () => lookAtDocker(context, ref, _target),
      children: [
        if (job != null) ...[JobCard(target: _target, job: job), const SizedBox(height: 14)],
        _StatusCard(target: _target, view: view),
        if (docker) ...[
          const SizedBox(height: 14),
          ChoiceSegments<_Section>(
            showSelectedIcon: false,
            choices: [
              Choice(_Section.containers, l.dkContainers),
              Choice(_Section.images, l.dkImages),
              Choice(_Section.volumes, l.dkVolumes),
              Choice(_Section.networks, l.dkNetworks),
            ],
            selected: _section,
            onChanged: (s) => setState(() => _section = s),
          ),
          const SizedBox(height: 6),
          ...switch (_section) {
            _Section.containers => _containers(context, ref, i!, view),
            _Section.images => _images(context, i!),
            _Section.volumes => _volumes(context, i!),
            _Section.networks => _networks(context, i!),
          },
        ],
      ],
    );
  }

  List<Widget> _containers(BuildContext context, WidgetRef ref, DockerInventory i, DockerView view) {
    final l = context.l10n;
    final stats = i.containers.any((c) => c.isRunning) ? ref.watch(dockerStatsProvider(_target)).value : null;
    final single = i.single.where((c) => !c.isKept).toList();
    if (i.projects.isEmpty && single.isEmpty) {
      return [
        const SizedBox(height: 8),
        Card(
          child: EmptyHint(icon: dockerIcon, text: l.dkEmpty),
        ),
      ];
    }
    return [
      for (final p in i.projects) ...[
        const SizedBox(height: 8),
        _ProjectCard(page: this, inventory: i, project: p, stats: stats, busy: view.busy.contains(p.unit)),
      ],
      if (single.isNotEmpty) ...[
        const SizedBox(height: 14),
        ListCard(
          title: i.projects.isEmpty ? null : l.dkSingle,
          children: [for (final c in single) _ContainerRow(target: _target, container: c, stats: stats?[c.id])],
        ),
      ],
    ];
  }

  List<Widget> _images(BuildContext context, DockerInventory i) {
    final l = context.l10n;
    return _list(context, [
      for (final m in i.images)
        NavRow(
          icon: LucideIcons.layers,
          title: m.ownTags.firstOrNull ?? m.shortId,
          subtitle: [
            ?m.version,
            _users(context, i.usersOfImage(m.id)),
            if (m.isKept) l.dkKeptImage,
            if (m.createdAt != null) context.fmt.date(m.createdAt!),
          ].join(' · '),
          value: context.fmt.bytes(m.size),
        ),
    ], space: i);
  }

  List<Widget> _volumes(BuildContext context, DockerInventory i) => _list(context, [
    for (final v in i.volumes)
      NavRow(
        icon: LucideIcons.database,
        title: v.isAnonymous ? '${context.l10n.dkAnonymous} ${v.name.substring(0, 12)}' : v.name,
        subtitle: [_users(context, i.usersOfVolume(v.name)), if (v.driver != 'local') v.driver, ?v.path].join(' · '),
      ),
  ]);

  List<Widget> _networks(BuildContext context, DockerInventory i) => _list(context, [
    for (final n in i.networks)
      NavRow(
        icon: LucideIcons.network,
        title: n.name,
        subtitle: [
          n.driver,
          ...n.subnets,
          if (n.internal) context.l10n.dkInternal,
          if (!n.isBuiltIn || i.usersOfNetwork(n.name).isNotEmpty) _users(context, i.usersOfNetwork(n.name)),
        ].where((s) => s.isNotEmpty).join(' · '),
      ),
  ]);

  List<Widget> _list(BuildContext context, List<Widget> rows, {DockerInventory? space}) {
    final l = context.l10n;
    final muted = context.text.bodySmall?.copyWith(color: context.colors.textMuted);
    return [
      const SizedBox(height: 8),
      if (rows.isEmpty)
        Card(
          child: EmptyHint(icon: dockerIcon, text: l.dkNothingHere),
        )
      else
        ListCard(children: rows),
      const SizedBox(height: 10),
      Text(
        [
          if (space?.space case final s?) l.freeOf(context.fmt.bytes(s.free), context.fmt.bytes(s.total)),
          l.dkNothingDeleted,
        ].join(' · '),
        style: muted,
      ),
    ];
  }

  String _users(BuildContext context, List<DockerContainer> users) =>
      users.isEmpty ? context.l10n.dkUnused : users.map((c) => c.name).take(4).join(', ');
}

/// What is due, how Docker answers, and the check for newer images.
class _StatusCard extends ConsumerWidget {
  const _StatusCard({required this.target, required this.view});
  final MaintenanceTarget target;
  final DockerView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final i = view.inventory;
    final known = ref.watch(knownProblemProvider(target));
    final error = view.error ?? (i == null && !view.loading && known != null ? MaintenanceException(known) : null);
    final d = error == null ? null : describeError(context, error);
    final hint = i == null ? null : context.dockerStateHint(i.state);
    final s = i?.summary;
    final asked = i?.updatesAt;
    final updates = s?.updates ?? 0;
    final (icon, color, title) = switch (s) {
      _ when view.checking => (LucideIcons.refreshCw, null, l.dkAsking),
      null when view.loading => (LucideIcons.refreshCw, null, l.dkLoading),
      _ when d != null => (LucideIcons.triangleAlert, c.warning, d.title),
      _ when hint != null => (LucideIcons.info, c.textMuted, l.dkUnavailable),
      null => (dockerIcon, c.textMuted, l.dkLoading),
      _ when updates > 0 => (LucideIcons.packagePlus, context.theme.colorScheme.primary, l.dkImageUpdates(updates)),
      _ when asked == null => (LucideIcons.packageSearch, c.textMuted, l.dkNotAsked),
      _ => (LucideIcons.circleCheck, c.success, l.dkAllCurrent),
    };
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (view.checking || (view.loading && i == null))
                const SizedBox.square(dimension: 26, child: CircularProgressIndicator(strokeWidth: 2.6))
              else
                Icon(icon, size: 26, color: color),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.text.titleMedium),
                    if (d != null || hint != null) ...[
                      const SizedBox(height: 4),
                      Text(d?.hint ?? hint!, style: context.text.bodyMedium),
                    ],
                    if (s != null && hint == null) ...[
                      const SizedBox(height: 2),
                      Text(
                        [
                          l.dkRunningOf(s.running, s.containers),
                          if (s.problems > 0) l.dkProblems(s.problems),
                          if (s.unchecked > 0) l.dkUnchecked(s.unchecked),
                        ].join(' · '),
                        style: context.text.bodyMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          'Docker ${i!.version ?? '?'}',
                          if (i.composeVersion case final v?) 'Compose $v',
                          if (asked != null) l.mntCheckedAt(context.when(asked)),
                        ].join(' · '),
                        style: context.text.bodySmall?.copyWith(color: c.textMuted),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: view.loading || known == AccessProblem.guestStopped
                ? null
                : () => unawaited(lookAtDocker(context, ref, target, updates: hint == null)),
            icon: const Icon(LucideIcons.refreshCw, size: 18),
            label: Text(i == null || hint != null ? l.retry : l.dkCheckUpdates),
          ),
        ],
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.page,
    required this.inventory,
    required this.project,
    required this.stats,
    required this.busy,
  });

  /// Actions take longer than a card lasts, which goes when it is scrolled
  /// away. They belong to the page.
  final _DockerPageState page;
  final DockerInventory inventory;
  final DockerProject project;
  final Map<String, DockerStats>? stats;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final p = project;
    final target = page._target;
    final running = p.running;
    final restorable = inventory.restorable(p).isNotEmpty;
    void act(DockerAction a) => unawaited(runDockerAction(page.context, page.ref, target, p.unit, a, name: p.name));
    void change({bool restore = false}) =>
        unawaited(changeDockerUnit(page.context, page.ref, target, p.unit, name: p.name, restore: restore));
    return ListCard(
      title: p.name,
      icon: LucideIcons.boxes,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$running/${p.containers.length}', style: context.text.bodyMedium),
          if (busy)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.2)),
            )
          else
            PopupMenuButton<VoidCallback>(
              tooltip: l.dkActionsFor(p.name),
              onSelected: (f) => f(),
              itemBuilder: (_) => [
                if (running < p.containers.length)
                  PopupMenuItem(value: () => act(DockerAction.start), child: Text(l.actionStart)),
                if (running > 0) ...[
                  PopupMenuItem(value: () => act(DockerAction.restart), child: Text(l.dkRestart)),
                  PopupMenuItem(value: () => act(DockerAction.stop), child: Text(l.dkStop)),
                ],
                if (restorable) PopupMenuItem(value: () => change(restore: true), child: Text(l.dkRestore)),
                if (composeDirectory(p.files) case final d?)
                  PopupMenuItem(
                    value: () => unawaited(openSystemFiles(page.context, page.ref, target, d)),
                    child: Text(l.fmConfigFiles),
                  ),
              ],
            ),
        ],
      ),
      children: [
        for (final c in p.containers) _ContainerRow(target: target, container: c, stats: stats?[c.id]),
        if (p.updates > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: FilledButton.icon(
              onPressed: change,
              icon: const Icon(LucideIcons.packageCheck, size: 18),
              label: Text(l.dkUpdateNamed(p.name), maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
          ),
      ],
    );
  }
}

class _ContainerRow extends StatelessWidget {
  const _ContainerRow({required this.target, required this.container, required this.stats});
  final MaintenanceTarget target;
  final DockerContainer container;
  final DockerStats? stats;

  @override
  Widget build(BuildContext context) {
    final c = container;
    final f = context.fmt;
    final s = stats;
    final state = context.containerState(c);
    return NavRow(
      leading: SizedBox(
        width: 21,
        child: Center(child: StatusDot(color: context.containerColor(c))),
      ),
      title: c.displayName,
      subtitle: [
        if (state.tone != PillTone.success) state.text,
        c.image,
        if (s != null && c.isRunning) '${f.percent(s.cpu)} CPU · ${f.bytes(s.memory)}',
      ].join(' · '),
      trailing: c.hasUpdate ? Pill(label: context.l10n.dkUpdateShort, tone: PillTone.info) : null,
      onTap: () => unawaited(openContainerPage(context, target, c)),
    );
  }
}
