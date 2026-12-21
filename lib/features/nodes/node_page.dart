import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/metrics.dart';
import '../../ui/widgets/status.dart';
import '../dashboard/dashboard_page.dart' show TaskRow;
import '../dashboard/network_row.dart';
import '../manage/confirm_sheet.dart';
import '../provisioning/form_widgets.dart';
import '../storage/storage_page.dart' show DiskRow, ZfsPoolCard;
import '../tasks/task_runner.dart';

/// Everything about one node: load, system, network, disks, updates,
/// tasks, and – explicitly confirmed – reboot and shutdown. Only values the
/// API reports are shown; nothing is estimated.
class NodePage extends ConsumerWidget {
  const NodePage({super.key, required this.node});
  final String node;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final summary = ref.watch(overviewProvider).value?.value.nodes.where((n) => n.name == node).firstOrNull;
    final status = ref.watch(nodeStatusProvider(node));
    return Scaffold(
      appBar: AppBar(title: Text(node)),
      body: summary != null && !summary.online
          ? Center(
              child: EmptyHint(icon: LucideIcons.serverOff, text: l.nodeOffline),
            )
          : AsyncView(
              value: status,
              onRetry: () => ref.invalidate(nodeStatusProvider(node)),
              builder: (context, s, banner) => PageList(
                storageKey: 'node-$node',
                onRefresh: () async {
                  ref
                    ..invalidate(nodeRrdProvider(node))
                    ..invalidate(nodeNetworkProvider(node))
                    ..invalidate(aptUpdatesProvider(node))
                    ..invalidate(nodeTasksProvider(node))
                    ..invalidate(storageOverviewProvider(node));
                  await refreshProvider(ref, nodeStatusProvider(node).future);
                },
                children: [
                  ?banner,
                  _SystemCard(status: s),
                  const SizedBox(height: 14),
                  _LoadCard(node: node, status: s),
                  _NetworkSection(node: node),
                  _DisksSection(node: node),
                  _UpdatesSection(node: node),
                  _TasksSection(node: node),
                  _ActionsSection(node: node),
                ],
              ),
            ),
    );
  }
}

class _SystemCard extends StatelessWidget {
  const _SystemCard({required this.status});
  final NodeStatus status;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final rows = <(IconData, String, String)>[
      if (status.pveVersion != null) (LucideIcons.package, l.nodePveVersion, _pveVersion(status.pveVersion!)),
      if (status.kernel != null) (LucideIcons.cpu, l.nodeKernel, status.kernel!),
      (LucideIcons.clock, l.uptime, context.uptime(status.uptime)),
      if (status.cpuModel != null)
        (
          LucideIcons.microchip,
          l.nodeCpuModel,
          [
            status.cpuModel!,
            if (status.cpus > 0) l.coresCount(status.cpus),
            if (status.sockets > 1) l.nodeSockets(status.sockets),
          ].join(' · '),
        ),
    ];
    return ListCard(
      title: l.nodeSystem,
      icon: LucideIcons.server,
      trailing: Pill(label: l.online, tone: PillTone.success, dot: true),
      children: [
        for (final (icon, label, value) in rows) NavRow(icon: icon, title: label, value: value, showChevron: false),
      ],
    );
  }

  /// `pve-manager/9.1.2/7b9a…` → `9.1.2`.
  static String _pveVersion(String raw) {
    final parts = raw.split('/');
    return parts.length >= 2 ? parts[1] : raw;
  }
}

class _LoadCard extends ConsumerWidget {
  const _LoadCard({required this.node, required this.status});
  final String node;
  final NodeStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final rrd = ref.watch(nodeRrdProvider(node)).value ?? const <RrdPoint>[];
    final s = status;
    double frac(int used, int total) => total > 0 ? (used / total).clamp(0, 1).toDouble() : 0;
    return SectionCard(
      title: l.load,
      child: Column(
        children: [
          MetricRow(
            icon: LucideIcons.cpu,
            label: l.cpu,
            value: f.percent(s.cpu),
            fraction: s.cpu,
            history: [
              for (final p in rrd)
                if (p.cpu != null) p.cpu!,
            ],
          ),
          MetricRow(
            icon: LucideIcons.memoryStick,
            label: l.ram,
            value: f.percent(frac(s.memUsed, s.memTotal)),
            semanticValue: f.bytesOf(s.memUsed, s.memTotal),
            fraction: frac(s.memUsed, s.memTotal),
            history: [
              for (final p in rrd)
                if (p.memFraction != null) p.memFraction!,
            ],
          ),
          if (s.swapTotal > 0)
            MetricRow(
              icon: LucideIcons.arrowLeftRight,
              label: l.swap,
              value: f.percent(frac(s.swapUsed, s.swapTotal)),
              semanticValue: f.bytesOf(s.swapUsed, s.swapTotal),
              fraction: frac(s.swapUsed, s.swapTotal),
              history: const [],
            ),
          if (s.rootTotal > 0)
            MetricRow(
              icon: LucideIcons.hardDrive,
              label: l.nodeRootFs,
              value: f.percent(frac(s.rootUsed, s.rootTotal)),
              semanticValue: f.bytesOf(s.rootUsed, s.rootTotal),
              fraction: frac(s.rootUsed, s.rootTotal),
              history: const [],
            ),
          if (NetworkRow.hasData(rrd)) NetworkRow(rrd: rrd),
          const SizedBox(height: 6),
          Text(
            [
              if (s.loadAvg.length >= 3)
                l.loadAverage(s.loadAvg.take(3).map((v) => f.number(v, decimals: 2)).join(' · ')),
              l.ioWait(f.percent(s.ioWait, decimals: 1)),
              '${f.bytes(s.memUsed)} / ${f.bytes(s.memTotal)}',
            ].join('   '),
            style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _NetworkSection extends ConsumerWidget {
  const _NetworkSection({required this.node});
  final String node;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final data = ref.watch(nodeNetworkProvider(node));
    final server = ref.watch(activeServerProvider);
    final host = server?.host.toLowerCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l.nodeNetwork),
        switch (data) {
          AsyncValue(:final value?) when value.isEmpty => Card(
            child: EmptyHint(icon: LucideIcons.network, text: l.nodeNoInterfaces),
          ),
          AsyncValue(:final value?) => ListCard(
            children: [
              for (final i in value)
                _InterfaceRow(iface: i, carriesApp: host != null && (i.ipv4 == host || i.ipv6 == host)),
            ],
          ),
          AsyncValue(:final error?) => _Unreadable(error: error, privilege: Privilege.sysAudit),
          _ => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: LoadingPanel()),
          ),
        },
        const SizedBox(height: 8),
        FormNotice(text: l.nodeNetworkReadOnly, icon: LucideIcons.info),
      ],
    );
  }
}

class _InterfaceRow extends StatelessWidget {
  const _InterfaceRow({required this.iface, required this.carriesApp});
  final NodeInterface iface;
  final bool carriesApp;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final i = iface;
    final kind = i.isBridge
        ? (i.vlanAware ? l.ifaceBridgeVlanAware : l.ifaceBridge)
        : i.type == 'bond' || i.type == 'OVSBond'
        ? l.ifaceBond
        : i.isVlan
        ? l.ifaceVlan(i.vlanId?.toString() ?? '?')
        : i.type == 'eth'
        ? l.ifacePort
        : i.type;
    final details = [
      kind,
      if (i.cidr != null) i.cidr!,
      if (i.cidr6 != null) i.cidr6!,
      if (i.method == 'dhcp') 'DHCP',
      if (i.gateway != null) l.ifaceGateway(i.gateway!),
      if (i.bridgePorts.isNotEmpty) l.ifacePorts(i.bridgePorts.join(', ')),
      if (i.bondSlaves.isNotEmpty) l.ifacePorts(i.bondSlaves.join(', ')),
      if (i.vlanRawDevice != null) l.ifaceOn(i.vlanRawDevice!),
      if (i.mtu != null) 'MTU ${i.mtu}',
      if (i.comments != null && i.comments!.isNotEmpty) i.comments!,
    ];
    return NavRow(
      icon: i.isBridge
          ? LucideIcons.network
          : i.isVlan
          ? LucideIcons.tag
          : LucideIcons.ethernetPort,
      title: i.iface,
      subtitle: details.join(' · '),
      trailing: carriesApp
          ? Pill(label: l.ifaceThisApp, tone: PillTone.info)
          : i.pendingChanges
          ? Pill(label: l.ifacePending, tone: PillTone.warning)
          : i.active
          ? null
          : Pill(label: l.ifaceInactive),
      showChevron: false,
    );
  }
}

class _Unreadable extends StatelessWidget {
  const _Unreadable({required this.error, required this.privilege});
  final Object error;
  final String privilege;

  @override
  Widget build(BuildContext context) => Card(
    child: EmptyHint(
      icon: LucideIcons.eyeOff,
      text:
          error is ProxmoxPermissionException ||
              (error is ProxmoxApiException && (error as ProxmoxApiException).statusCode == 403)
          ? context.l10n.missingPrivilege(privilege)
          : context.l10n.nodeSectionUnavailable,
    ),
  );
}

class _DisksSection extends ConsumerWidget {
  const _DisksSection({required this.node});
  final String node;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final data = ref.watch(storageOverviewProvider(node));
    final s = data.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l.nodeDisks),
        if (s == null && data.hasError)
          _Unreadable(error: data.error!, privilege: Privilege.sysAudit)
        else if (s == null)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: LoadingPanel()),
          )
        else ...[
          for (final pool in s.zfsPools) ...[ZfsPoolCard(pool: pool), const SizedBox(height: 10)],
          if (s.disks.isEmpty)
            Card(
              child: EmptyHint(icon: LucideIcons.hardDrive, text: l.nodeNoDiskData),
            )
          else
            ListCard(children: [for (final d in s.disks) DiskRow(disk: d)]),
        ],
      ],
    );
  }
}

class _UpdatesSection extends ConsumerStatefulWidget {
  const _UpdatesSection({required this.node});
  final String node;

  @override
  ConsumerState<_UpdatesSection> createState() => _UpdatesSectionState();
}

class _UpdatesSectionState extends ConsumerState<_UpdatesSection> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final data = ref.watch(aptUpdatesProvider(widget.node));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l.nodeUpdates),
        switch (data) {
          AsyncValue(:final value?) when value.isEmpty => Card(
            child: EmptyHint(icon: LucideIcons.circleCheck, text: l.nodeNoUpdates),
          ),
          AsyncValue(:final value?) => ListCard(
            title: l.nodeUpdatesCount(value.length),
            icon: LucideIcons.packagePlus,
            children: [
              for (final u in _all ? value : value.take(5))
                NavRow(
                  icon: LucideIcons.package,
                  title: u.package,
                  subtitle: [
                    if (u.oldVersion != null && u.version != null) '${u.oldVersion} → ${u.version}',
                    ?u.origin,
                  ].join(' · '),
                  showChevron: false,
                ),
              if (value.length > 5 && !_all)
                TextButton(onPressed: () => setState(() => _all = true), child: Text(l.showMore)),
            ],
          ),
          AsyncValue(:final error?) => _Unreadable(error: error, privilege: Privilege.sysAudit),
          _ => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: LoadingPanel()),
          ),
        },
        const SizedBox(height: 8),
        FormNotice(text: l.nodeUpdatesReadOnly, icon: LucideIcons.info),
      ],
    );
  }
}

class _TasksSection extends ConsumerWidget {
  const _TasksSection({required this.node});
  final String node;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final data = ref.watch(nodeTasksProvider(node));
    final guests = ref.watch(overviewProvider).value?.value;
    final week = DateTime.now().subtract(const Duration(days: 7));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(
          l.nodeTasks,
          trailing: TextButton(
            onPressed: () => context.push(Routes.tasksFor(node: node)),
            child: Text(l.showAll),
          ),
        ),
        switch (data) {
          AsyncValue(:final value?) when value.isEmpty => Card(
            child: EmptyHint(icon: LucideIcons.listChecks, text: l.noTasks),
          ),
          AsyncValue(:final value?) => () {
            final failed = value.where((t) => t.outcome == TaskOutcome.failed && t.startTime.isAfter(week)).length;
            return ListCard(
              title: failed == 0 ? null : l.nodeFailedTasks(failed),
              icon: failed == 0 ? null : LucideIcons.triangleAlert,
              children: [
                for (final t in value.take(8)) TaskRow(task: t, guestName: guests?.guestById(t.vmid ?? -1)?.name),
              ],
            );
          }(),
          AsyncValue(:final error?) => _Unreadable(error: error, privilege: Privilege.sysAudit),
          _ => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: LoadingPanel()),
          ),
        },
      ],
    );
  }
}

class _ActionsSection extends ConsumerWidget {
  const _ActionsSection({required this.node});
  final String node;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final path = '/nodes/$node';
    final power = privilegeAccess(ref, path, [Privilege.sysPowerMgmt]);
    final console = hasPrivileges(ref, path, [Privilege.sysConsole]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l.nodeActions),
        ListCard(
          children: [
            NavRow(
              icon: LucideIcons.squareTerminal,
              title: l.nodeShell,
              subtitle: console ? null : l.missingPrivilege(Privilege.sysConsole),
              onTap: console ? () => context.go('${Routes.terminal}?target=node:$node') : null,
            ),
            NavRow(
              icon: LucideIcons.rotateCw,
              title: l.nodeReboot,
              subtitle: power == Access.denied ? l.missingPrivilege(Privilege.sysPowerMgmt) : l.nodeRebootHint,
              danger: power != Access.denied,
              onTap: power == Access.denied
                  ? null
                  : () => unawaited(confirmNodePower(context, ref, node, NodePowerAction.reboot)),
            ),
            NavRow(
              icon: LucideIcons.power,
              title: l.nodeShutdown,
              subtitle: power == Access.denied ? l.missingPrivilege(Privilege.sysPowerMgmt) : l.nodeShutdownHint,
              danger: power != Access.denied,
              onTap: power == Access.denied
                  ? null
                  : () => unawaited(confirmNodePower(context, ref, node, NodePowerAction.shutdown)),
            ),
          ],
        ),
      ],
    );
  }
}

/// Reboot or shutdown with the target named, the privilege checked, the
/// node name typed, and the server pinned.
Future<void> confirmNodePower(BuildContext context, WidgetRef ref, String node, NodePowerAction action) async {
  final l = context.l10n;
  final container = ProviderScope.containerOf(context, listen: false);
  final serverId = activeServerId(ref);
  final access = await checkAccess(container, '/nodes/$node', [Privilege.sysPowerMgmt]);
  if (!context.mounted) return;
  if (access == Access.denied) {
    context.showSnack(l.missingPrivilege(Privilege.sysPowerMgmt), error: true);
    return;
  }
  final o = container.read(overviewProvider).value?.value;
  final running = o?.guests.where((g) => g.node == node && g.isRunning).length ?? 0;
  final onlyNode = (o?.nodes.length ?? 1) <= 1;
  final reboot = action == NodePowerAction.reboot;
  final ok = await showConfirmSheet(
    context,
    icon: reboot ? LucideIcons.rotateCw : LucideIcons.power,
    title: reboot ? l.nodeRebootTitle(node) : l.nodeShutdownTitle(node),
    body: reboot ? l.nodeRebootBody : l.nodeShutdownBody,
    confirmLabel: reboot ? l.nodeReboot : l.nodeShutdown,
    destructive: true,
    typeToConfirm: node,
    bullets: [l.nodeRunningGuests(running), if (onlyNode) l.nodeConnectionLost, if (!reboot) l.nodeNeedsPowerOn],
    target: actionTarget(context, ref, node),
    access: access,
  );
  if (!ok || !context.mounted) return;
  await runTask(
    context,
    ref,
    title: reboot ? l.nodeRebootTitle(node) : l.nodeShutdownTitle(node),
    node: node,
    serverId: serverId,
    actionKey: 'nodepower|$node',
    start: (repo) async {
      await repo.nodePower(node, action);
      return null;
    },
    successMessage: reboot ? l.nodeRebootRequested(node) : l.nodeShutdownRequested(node),
    onFinished: (c) => c
      ..invalidate(overviewProvider)
      ..invalidate(nodeStatusProvider(node)),
  );
}
