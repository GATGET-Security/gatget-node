import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/remote_access.dart';
import '../../core/files/files.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/files/share_exception.dart';
import '../../data/files/container_command.dart';
import '../../data/ssh/ssh_host.dart';
import '../context_ext.dart';
import '../file_labels.dart';
import '../labels.dart';
import '../maintenance_labels.dart';
import '../vpn_labels.dart';

/// User-facing title + hint for any error the app can encounter.
({String title, String hint}) describeError(BuildContext context, Object error) {
  final l = context.l10n;
  if (describeMaintenanceError(l, error) case final d?) return d;
  if (describeFileError(l, error) case final d?) return d;
  if (error is ContainerException) return describeContainerProblem(l, error.problem);
  return switch (error) {
    ServerPathException(:final problem) => describePathProblem(l, problem),
    ProxmoxConnectionException(isTimeout: true) => (title: l.errorTimeoutTitle, hint: l.errorConnectionHint),
    ProxmoxConnectionException() => (title: l.errorConnectionTitle, hint: l.errorConnectionHint),
    final ProxmoxCertificateException e when e.isMismatch => (
      title: l.errorCertificateChangedTitle,
      hint: l.errorCertificateChangedHint,
    ),
    ProxmoxCertificateException() => (title: l.errorCertificateTitle, hint: l.errorCertificateHint),
    ProxmoxAuthException() => (title: l.errorAuthTitle, hint: l.errorAuthHint),
    ProxmoxPermissionException() => (title: l.errorPermissionTitle, hint: l.errorPermissionHint),
    final ProxmoxApiException e => (title: l.errorApiTitle, hint: e.message),
    ProxmoxProtocolException() => (title: l.errorProtocolTitle, hint: l.errorProtocolHint),
    MissingSecretException() => (title: l.errorMissingSecretTitle, hint: l.errorMissingSecretHint),
    NotConnectedException() => (title: l.errorConnectionTitle, hint: l.errorConnectionHint),
    SshException(kind: SshFailure.hostKeyMismatch, :final presented) => (
      title: l.sshHostKeyMismatchTitle,
      hint: l.sshHostKeyMismatchHint(presented?.fingerprint ?? '?'),
    ),
    SshException(kind: SshFailure.hostKeyRejected) => (
      title: l.sshHostKeyRejectedTitle,
      hint: l.sshHostKeyRejectedHint,
    ),
    SshException(kind: SshFailure.authFailed) => (title: l.errorAuthTitle, hint: l.sshAuthFailedHint),
    SshException(kind: SshFailure.keyInvalid) => (title: l.sshKeyInvalid, hint: l.sshKeyInvalidHint),
    SshException(kind: SshFailure.passphraseRequired) => (title: l.sshPassphraseNeeded, hint: l.sshKeyInvalidHint),
    SshUnreachableException(:final obstacle, :final address) => switch (obstacle) {
      SshObstacle.refused => (title: l.sshRefusedTitle, hint: l.sshRefusedHint),
      SshObstacle.noRoute => (title: l.sshNoRouteTitle, hint: l.sshNoRouteHint(address)),
      SshObstacle.unknownName => (title: l.sshUnknownNameTitle, hint: l.sshUnknownNameHint(address)),
      SshObstacle.silent => (title: l.errorTimeoutTitle, hint: l.sshTimeoutHint(address)),
      SshObstacle.notSsh => (title: l.sshNotSshTitle, hint: l.sshNotSshHint(address)),
    },
    SshException(kind: SshFailure.timeout) => (title: l.errorTimeoutTitle, hint: l.sshConnectionHint),
    SshException(kind: SshFailure.connection) => (title: l.errorConnectionTitle, hint: l.sshConnectionHint),
    _ => (title: l.errorUnknownTitle, hint: error.toString()),
  };
}

IconData errorIcon(Object error) => switch (error) {
  RemoteFsException(:final kind) => fileErrorIcon(kind),
  ShareException(:final kind) => shareErrorIcon(kind),
  ContainerException(problem: ContainerProblem.stopped) => LucideIcons.powerOff,
  ContainerException() => LucideIcons.box,
  ServerPathException(problem: PathProblem.otherVpn || PathProblem.displaced) => LucideIcons.shieldAlert,
  ServerPathException(problem: null || PathProblem.offline) => LucideIcons.wifiOff,
  ServerPathException() => LucideIcons.shieldOff,
  ProxmoxConnectionException() => LucideIcons.wifiOff,
  ProxmoxCertificateException() => LucideIcons.shieldAlert,
  ProxmoxAuthException() || MissingSecretException() => LucideIcons.keyRound,
  ProxmoxPermissionException() => LucideIcons.lock,
  SshException(kind: SshFailure.hostKeyMismatch || SshFailure.hostKeyRejected) => LucideIcons.shieldAlert,
  SshException(kind: SshFailure.connection || SshFailure.timeout) => LucideIcons.wifiOff,
  SshException() => LucideIcons.keyRound,
  _ => LucideIcons.circleAlert,
};

/// Centered error message with optional retry.
class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key, required this.error, this.onRetry, this.actions = const []});

  final Object error;
  final VoidCallback? onRetry;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final d = describeError(context, error);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(errorIcon(error), size: 40, color: context.colors.textMuted),
          const SizedBox(height: 16),
          Text(d.title, textAlign: TextAlign.center, style: context.text.titleMedium),
          const SizedBox(height: 8),
          Text(
            d.hint,
            textAlign: TextAlign.center,
            style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              if (onRetry != null)
                FilledButton.tonalIcon(
                  onPressed: onRetry,
                  icon: const Icon(LucideIcons.refreshCw, size: 18),
                  label: Text(context.l10n.retry),
                ),
              ...actions,
            ],
          ),
        ],
      ),
    );
  }
}

/// Inline banner shown above stale data when a background refresh failed.
/// Says clearly that what follows is the last known state, and from when.
class StaleBanner extends ConsumerWidget {
  const StaleBanner({super.key, required this.error, this.onRetry, this.asOf});
  final Object error;
  final VoidCallback? onRetry;

  /// When the data below was fetched, if known.
  final DateTime? asOf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The reason behind a failed connection, if it is known.
    final way = ref.watch(connectionStatusProvider);
    final known = error is ProxmoxConnectionException && way.problem != null;
    final cause = known ? ServerPathException(way.problem) : error;
    final d = describeError(context, cause);
    final l = context.l10n;
    final at = asOf;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        liveRegion: true,
        child: Material(
          color: context.colors.warning.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onRetry,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(errorIcon(cause), size: 18, color: context.colors.warning),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(d.title, style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                        Text(
                          at == null ? l.staleData : l.staleDataSince(context.when(at)),
                          style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  if (onRetry != null) ...[
                    const SizedBox(width: 8),
                    Tooltip(
                      message: l.retry,
                      child: Icon(LucideIcons.refreshCw, size: 16, color: context.colors.textMuted),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LoadingPanel extends StatelessWidget {
  const LoadingPanel({super.key, this.message});
  final String? message;

  @override
  // Scrolls where there is little room, like the log of a task on a small
  // phone with large text.
  Widget build(BuildContext context) => SingleChildScrollView(
    primary: false,
    padding: const EdgeInsets.all(48),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        if (message != null) ...[
          const SizedBox(height: 16),
          Text(message!, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
        ],
      ],
    ),
  );
}

/// Renders an [AsyncValue]: keeps showing previous data while refreshing and
/// after refresh errors (with a [StaleBanner]); shows a full error panel only
/// when there is nothing to show.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.builder, this.onRetry, this.loading});

  final AsyncValue<T> value;
  final Widget Function(BuildContext context, T data, Widget? staleBanner) builder;
  final VoidCallback? onRetry;
  final Widget? loading;

  @override
  Widget build(BuildContext context) {
    final data = value.value;
    if (data != null || (value.hasValue && null is T)) {
      final banner = value.hasError
          ? StaleBanner(error: value.error!, onRetry: onRetry, asOf: data is Timestamped ? data.at : null)
          : null;
      return builder(context, data as T, banner);
    }
    if (value.hasError) {
      return Center(
        child: ErrorPanel(error: value.error!, onRetry: onRetry),
      );
    }
    return loading ?? const Center(child: LoadingPanel());
  }
}

/// Empty state with icon, text and optional action.
class EmptyHint extends StatelessWidget {
  const EmptyHint({super.key, required this.icon, required this.text, this.action});
  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: context.colors.textMuted, size: 28),
        const SizedBox(height: 10),
        Text(
          text,
          textAlign: TextAlign.center,
          style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted),
        ),
        if (action != null) ...[const SizedBox(height: 12), action!],
      ],
    ),
  );
}

/// Convenience: refresh a provider from pull-to-refresh and await the result.
Future<void> refreshProvider<T>(WidgetRef ref, Refreshable<Future<T>> provider) async {
  try {
    final pending = ref.refresh(provider);
    await pending;
  } on Object {
    // Errors are rendered by the AsyncView.
  }
}
