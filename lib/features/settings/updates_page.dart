import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers.dart';
import '../../app/updates.dart';
import '../../data/updates/release.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/cards.dart';

/// "41:55:8F:1A … F1:56" for a SHA-256 certificate digest.
String shortFingerprint(String hex) {
  final pairs = [for (var i = 0; i + 1 < hex.length; i += 2) hex.substring(i, i + 2).toUpperCase()];
  if (pairs.length <= 6) return pairs.join(':');
  return '${pairs.take(4).join(':')} … ${pairs.skip(pairs.length - 2).join(':')}';
}

/// Optional update check against the project's GitHub releases.
class UpdatesPage extends ConsumerWidget {
  const UpdatesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final settings = ref.watch(settingsProvider);
    final info = ref.watch(packageInfoProvider).value;
    final installed = ref.watch(installedPackageProvider).value;
    final state = ref.watch(updateControllerProvider);
    final ctrl = ref.read(updateControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l.settingsAppUpdates)),
      body: PageList(
        children: [
          SectionCard(child: Text(l.updatesIntro, style: context.text.bodyMedium)),
          const SizedBox(height: 12),
          ListCard(
            children: [
              NavRow(
                icon: LucideIcons.refreshCw,
                title: l.updatesAutoTitle,
                subtitle: l.updatesAutoHint,
                showChevron: false,
                trailing: Switch(
                  value: settings.updateCheck,
                  onChanged: (on) => ref.read(settingsProvider.notifier).update((s) => s.copyWith(updateCheck: on)),
                ),
                onTap: () =>
                    ref.read(settingsProvider.notifier).update((s) => s.copyWith(updateCheck: !settings.updateCheck)),
              ),
              NavRow(
                icon: LucideIcons.package,
                title: l.updatesInstalled,
                subtitle: info == null ? null : l.updatesBuild(installed?.versionCode.toString() ?? info.buildNumber),
                value: info?.version,
                showChevron: false,
              ),
              if (installed != null && installed.signers.isNotEmpty)
                NavRow(
                  icon: LucideIcons.fileBadge,
                  title: l.updatesCertificate,
                  subtitle: installed.signers.map(shortFingerprint).join('\n'),
                  showChevron: false,
                ),
            ],
          ),
          const SizedBox(height: 12),
          _StatusCard(state: state, androidReady: installed != null, ctrl: ctrl),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.state, required this.androidReady, required this.ctrl});

  final UpdateState state;
  final bool androidReady;
  final UpdateController ctrl;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final release = state.available;
    final checked = state.lastChecked;
    final children = <Widget>[
      if (checked != null)
        Text(
          l.updatesLastChecked(context.fmt.dateTime(checked.toLocal())),
          style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
        ),
      if (_resultText(l, state) case final text?) ...[
        const SizedBox(height: 8),
        Text(text, key: const Key('update-result'), style: context.text.bodyMedium),
      ],
      if (release != null) ..._release(context, release),
      if (state.issue case final issue?) ...[
        const SizedBox(height: 10),
        _Notice(text: _issueText(l, issue), danger: issue != UpdateIssue.needsPermission),
      ],
      const SizedBox(height: 12),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: OutlinedButton.icon(
          key: const Key('update-check'),
          onPressed: state.busy ? null : () => unawaited(ctrl.check()),
          icon: state.phase == UpdatePhase.checking
              ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(LucideIcons.refreshCw, size: 18),
          label: Text(state.phase == UpdatePhase.checking ? l.updatesChecking : l.updatesCheckNow),
        ),
      ),
    ];
    return SectionCard(
      title: l.settingsAppUpdates,
      icon: LucideIcons.download,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }

  List<Widget> _release(BuildContext context, GithubRelease release) {
    final l = context.l10n;
    final apk = release.apk;
    return [
      const SizedBox(height: 12),
      Text(l.updatesAvailable(release.version.toString()), style: context.text.titleMedium),
      if (release.publishedAt case final date?)
        Text(
          context.fmt.date(date.toLocal()),
          style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
        ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          TextButton.icon(
            onPressed: () => unawaited(launchUrl(release.page, mode: LaunchMode.externalApplication)),
            icon: const Icon(LucideIcons.externalLink, size: 18),
            label: Text(l.updatesOpenRelease),
          ),
          if (apk != null && state.phase != UpdatePhase.ready)
            FilledButton.icon(
              key: const Key('update-download'),
              onPressed: state.busy || !androidReady ? null : () => unawaited(ctrl.downloadAndVerify()),
              icon: const Icon(LucideIcons.download, size: 18),
              label: Text(l.updatesDownload(context.fmt.bytes(apk.size))),
            ),
        ],
      ),
      if (apk == null) _Notice(text: l.updatesNoApk, danger: false),
      if (apk != null && !androidReady) _Notice(text: l.updatesAndroidOnly, danger: false),
      if (state.phase == UpdatePhase.downloading || state.phase == UpdatePhase.verifying) ...[
        const SizedBox(height: 10),
        Text(state.phase == UpdatePhase.downloading ? l.updatesDownloading : l.updatesVerifying),
        const SizedBox(height: 6),
        LinearProgressIndicator(value: state.phase == UpdatePhase.downloading ? state.progress : null),
      ],
      if (state.phase == UpdatePhase.ready || state.phase == UpdatePhase.rejected) ...[
        const SizedBox(height: 12),
        _Checklist(problems: state.problems),
      ],
      if (state.phase == UpdatePhase.ready) ...[
        const SizedBox(height: 10),
        FilledButton.icon(
          key: const Key('update-install'),
          onPressed: () => unawaited(ctrl.install()),
          icon: const Icon(LucideIcons.packageCheck, size: 18),
          label: Text(l.updatesInstall),
        ),
        const SizedBox(height: 6),
        Text(l.updatesInstallHint, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
      ],
    ];
  }

  static String? _resultText(AppLocalizations l, UpdateState state) => switch (state.check) {
    UpToDate() => l.updatesUpToDate,
    NoPublicRelease() => l.updatesNoPublicRelease,
    UpdateRateLimited() => l.updatesRateLimited,
    UpdateCheckFailed() => l.updatesFailed,
    UpdateAvailable() || null => null,
  };

  static String _issueText(AppLocalizations l, UpdateIssue issue) => switch (issue) {
    UpdateIssue.androidOnly => l.updatesAndroidOnly,
    UpdateIssue.downloadFailed => l.updatesDownloadFailed,
    UpdateIssue.needsPermission => l.updatesNeedsPermission,
    UpdateIssue.installFailed => l.updatesInstallFailed,
  };
}

/// The four checks before an APK is offered, each passed or failed.
class _Checklist extends StatelessWidget {
  const _Checklist({required this.problems});

  final List<ApkProblem> problems;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    bool failed(Set<ApkProblem> any) => problems.any(any.contains);
    final unreadable = problems.contains(ApkProblem.unreadable);
    final rows = [
      (l.updatesCheckSha, failed({ApkProblem.checksumMissing, ApkProblem.checksumMismatch})),
      (l.updatesCheckPackage, unreadable || failed({ApkProblem.wrongPackage})),
      (l.updatesCheckVersion, unreadable || failed({ApkProblem.notNewer})),
      (l.updatesCheckSignature, unreadable || failed({ApkProblem.signatureMismatch})),
    ];
    return Column(
      key: const Key('update-checklist'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.updatesChecksTitle, style: context.text.titleSmall),
        const SizedBox(height: 6),
        for (final (label, bad) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  bad ? LucideIcons.circleX : LucideIcons.circleCheck,
                  size: 18,
                  color: bad ? context.colors.danger : context.colors.success,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(label)),
              ],
            ),
          ),
        const SizedBox(height: 6),
        if (problems.isEmpty)
          Text(l.updatesVerified, style: context.text.bodyMedium?.copyWith(color: context.colors.success))
        else ...[
          _Notice(text: l.updatesRejected, danger: true),
          if (problems.contains(ApkProblem.signatureMismatch)) _Notice(text: l.updatesSignatureMismatch, danger: true),
          if (unreadable) _Notice(text: l.updatesUnreadable, danger: true),
        ],
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.danger});

  final String text;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? context.colors.danger : context.colors.textMuted;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(danger ? LucideIcons.triangleAlert : LucideIcons.info, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: context.text.bodySmall?.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}
