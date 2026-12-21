import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/diagnostics.dart';
import '../../app/updates.dart';
import '../../data/diagnostics/diagnostics_log.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/cards.dart';

/// Newest entries shown on the page; the export contains all of them.
const _previewCount = 60;

/// Local diagnostics: what is logged, and buttons to share, copy or clear
/// the sanitized report. Nothing leaves the device unless the user shares it.
class DiagnosticsPage extends ConsumerWidget {
  const DiagnosticsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final events = ref.watch(diagnosticEventsProvider).value ?? ref.read(diagnosticsLogProvider).events;
    final errors = events.where((e) => e.level == DiagLevel.error).fold<int>(0, (n, e) => n + e.repeat);
    final count = events.fold<int>(0, (n, e) => n + e.repeat);
    final preview = events.reversed.take(_previewCount).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l.diagnosticsTitle)),
      body: PageList(
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.diagnosticsIntro, style: context.text.bodyMedium),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(LucideIcons.shieldCheck, size: 18, color: context.colors.success),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l.diagnosticsPrivacy,
                        style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${l.diagnosticsEvents(count)} · ${l.diagnosticsErrors(errors)}',
                  key: const Key('diagnostics-summary'),
                  style: context.text.titleSmall?.copyWith(color: errors > 0 ? context.colors.danger : null),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: events.isEmpty ? null : () => _share(context, ref),
                      icon: const Icon(LucideIcons.share2, size: 18),
                      label: Text(l.diagnosticsShare),
                    ),
                    OutlinedButton.icon(
                      onPressed: events.isEmpty ? null : () => _copy(context, ref),
                      icon: const Icon(LucideIcons.copy, size: 18),
                      label: Text(l.diagnosticsCopy),
                    ),
                    TextButton.icon(
                      onPressed: events.isEmpty ? null : () => _clear(context, ref),
                      style: TextButton.styleFrom(foregroundColor: context.colors.danger),
                      icon: const Icon(LucideIcons.trash2, size: 18),
                      label: Text(l.diagnosticsClear),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SectionHeading(l.diagnosticsPreview),
          SectionCard(
            child: preview.isEmpty
                ? Text(l.diagnosticsEmpty, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted))
                : SelectableText(
                    preview.map((e) => e.format()).join('\n'),
                    key: const Key('diagnostics-preview'),
                    style: context.text.bodySmall?.copyWith(fontFamily: 'monospace', height: 1.45),
                  ),
          ),
        ],
      ),
    );
  }

  Future<String> _report(BuildContext context, WidgetRef ref) async {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final header = await diagnosticsHeader(ref.read, locale: locale);
    return ref.read(diagnosticsLogProvider).export(header);
  }

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final report = await _report(context, ref);
    final shared = await ref.read(platformBridgeProvider).shareText(report, subject: l.diagnosticsReportSubject);
    if (shared || !context.mounted) return;
    // No share sheet here: the clipboard is the fallback.
    await Clipboard.setData(ClipboardData(text: report));
    if (context.mounted) context.showSnack(l.diagnosticsCopied);
  }

  Future<void> _copy(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final report = await _report(context, ref);
    await Clipboard.setData(ClipboardData(text: report));
    if (context.mounted) context.showSnack(l.diagnosticsCopied);
  }

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.diagnosticsClear),
        content: Text(l.diagnosticsClearConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: context.colors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (!(ok ?? false)) return;
    ref.read(diagnosticsLogProvider).clear();
    if (context.mounted) context.showSnack(l.diagnosticsCleared);
  }
}
