import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/maintenance_summary.dart';
import '../../app/providers.dart';
import '../../app/shell.dart' show maintenanceBranch;
import '../../data/settings/app_settings.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/add_button.dart';
import '../../ui/widgets/area_page.dart';
import '../backups/backups_page.dart';
import '../settings/settings_button.dart';
import 'maintenance_page.dart';

/// Main view "Maintenance": updates and backups.
class MaintenanceArea extends ConsumerWidget {
  const MaintenanceArea({super.key, this.request});
  final AreaRequest? request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final due = ref.watch(maintenanceBadgeProvider) ?? 0;
    return AreaPage(
      branch: maintenanceBranch,
      title: l.navMaintenance,
      request: request,
      initial: ref.read(settingsProvider).maintenanceTab.index,
      onChanged: (i) => unawaited(
        ref.read(settingsProvider.notifier).update((s) => s.copyWith(maintenanceTab: MaintenanceTab.values[i])),
      ),
      actions: const [SettingsButton()],
      tabs: [
        AreaTab(label: l.mntUpdates, badge: due, badgeLabel: l.mntAttention(due), child: const MaintenancePage()),
        AreaTab(
          label: l.backups,
          button: ref.watch(sessionConnectedProvider)
              ? AddButton(tooltip: l.createBackup, onPressed: () => unawaited(pickGuestForBackup(context, ref)))
              : null,
          child: const BackupManagementPage(),
        ),
      ],
    );
  }
}
