import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/ssh/ssh_host.dart';
import '../../data/ssh/ssh_session.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/context_ext.dart';

/// Asks for host keys, passwords and passphrases in dialogs. [context]
/// returns `null` once the owning page is gone; every question then counts
/// as cancelled.
final class DialogSshPrompter implements SshPrompter {
  const DialogSshPrompter(this.context);

  final BuildContext? Function() context;

  @override
  Future<bool> confirmHostKey(SshHost host, SshHostKey key) async {
    final context = this.context();
    if (context == null) return false;
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(LucideIcons.keyRound),
        title: Text(l.sshNewHostKeyTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.sshNewHostKeyBody(host.address)),
              const SizedBox(height: 12),
              Text(key.type, style: context.text.labelLarge),
              const SizedBox(height: 4),
              SelectableText(key.fingerprint, style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
              const SizedBox(height: 12),
              Text(l.sshNewHostKeyHint, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l.sshTrustAndConnect)),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Future<String?> askPassword(SshHost host) => _askSecret((l) => l.sshPasswordFor(host.address), (l) => l.password);

  @override
  Future<String?> askPassphrase(SshHost host) =>
      _askSecret((l) => l.sshPassphraseFor(host.displayName), (l) => l.sshPassphrase);

  Future<String?> _askSecret(String Function(AppLocalizations) title, String Function(AppLocalizations) label) async {
    final context = this.context();
    if (context == null) return null;
    return showDialog<String>(
      context: context,
      builder: (context) => _SecretDialog(title: title(context.l10n), label: label(context.l10n)),
    );
  }
}

class _SecretDialog extends StatefulWidget {
  const _SecretDialog({required this.title, required this.label});

  final String title;
  final String label;

  @override
  State<_SecretDialog> createState() => _SecretDialogState();
}

class _SecretDialogState extends State<_SecretDialog> {
  final _secret = TextEditingController();

  @override
  void dispose() {
    _secret.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    // The keyboard leaves little room, above all in landscape.
    scrollable: true,
    title: Text(widget.title),
    content: TextField(
      controller: _secret,
      autofocus: true,
      obscureText: true,
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(labelText: widget.label),
      onSubmitted: (v) => Navigator.of(context).pop(v),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.l10n.cancel)),
      FilledButton(onPressed: () => Navigator.of(context).pop(_secret.text), child: Text(context.l10n.sshConnect)),
    ],
  );
}
