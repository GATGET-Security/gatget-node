import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/app_sheet.dart';

/// How much there is to worry about.
enum CertificateReview {
  /// A server that is being added.
  first,

  /// A server that is saved already, but has no confirmed certificate: it
  /// was signed by a known authority before, or the user forgot it.
  unconfirmed,

  /// Not the certificate the user trusted.
  changed,
}

/// Shows a certificate for review and asks whether to trust (pin) it.
///
/// Trust on first use is the realistic model for homelabs: Proxmox installs
/// a self-signed certificate by default. We make the decision explicit, show
/// the SHA-256 fingerprint the user can compare with the web UI
/// (Node → System → Certificates) and pin exactly this certificate.
Future<bool> showCertificateSheet(
  BuildContext context, {
  required CertificateInfo info,
  required String host,
  CertificateReview review = CertificateReview.first,
}) async {
  final result = await showAppSheet<bool>(
    context: context,
    builder: (context) => _CertificateSheet(info: info, host: host, review: review),
  );
  return result ?? false;
}

class _CertificateSheet extends StatelessWidget {
  const _CertificateSheet({required this.info, required this.host, required this.review});

  final CertificateInfo info;
  final String host;
  final CertificateReview review;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final changed = review == CertificateReview.changed;
    final accent = review == CertificateReview.first ? c.warning : c.danger;
    final expired = info.isExpired(DateTime.now());
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Row(
            children: [
              Icon(
                review == CertificateReview.first ? LucideIcons.shieldQuestionMark : LucideIcons.shieldAlert,
                color: accent,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(changed ? l.certChangedTitle : l.certReviewTitle, style: context.text.titleLarge)),
            ],
          ),
          const SizedBox(height: 12),
          Text(switch (review) {
            CertificateReview.first => l.certReviewBody(host),
            CertificateReview.unconfirmed => l.certUnconfirmedBody(host),
            CertificateReview.changed => l.certChangedBody(host),
          }, style: context.text.bodyMedium),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(l.certFingerprint, style: context.text.labelLarge)),
                      IconButton(
                        tooltip: l.copy,
                        icon: const Icon(LucideIcons.copy, size: 18),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: info.sha256));
                          context.showSnack(l.copied);
                        },
                      ),
                    ],
                  ),
                  SelectableText(
                    _groupFingerprint(info.sha256),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 14, height: 1.5),
                  ),
                  const Divider(height: 28),
                  _kv(context, l.certSubject, info.subject),
                  _kv(context, l.certIssuer, info.issuer),
                  _kv(
                    context,
                    l.certValidUntil,
                    context.fmt.date(info.validUntil),
                    warn: expired ? l.certExpired : null,
                  ),
                  if (info.isSelfSigned) _kv(context, l.certType, l.certSelfSigned),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(LucideIcons.info, size: 18, color: c.textMuted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(l.certCompareHint, style: context.text.bodySmall?.copyWith(color: c.textMuted)),
              ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(
            style: changed ? FilledButton.styleFrom(backgroundColor: c.danger) : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(changed ? l.certTrustNew : l.certTrust),
          ),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.cancel)),
        ],
      ),
    );
  }

  Widget _kv(BuildContext context, String k, String v, {String? warn}) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(k, style: context.text.labelMedium?.copyWith(color: context.colors.textMuted)),
        const SizedBox(height: 2),
        Text(v, style: context.text.bodyMedium),
        if (warn != null) Text(warn, style: context.text.bodySmall?.copyWith(color: context.colors.danger)),
      ],
    ),
  );

  /// 8 bytes per line for readability.
  static String _groupFingerprint(String fp) {
    final parts = fp.split(':');
    final lines = <String>[];
    for (var i = 0; i < parts.length; i += 8) {
      lines.add(parts.sublist(i, i + 8 > parts.length ? parts.length : i + 8).join(':'));
    }
    return lines.join('\n');
  }
}
