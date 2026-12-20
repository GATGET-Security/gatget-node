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

  void showSnack(String message, {bool error = false}) {
    final messenger = ScaffoldMessenger.maybeOf(this);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), backgroundColor: error ? colors.danger : null));
  }
}
