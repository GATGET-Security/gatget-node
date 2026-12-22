import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/remote_access.dart';
import '../../app/vpn_profiles.dart';
import '../../data/servers/server_profile.dart';
import '../../data/vpn/vpn_platform.dart';
import '../../data/vpn/vpn_profile.dart';
import '../../ui/context_ext.dart';
import '../../ui/vpn_labels.dart';
import '../../ui/widgets/app_sheet.dart';
import 'vpn_actions.dart';

/// Asks Android first, then connects with [vpn] and looks for [server].
Future<void> showVpnTest({
  required BuildContext rootContext,
  required VpnProfile vpn,
  required ServerProfile server,
}) async {
  final container = ProviderScope.containerOf(rootContext, listen: false);
  final platform = container.read(vpnPlatformProvider);
  final consent = await platform.requestConsent();
  if (!rootContext.mounted || !reportConsent(rootContext, consent)) return;
  await showAppSheet<void>(
    context: rootContext,
    showDragHandle: true,
    builder: (_) => _TestSheet(vpn: vpn, server: server),
  );
}

class _TestSheet extends ConsumerStatefulWidget {
  const _TestSheet({required this.vpn, required this.server});
  final VpnProfile vpn;
  final ServerProfile server;

  @override
  ConsumerState<_TestSheet> createState() => _TestSheetState();
}

class _TestSheetState extends ConsumerState<_TestSheet> {
  VpnTestResult? _result;
  bool _atHome = false;

  @override
  void initState() {
    super.initState();
    unawaited(_run());
  }

  Future<void> _run() async {
    setState(() => _result = null);
    final access = ref.read(remoteAccessProvider.notifier);
    await access.settled();
    if (!mounted) return;
    final before = ref.read(remoteAccessProvider);
    final result = await access.test(widget.vpn, widget.server);
    if (!mounted) return;
    setState(() {
      _result = result;
      _atHome = before.path == ServerPath.local || before.network.near;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final r = _result;
    final (icon, color, title, hint) = switch (r) {
      null => (LucideIcons.shieldEllipsis, context.theme.colorScheme.primary, l.vpnTesting, null),
      VpnTestResult(ok: true) => (
        LucideIcons.circleCheck,
        c.success,
        l.vpnTestOk,
        l.vpnTestOkHint(widget.server.displayName),
      ),
      _ => () {
        final d = describePathProblem(l, _problem(r));
        return (LucideIcons.circleAlert, c.warning, d.title, d.hint);
      }(),
    };
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 48,
              child: r == null
                  ? const Padding(padding: EdgeInsets.all(6), child: CircularProgressIndicator(strokeWidth: 3))
                  : Icon(icon, size: 44, color: color),
            ),
            const SizedBox(height: 14),
            Semantics(
              liveRegion: true,
              child: Text(title, textAlign: TextAlign.center, style: context.text.titleLarge),
            ),
            if (hint != null) ...[
              const SizedBox(height: 8),
              Text(hint, textAlign: TextAlign.center, style: context.text.bodyMedium),
            ],
            if (r != null && !r.ok && r.start == TunnelStart.up && !r.handshake && _atHome) ...[
              const SizedBox(height: 12),
              Text(
                l.vpnTestAtHome,
                textAlign: TextAlign.center,
                style: context.text.bodyMedium?.copyWith(color: c.textMuted),
              ),
            ],
            const SizedBox(height: 20),
            if (r != null && !r.ok) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonal(onPressed: () => unawaited(_run()), child: Text(l.retry)),
              ),
              const SizedBox(height: 8),
            ],
            SizedBox(
              width: double.infinity,
              child: r?.ok ?? false
                  ? FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.close))
                  : TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.close)),
            ),
          ],
        ),
      ),
    );
  }

  static PathProblem _problem(VpnTestResult r) =>
      r.problem ??
      switch (r.answer) {
        ServerAnswer.foreign => PathProblem.foreignBehindTunnel,
        _ => r.handshake ? PathProblem.behindTunnel : PathProblem.handshake,
      };
}
