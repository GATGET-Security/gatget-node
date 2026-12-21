import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/proxmox/proxmox.dart';
import '../../data/repository.dart';
import '../../ui/context_ext.dart';
import '../manage/manage_providers.dart';
import 'terminal_sessions.dart';

/// Console settings of a container, read from its configuration (read-only).
final lxcConsoleSettingsProvider = FutureProvider.autoDispose.family<LxcConsoleSettings, GuestRef>((ref, g) async {
  final config = await ref.watch(editableConfigProvider(g).future);
  return LxcConsoleSettings.fromConfig(config.raw);
});

/// Explains a connected but silent console and offers to send Enter.
///
/// Shown instead of an error: empty output alone is not a connection
/// problem. For containers it reads `cmode`, `tty` and `console` from the
/// configuration to tell server-side causes apart from connection problems.
class QuietConsoleHint extends ConsumerWidget {
  const QuietConsoleHint({super.key, required this.tab});

  final TerminalTab tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final ctrl = ref.read(terminalSessionsProvider.notifier);
    final confirmed = tab.session?.confirmed ?? false;
    final target = tab.target;
    final container = target is GuestConsoleTarget && target.guest.type == GuestType.lxc ? target.guest : null;
    final settings = container == null || !confirmed
        ? null
        : ref.watch(lxcConsoleSettingsProvider(container.ref)).value;

    final List<String> lines;
    if (container == null && confirmed) {
      lines = [l.terminalQuietGeneric];
    } else {
      lines = [
        for (final cause in quietConsoleCauses(confirmed: confirmed, settings: settings))
          switch (cause) {
            QuietConsoleCause.loginPromptNeedsEnter => l.quietCauseLoginPrompt,
            QuietConsoleCause.noTty => l.quietCauseNoTty,
            QuietConsoleCause.consoleDeviceOff => l.quietCauseConsoleOff,
            QuietConsoleCause.needsConsoleGetty => l.quietCauseConsoleGetty,
            QuietConsoleCause.needsTtyGetty => l.quietCauseTtyGetty,
            QuietConsoleCause.shellSilent => l.quietCauseShell,
            QuietConsoleCause.notConfirmed => l.quietCauseNotConfirmed,
          },
      ];
    }
    final muted = context.text.bodySmall?.copyWith(color: c.textMuted);

    return LayoutBuilder(
      builder: (context, constraints) => ConstrainedBox(
        // Never covers the whole terminal; the text scrolls, the buttons stay.
        constraints: BoxConstraints(
          maxHeight: constraints.maxHeight.isFinite ? constraints.maxHeight * 0.8 : double.infinity,
        ),
        child: Material(
          color: c.card,
          borderRadius: BorderRadius.circular(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(LucideIcons.info, size: 18, color: context.theme.colorScheme.primary),
                          const SizedBox(width: 8),
                          Expanded(child: Text(l.terminalQuietTitle, style: context.text.titleSmall)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (confirmed) Text(l.terminalQuietConfirmed, style: context.text.bodyMedium),
                      for (final line in lines)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(line, style: context.text.bodyMedium),
                        ),
                      if (settings != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            l.quietConsoleSettings(
                              settings.mode.name,
                              settings.ttyCount,
                              settings.consoleDevice ? 1 : 0,
                            ),
                            style: muted?.copyWith(fontFamily: 'monospace'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    TextButton(onPressed: () => ctrl.dismissQuiet(tab), child: Text(l.terminalHideHint)),
                    if (confirmed)
                      FilledButton.tonalIcon(
                        onPressed: () => ctrl.sendEnter(tab),
                        icon: const Icon(LucideIcons.cornerDownLeft, size: 18),
                        label: Text(l.terminalSendEnter),
                      )
                    else
                      FilledButton.tonal(onPressed: () => ctrl.reconnect(tab.key), child: Text(l.terminalReconnect)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
