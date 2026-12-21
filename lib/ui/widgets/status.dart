import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/proxmox/proxmox.dart';
import '../context_ext.dart';

class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.color, this.size = 9});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

Color guestStateColor(BuildContext context, GuestState state) => switch (state) {
  GuestState.running => context.colors.success,
  GuestState.paused => context.colors.warning,
  GuestState.stopped => context.colors.textMuted,
  GuestState.unknown => context.colors.danger,
};

String guestStateLabel(BuildContext context, GuestState state) => switch (state) {
  GuestState.running => context.l10n.stateRunning,
  GuestState.paused => context.l10n.statePaused,
  GuestState.stopped => context.l10n.stateStopped,
  GuestState.unknown => context.l10n.stateUnknown,
};

/// "● Online" – dot + label in state color.
class GuestStateLabel extends StatelessWidget {
  const GuestStateLabel(this.state, {super.key, this.busyLabel, this.compact = false});
  final GuestState state;

  /// Shown with a spinner while an action runs.
  final String? busyLabel;

  /// Smaller text for dense list rows.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (busyLabel != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox.square(dimension: 10, child: CircularProgressIndicator(strokeWidth: 1.8)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              busyLabel!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodySmall?.copyWith(fontSize: compact ? 13 : 13.5),
            ),
          ),
        ],
      );
    }
    final color = guestStateColor(context, state);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        StatusDot(color: color, size: compact ? 8 : 9),
        SizedBox(width: compact ? 5 : 6),
        Flexible(
          child: Text(
            guestStateLabel(context, state),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall?.copyWith(
              fontSize: compact ? 13 : 13.5,
              color: context.theme.colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

enum PillTone { success, warning, danger, neutral, info }

/// Rounded status chip ("✓ Gesund", "Gut", "Erfolgreich").
class Pill extends StatelessWidget {
  const Pill({super.key, required this.label, this.tone = PillTone.neutral, this.icon, this.dot = false});

  final String label;
  final PillTone tone;
  final IconData? icon;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = switch (tone) {
      PillTone.success => c.success,
      PillTone.warning => c.warning,
      PillTone.danger => c.danger,
      PillTone.info => context.theme.colorScheme.primary,
      PillTone.neutral => c.textMuted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[StatusDot(color: color, size: 8), const SizedBox(width: 6)],
          if (icon != null) ...[Icon(icon, size: 15, color: color), const SizedBox(width: 5)],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

PillTone healthTone(HealthLevel level) => switch (level) {
  HealthLevel.good => PillTone.success,
  HealthLevel.warning => PillTone.warning,
  HealthLevel.critical => PillTone.danger,
  HealthLevel.unknown => PillTone.neutral,
};

PillTone taskTone(TaskOutcome o) => switch (o) {
  TaskOutcome.ok => PillTone.success,
  TaskOutcome.warning => PillTone.warning,
  TaskOutcome.failed => PillTone.danger,
  TaskOutcome.running => PillTone.info,
  TaskOutcome.unknown => PillTone.neutral,
};

IconData taskIcon(TaskOutcome o) => switch (o) {
  TaskOutcome.ok => LucideIcons.circleCheck,
  TaskOutcome.warning => LucideIcons.triangleAlert,
  TaskOutcome.failed => LucideIcons.circleX,
  TaskOutcome.running => LucideIcons.loaderCircle,
  TaskOutcome.unknown => LucideIcons.circleHelp,
};

/// Filled check-circle like in the mockups.
class OutcomeIcon extends StatelessWidget {
  const OutcomeIcon(this.outcome, {super.key, this.size = 22});
  final TaskOutcome outcome;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (outcome == TaskOutcome.running) {
      return SizedBox.square(dimension: size - 4, child: const CircularProgressIndicator(strokeWidth: 2.2));
    }
    final (icon, color) = switch (outcome) {
      TaskOutcome.ok => (Icons.check_circle_rounded, c.success),
      TaskOutcome.warning => (Icons.warning_rounded, c.warning),
      TaskOutcome.unknown => (Icons.help_rounded, c.textMuted),
      _ => (Icons.cancel_rounded, c.danger),
    };
    return Icon(icon, color: color, size: size);
  }
}
