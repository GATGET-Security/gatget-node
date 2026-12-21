import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/status.dart';
import '../dashboard/dashboard_page.dart';
import '../session/session_gate.dart';
import '../manage/restore_page.dart';
import 'power_actions.dart';

/// Scaffold for the detail sub pages; resolves the guest first.
class GuestSubPage extends ConsumerWidget {
  const GuestSubPage({super.key, required this.vmid, required this.title, required this.builder});

  final int vmid;
  final String title;
  final Widget Function(BuildContext context, WidgetRef ref, Guest guest) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SessionGate(
      child: Consumer(
        builder: (context, ref, _) {
          final guest = ref.watch(guestProvider(vmid));
          return AsyncView(
            value: guest,
            builder: (context, g, _) => g == null
                ? EmptyHint(icon: LucideIcons.searchX, text: context.l10n.instanceNotFound(vmid))
                : builder(context, ref, g),
          );
        },
      ),
    ),
  );
}

class _KeyValue extends StatelessWidget {
  const _KeyValue(this.label, this.value, {this.copyable = false});
  final String label;
  final String value;
  final bool copyable;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: copyable
        ? () {
            Clipboard.setData(ClipboardData(text: value));
            context.showSnack(context.l10n.copiedValue(value));
          }
        : null,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(label, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(value, textAlign: TextAlign.end, style: context.text.bodyMedium),
          ),
        ],
      ),
    ),
  );
}

class HardwarePage extends StatelessWidget {
  const HardwarePage({super.key, required this.vmid});
  final int vmid;

  @override
  Widget build(BuildContext context) => GuestSubPage(
    vmid: vmid,
    title: context.l10n.hardware,
    builder: (context, ref, guest) {
      final details = ref.watch(guestDetailsProvider(vmid));
      final l = context.l10n;
      final f = context.fmt;
      return AsyncView(
        value: details,
        onRetry: () => ref.invalidate(guestDetailsProvider(vmid)),
        builder: (context, d, banner) => PageList(
          children: [
            ?banner,
            ListCard(
              title: l.general,
              children: [
                _KeyValue(l.type, guest.type == GuestType.lxc ? l.typeContainer : l.typeVm),
                _KeyValue(l.os, context.osLabel(d.osType)),
                if (d.hostname != null) _KeyValue(l.hostname, d.hostname!),
                if (d.arch != null) _KeyValue(l.architecture, d.arch!),
                if (d.unprivileged != null) _KeyValue(l.unprivileged, d.unprivileged! ? l.yes : l.no),
                if (d.machine != null) _KeyValue(l.machine, d.machine!),
                if (d.bios != null) _KeyValue('BIOS', d.bios == 'ovmf' ? 'OVMF (UEFI)' : 'SeaBIOS'),
                if (guest.type == GuestType.qemu) _KeyValue(l.guestAgent, d.agentEnabled ? l.enabled : l.disabled),
                _KeyValue(l.startOnBoot, d.onBoot ? l.yes : l.no),
              ],
            ),
            const SizedBox(height: 14),
            ListCard(
              title: l.resources,
              children: [
                _KeyValue(
                  l.cpu,
                  guest.type == GuestType.qemu && (d.sockets ?? 1) > 1
                      ? '${l.coresCount(d.cores ?? 1)} × ${d.sockets} Sockets'
                      : l.coresCount(d.totalCores ?? guest.cpus),
                ),
                if (d.memoryMiB != null) _KeyValue(l.ram, f.bytes(d.memoryMiB! * 1024 * 1024)),
                if (d.swapMiB != null) _KeyValue(l.swap, f.bytes(d.swapMiB! * 1024 * 1024)),
              ],
            ),
            if (d.disks.isNotEmpty) ...[
              const SizedBox(height: 14),
              ListCard(
                title: l.disks,
                children: [
                  for (final disk in d.disks)
                    NavRow(
                      icon: disk.isCdrom ? LucideIcons.disc : LucideIcons.hardDrive,
                      title: disk.mountPoint == null ? disk.key : '${disk.key} · ${disk.mountPoint}',
                      subtitle: disk.volume,
                      value: disk.size == null ? null : f.bytes(disk.size!),
                      showChevron: false,
                    ),
                ],
              ),
            ],
          ],
        ),
      );
    },
  );
}

class NetworkPage extends StatelessWidget {
  const NetworkPage({super.key, required this.vmid});
  final int vmid;

  @override
  Widget build(BuildContext context) => GuestSubPage(
    vmid: vmid,
    title: context.l10n.network,
    builder: (context, ref, guest) {
      final l = context.l10n;
      final details = ref.watch(guestDetailsProvider(vmid));
      final ifaces = ref.watch(guestInterfacesProvider(guest.ref));
      final live = (ifaces.value ?? const <GuestInterface>[]).where((i) => !i.isLoopback).toList();
      return PageList(
        children: [
          ListCard(
            title: l.addresses,
            children: [
              if (!guest.isRunning)
                EmptyHint(icon: LucideIcons.wifiOff, text: l.addressesStopped)
              else if (ifaces.isLoading && live.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (live.isEmpty)
                EmptyHint(
                  icon: LucideIcons.network,
                  text: guest.type == GuestType.qemu ? l.addressesNoAgent : l.addressesNone,
                )
              else
                for (final i in live) ...[
                  for (final ip in [...i.ipv4, ...i.ipv6]) _KeyValue(i.name, ip.split('/').first, copyable: true),
                  if (i.mac != null) _KeyValue('${i.name} MAC', i.mac!, copyable: true),
                ],
            ],
          ),
          const SizedBox(height: 14),
          AsyncView(
            value: details,
            builder: (context, d, _) => ListCard(
              title: l.networkDevices,
              children: [
                if (d.networks.isEmpty) EmptyHint(icon: LucideIcons.network, text: l.noNetworkDevices),
                for (final n in d.networks)
                  NavRow(
                    icon: LucideIcons.ethernetPort,
                    title: n.name == null ? n.key : '${n.key} · ${n.name}',
                    subtitle: [
                      if (n.bridge != null) l.bridge(n.bridge!),
                      if (n.vlan != null) 'VLAN ${n.vlan}',
                      if (n.model != null) n.model!,
                      if (n.ipConfig != null) 'IP ${n.ipConfig}',
                      if (n.firewall) l.firewall,
                    ].join(' · '),
                    value: n.mac,
                    showChevron: false,
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class BackupsPage extends StatelessWidget {
  const BackupsPage({super.key, required this.vmid});
  final int vmid;

  @override
  Widget build(BuildContext context) => GuestSubPage(
    vmid: vmid,
    title: context.l10n.backups,
    builder: (context, ref, guest) {
      final l = context.l10n;
      final f = context.fmt;
      final backups = ref.watch(guestBackupsProvider(guest.ref));
      final busy = ref.watch(pendingActionsProvider)[guest.vmid] == 'backup';
      return AsyncView(
        value: backups,
        onRetry: () => ref.invalidate(guestBackupsProvider(guest.ref)),
        builder: (context, list, banner) => PageList(
          onRefresh: () => refreshProvider(ref, guestBackupsProvider(guest.ref).future),
          children: [
            ?banner,
            FilledButton.icon(
              onPressed: busy || guest.template ? null : () => showBackupSheet(context, ref, guest),
              icon: busy
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(LucideIcons.cloudUpload, size: 20),
              label: Text(busy ? l.pendingBackup : l.createBackup),
            ),
            const SizedBox(height: 14),
            if (list.isEmpty)
              Card(
                child: EmptyHint(icon: LucideIcons.archive, text: l.noBackups),
              )
            else
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  l.tapBackupToRestore,
                  style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                ),
              ),
            if (list.isEmpty)
              const SizedBox.shrink()
            else
              ListCard(
                children: [
                  for (final b in list)
                    NavRow(
                      icon: b.protected ? LucideIcons.lock : LucideIcons.archive,
                      title: context.when(b.created),
                      subtitle: [
                        b.storage,
                        f.bytes(b.size),
                        if (b.notes != null && b.notes!.isNotEmpty) b.notes!,
                      ].join(' · '),
                      trailing: b.verified == true
                          ? Pill(label: l.verified, tone: PillTone.success, icon: LucideIcons.shieldCheck)
                          : null,
                      onTap: busy ? null : () => openRestorePage(context, guest, b),
                    ),
                ],
              ),
          ],
        ),
      );
    },
  );
}

class GuestTasksPage extends StatelessWidget {
  const GuestTasksPage({super.key, required this.vmid});
  final int vmid;

  @override
  Widget build(BuildContext context) => GuestSubPage(
    vmid: vmid,
    title: context.l10n.taskLog,
    builder: (context, ref, guest) {
      final tasks = ref.watch(guestTasksProvider(guest.ref));
      return AsyncView(
        value: tasks,
        onRetry: () => ref.invalidate(guestTasksProvider(guest.ref)),
        builder: (context, list, banner) => PageList(
          onRefresh: () => refreshProvider(ref, guestTasksProvider(guest.ref).future),
          children: [
            ?banner,
            if (list.isEmpty)
              Card(
                child: EmptyHint(icon: LucideIcons.listChecks, text: context.l10n.noTasks),
              )
            else
              ListCard(
                children: [for (final t in list) TaskRow(task: t, guestName: guest.name)],
              ),
          ],
        ),
      );
    },
  );
}
