import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../app/remote_access.dart';
import '../../app/router.dart';
import '../../ui/context_ext.dart';
import '../../ui/vpn_labels.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/status.dart';

/// "● Homeserver ⌄ / Aktualisiert vor 8 Sek." – shows connection state and
/// switches between saved servers.
class ServerSwitcher extends ConsumerWidget {
  const ServerSwitcher({super.key, this.updatedAt});

  final DateTime? updatedAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final profile = session.profile;
    final c = context.colors;
    final l = context.l10n;
    final path = ref.watch(connectionStatusProvider).path;
    final way = pathStatus(l, path);
    final (Color dot, String? status) = switch (session) {
      SessionConnected() when path == ServerPath.blocked || path == ServerPath.unreachable => (c.warning, null),
      SessionConnected() => (c.success, null),
      SessionConnecting() when way != null => (c.warning, way.label),
      SessionFailed() when way != null && !path.usable => (c.danger, way.label),
      SessionConnecting() => (c.warning, l.sessionConnecting),
      SessionNeedsPassword() || SessionNeedsTfa() => (c.warning, l.sessionLoginRequired),
      SessionFailed() => (c.danger, l.sessionOffline),
      SessionIdle() => (c.textMuted, l.noServer),
    };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showServerPicker(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              StatusDot(color: dot, size: 11),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      profile?.displayName ?? l.noServer,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleMedium?.copyWith(fontSize: 17),
                    ),
                    if (status != null)
                      Text(status, style: context.text.bodySmall?.copyWith(color: c.textMuted))
                    else
                      // Two lines where one is too short for both.
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (way != null) _Way(way),
                          if (updatedAt != null) _UpdatedAgo(updatedAt!, demo: profile?.isDemo ?? false),
                        ],
                      ),
                  ],
                ),
              ),
              Icon(Icons.keyboard_arrow_down_rounded, color: c.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// How the server is reached: "VPN connected".
class _Way extends StatelessWidget {
  const _Way(this.way);
  final ({String label, PillTone tone, IconData icon}) way;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = switch (way.tone) {
      PillTone.success => c.success,
      PillTone.warning => c.warning,
      PillTone.danger => c.danger,
      PillTone.info => context.theme.colorScheme.primary,
      PillTone.neutral => c.textMuted,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(way.icon, size: 13, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            way.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// Re-renders every second to keep "vor 8 Sek." current.
class _UpdatedAgo extends StatefulWidget {
  const _UpdatedAgo(this.at, {required this.demo});
  final DateTime at;
  final bool demo;

  @override
  State<_UpdatedAgo> createState() => _UpdatedAgoState();
}

class _UpdatedAgoState extends State<_UpdatedAgo> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final secs = DateTime.now().difference(widget.at).inSeconds.clamp(0, 1 << 30);
    final text = secs < 60 ? l.updatedSecondsAgo(secs) : l.updatedMinutesAgo(secs ~/ 60);
    return Text(
      widget.demo ? '${l.demoBadge} · $text' : text,
      style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
    );
  }
}

Future<void> showServerPicker(BuildContext context) =>
    showAppSheet<void>(context: context, isScrollControlled: false, builder: (_) => const _ServerPickerSheet());

class _ServerPickerSheet extends ConsumerWidget {
  const _ServerPickerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servers = ref.watch(serversProvider);
    final active = servers.active?.id;
    final l = context.l10n;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(l.serversTitle, style: context.text.titleLarge),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final p in servers.profiles)
                  ListTile(
                    leading: Icon(p.isDemo ? LucideIcons.flaskConical : LucideIcons.server),
                    title: Text(p.displayName),
                    subtitle: Text(p.isDemo ? l.demoServerSubtitle : p.endpoint.display),
                    trailing: p.id == active
                        ? Icon(Icons.check_circle_rounded, color: context.theme.colorScheme.primary)
                        : null,
                    onTap: () {
                      unawaited(ref.read(serversProvider.notifier).setActive(p.id));
                      Navigator.of(context).pop();
                    },
                  ),
              ],
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(LucideIcons.plus),
            title: Text(l.addServer),
            onTap: () {
              Navigator.of(context).pop();
              unawaited(context.push(Routes.addServer));
            },
          ),
          ListTile(
            leading: const Icon(LucideIcons.serverCog),
            title: Text(l.manageServers),
            onTap: () {
              Navigator.of(context).pop();
              unawaited(context.push(Routes.servers));
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
