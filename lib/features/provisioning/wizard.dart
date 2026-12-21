import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';

/// One page of a [WizardScaffold].
class WizardStep {
  const WizardStep({required this.title, required this.builder, this.check});

  final String title;
  final WidgetBuilder builder;

  /// Extra (possibly asynchronous) validation after the form fields passed,
  /// e.g. whether a VMID is still free. Returns an error message or null.
  final Future<String?> Function()? check;
}

/// Full-screen, multi-step form built for phones: one topic per page,
/// progress at the top, back/next buttons at the bottom (above the keyboard,
/// within thumb reach). The Android back button goes one step back.
class WizardScaffold extends ConsumerStatefulWidget {
  const WizardScaffold({
    super.key,
    required this.title,
    required this.steps,
    required this.finishLabel,
    required this.onFinish,
    this.finishIcon = LucideIcons.check,
  });

  final String title;
  final List<WizardStep> steps;
  final String finishLabel;
  final IconData finishIcon;

  /// Runs the action; return true to close the wizard.
  final Future<bool> Function() onFinish;

  @override
  ConsumerState<WizardScaffold> createState() => _WizardScaffoldState();
}

class _WizardScaffoldState extends ConsumerState<WizardScaffold> {
  late final List<GlobalKey<FormState>> _forms = [for (final _ in widget.steps) GlobalKey<FormState>()];
  int _index = 0;
  bool _busy = false;
  String? _checkError;
  bool _forward = true;

  bool get _isLast => _index == widget.steps.length - 1;

  Future<void> _next() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final form = _forms[_index].currentState;
    if (form != null && !form.validate()) {
      Haptics.heavy(ref);
      return;
    }
    setState(() {
      _busy = true;
      _checkError = null;
    });
    try {
      final error = await widget.steps[_index].check?.call();
      if (!mounted) return;
      if (error != null) {
        Haptics.heavy(ref);
        setState(() => _checkError = error);
        return;
      }
      if (_isLast) {
        final close = await widget.onFinish();
        if (close && mounted) Navigator.of(context).pop(true);
        return;
      }
      Haptics.selection(ref);
      setState(() {
        _forward = true;
        _index++;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _back() {
    if (_index == 0) {
      Navigator.of(context).pop(false);
      return;
    }
    Haptics.selection(ref);
    setState(() {
      _forward = false;
      _checkError = null;
      _index--;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final step = widget.steps[_index];
    final progress = (_index + 1) / widget.steps.length;
    return PopScope(
      canPop: _index == 0 && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: l.close,
            icon: const Icon(LucideIcons.x),
            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          ),
          title: Text(widget.title),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(34),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          step.title,
                          style: context.text.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        l.stepOf(_index + 1, widget.steps.length),
                        style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                      ),
                    ],
                  ),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween(end: progress),
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 3),
                ),
              ],
            ),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  final incoming = child.key == ValueKey(_index);
                  final dx = (incoming == _forward) ? 0.08 : -0.08;
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(begin: Offset(dx, 0), end: Offset.zero).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey(_index),
                  child: Form(
                    key: _forms[_index],
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      children: [step.builder(context)],
                    ),
                  ),
                ),
              ),
            ),
            if (_checkError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(_checkError!, style: TextStyle(color: context.colors.danger)),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy ? null : _back,
                        child: Text(_index == 0 ? l.cancel : l.back),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _next,
                        icon: _busy
                            ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : Icon(_isLast ? widget.finishIcon : LucideIcons.arrowRight, size: 19),
                        label: Text(_isLast ? widget.finishLabel : l.next),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
