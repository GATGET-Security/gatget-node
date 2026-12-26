import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/updates.dart';
import '../../data/settings/app_settings.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/choice_segments.dart';
import '../../ui/widgets/choice_sheet.dart';
import '../lock/app_lock.dart';
import '../terminal/terminal_page.dart' show showFontSizeSheet;

const projectUrl = 'https://github.com/GATGET-Security/gatget-node';

/// Each language in its own words, so everyone finds theirs.
const _languageNames = {
  'en': 'English',
  'de': 'Deutsch',
  'es': 'Español',
  'fr': 'Français',
  'id': 'Bahasa Indonesia',
  'pt': 'Português (Brasil)',
  'ru': 'Русский',
  'zh': '简体中文',
};

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final settings = ref.watch(settingsProvider);
    final servers = ref.watch(serversProvider);
    final active = servers.active;
    final ctrl = ref.read(settingsProvider.notifier);

    String refreshLabel(int s) => s <= 0 ? l.refreshOff : l.secondsShort(s);
    String lockLabel(int s) => switch (s) {
      0 => l.lockImmediately,
      < 60 => l.secondsShort(s),
      _ => l.minutesLong(s ~/ 60),
    };

    return Scaffold(
      appBar: AppBar(title: Text(l.navSettings)),
      body: PageList(
        storageKey: 'settings',
        children: [
          SectionHeading(l.settingsGeneral),
          ListCard(
            children: [
              NavRow(
                icon: LucideIcons.server,
                title: l.manageServers,
                subtitle: active == null ? null : l.activeServer(active.displayName),
                value: '${servers.profiles.length}',
                onTap: () => unawaited(context.push(Routes.servers)),
              ),
              NavRow(
                icon: LucideIcons.download,
                title: l.settingsAppUpdates,
                subtitle: l.updatesSubtitle,
                value: switch (ref.watch(updateControllerProvider).available) {
                  final release? => l.updatesAvailableShort(release.version.toString()),
                  null => null,
                },
                onTap: () => unawaited(context.push(Routes.updates)),
              ),
              NavRow(
                icon: LucideIcons.shield,
                title: l.vpnTitle,
                subtitle: l.vpnSubtitle,
                onTap: () => unawaited(context.push(Routes.vpn)),
              ),
              if (!servers.hasDemo)
                NavRow(
                  icon: LucideIcons.flaskConical,
                  title: l.addDemoServer,
                  subtitle: l.addDemoServerHint,
                  onTap: () async {
                    await ref.read(serversProvider.notifier).addDemo();
                    if (context.mounted) context.go(Routes.dashboard);
                  },
                ),
            ],
          ),
          SectionHeading(l.settingsAppearance),
          ListCard(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: NavRow.leadingWidth, child: Icon(LucideIcons.sunMoon, size: 21)),
                        const SizedBox(width: 12),
                        Text(l.themeTitle, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ChoiceSegments<AppThemeMode>(
                      showSelectedIcon: false,
                      choices: [
                        Choice(AppThemeMode.system, l.themeSystem),
                        Choice(AppThemeMode.light, l.themeLight),
                        Choice(AppThemeMode.dark, l.themeDark),
                      ],
                      selected: settings.themeMode,
                      onChanged: (v) => ctrl.update((x) => x.copyWith(themeMode: v)),
                    ),
                  ],
                ),
              ),
              NavRow(
                icon: LucideIcons.languages,
                title: l.languageTitle,
                value: _languageNames[settings.languageCode] ?? l.languageSystem,
                onTap: () async {
                  final picked = await showChoiceSheet<String>(
                    context,
                    title: l.languageTitle,
                    selected: settings.languageCode ?? '',
                    options: [
                      ('', l.languageSystem),
                      for (final code in AppSettings.supportedLanguages) (code, _languageNames[code]!),
                    ],
                  );
                  if (picked == null) return;
                  await ctrl.update(
                    (x) => picked.isEmpty ? x.copyWith(clearLanguage: true) : x.copyWith(languageCode: picked),
                  );
                },
              ),
              NavRow(
                icon: LucideIcons.vibrate,
                title: l.hapticsTitle,
                subtitle: l.hapticsHint,
                showChevron: false,
                trailing: Switch(
                  value: settings.haptics,
                  onChanged: (on) => ctrl.update((x) => x.copyWith(haptics: on)),
                ),
                onTap: () => ctrl.update((x) => x.copyWith(haptics: !settings.haptics)),
              ),
              NavRow(
                icon: LucideIcons.squareTerminal,
                title: l.terminalFontSize,
                value: '${settings.terminalFontSize.round()}',
                onTap: () => showFontSizeSheet(context),
              ),
            ],
          ),
          SectionHeading(l.settingsData),
          ListCard(
            children: [
              NavRow(
                icon: LucideIcons.refreshCw,
                title: l.refreshTitle,
                subtitle: l.refreshHint,
                value: refreshLabel(settings.refreshSeconds),
                onTap: () async {
                  final picked = await showChoiceSheet<int>(
                    context,
                    title: l.refreshTitle,
                    selected: settings.refreshSeconds,
                    options: [for (final s in AppSettings.refreshChoices) (s, refreshLabel(s))],
                  );
                  if (picked != null) await ctrl.update((x) => x.copyWith(refreshSeconds: picked));
                },
              ),
            ],
          ),
          SectionHeading(l.settingsSecurity),
          ListCard(
            children: [
              NavRow(
                icon: LucideIcons.fingerprint,
                title: l.appLockTitle,
                subtitle: l.appLockHint,
                showChevron: false,
                trailing: Switch(value: settings.appLock, onChanged: (on) => _toggleLock(context, ref, on)),
                onTap: () => _toggleLock(context, ref, !settings.appLock),
              ),
              if (settings.appLock)
                NavRow(
                  icon: LucideIcons.timer,
                  title: l.lockAfterTitle,
                  value: lockLabel(settings.lockAfterSeconds),
                  onTap: () async {
                    final picked = await showChoiceSheet<int>(
                      context,
                      title: l.lockAfterTitle,
                      selected: settings.lockAfterSeconds,
                      options: [for (final s in AppSettings.lockChoices) (s, lockLabel(s))],
                    );
                    if (picked != null) await ctrl.update((x) => x.copyWith(lockAfterSeconds: picked));
                  },
                ),
              NavRow(
                icon: LucideIcons.shieldCheck,
                title: l.certificatesTitle,
                subtitle: l.certificatesSubtitle,
                onTap: () => unawaited(context.push(Routes.certificates)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const _AboutSection(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Text(
              l.trademarkNote,
              textAlign: TextAlign.center,
              style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleLock(BuildContext context, WidgetRef ref, bool on) async {
    final l = context.l10n;
    final ctrl = ref.read(settingsProvider.notifier);
    if (!on) {
      // Disabling also requires proof of presence.
      final ok = await ref.read(deviceAuthenticatorProvider).authenticate(l.lockReasonDisable);
      if (ok) await ctrl.update((x) => x.copyWith(appLock: false));
      return;
    }
    final auth = ref.read(deviceAuthenticatorProvider);
    if (!await auth.isSupported()) {
      if (context.mounted) context.showSnack(l.appLockUnsupported, error: true);
      return;
    }
    final ok = await auth.authenticate(l.lockReasonEnable);
    if (ok) await ctrl.update((x) => x.copyWith(appLock: true));
  }
}

/// What the app is, folded away: only the version is asked for often.
class _AboutSection extends ConsumerStatefulWidget {
  const _AboutSection();

  @override
  ConsumerState<_AboutSection> createState() => _AboutSectionState();
}

class _AboutSectionState extends ConsumerState<_AboutSection> with AutomaticKeepAliveClientMixin {
  bool _open = false;

  @override
  bool get wantKeepAlive => _open;

  void _toggle() {
    Haptics.selection(ref);
    setState(() => _open = !_open);
    updateKeepAlive();
    if (!_open) return;
    // It is the last section, so what unfolds would be below the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          context,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l = context.l10n;
    final version = ref.watch(packageInfoProvider).value?.version;
    return ListCard(
      children: [
        Semantics(
          expanded: _open,
          child: NavRow(
            icon: LucideIcons.info,
            title: l.settingsAbout,
            subtitle: _open ? l.aboutTagline : 'GATGET Node',
            value: version,
            trailing: Icon(_open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 20),
            showChevron: false,
            onTap: _toggle,
          ),
        ),
        if (_open) ...[
          NavRow(
            icon: LucideIcons.stethoscope,
            title: l.diagnosticsTitle,
            subtitle: l.diagnosticsSubtitle,
            onTap: () => unawaited(context.push(Routes.diagnostics)),
          ),
          NavRow(
            icon: LucideIcons.eyeOff,
            title: l.privacyTitle,
            subtitle: l.privacySubtitle,
            onTap: () => _showPrivacy(context),
          ),
          NavRow(
            icon: LucideIcons.codeXml,
            title: l.sourceCode,
            subtitle: l.sourceCodeHint,
            trailing: const Icon(LucideIcons.externalLink, size: 18),
            showChevron: false,
            onTap: () => unawaited(launchUrl(Uri.parse(projectUrl), mode: LaunchMode.externalApplication)),
          ),
          NavRow(
            icon: LucideIcons.scale,
            title: l.licenses,
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'GATGET Node',
              applicationVersion: version,
              applicationLegalese: l.legalese,
            ),
          ),
        ],
      ],
    );
  }
}

void _showPrivacy(BuildContext context) {
  final l = context.l10n;
  unawaited(
    showAppSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.privacyTitle, style: context.text.titleLarge),
              const SizedBox(height: 12),
              for (final point in [l.privacyPoint1, l.privacyPoint2, l.privacyPoint3, l.privacyPoint4, l.privacyPoint5])
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2, right: 12),
                        child: Icon(LucideIcons.circleCheck, size: 18, color: context.colors.success),
                      ),
                      Expanded(child: Text(point, style: context.text.bodyMedium)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
