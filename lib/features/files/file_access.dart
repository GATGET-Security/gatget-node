import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/container_files.dart';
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
import 'container_access.dart';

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
    // Without an SSH connection of its own, a container opens through its
    // node: at once if that is switched on, else after an explanation.
    final node = host == null && isContainer(target)
        ? ref.watch(nodeHostProvider(target.node!))
        : host?.container?.nodeHost;
    return NavRow(
      icon: LucideIcons.folderOpen,
      title: l.fmTitle,
      subtitle: node != null
          ? '${l.ctVia} · ${target.node}'
          : host != null
          ? 'SSH · ${host.displayName}'
          : demo
          ? l.fmAccessDemo
          : l.fmAccessNone,
      trailing: _busy
          ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
          : host == null && node == null || demo
          ? null
          : IconButton(
              tooltip: l.fmAccessChange,
              icon: const Icon(LucideIcons.arrowLeftRight, size: 18),
              onPressed: () => unawaited(_open(() => chooseFileHost(context, ref, target))),
            ),
      onTap: host == null && node == null && demo
          ? null
          : () => unawaited(
              _open(() async {
                if (node != null) return openContainer(context, ref, target);
                if (host == null) return chooseFileHost(context, ref, target);
                return demo ? host : confirmFileHost(context, ref, target, host);
              }),
            ),
    );
  }
}

/// Whether the user is still looking at the page of [context]. The check of a
/// known host takes its time and does not hold anybody up.
bool _onScreen(BuildContext context) =>
    TickerMode.valuesOf(context).enabled && (ModalRoute.of(context)?.isCurrent ?? true);

/// [host] if it is [target] right now. Otherwise the user has to confirm it
/// or to choose another one.
Future<SshHost?> confirmFileHost(BuildContext context, WidgetRef ref, MaintenanceTarget target, SshHost host) async {
  if (host.container != null) return openContainer(context, ref, target);
  final serverId = activeServerId(ref);
  if (serverId == null) return null;
  final checked = await _assign(context, ref, serverId, target, host, known: true);
  if (checked != null) return checked;
  return context.mounted && _onScreen(context) ? chooseFileHost(context, ref, target) : null;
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
    if (choice.viaNode) {
      if (await openContainer(context, ref, target) case final container?) return container;
      continue;
    }
    final host = choice.host;
    if (host == null) {
      await ref.read(fileLinksProvider).remove(serverId, target);
      return null;
    }
    // A wrong machine or failed sign-in leads back to the choice.
    if (await _assign(context, ref, serverId, target, host) case final assigned?) return assigned;
  }
}

/// A host, or none any more.
final class _Choice {
  const _Choice(this.host) : viaNode = false;
  const _Choice.viaNode() : host = null, viaNode = true;
  final SshHost? host;

  /// A container, through its Proxmox host.
  final bool viaNode;
}

/// Checks whether [host] is [target], asks if nobody can tell, and remembers
/// it. A host that is [known] already gets by without a word if all is well.
Future<SshHost?> _assign(
  BuildContext context,
  WidgetRef ref,
  String serverId,
  MaintenanceTarget target,
  SshHost host, {
  bool known = false,
}) async {
  final l = context.l10n;
  final links = ref.read(fileLinksProvider);
  final hosts = ref.read(sshHostsProvider.notifier);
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
  if (!known) unawaited(navigator.push(progress));
  LinkCheck? checked;
  Object? error;
  try {
    checked = await links.check(serverId, target, host, DialogSshPrompter(() => context.mounted ? context : null));
  } on Object catch (e) {
    error = e;
  }
  if (progress.isActive && navigator.mounted) navigator.removeRoute(progress);
  if (!context.mounted || !sameServer(context, ref, serverId) || !_onScreen(context)) return null;
  if (checked == null) {
    await showErrorDetails(context, error!, title: l.mntLinkFailed);
    return null;
  }
  final sure = checked.state == LinkState.proven || checked.state == LinkState.confirmed;
  if (!sure) {
    final confirmed = await showConfirmSheet(
      context,
      icon: LucideIcons.shieldQuestionMark,
      title: l.fmAccessUnprovenTitle(target.name),
      body: [
        if (checked.state == LinkState.changed) l.fmAccessChanged(target.name),
        l.fmAccessUnprovenBody(host.address, target.name),
      ].join('\n\n'),
      confirmLabel: l.fmAccessUnprovenDo,
    );
    if (!confirmed || !context.mounted || !sameServer(context, ref, serverId)) return null;
  }
  await links.assign(serverId, target, checked);
  await ref.read(containerFilesProvider(serverId).notifier).leave(target.key);
  // Proven or confirmed: from now on it can go by the name of the system.
  await hosts.nameAfter(checked.host.id, target.name);
  if (context.mounted && !(known && sure)) context.showSnack(l.mntLinked(checked.host.displayName, target.name));
  return checked.host;
}

/// Which of several addresses to use; empty for another one.
Future<String?> _whichAddress(BuildContext context, String name, List<String> addresses) => showAppSheet<String>(
  context: context,
  showDragHandle: true,
  builder: (context) {
    final l = context.l10n;
    const padding = EdgeInsets.symmetric(horizontal: 24);
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
            child: Text(l.sshWhichAddress(name), style: context.text.titleLarge),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              l.sshWhichAddressHint,
              style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted),
            ),
          ),
          for (final a in addresses)
            ListTile(
              contentPadding: padding,
              leading: const Icon(LucideIcons.network),
              title: Text(a),
              onTap: () => Navigator.of(context).pop(a),
            ),
          ListTile(
            contentPadding: padding,
            leading: const Icon(LucideIcons.pencil),
            title: Text(l.sshAddressManual),
            onTap: () => Navigator.of(context).pop(''),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  },
);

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
    var address = s?.address ?? '';
    if ((s?.addresses.length ?? 0) > 1) {
      final picked = await _whichAddress(context, widget.target.name, s!.addresses);
      if (picked == null || !mounted) return;
      address = picked;
    }
    final host = await openSshHostPage(
      context,
      // Who signs in decides what is allowed: no suggestion of root here.
      draft: (address: address, name: widget.target.name, user: ''),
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
            if (isContainer(target))
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: Icon(LucideIcons.server, color: context.theme.colorScheme.primary),
                title: Text(l.ctVia),
                subtitle: Text(l.ctViaHint(target.node!)),
                trailing: const Icon(LucideIcons.chevronRight, size: 18),
                onTap: () => Navigator.of(context).pop(const _Choice.viaNode()),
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
