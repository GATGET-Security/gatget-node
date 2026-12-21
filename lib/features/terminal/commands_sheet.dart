import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/validation.dart';
import '../manage/confirm_sheet.dart';
import 'commands.dart';
import 'terminal_sessions.dart';

/// Lists the saved commands. Tapping one types it at the prompt without
/// pressing Enter; the user checks it and runs it.
Future<void> showSavedCommands(BuildContext context, TerminalTab tab) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => _CommandsSheet(tab: tab),
);

class _CommandsSheet extends ConsumerWidget {
  const _CommandsSheet({required this.tab});
  final TerminalTab tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final commands = ref.watch(savedCommandsProvider);
    final c = context.colors;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 12, 0),
            child: Row(
              children: [
                Expanded(child: Text(l.savedCommands, style: context.text.titleLarge)),
                TextButton.icon(
                  onPressed: () => _edit(context, ref),
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: Text(l.add),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(l.savedCommandsHint, style: context.text.bodySmall?.copyWith(color: c.textMuted)),
          ),
          Flexible(
            child: commands.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(l.savedCommandsEmpty, textAlign: TextAlign.center),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: commands.length,
                    itemBuilder: (context, i) {
                      final cmd = commands[i];
                      final hasLabel = cmd.label.trim().isNotEmpty;
                      return ListTile(
                        leading: const Icon(LucideIcons.chevronRight, size: 18),
                        title: Text(
                          cmd.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: hasLabel ? null : const TextStyle(fontFamily: 'monospace'),
                        ),
                        subtitle: hasLabel
                            ? Text(
                                cmd.command,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                              )
                            : null,
                        trailing: PopupMenuButton<String>(
                          tooltip: l.more,
                          onSelected: (v) async {
                            if (v == 'edit') {
                              await _edit(context, ref, index: i, existing: cmd);
                            } else {
                              final ok = await showConfirmSheet(
                                context,
                                icon: LucideIcons.trash2,
                                title: l.deleteCommandTitle,
                                body: cmd.command,
                                confirmLabel: l.delete,
                                destructive: true,
                              );
                              if (ok) await ref.read(savedCommandsProvider.notifier).removeAt(i);
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(value: 'edit', child: Text(l.edit)),
                            PopupMenuItem(value: 'delete', child: Text(l.delete)),
                          ],
                        ),
                        onTap: () {
                          Haptics.selection(ref);
                          ref.read(terminalSessionsProvider.notifier).insert(tab, cmd.command);
                          Navigator.of(context).pop();
                          context.showSnack(l.commandInserted);
                        },
                      );
                    },
                  ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, {int? index, SavedCommand? existing}) async {
    final result = await showDialog<SavedCommand>(
      context: context,
      builder: (_) => _CommandDialog(existing: existing),
    );
    if (result != null) await ref.read(savedCommandsProvider.notifier).put(result, index: index);
  }
}

class _CommandDialog extends StatefulWidget {
  const _CommandDialog({this.existing});
  final SavedCommand? existing;

  @override
  State<_CommandDialog> createState() => _CommandDialogState();
}

class _CommandDialogState extends State<_CommandDialog> {
  final _form = GlobalKey<FormState>();
  late final _label = TextEditingController(text: widget.existing?.label ?? '');
  late final _command = TextEditingController(text: widget.existing?.command ?? '');

  @override
  void dispose() {
    _label.dispose();
    _command.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(SavedCommand(label: _label.text.trim(), command: _command.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(widget.existing == null ? l.addCommandTitle : l.editCommandTitle),
      content: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _label,
                decoration: InputDecoration(labelText: l.commandLabel, helperText: l.optional),
                textInputAction: TextInputAction.next,
                maxLength: 60,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _command,
                autofocus: widget.existing == null,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.visiblePassword,
                style: const TextStyle(fontFamily: 'monospace'),
                decoration: InputDecoration(
                  labelText: l.commandText,
                  helperText: l.commandNoSecrets,
                  helperMaxLines: 3,
                ),
                validator: validatorFor(context, validateSavedCommand),
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
        FilledButton(onPressed: _submit, child: Text(l.save)),
      ],
    );
  }
}
