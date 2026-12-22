import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/features/servers/tfa_dialog.dart';
import 'package:gatget_node/features/terminal/ssh_prompts.dart';
import 'package:gatget_node/l10n/generated/app_localizations.dart';
import 'package:gatget_node/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Dialogs with a text field while the keyboard covers half of a phone held
/// sideways: nothing is cut off, and the buttons can be reached.
void main() {
  final dialogs = <String, Future<Object?> Function(BuildContext)>{
    'password of an SSH host': (context) =>
        DialogSshPrompter(() => context)
            .askPassword(const SshHost(id: 'h', name: 'nas', host: 'nas.example.invalid', username: 'root')),
    'second factor': (context) => showTfaDialog(
      context,
      challenge: const TfaChallenge(userId: 'root@pam', ticket: 'example', recovery: true),
      invalid: true,
    ),
  };
  for (final entry in dialogs.entries) {
    testWidgets(entry.key, (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(740, 360)
        ..viewInsets = const FakeViewPadding(bottom: 190);
      addTearDown(tester.view.reset);
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (c) {
              context = c;
              return const Scaffold();
            },
          ),
        ),
      );
      Object? answer = 'open';
      entry.value(context).then((a) => answer = a).ignore();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(answer, isNull);
    });
  }
}
