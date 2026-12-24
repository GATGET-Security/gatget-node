import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/files/files.dart';
import '../../ui/context_ext.dart';
import '../../ui/file_labels.dart';
import '../../ui/widgets/async_view.dart';

/// Shows what makes [after] out of [before]. True if the user goes on with
/// [action].
Future<bool> showDiffPage(
  BuildContext context, {
  required String title,
  required String subtitle,
  required String before,
  required String after,
  String? action,
}) async =>
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<bool>(
        fullscreenDialog: true,
        builder: (_) => DiffPage(title: title, subtitle: subtitle, diff: TextDiff.of(before, after), action: action),
      ),
    ) ??
    false;

class DiffPage extends StatelessWidget {
  const DiffPage({super.key, required this.title, required this.subtitle, required this.diff, this.action});
  final String title;
  final String subtitle;
  final TextDiff diff;
  final String? action;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final lines = diff.isEmpty ? const <DiffLine?>[] : diff.brief();
    final base = monoStyle(context).copyWith(color: context.theme.colorScheme.onSurface, height: 1.4);
    final digits = '${diff.lines.length}'.length;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodySmall?.copyWith(color: c.textMuted),
            ),
          ],
        ),
      ),
      body: lines.isEmpty
          ? Center(
              child: EmptyHint(icon: LucideIcons.equal, text: l.fmReviewNone),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                  child: Text(
                    [l.fmReviewCount(diff.added, diff.removed), if (!diff.exact) l.fmReviewRough].join('\n'),
                    style: context.text.bodyMedium?.copyWith(color: c.textMuted),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: lines.length,
                    itemBuilder: (context, i) {
                      final line = lines[i];
                      if (line == null) {
                        return ColoredBox(
                          color: c.track,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                            child: Text('⋯', style: base.copyWith(color: c.textMuted)),
                          ),
                        );
                      }
                      final (sign, color) = switch (line.kind) {
                        DiffKind.same => (' ', null),
                        DiffKind.removed => ('−', c.danger),
                        DiffKind.added => ('+', c.success),
                      };
                      final number = '${line.after ?? line.before ?? ''}'.padLeft(digits);
                      return ColoredBox(
                        color: color?.withValues(alpha: 0.14) ?? Colors.transparent,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ExcludeSemantics(
                                child: Text('$number ', style: base.copyWith(color: c.textMuted)),
                              ),
                              Text(
                                '$sign ',
                                style: base.copyWith(color: color, fontWeight: FontWeight.w700),
                              ),
                              Expanded(child: Text(line.text.isEmpty ? ' ' : line.text, style: base)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
      bottomNavigationBar: action == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(action!)),
              ),
            ),
    );
  }
}
