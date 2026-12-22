import 'package:material_ui/material_ui.dart';

/// The one way to open a bottom sheet.
///
/// It lies above the bottom navigation, on the root navigator. In a tab's
/// own navigator a sheet would survive switching to another tab and even to
/// another server, and then act there (ADR 0023).
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool showDragHandle = false,
  bool isScrollControlled = true,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  useSafeArea: true,
  isScrollControlled: isScrollControlled,
  showDragHandle: showDragHandle ? true : null,
  builder: builder,
);
