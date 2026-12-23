import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/maintenance_providers.dart';
import '../../app/router.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/cards.dart';

/// Leads from a node or guest to its files if an SSH host is assigned to it
/// (Maintenance checks that it really is that system); nothing without one.
class FilesRow extends ConsumerWidget {
  const FilesRow({super.key, required this.targetKey});

  /// As in `MaintenanceTarget.key`.
  final String targetKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final host = ref.watch(maintenanceLinkProvider(targetKey));
    if (host == null) return const SizedBox.shrink();
    return NavRow(
      icon: LucideIcons.folderOpen,
      title: context.l10n.fmTitle,
      subtitle: 'SSH · ${host.displayName}',
      onTap: () => unawaited(context.push(Routes.files(host.id))),
    );
  }
}
