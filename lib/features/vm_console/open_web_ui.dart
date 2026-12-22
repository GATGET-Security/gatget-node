import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers.dart';
import '../../app/remote_access.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/app_sheet.dart';
import 'vm_console_page.dart';

/// Opens the graphical console of a running VM inside the app.
void openVmConsole(BuildContext context, WidgetRef ref, Guest vm) {
  final repo = ref.read(repositoryProvider);
  if (repo.isDemo) return context.showSnack(context.l10n.vmConsoleDemo);
  unawaited(
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(builder: (_) => VmConsolePage(vm: vm))),
  );
}

/// Opens [guest] in the web interface. The browser cannot use the VPN of
/// this app: whoever needs that hears it before a page that never loads.
Future<void> openWebUi(BuildContext context, WidgetRef ref, Guest guest) async {
  final uri = ref.read(repositoryProvider).webUiUri(guest: guest.ref);
  if (uri == null) return context.showSnack(context.l10n.vmConsoleDemo);
  if (ref.read(remoteAccessProvider).path == ServerPath.tunnel) {
    final console = guest.type == GuestType.qemu && guest.isRunning && !guest.template;
    final inApp = await showAppSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final l = context.l10n;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(LucideIcons.globeLock, size: 40, color: context.theme.colorScheme.primary),
                const SizedBox(height: 12),
                Text(l.browserVpnTitle, textAlign: TextAlign.center, style: context.text.titleLarge),
                const SizedBox(height: 8),
                Text(l.browserVpnBody, textAlign: TextAlign.center, style: context.text.bodyMedium),
                const SizedBox(height: 20),
                if (console) ...[
                  FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.browserVpnConsole)),
                  const SizedBox(height: 8),
                ],
                OutlinedButton(onPressed: () => Navigator.pop(context, false), child: Text(l.browserVpnAnyway)),
              ],
            ),
          ),
        );
      },
    );
    if (inApp == null || !context.mounted) return;
    if (inApp) return openVmConsole(context, ref, guest);
  }
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}
