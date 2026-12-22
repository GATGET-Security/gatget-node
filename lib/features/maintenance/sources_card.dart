import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/upgrade_providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/status.dart';

/// Certificates are renewed in time by Proxmox; one that gets this close
/// was not.
const certificateWarning = Duration(days: 21);

/// Package sources and API certificate of a node. Read-only: the app never
/// changes repositories or certificates.
class SourcesCard extends ConsumerWidget {
  const SourcesCard({super.key, required this.node});
  final String node;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final repos = ref.watch(aptRepositoriesProvider(node)).value;
    final cert = ref.watch(nodeCertificateProvider(node)).value;
    if (repos == null && cert?.notAfter == null) return const SizedBox.shrink();
    return ListCard(
      children: [
        if (repos != null)
          () {
            final s = repos.sources;
            final problems = [
              if (s.usesEnterprise && repos.subscribed == false) l.mntSourcesEnterprise,
              if (!s.enabled.any((r) => r.isProxmox)) l.mntSourcesNoProxmox,
              ...s.errors,
              ...s.warnings,
            ];
            return _Expandable(
              icon: LucideIcons.packageSearch,
              title: l.mntSources,
              subtitle: problems.isEmpty ? l.mntSourcesOk(s.enabled.length) : problems.first,
              tone: problems.isEmpty ? null : c.warning,
              children: [
                for (final p in problems.skip(1)) _Line(p, color: c.warning),
                for (final r in s.enabled)
                  _Line([r.uris.join(' '), r.suites.join(' '), r.components.join(' ')].join(' · ')),
              ],
            );
          }(),
        if (cert?.notAfter != null) CertificateRow(title: l.mntCertificate, certificate: cert!),
      ],
    );
  }
}

/// How long the certificate of a node's API and web interface is valid.
class CertificateRow extends StatelessWidget {
  const CertificateRow({super.key, required this.title, required this.certificate});
  final String title;
  final NodeCertificate certificate;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final end = certificate.notAfter;
    if (end == null) {
      return NavRow(icon: LucideIcons.shieldQuestion, title: title, subtitle: l.mntCertUnknown, showChevron: false);
    }
    final left = end.difference(DateTime.now());
    final soon = left < certificateWarning;
    return NavRow(
      icon: LucideIcons.shieldCheck,
      title: title,
      subtitle: [
        left.isNegative ? l.mntCertExpired(context.fmt.date(end)) : l.mntCertValid(context.fmt.date(end)),
        if (soon) certificate.fileName == 'pveproxy-ssl.pem' ? l.mntCertCustomHint : l.mntCertAutoHint,
      ].join('\n'),
      trailing: soon ? StatusDot(color: left.isNegative ? c.danger : c.warning) : null,
      showChevron: false,
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.text, {this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Text(text, style: context.text.bodySmall?.copyWith(color: color ?? context.colors.textMuted)),
  );
}

class _Expandable extends StatelessWidget {
  const _Expandable({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
    this.tone,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;
  final Color? tone;

  @override
  Widget build(BuildContext context) => Theme(
    data: context.theme.copyWith(dividerColor: Colors.transparent),
    child: ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 14),
      childrenPadding: const EdgeInsets.fromLTRB(48, 0, 14, 10),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      leading: Icon(icon, size: 21, color: tone),
      title: Text(title, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
      subtitle: Text(
        subtitle,
        style: context.text.bodySmall?.copyWith(color: tone ?? context.colors.textMuted, fontSize: 13),
      ),
      children: children,
    ),
  );
}
