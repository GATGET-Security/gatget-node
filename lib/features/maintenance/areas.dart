import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/maintenance_providers.dart';
import '../../app/maintenance_summary.dart';
import '../../app/router.dart';
import '../../app/upgrade_providers.dart';
import '../../core/maintenance/maintenance.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/maintenance_labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/guest_icon.dart';
import '../../ui/widgets/status.dart';
import '../provisioning/provisioning_providers.dart';
import '../session/session_gate.dart';
import 'sources_card.dart';
import 'system_page.dart';
import 'templates_card.dart';
import 'upgrade_page.dart';

/// Areas of the maintenance view besides the updates of single systems.
class _AreaPage extends StatelessWidget {
  const _AreaPage({required this.title, required this.builder});
  final String title;
  final Widget Function(BuildContext context, WidgetRef ref) builder;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SessionGate(proxmox: false, child: Consumer(builder: (context, ref, _) => builder(context, ref))),
  );
}

/// New main versions: Proxmox VE itself, and the systems with a known way to
/// the next release or without support. From remembered results; the pages
/// behind the entries examine a system.
class UpgradesPage extends StatelessWidget {
  const UpgradesPage({super.key});

  @override
  Widget build(BuildContext context) => _AreaPage(
    title: context.l10n.mntUpgrades,
    builder: (context, ref) => AsyncView(
      value: ref.watch(maintenanceSummaryProvider),
      onRetry: () => ref.invalidate(overviewProvider),
      builder: (context, summary, banner) {
        final l = context.l10n;
        final now = DateTime.now();
        final nodes = summary.systems.where((s) => s.target.kind == SystemKind.node);
        final others = summary.systems.where((s) => s.target.kind != SystemKind.node);
        final due = [
          for (final s in others)
            if (s.report?.upgradePath != null || _urgency(s, now) > 0) s,
        ]..sort((a, b) => _urgency(b, now).compareTo(_urgency(a, now)));
        final unchecked = others.where((s) => s.report == null).length;
        return PageList(
          children: [
            ?banner,
            if (nodes.isNotEmpty) const SectionHeading('Proxmox VE'),
            if (nodes.isNotEmpty)
              ListCard(
                children: [
                  for (final s in nodes)
                    NavRow(
                      icon: LucideIcons.server,
                      title: s.target.name,
                      subtitle: s.report?.product?.label ?? l.mntPveReadinessHint,
                      trailing: _dot(context, s, now),
                      onTap: () => unawaited(openNodeReadinessPage(context, s.target)),
                    ),
                ],
              ),
            SectionHeading(l.mntUpgradesSystems),
            if (due.isEmpty)
              Card(
                child: EmptyHint(icon: LucideIcons.circleCheck, text: l.mntUpgradesNone),
              )
            else
              ListCard(
                children: [for (final s in due) _UpgradeRow(state: s, now: now)],
              ),
            if (unchecked > 0) ...[
              const SizedBox(height: 10),
              Text(
                l.mntUpgradesUnchecked(unchecked),
                style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
              ),
            ],
          ],
        );
      },
    ),
  );

  static int _urgency(SystemState s, DateTime now) => switch (s.support(now)) {
    SupportPhase.ended => 2,
    SupportPhase.endingSoon => 1,
    _ => 0,
  };
}

Widget? _dot(BuildContext context, SystemState s, DateTime now) => switch (s.support(now)) {
  SupportPhase.ended => StatusDot(color: context.colors.danger),
  SupportPhase.endingSoon => StatusDot(color: context.colors.warning),
  _ => null,
};

class _UpgradeRow extends ConsumerWidget {
  const _UpgradeRow({required this.state, required this.now});
  final SystemState state;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = state;
    final guest = guestOf(s.target, ref.watch(overviewProvider).value?.value);
    final path = s.report?.upgradePath;
    final support = s.support(now);
    return NavRow(
      leading: guest != null ? GuestIcon(guest) : Icon(systemIcon(s.target.kind), size: 22),
      title: s.target.name,
      subtitle: [
        if (path != null) l.mntUpgradeTo(osName(path.id), path.to) else ?s.report?.os.displayName,
        if (support == SupportPhase.ended) l.mntSupportEndedShort,
        if (support == SupportPhase.endingSoon) l.mntSupportEndingShort,
      ].join(' · '),
      trailing: _dot(context, s, now),
      onTap: () =>
          path != null ? unawaited(openUpgradePage(context, s.target)) : context.go(Routes.maintenanceOf(s.target.key)),
    );
  }
}

/// Certificates of all nodes. The ones this app trusts are a setting of the
/// connection and stay there.
class NodeCertificatesPage extends StatelessWidget {
  const NodeCertificatesPage({super.key});

  @override
  Widget build(BuildContext context) => _AreaPage(
    title: context.l10n.mntCertificates,
    builder: (context, ref) {
      final l = context.l10n;
      final nodes = ref.watch(onlineNodesProvider);
      return PageList(
        onRefresh: () =>
            Future.wait([for (final n in nodes) refreshProvider(ref, nodeCertificateProvider(n.name).future)]),
        children: [
          Text(l.mntCertificatesIntro, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
          const SizedBox(height: 12),
          ListCard(
            children: [
              for (final n in nodes)
                switch (ref.watch(nodeCertificateProvider(n.name))) {
                  AsyncValue(:final value?) => CertificateRow(title: n.name, certificate: value),
                  AsyncValue(:final error?) => NavRow(
                    icon: LucideIcons.triangleAlert,
                    title: n.name,
                    subtitle: describeError(context, error).title,
                    showChevron: false,
                  ),
                  AsyncValue(hasValue: true) => NavRow(
                    icon: LucideIcons.shieldQuestion,
                    title: n.name,
                    subtitle: l.mntCertUnknown,
                    showChevron: false,
                  ),
                  _ => const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: LoadingPanel()),
                  ),
                },
            ],
          ),
          const SizedBox(height: 14),
          ListCard(
            children: [
              NavRow(
                icon: LucideIcons.smartphone,
                title: l.certificatesSubtitle,
                subtitle: l.mntCertificatesTrusted,
                onTap: () => unawaited(context.push(Routes.certificates)),
              ),
            ],
          ),
        ],
      );
    },
  );
}

class TemplatesPage extends StatelessWidget {
  const TemplatesPage({super.key});

  @override
  Widget build(BuildContext context) => _AreaPage(
    title: context.l10n.mntTemplates,
    builder: (context, ref) => PageList(
      children: [
        Text(context.l10n.mntTemplatesIntro, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
        const SizedBox(height: 12),
        const TemplatesCard(),
      ],
    ),
  );
}

/// Every update started with the app, newest first.
class UpdateHistoryPage extends ConsumerWidget {
  const UpdateHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final jobs = ref.watch(maintenanceViewProvider.select((r) => r.jobs));
    final targets = {
      for (final t in ref.watch(maintenanceTargetsProvider).value ?? const <MaintenanceTarget>[]) t.key: t,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l.mntHistory)),
      body: PageList(
        children: [
          if (jobs.isEmpty)
            Card(
              child: EmptyHint(icon: LucideIcons.history, text: l.mntHistoryEmpty),
            )
          else
            ListCard(
              children: [for (final j in jobs) JobHistoryRow(job: j, target: targets[j.targetKey], showName: true)],
            ),
          const SizedBox(height: 10),
          Text(l.mntHistoryNote, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
        ],
      ),
    );
  }
}
