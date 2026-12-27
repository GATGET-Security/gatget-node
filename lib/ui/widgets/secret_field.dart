import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../context_ext.dart';

/// A field for a password or another secret, with an eye to look at what was
/// typed. Hidden at first, and hidden again as soon as the user looks away:
/// at another page or tab, or at another app. It only ever shows what was
/// typed here; a stored secret is never put into it.
class SecretField extends StatefulWidget {
  const SecretField({
    super.key,
    required this.controller,
    required this.label,
    this.helper,
    this.hint,
    this.icon,
    this.errorText,
    this.enabled = true,
    this.autofocus = false,
    this.autofillHints,
    this.textInputAction,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.autovalidateMode,
    this.suffix,
  });

  final TextEditingController controller;
  final String label;
  final String? helper;
  final String? hint;
  final IconData? icon;
  final String? errorText;
  final bool enabled;
  final bool autofocus;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final AutovalidateMode? autovalidateMode;

  /// Another button, before the eye.
  final Widget? suffix;

  @override
  State<SecretField> createState() => _SecretFieldState();
}

class _SecretFieldState extends State<SecretField> with WidgetsBindingObserver {
  bool _hidden = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _hide() {
    if (!_hidden && mounted) setState(() => _hidden = true);
  }

  /// `inactive` comes before the picture for the list of recent apps.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _hide();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Both are told when they change: another tab, or a page above this one.
    if (!TickerMode.valuesOf(context).enabled || !(ModalRoute.isCurrentOf(context) ?? true)) _hidden = true;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    // Its own place for screen readers: it would take in the text around it.
    container: true,
    child: TextFormField(
      controller: widget.controller,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      obscureText: _hidden,
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      autofillHints: widget.autofillHints,
      textInputAction: widget.textInputAction,
      validator: widget.validator,
      autovalidateMode: widget.autovalidateMode,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helper,
        helperMaxLines: 3,
        hintText: widget.hint,
        errorText: widget.errorText,
        errorMaxLines: 3,
        prefixIcon: widget.icon == null ? null : Icon(widget.icon),
        suffixIcon: _suffixed(
          context,
          IconButton(
            tooltip: _hidden ? context.l10n.showPassword : context.l10n.hidePassword,
            icon: Icon(_hidden ? LucideIcons.eye : LucideIcons.eyeOff, size: 20),
            onPressed: widget.enabled ? () => setState(() => _hidden = !_hidden) : null,
          ),
        ),
      ),
    ),
  );

  Widget _suffixed(BuildContext context, Widget eye) => switch (widget.suffix) {
    null => eye,
    final other => Row(mainAxisSize: MainAxisSize.min, children: [other, eye]),
  };
}
