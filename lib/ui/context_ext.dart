import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import 'format.dart';
import 'theme.dart';

extension AppContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  Fmt get fmt => Fmt(Localizations.localeOf(this).toLanguageTag());
  GatgetColors get colors => GatgetColors.of(this);
  ThemeData get theme => Theme.of(this);
  TextTheme get text => Theme.of(this).textTheme;

  /// Closes the page this belongs to, even if something else lies on top of
  /// it by now, like the progress of the task it started. `pop` would close
  /// that instead.
  void closePage([Object? result]) {
    final route = ModalRoute.of(this);
    if (route == null || !route.isActive) return;
    if (route.isCurrent || route.settings is Page) {
      Navigator.of(this).pop(result);
    } else {
      Navigator.of(this).removeRoute(route, result);
    }
  }

  void showSnack(String message, {bool error = false}) {
    final messenger = ScaffoldMessenger.maybeOf(this);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), backgroundColor: error ? colors.danger : null));
  }
}
