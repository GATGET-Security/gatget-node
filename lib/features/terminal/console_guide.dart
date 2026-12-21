import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../ui/context_ext.dart';
import 'terminal_sessions.dart';

/// One command the user is guided through.
final class GuideStep {
  const GuideStep({required this.title, required this.command, this.hint});
  final String title;
  final String command;
  final String? hint;
}

/// Commands to run in one console, step by step. The app types a command
/// only when asked to and never presses Enter: the user stays in control
/// and answers every question of the package manager.
final class ConsoleGuide {
  const ConsoleGuide({required this.targetKey, required this.title, required this.steps, this.index = 0});

  /// `TerminalTarget.key` of the only console the commands are meant for.
  final String targetKey;
  final String title;
  final List<GuideStep> steps;
  final int index;

  GuideStep get step => steps[index];

  ConsoleGuide at(int i) =>
      ConsoleGuide(targetKey: targetKey, title: title, steps: steps, index: i.clamp(0, steps.length - 1));
}

final consoleGuideProvider = NotifierProvider<ConsoleGuideController, ConsoleGuide?>(ConsoleGuideController.new);

class ConsoleGuideController extends Notifier<ConsoleGuide?> {
  @override
  ConsoleGuide? build() {
    // A guide belongs to one server; it never survives a switch.
    ref.watch(activeServerProvider.select((s) => s?.id));
    return null;
  }

  void start(ConsoleGuide guide) => state = guide;
  void go(int index) => state = state?.at(index);
  void close() => state = null;
}

/// Opens the console [route] (`guest:100`, `node:pve`, `ssh:id`) with the
/// guide above its keys.
void openConsoleGuide(BuildContext context, WidgetRef ref, {required String route, required ConsoleGuide guide}) {
  ref.read(consoleGuideProvider.notifier).start(guide);
  context.go(Uri(path: Routes.terminal, queryParameters: {'target': route}).toString());
}

/// Strip above the terminal keys, shown only in the console the guide is
/// for.
class ConsoleGuideBar extends ConsumerWidget {
  const ConsoleGuideBar({super.key, required this.tab});
  final TerminalTab tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guide = ref.watch(consoleGuideProvider);
    if (guide == null || guide.targetKey != tab.target.key) return const SizedBox.shrink();
    final l = context.l10n;
    final c = context.colors;
    final controller = ref.read(consoleGuideProvider.notifier);
    final step = guide.step;
    final many = guide.steps.length > 1;
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 4, 8, 6),
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 8),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  many ? '${guide.index + 1}/${guide.steps.length} · ${step.title}' : step.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelLarge,
                ),
              ),
              if (many) ...[
                IconButton(
                  tooltip: l.guidePrevious,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(LucideIcons.chevronLeft, size: 20),
                  onPressed: guide.index == 0 ? null : () => controller.go(guide.index - 1),
                ),
                IconButton(
                  tooltip: l.guideNext,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(LucideIcons.chevronRight, size: 20),
                  onPressed: guide.index == guide.steps.length - 1 ? null : () => controller.go(guide.index + 1),
                ),
              ],
              IconButton(
                tooltip: l.close,
                visualDensity: VisualDensity.compact,
                icon: const Icon(LucideIcons.x, size: 18),
                onPressed: controller.close,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    step.command,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: c.textMuted),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: tab.session == null
                      ? null
                      : () => ref.read(terminalSessionsProvider.notifier).insert(tab, step.command),
                  child: Text(l.guideInsert),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, right: 8),
            child: Text(step.hint ?? l.guideHint, style: context.text.bodySmall?.copyWith(color: c.textMuted)),
          ),
        ],
      ),
    );
  }
}

/// A command as text with a copy button.
class CommandText extends StatelessWidget {
  const CommandText(this.command, {super.key});
  final String command;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(color: c.terminalBackground, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          Expanded(
            child: SelectableText(
              command,
              style: TextStyle(fontFamily: 'monospace', fontSize: 12.5, height: 1.4, color: c.terminalForeground),
            ),
          ),
          IconButton(
            tooltip: context.l10n.copy,
            icon: Icon(LucideIcons.copy, size: 17, color: c.terminalForeground),
            onPressed: () {
              unawaited(Clipboard.setData(ClipboardData(text: command)));
              context.showSnack(context.l10n.copied);
            },
          ),
        ],
      ),
    );
  }
}
