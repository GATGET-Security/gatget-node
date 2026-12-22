import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/app_sheet.dart';

/// Confirmation for disruptive or destructive actions.
///
/// With [typeToConfirm] the button stays disabled until the user typed that
/// exact text (e.g. the VMID before deleting a guest).
Future<bool> showConfirmSheet(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String body,
  required String confirmLabel,
  bool destructive = false,
  String? typeToConfirm,
  List<String> bullets = const [],
  String? target,
  Access access = Access.granted,
}) async {
  final result = await showAppSheet<bool>(
    context: context,
    builder: (_) => _ConfirmSheet(
      icon: icon,
      title: title,
      body: body,
      confirmLabel: confirmLabel,
      destructive: destructive,
      typeToConfirm: typeToConfirm,
      bullets: bullets,
      target: target,
      access: access,
    ),
  );
  return result ?? false;
}

class _ConfirmSheet extends StatefulWidget {
  const _ConfirmSheet({
    required this.icon,
    required this.title,
    required this.body,
    required this.confirmLabel,
    required this.destructive,
    required this.typeToConfirm,
    required this.bullets,
    required this.target,
    required this.access,
  });

  final IconData icon;
  final String title;
  final String body;
  final String confirmLabel;
  final bool destructive;
  final String? typeToConfirm;
  final List<String> bullets;

  /// Where the action runs (server and node), shown so the user can be sure
  /// of the target.
  final String? target;
  final Access access;

  @override
  State<_ConfirmSheet> createState() => _ConfirmSheetState();
}

class _ConfirmSheetState extends State<_ConfirmSheet> {
  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final color = widget.destructive ? c.danger : c.warning;
    final unlocked = widget.typeToConfirm == null || _typed.text.trim() == widget.typeToConfirm;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(widget.icon, color: color),
                  const SizedBox(width: 12),
                  Expanded(child: Text(widget.title, style: context.text.titleLarge)),
                ],
              ),
              if (widget.target case final target?) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(LucideIcons.server, size: 16, color: c.textMuted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(target, style: context.text.labelLarge?.copyWith(color: c.textMuted)),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Text(widget.body, style: context.text.bodyMedium),
              for (final b in widget.bullets)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('•  '),
                      Expanded(child: Text(b, style: context.text.bodyMedium)),
                    ],
                  ),
                ),
              if (widget.access == Access.unknown) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(LucideIcons.shieldQuestion, size: 16, color: c.textMuted),
                    const SizedBox(width: 8),
                    Expanded(child: Text(l.permissionUnknownNote, style: context.text.bodySmall)),
                  ],
                ),
              ],
              if (widget.typeToConfirm != null) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: _typed,
                  autofocus: true,
                  // Node names and versions need letters or a dot.
                  keyboardType: RegExp(r'^\d+$').hasMatch(widget.typeToConfirm!)
                      ? TextInputType.number
                      : TextInputType.visiblePassword,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: l.typeToConfirm(widget.typeToConfirm!)),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white),
                onPressed: unlocked ? () => Navigator.of(context).pop(true) : null,
                child: Text(widget.confirmLabel),
              ),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.cancel)),
            ],
          ),
        ),
      ),
    );
  }
}
