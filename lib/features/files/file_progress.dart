import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/files/files.dart';
import '../../ui/context_ext.dart';

/// Runs [work] behind a dialog that can stop it. `null` if stopped.
Future<T?> runWithProgress<T>(
  BuildContext context,
  String title,
  Future<T> Function(CancelToken cancel, void Function(String) report) work,
) async {
  final cancel = CancelToken();
  final text = ValueNotifier('');
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LinearProgressIndicator(),
            const SizedBox(height: 12),
            ValueListenableBuilder(valueListenable: text, builder: (_, t, _) => Text(t)),
          ],
        ),
        actions: [TextButton(onPressed: cancel.cancel, child: Text(context.l10n.cancel))],
      ),
    ),
  );
  unawaited(navigator.push(route));
  try {
    return await work(cancel, (t) => text.value = t);
  } on RemoteFsException catch (e) {
    if (e.kind == FileFailure.cancelled) return null;
    rethrow;
  } finally {
    if (route.isActive) navigator.removeRoute(route);
  }
}
