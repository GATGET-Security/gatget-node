import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';

/// Asks for a second factor. Returns null when cancelled.
Future<({String code, TfaMethod method})?> showTfaDialog(
  BuildContext context, {
  required TfaChallenge challenge,
  bool invalid = false,
}) => showDialog<({String code, TfaMethod method})>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _TfaDialog(challenge: challenge, invalid: invalid),
);

class _TfaDialog extends StatefulWidget {
  const _TfaDialog({required this.challenge, required this.invalid});

  final TfaChallenge challenge;
  final bool invalid;

  @override
  State<_TfaDialog> createState() => _TfaDialogState();
}

class _TfaDialogState extends State<_TfaDialog> {
  final _controller = TextEditingController();
  late bool _recovery = !widget.challenge.totp && widget.challenge.recovery;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final code = _controller.text.trim();
    if (code.isEmpty) return;
    Navigator.of(context).pop((code: code, method: _recovery ? TfaMethod.recovery : TfaMethod.totp));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = widget.challenge;
    final unsupported = !c.totp && !c.recovery;
    return AlertDialog(
      // The keyboard leaves little room, above all in landscape.
      scrollable: true,
      icon: const Icon(LucideIcons.smartphone),
      title: Text(l.tfaTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            unsupported ? l.tfaWebauthnUnsupported : (_recovery ? l.tfaRecoveryHint : l.tfaTotpHint),
            textAlign: TextAlign.center,
          ),
          if (!unsupported) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: _recovery ? TextInputType.text : TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: _recovery ? null : [FilteringTextInputFormatter.digitsOnly],
              maxLength: _recovery ? null : 8,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, letterSpacing: 6),
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                counterText: '',
                hintText: _recovery ? null : '123456',
                errorText: widget.invalid ? l.tfaInvalid : null,
              ),
            ),
            if (c.recovery && c.totp)
              TextButton(
                onPressed: () => setState(() {
                  _recovery = !_recovery;
                  _controller.clear();
                }),
                child: Text(_recovery ? l.tfaUseTotp : l.tfaUseRecovery),
              ),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
        if (!unsupported) FilledButton(onPressed: _submit, child: Text(l.confirm)),
      ],
    );
  }
}
