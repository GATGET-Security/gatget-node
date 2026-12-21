import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/context_ext.dart';
import 'download_page.dart';
import 'lxc_wizard.dart';
import 'provisioning_providers.dart';
import 'vm_wizard.dart';

/// Entry point behind the "+" button of the instance list.
Future<void> showCreateInstanceSheet(BuildContext context, WidgetRef ref) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (sheetContext) {
    final l = sheetContext.l10n;
    void open(Future<void> Function(BuildContext) route) {
      Navigator.of(sheetContext).pop();
      unawaited(route(context));
    }

    // Scrollable so the three entries stay reachable on small phones in
    // landscape or with a very large system font.
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(l.createInstance, style: sheetContext.text.titleLarge),
            ),
            ListTile(
              leading: const Icon(LucideIcons.box),
              title: Text(l.newContainer),
              subtitle: Text(l.newContainerHint),
              onTap: () => open(openLxcWizard),
            ),
            ListTile(
              leading: const Icon(LucideIcons.monitor),
              title: Text(l.newVm),
              subtitle: Text(l.newVmHint),
              onTap: () => open(openVmWizard),
            ),
            const Divider(indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(LucideIcons.download),
              title: Text(l.downloadTitle),
              subtitle: Text(l.downloadHint),
              onTap: () {
                final nodes = ref.read(onlineNodesProvider);
                if (nodes.isEmpty) return;
                open((c) => openDownloadPage(c, node: nodes.first.name));
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  },
);
