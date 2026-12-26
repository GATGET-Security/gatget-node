import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/logo.dart';

/// First start: connect a server, start without one, or explore the demo
/// homelab.
class WelcomePage extends ConsumerWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const GatgetLogo(size: 76),
        const SizedBox(height: 28),
        Text(l.welcomeTitle, style: context.text.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Text(l.welcomeSubtitle, style: context.text.bodyLarge?.copyWith(color: c.textMuted)),
        const SizedBox(height: 32),
        _Feature(icon: LucideIcons.layoutDashboard, title: l.welcomeFeature1Title, text: l.welcomeFeature1),
        _Feature(icon: LucideIcons.folderSync, title: l.welcomeFilesTitle, text: l.welcomeFiles),
        _Feature(icon: LucideIcons.shieldCheck, title: l.welcomeFeature2Title, text: l.welcomeFeature2),
        _Feature(icon: LucideIcons.heartHandshake, title: l.welcomeFeature3Title, text: l.welcomeFeature3),
      ],
    );
    final buttons = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => context.push(Routes.addServer),
          icon: const Icon(LucideIcons.plus),
          label: Text(l.welcomeProxmox),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            await ref.read(settingsProvider.notifier).update((s) => s.copyWith(standalone: true));
            if (context.mounted) context.go(Routes.dashboard);
          },
          icon: const Icon(LucideIcons.folderOpen),
          label: Text(l.welcomeAlone),
        ),
        const SizedBox(height: 6),
        Text(
          l.welcomeAloneHint,
          textAlign: TextAlign.center,
          style: context.text.bodySmall?.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: 4),
        TextButton.icon(
          onPressed: () async {
            await ref.read(serversProvider.notifier).addDemo();
            if (context.mounted) context.go(Routes.dashboard);
          },
          icon: const Icon(LucideIcons.flaskConical, size: 18),
          label: Text(l.tryDemo),
        ),
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          // The way on stays in sight on small phones; only the text above it
          // scrolls. In landscape there is no room for that.
          builder: (context, constraints) => constraints.maxHeight < 480
              ? SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [text, const SizedBox(height: 14), buttons],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(24, 32, 24, 8), child: text),
                    ),
                    // Large text on a small phone: both parts scroll.
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.62),
                      child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(24, 12, 24, 16), child: buttons),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: context.theme.colorScheme.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 22, color: context.theme.colorScheme.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.text.titleSmall),
              const SizedBox(height: 2),
              Text(text, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
            ],
          ),
        ),
      ],
    ),
  );
}
