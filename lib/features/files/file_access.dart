import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_links.dart';
import '../../app/maintenance_providers.dart';
import '../../app/router.dart';
import '../../app/ssh_providers.dart';
import '../../app/ssh_suggestions.dart';
import '../../data/maintenance/target.dart';
import '../../data/ssh/ssh_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../manage/confirm_sheet.dart';
import '../tasks/task_runner.dart';
import '../terminal/ssh_host_page.dart';
import '../terminal/ssh_prompts.dart';

/// Leads from a node or guest to its files. Without an SSH connection for
/// it, the way to choose or set one up.
class FilesRow extends ConsumerWidget {
  const FilesRow({super.key, required this.target});
  final MaintenanceTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final host = ref.watch(fileHostProvider(target.key));
    final demo = ref.watch(demoModeProvider);
    void open(SshHost h) => unawaited(context.push(Routes.filesAbove(h.id)));
    Future<void> choose() async {
      final chosen = await chooseFileHost(context, ref, target);
      if (chosen != null && context.mounted) open(chosen);
    }

    return NavRow(
      icon: LucideIcons.folderOpen,
      title: l.fmTitle,
      subtitle: host != null
          ? 'SSH · ${host.displayName}'
          : demo
          ? l.fmAccessDemo
          : l.fmAccessNone,
      trailing: host == null || demo
          ? null
          : IconButton(
              tooltip: l.fmAccessChange,
              icon: const Icon(LucideIcons.arrowLeftRight, size: 18),
              onPressed: () => unawaited(choose()),
            ),
      onTap: host != null
          ? () => open(host)
          : demo
          ? null
          : () => unawaited(choose()),
    );
  }
}

/// Lets the user pick or set up the SSH connection for the files of
/// [target], and checks that it leads there. Returns the assigned host.
Future<SshHost?> chooseFileHost(BuildContext context, WidgetRef ref, MaintenanceTarget target) async {
  final serverId = activeServerId(ref);
  if (serverId == null) return null;
  while (true) {
    if (!context.mounted || !sameServer(context, ref, serverId)) return null;
    final choice = await showAppSheet<_Choice>(
      context: context,
      builder: (_) => _FileHostSheet(target: target),
    );
    if (choice == null || !context.mounted || !sameServer(context, ref, serverId)) return null;
    final host = choice.host;
    if (host == null) {
      await ref.read(fileLinksProvider).remove(serverId, target);
      return null;
    }
    // A wrong machine or failed sign-in leads back to the choice.
    if (await _assign(context, ref, serverId, target, host)) return host;
  }
}

/// A host, or none any more.
final class _Choice {
  const _Choice(this.host);
  final SshHost? host;
}

Future<bool> _assign(
  BuildContext context,
  WidgetRef ref,
  String serverId,
  MaintenanceTarget target,
  SshHost host,
) async {
  final l = context.l10n;
  final links = ref.read(fileLinksProvider);
  final navigator = Navigator.of(context, rootNavigator: true);
  // Password prompts appear above the progress.
  final progress = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(content: LoadingPanel(message: l.mntLinkVerifying)),
    ),
  );
  unawaited(navigator.push(progress));
  var proven = false;
  Object? error;
  try {
    proven = await links.verify(target, host, DialogSshPrompter(() => context.mounted ? context : null));
  } on Object catch (e) {
    error = e;
  }
  if (progress.isActive && navigator.mounted) navigator.removeRoute(progress);
  if (!context.mounted || !sameServer(context, ref, serverId)) return false;
  if (error != null) {
    await showErrorDetails(context, error, title: l.mntLinkFailed);
    return false;
  }
  if (!proven) {
    final sure = await showConfirmSheet(
      context,
      icon: LucideIcons.shieldQuestionMark,
      title: l.fmAccessUnprovenTitle(target.name),
      body: l.fmAccessUnprovenBody(host.address, target.name),
      confirmLabel: l.fmAccessUnprovenDo,
    );
    if (!sure || !context.mounted || !sameServer(context, ref, serverId)) return false;
  }
  await links.assign(serverId, target, host);
  if (context.mounted) context.showSnack(l.mntLinked(host.displayName, target.name));
  return true;
}

class _FileHostSheet extends ConsumerStatefulWidget {
  const _FileHostSheet({required this.target});
  final MaintenanceTarget target;

  @override
  ConsumerState<_FileHostSheet> createState() => _FileHostSheetState();
}

class _FileHostSheetState extends ConsumerState<_FileHostSheet> {
  bool _showOthers = false;

  void _pick(SshHost? host) => Navigator.of(context).pop(_Choice(host));

  Future<void> _new(SshSuggestions? s) async {
    final host = await openSshHostPage(
      context,
      // Who signs in decides what is allowed: no suggestion of root here.
      draft: (address: s?.address ?? '', name: widget.target.name, user: ''),
    );
    if (host != null && mounted) _pick(host);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final target = widget.target;
    final suggestions = ref.watch(sshSuggestionsProvider(target)).value;
    final matching = suggestions?.matching ?? const <SshHost>[];
    final hosts = ref.watch(sshHostsProvider);
    final others = suggestions?.others ?? hosts;
    final own = ref.watch(maintenanceViewProvider.select((r) => r.fileLinks.containsKey(target.key)));

    Widget hostTile(SshHost h, {bool match = false}) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      leading: Icon(LucideIcons.keyRound, color: match ? context.theme.colorScheme.primary : null),
      title: Text(h.displayName),
      subtitle: Text(match ? '${h.address} · ${l.accMatches}' : h.address),
      trailing: const Icon(LucideIcons.chevronRight, size: 18),
      onTap: () => _pick(h),
    );

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(l.fmFilesOf(target.name), style: context.text.titleLarge),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(l.fmAccessHint, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
            ),
            for (final h in matching) hostTile(h, match: true),
            if (others.isNotEmpty && matching.isNotEmpty && !_showOthers)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: const Icon(LucideIcons.ellipsis),
                title: Text(l.accOtherHosts(others.length)),
                onTap: () => setState(() => _showOthers = true),
              )
            else
              for (final h in others) hostTile(h),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: const Icon(LucideIcons.plus),
              title: Text(l.accNewSsh),
              subtitle: suggestions?.address == null ? null : Text(l.accNewSshHint),
              onTap: () => unawaited(_new(suggestions)),
            ),
            if (own)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: const Icon(LucideIcons.unlink),
                title: Text(l.mntUnlink),
                onTap: () => _pick(null),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
