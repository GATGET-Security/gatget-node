import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../data/servers/server_profile.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';

/// Pinned (trusted-on-first-use) certificates per server.
class CertificatesPage extends ConsumerWidget {
  const CertificatesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final servers = ref.watch(serversProvider).profiles.where((p) => !p.isDemo).toList();
    return Scaffold(
      appBar: AppBar(title: Text(l.certificatesTitle)),
      body: PageList(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
            child: Text(l.certificatesIntro, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
          ),
          if (servers.isEmpty)
            Card(
              child: EmptyHint(icon: LucideIcons.shieldCheck, text: l.certificatesEmpty),
            )
          else
            for (final p in servers) ...[_CertificateCard(profile: p), const SizedBox(height: 12)],
        ],
      ),
    );
  }
}

class _CertificateCard extends ConsumerWidget {
  const _CertificateCard({required this.profile});

  final ServerProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final pin = profile.pinnedFingerprint;
    return SectionCard(
      title: profile.displayName,
      icon: pin == null ? LucideIcons.shieldCheck : LucideIcons.pin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(profile.endpoint.display, style: context.text.bodyMedium?.copyWith(color: c.textMuted)),
          const SizedBox(height: 10),
          if (pin == null)
            Text(l.certificateSystemTrusted, style: context.text.bodyMedium)
          else ...[
            Text(l.certificatePinned, style: context.text.bodyMedium),
            const SizedBox(height: 8),
            SelectableText(pin, style: context.text.bodySmall?.copyWith(fontFamily: 'monospace', height: 1.5)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: pin));
                    context.showSnack(l.copied);
                  },
                  icon: const Icon(LucideIcons.copy, size: 18),
                  label: Text(l.copy),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: c.danger),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(l.forgetCertificateTitle),
                        content: Text(l.forgetCertificateBody),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
                          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.forget)),
                        ],
                      ),
                    );
                    if (ok ?? false) {
                      await ref.read(serversProvider.notifier).save(profile.copyWith(clearPin: true), activate: false);
                    }
                  },
                  icon: const Icon(LucideIcons.trash2, size: 18),
                  label: Text(l.forget),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
