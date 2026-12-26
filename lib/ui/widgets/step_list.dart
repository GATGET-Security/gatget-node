import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../context_ext.dart';

enum StepMark { waiting, running, done, failed }

/// The steps of a check, one below the other, with how far it got.
class StepList extends StatelessWidget {
  const StepList(this.steps, {super.key});
  final List<(String, StepMark)> steps;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    return Column(
      children: [
        for (final (label, state) in steps)
          Semantics(
            container: true,
            label: switch (state) {
              StepMark.done => l.dgOk,
              StepMark.failed => l.dgFailed,
              _ => null,
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 22,
                    child: switch (state) {
                      StepMark.done => Icon(LucideIcons.circleCheck, size: 20, color: c.success),
                      StepMark.failed => Icon(LucideIcons.circleX, size: 20, color: c.danger),
                      StepMark.running => const Padding(
                        padding: EdgeInsets.all(3),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      StepMark.waiting => Icon(LucideIcons.circleDashed, size: 20, color: c.textMuted),
                    },
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(label, style: state == StepMark.waiting ? TextStyle(color: c.textMuted) : null),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
