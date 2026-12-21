import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/maintenance_providers.dart';
import '../../app/maintenance_summary.dart';
import '../../app/router.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../terminal/console_guide.dart';

/// Console that belongs to a system, as `TerminalTarget.key`; `null` when
/// the app cannot open one.
///
/// Guests use their own console on the node, not a shell through the
/// network: it keeps running when the phone loses its connection.
String? consoleOf(WidgetRef ref, MaintenanceTarget target) {
  switch (target.kind) {
    case SystemKind.node:
      final host = ref.watch(maintenanceLinkProvider(target.key));
      return host == null || host.demo ? target.key.replaceFirst('/', ':') : 'ssh:${host.id}';
    case SystemKind.lxc:
      return 'guest:${target.vmid}';
    case SystemKind.qemu:
      final guest = guestOf(target, ref.watch(overviewProvider).value?.value);
      if (guest != null && supportsTextConsole(guest)) return 'guest:${target.vmid}';
      final host = ref.watch(maintenanceLinkProvider(target.key));
      return host == null ? null : 'ssh:${host.id}';
    case SystemKind.ssh:
      return target.key.replaceFirst('/', ':');
  }
}

/// Opens the console of [target] and offers [steps] there.
void openGuide(
  BuildContext context,
  WidgetRef ref, {
  required MaintenanceTarget target,
  required String console,
  required String title,
  required List<GuideStep> steps,
}) => openConsoleGuide(
  context,
  ref,
  route: console,
  guide: ConsoleGuide(targetKey: console, title: title, steps: steps),
);

/// The official Proxmox upgrade console of a node.
void openUpgradeConsole(BuildContext context, String node) =>
    context.go(Uri(path: Routes.terminal, queryParameters: {'target': 'upgrade:$node'}).toString());

/// Commands that finish an interrupted package installation. The user runs
/// them; nothing is repaired automatically.
List<GuideStep> repairSteps(BuildContext context) {
  final l = context.l10n;
  return [
    GuideStep(title: l.mntRepairConfigure, command: 'dpkg --configure -a'),
    GuideStep(title: l.mntRepairFix, command: 'apt-get install --fix-broken'),
  ];
}
