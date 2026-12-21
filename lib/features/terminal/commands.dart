import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/proxmox/proxmox.dart';

/// A saved command. It is only ever typed into the terminal, never sent
/// with Enter: the user reviews it and presses Enter.
final class SavedCommand {
  const SavedCommand({required this.label, required this.command});

  factory SavedCommand.fromJson(Map<String, dynamic> j) =>
      SavedCommand(label: j['label'] as String? ?? '', command: j['cmd'] as String? ?? '');

  final String label;
  final String command;

  String get title => label.trim().isNotEmpty ? label.trim() : command;

  Map<String, dynamic> toJson() => {'label': label, 'cmd': command};
}

/// Rejects commands that would run by themselves when inserted.
InputProblem? validateSavedCommand(String value) {
  if (value.trim().isEmpty) return InputProblem.required;
  if (value.contains('\n') || value.contains('\r')) return InputProblem.newlineNotAllowed;
  // Other control characters (e.g. ESC sequences) could act like keys.
  if (value.runes.any((r) => r < 0x20 && r != 0x09 || r == 0x7f)) return InputProblem.newlineNotAllowed;
  if (value.length > 2000) return InputProblem.tooLong;
  return null;
}

const _key = 'terminal.commands';

final savedCommandsProvider = NotifierProvider<SavedCommandsController, List<SavedCommand>>(
  SavedCommandsController.new,
);

class SavedCommandsController extends Notifier<List<SavedCommand>> {
  static const defaults = [
    // Labels stay empty so the list is language-neutral; the command is shown.
    SavedCommand(label: '', command: 'df -h'),
    SavedCommand(label: '', command: 'pct list; qm list'),
    SavedCommand(label: '', command: 'pvecm status'),
    SavedCommand(label: '', command: 'journalctl -n 100 --no-pager'),
  ];

  @override
  List<SavedCommand> build() {
    final raw = ref.read(keyValueStoreProvider).getString(_key);
    if (raw == null) return defaults;
    try {
      return [
        for (final e in jsonDecode(raw) as List<dynamic>)
          if (SavedCommand.fromJson((e as Map).cast<String, dynamic>()) case final c
              when validateSavedCommand(c.command) == null)
            c,
      ];
    } on Object {
      return defaults;
    }
  }

  Future<void> _save(List<SavedCommand> next) async {
    state = List.unmodifiable(next);
    await ref.read(keyValueStoreProvider).setString(_key, jsonEncode([for (final c in next) c.toJson()]));
  }

  Future<void> put(SavedCommand command, {int? index}) {
    if (validateSavedCommand(command.command) != null) throw ArgumentError('invalid command');
    final next = [...state];
    if (index != null && index >= 0 && index < next.length) {
      next[index] = command;
    } else {
      next.add(command);
    }
    return _save(next);
  }

  Future<void> removeAt(int index) => _save([...state]..removeAt(index));
}
