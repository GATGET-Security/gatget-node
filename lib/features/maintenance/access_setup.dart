import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/maintenance_providers.dart';
import '../../app/providers.dart';
import '../../app/ssh_providers.dart';
import '../../app/ssh_suggestions.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/maintenance/target.dart';
import '../../data/ssh/ssh_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../provisioning/form_widgets.dart';
import '../servers/tfa_dialog.dart';
import '../tasks/task_runner.dart';
import '../terminal/ssh_host_page.dart';
import '../terminal/ssh_prompts.dart';
import 'console_flow.dart';

/// Makes sure the app can run its checks and updates on [target]: `true`
/// right away if it can, otherwise after the user went through the one step
/// that is missing. Containers are reached through their node, so one setup
/// covers all of them.
Future<bool> ensureAccess(BuildContext context, WidgetRef ref, MaintenanceTarget target) async {
  if (target.kind != SystemKind.node && target.kind != SystemKind.lxc) return true;
  if (ref.read(maintenanceBackendProvider).canReachNode(target.node!)) return true;
  return setUpAccess(context, ref, MaintenanceTarget.node(target.node!));
}

/// Offers the ways to [target] (a node or VM), simplest first. An SSH host
/// is only stored after the machine proved to be the right one.
Future<bool> setUpAccess(BuildContext context, WidgetRef ref, MaintenanceTarget target) async {
  final serverId = activeServerId(ref);
  while (true) {
    if (!context.mounted || !sameServer(context, ref, serverId)) return false;
    final choice = await showAppSheet<_Choice>(
      context: context,
      builder: (_) => _AccessSheet(target: target),
    );
    if (choice == null || !context.mounted || !sameServer(context, ref, serverId)) return false;
    switch (choice) {
      case _SignedIn():
        return true;
      case _Console():
        openUpgradeConsole(context, target.node!);
        return false;
      case _Use(:final host):
        // A wrong machine or failed sign-in leads back to the choice.
        if (await _link(context, ref, target, host)) return true;
    }
  }
}

sealed class _Choice {
  const _Choice();
}

final class _SignedIn extends _Choice {
  const _SignedIn();
}

final class _Console extends _Choice {
  const _Console();
}

final class _Use extends _Choice {
  const _Use(this.host);
  final SshHost host;
}

/// Connects, checks identity and root rights, and assigns [host].
Future<bool> _link(BuildContext context, WidgetRef ref, MaintenanceTarget target, SshHost host) async {
  final l = context.l10n;
  final prompter = DialogSshPrompter(() => context.mounted ? context : null);
  final busy = showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(content: LoadingPanel(message: l.mntLinkVerifying)),
  );
  final navigator = Navigator.of(context, rootNavigator: true);
  var open = true;
  unawaited(busy.whenComplete(() => open = false));
  Object? error;
  try {
    // Password prompts appear above the progress dialog.
    await ref.read(maintenanceProvider.notifier).link(target, host, prompter: prompter);
  } on Object catch (e) {
    error = e;
  }
  if (open && navigator.mounted) navigator.pop();
  if (!context.mounted) return error == null;
  if (error != null) {
    await showErrorDetails(context, error, title: l.mntLinkFailed);
    return false;
  }
  context.showSnack(l.mntLinked(host.displayName, target.name));
  return true;
}

class _AccessSheet extends ConsumerStatefulWidget {
  const _AccessSheet({required this.target});
  final MaintenanceTarget target;

  @override
  ConsumerState<_AccessSheet> createState() => _AccessSheetState();
}

class _AccessSheetState extends ConsumerState<_AccessSheet> {
  final _password = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  bool _showOthers = false;
  Object? _error;
  late final String? _serverId;

  MaintenanceTarget get _target => widget.target;

  @override
  void initState() {
    super.initState();
    _serverId = activeServerId(ref);
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  /// Signs in as `root@pam` for this session. The password leaves this
  /// field only towards the server and is not kept anywhere.
  Future<void> _signIn() async {
    if (_password.text.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final root = ref.read(rootSessionProvider.notifier);
    try {
      final challenge = await root.signIn(_password.text, serverId: _serverId);
      _password.clear();
      if (challenge != null && !await _secondFactor(root, challenge)) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      if (mounted) Navigator.of(context).pop(const _SignedIn());
    } on Object catch (e) {
      if (!mounted) return;
      _password.clear();
      setState(() {
        _busy = false;
        _error = e;
      });
    }
  }

  Future<bool> _secondFactor(RootSessionController root, TfaChallenge challenge) async {
    var invalid = false;
    while (true) {
      if (!mounted) return false;
      final answer = await showTfaDialog(context, challenge: challenge, invalid: invalid);
      if (answer == null) return false;
      try {
        await root.completeTfa(challenge, answer.code, serverId: _serverId, method: answer.method);
        return true;
      } on ProxmoxAuthException {
        invalid = true;
      }
    }
  }

  Future<void> _new(SshSuggestions? s) async {
    final host = await openSshHostPage(
      context,
      draft: (address: s?.address ?? '', name: _target.name, user: s?.user ?? 'root'),
    );
    if (host != null && mounted) Navigator.of(context).pop(_Use(host));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final isNode = _target.kind == SystemKind.node;
    final suggestions = ref.watch(sshSuggestionsProvider(_target)).value;
    final hosts = ref.watch(sshHostsProvider);
    final demo = ref.watch(demoModeProvider);
    final ownConsole = ref.watch(connectedRepositoryProvider)?.canUseUpgradeConsole ?? false;
    // With a root sign-in that gives no usable shell, another one would not
    // help either.
    final offerRoot = isNode && !demo && !ref.watch(rootSessionProvider);
    final matching = suggestions?.matching ?? const <SshHost>[];
    final others = suggestions?.others ?? hosts;

    Widget hostTile(SshHost h, {bool match = false}) => ListTile(
      leading: Icon(LucideIcons.keyRound, color: match ? context.theme.colorScheme.primary : null),
      title: Text(h.displayName),
      subtitle: Text(match ? '${h.address} · ${l.accMatches}' : h.address),
      trailing: const Icon(LucideIcons.chevronRight, size: 18),
      onTap: _busy ? null : () => Navigator.of(context).pop(_Use(h)),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                child: Text(l.accTitle(_target.name), style: context.text.titleLarge),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Text(
                  isNode ? l.accNodeHint : l.accVmHint,
                  style: context.text.bodyMedium?.copyWith(color: c.textMuted),
                ),
              ),
              if (offerRoot) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    controller: _password,
                    obscureText: _obscure,
                    autocorrect: false,
                    enableSuggestions: false,
                    enableIMEPersonalizedLearning: false,
                    enabled: !_busy,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => unawaited(_signIn()),
                    decoration: InputDecoration(
                      labelText: l.accRootPassword,
                      helperText: l.accRootHint,
                      helperMaxLines: 4,
                      errorText: _error == null ? null : describeError(context, _error!).title,
                      errorMaxLines: 3,
                      suffixIcon: IconButton(
                        tooltip: _obscure ? l.showPassword : l.hidePassword,
                        icon: Icon(_obscure ? LucideIcons.eye : LucideIcons.eyeOff),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: FilledButton(
                    onPressed: _busy || _password.text.isEmpty ? null : () => unawaited(_signIn()),
                    child: _busy
                        ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(l.mntSignIn),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                  child: Text(l.accOrSsh, style: context.text.labelLarge?.copyWith(color: c.textMuted)),
                ),
              ],
              if (isNode && !demo && !offerRoot && !ref.read(maintenanceBackendProvider).canReachNode(_target.node!))
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: FormNotice(text: l.accNoShell, warning: true),
                ),
              for (final h in matching) hostTile(h, match: true),
              if (others.isNotEmpty && matching.isNotEmpty && !_showOthers)
                ListTile(
                  leading: const Icon(LucideIcons.ellipsis),
                  title: Text(l.accOtherHosts(others.length)),
                  onTap: () => setState(() => _showOthers = true),
                )
              else
                for (final h in others) hostTile(h),
              if (!demo)
                ListTile(
                  leading: const Icon(LucideIcons.plus),
                  title: Text(l.accNewSsh),
                  subtitle: Text(l.accNewSshHint),
                  onTap: _busy ? null : () => unawaited(_new(suggestions)),
                ),
              if (isNode && ownConsole)
                ListTile(
                  leading: const Icon(LucideIcons.squareTerminal),
                  title: Text(l.accConsole),
                  subtitle: Text(l.accConsoleHint),
                  onTap: _busy ? null : () => Navigator.of(context).pop(const _Console()),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
