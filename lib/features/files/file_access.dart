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
class FilesRow extends ConsumerStatefulWidget {
  const FilesRow({super.key, required this.target});
  final MaintenanceTarget target;

  @override
  ConsumerState<FilesRow> createState() => _FilesRowState();
}

class _FilesRowState extends ConsumerState<FilesRow> {
  bool _busy = false;

  /// Shows the files of the host that [find] settles on.
  Future<void> _open(Future<SshHost?> Function() find) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final host = await find();
      if (host != null && mounted) unawaited(context.push(Routes.filesAbove(host.id)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final target = widget.target;
    final host = ref.watch(fileHostProvider(target.key));
    final demo = ref.watch(demoModeProvider);
    return NavRow(
      icon: LucideIcons.folderOpen,
      title: l.fmTitle,
      subtitle: host != null
          ? 'SSH · ${host.displayName}'
          : demo
          ? l.fmAccessDemo
          : l.fmAccessNone,
      trailing: _busy
          ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
          : host == null || demo
          ? null
          : IconButton(
              tooltip: l.fmAccessChange,
              icon: const Icon(LucideIcons.arrowLeftRight, size: 18),
              onPressed: () => unawaited(_open(() => chooseFileHost(context, ref, target))),
            ),
      onTap: host == null && demo
          ? null
          : () => unawaited(
              _open(() async {
                if (host == null) return chooseFileHost(context, ref, target);
                return demo ? host : _confirmed(context, ref, target, host);
              }),
            ),
    );
  }
}

/// [host] if it still belongs to [target]. Otherwise it has to be proven or
/// confirmed again, or another one chosen: the number of a guest that was
/// deleted may belong to a new one.
Future<SshHost?> _confirmed(BuildContext context, WidgetRef ref, MaintenanceTarget target, SshHost host) async {
  final serverId = activeServerId(ref);
  if (serverId == null) return null;
  final state = await ref.read(fileLinksProvider).check(serverId, target, host);
  if (!context.mounted || !sameServer(context, ref, serverId)) return null;
  if (state == LinkState.current) return host;
  if (await _assign(context, ref, serverId, target, host, changed: state == LinkState.changed)) return host;
  return context.mounted ? chooseFileHost(context, ref, target) : null;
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
  SshHost host, {
  bool changed = false,
}) async {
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
  ({bool proven, Set<String> marks})? result;
  Object? error;
  try {
    result = await links.verify(target, host, DialogSshPrompter(() => context.mounted ? context : null));
  } on Object catch (e) {
    error = e;
  }
  if (progress.isActive && navigator.mounted) navigator.removeRoute(progress);
  if (!context.mounted || !sameServer(context, ref, serverId)) return false;
  if (result == null) {
    await showErrorDetails(context, error!, title: l.mntLinkFailed);
    return false;
  }
  if (!result.proven) {
    final sure = await showConfirmSheet(
      context,
      icon: LucideIcons.shieldQuestionMark,
      title: l.fmAccessUnprovenTitle(target.name),
      body: [
        if (changed) l.fmAccessChanged(target.name),
        l.fmAccessUnprovenBody(host.address, target.name),
      ].join('\n\n'),
      confirmLabel: l.fmAccessUnprovenDo,
    );
    if (!sure || !context.mounted || !sameServer(context, ref, serverId)) return false;
  }
  await links.assign(serverId, target, host, result.marks);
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
