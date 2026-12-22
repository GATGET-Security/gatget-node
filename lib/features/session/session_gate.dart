import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../app/remote_access.dart';
import '../../app/router.dart';
import '../../app/vpn_profiles.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/servers/server_profile.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/async_view.dart';
import '../servers/certificate_sheet.dart';
import '../servers/server_switcher.dart';
import '../vpn/vpn_actions.dart';

/// Shows [child] only while the active server is connected; otherwise the
/// connection state with the action that resolves it (log in, enter TFA
/// code, review certificate, retry, switch server).
class SessionGate extends ConsumerWidget {
  const SessionGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final l = context.l10n;
    final Widget body = switch (session) {
      SessionConnected() => child,
      SessionIdle() => EmptyHint(
        icon: LucideIcons.server,
        text: l.noServerHint,
        action: FilledButton(onPressed: () => context.push(Routes.addServer), child: Text(l.addServer)),
      ),
      SessionConnecting(:final profile) => LoadingPanel(
        message: ref.watch(connectionStatusProvider).path == ServerPath.starting
            ? '${l.vpnStStarting} …'
            : l.sessionConnectingTo(profile.displayName),
      ),
      SessionNeedsPassword(:final profile, :final error) => _PasswordPrompt(profile: profile, error: error),
      SessionNeedsTfa(:final profile, :final challenge, :final error) => _TfaPrompt(
        profile: profile,
        challenge: challenge,
        error: error,
      ),
      SessionFailed(:final profile, :final error) => _FailedView(profile: profile, error: error),
    };
    if (session is SessionConnected) return body;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: body),
      ),
    );
  }
}

class _FailedView extends ConsumerWidget {
  const _FailedView({required this.profile, required this.error});

  final ServerProfile profile;
  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final isCert = error is ProxmoxCertificateException;
    final way = ref.watch(connectionStatusProvider);
    final cause = error is ProxmoxConnectionException && way.problem != null ? ServerPathException(way.problem) : error;
    // Another device at the address of the server: its certificate is no
    // reason to trust it if the real one can be reached through the VPN.
    final problem = isCert && way.problem == PathProblem.foreign
        ? way.problem
        : cause is ServerPathException
        ? cause.problem
        : null;
    final noVpn =
        cause is ProxmoxConnectionException &&
        ref.watch(vpnPlatformProvider).supported &&
        vpnProfileFor(ref.watch(vpnProfilesProvider), profile) == null;
    return ErrorPanel(
      error: cause,
      onRetry: isCert ? null : () => ref.read(sessionProvider.notifier).reconnect(),
      actions: [
        ...pathActions(context, ref, problem),
        if (noVpn) OutlinedButton(onPressed: () => unawaited(context.push(Routes.vpn)), child: Text(l.vpnSetUp)),
        if (isCert && problem != PathProblem.foreign)
          FilledButton.icon(
            onPressed: () => reviewCertificate(context, ref, profile),
            icon: const Icon(LucideIcons.shieldCheck, size: 18),
            label: Text(l.certReviewAction),
          ),
        if (error is MissingSecretException || error is ProxmoxAuthException || problem == PathProblem.foreign)
          OutlinedButton(onPressed: () => context.push(Routes.editServer(profile.id)), child: Text(l.editServer)),
        OutlinedButton(onPressed: () => showServerPicker(context), child: Text(l.switchServer)),
      ],
    );
  }
}

/// Shows the certificate the server has now, on the current way to it, and
/// pins it when trusted. The one of the failed attempt may come from another
/// network.
Future<void> reviewCertificate(BuildContext context, WidgetRef ref, ServerProfile profile) async {
  // The page can go away while the user reads.
  final servers = ref.read(serversProvider.notifier);
  final CertificateInfo info;
  try {
    info = await ref.read(serverConnectorProvider).probeCertificate(profile.endpoint);
  } on Object catch (e) {
    if (context.mounted) context.showSnack(describeError(context, e).title, error: true);
    return;
  }
  if (!context.mounted) return;
  final trusted = await showCertificateSheet(
    context,
    info: info,
    host: profile.endpoint.display,
    review: profile.pinnedFingerprint != null ? CertificateReview.changed : CertificateReview.unconfirmed,
  );
  if (!trusted) return;
  // Saving the new pin restarts the session for this profile.
  await servers.save(profile.copyWith(pinnedFingerprint: info.sha256));
}

class _PasswordPrompt extends ConsumerStatefulWidget {
  const _PasswordPrompt({required this.profile, this.error});

  final ServerProfile profile;
  final Object? error;

  @override
  ConsumerState<_PasswordPrompt> createState() => _PasswordPromptState();
}

class _PasswordPromptState extends ConsumerState<_PasswordPrompt> {
  final _controller = TextEditingController();
  bool _obscure = true;
  bool _remember = false;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_controller.text.isEmpty || _busy) return;
    setState(() => _busy = true);
    await ref.read(sessionProvider.notifier).submitPassword(_controller.text, remember: _remember);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(LucideIcons.lockKeyhole, size: 34),
              const SizedBox(height: 12),
              Text(
                l.loginTitle(widget.profile.displayName),
                textAlign: TextAlign.center,
                style: context.text.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                widget.profile.userLabel,
                textAlign: TextAlign.center,
                style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _controller,
                obscureText: _obscure,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                enableIMEPersonalizedLearning: false,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: l.password,
                  errorText: widget.error == null ? null : describeError(context, widget.error!).title,
                  suffixIcon: IconButton(
                    tooltip: _obscure ? l.showPassword : l.hidePassword,
                    icon: Icon(_obscure ? LucideIcons.eye : LucideIcons.eyeOff),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _remember,
                onChanged: (v) => setState(() => _remember = v ?? false),
                title: Text(l.rememberPassword),
                subtitle: Text(l.rememberPasswordHint),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(l.login),
              ),
              TextButton(onPressed: () => showServerPicker(context), child: Text(l.switchServer)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TfaPrompt extends ConsumerStatefulWidget {
  const _TfaPrompt({required this.profile, required this.challenge, this.error});

  final ServerProfile profile;
  final TfaChallenge challenge;
  final Object? error;

  @override
  ConsumerState<_TfaPrompt> createState() => _TfaPromptState();
}

class _TfaPromptState extends ConsumerState<_TfaPrompt> {
  final _controller = TextEditingController();
  bool _recovery = false;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _controller.text.trim();
    if (code.isEmpty || _busy) return;
    setState(() => _busy = true);
    await ref.read(sessionProvider.notifier).submitTfa(code, method: _recovery ? TfaMethod.recovery : TfaMethod.totp);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = widget.challenge;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(LucideIcons.smartphone, size: 34),
            const SizedBox(height: 12),
            Text(l.tfaTitle, textAlign: TextAlign.center, style: context.text.titleMedium),
            const SizedBox(height: 4),
            Text(
              _recovery ? l.tfaRecoveryHint : l.tfaTotpHint,
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: _recovery ? TextInputType.text : TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: _recovery ? null : [FilteringTextInputFormatter.digitsOnly],
              maxLength: _recovery ? null : 8,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, letterSpacing: 6),
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                counterText: '',
                hintText: _recovery ? null : '123456',
                errorText: widget.error == null ? null : l.tfaInvalid,
              ),
            ),
            if (c.webauthn && !c.totp && !c.recovery)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(l.tfaWebauthnUnsupported, style: context.text.bodySmall),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(l.confirm),
            ),
            if (c.recovery)
              TextButton(
                onPressed: () => setState(() {
                  _recovery = !_recovery;
                  _controller.clear();
                }),
                child: Text(_recovery ? l.tfaUseTotp : l.tfaUseRecovery),
              ),
            TextButton(
              onPressed: () => unawaited(ref.read(sessionProvider.notifier).reconnect()),
              child: Text(l.cancel),
            ),
          ],
        ),
      ),
    );
  }
}
