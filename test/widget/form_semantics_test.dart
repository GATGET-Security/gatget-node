import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/data/storage/stores.dart';
import 'package:gatget_node/features/files/share_page.dart';
import 'package:gatget_node/features/terminal/ssh_host_page.dart';
import 'package:gatget_node/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// A screen reader taps the middle of what it announces. That has to be the
/// field itself, not the card around it with its switches.
void main() {
  for (final (name, page, tap) in <(String, Widget, String?)>[
    ('SSH host with a password', const SshHostPage(), 'Remember password'),
    ('SSH host with a key', const SshHostPage(), 'Private key'),
    ('SMB', const SharePage(kind: FileHostKind.smb), null),
    ('WebDAV', const SharePage(kind: FileHostKind.webdav), null),
  ]) {
    testWidgets('$name: every field is announced where it is', (tester) async {
      tester.view
        ..physicalSize = const Size(1080, 4800)
        ..devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
            secretStoreProvider.overrideWithValue(MemorySecretStore()),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: page,
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (tap != null) await tester.tap(find.text(tap));
      await tester.pumpAndSettle();
      final found = <(String, Rect)>[];
      void visit(SemanticsNode node, Matrix4 to) {
        final here = node.transform == null ? to : to.multiplied(node.transform!);
        final data = node.getSemanticsData();
        if (data.flagsCollection.isTextField) found.add((data.label, MatrixUtils.transformRect(here, node.rect)));
        node.visitChildren((c) {
          visit(c, here);
          return true;
        });
      }

      visit(tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!, Matrix4.identity());
      final fields = find.byType(TextField);
      expect(found, hasLength(fields.evaluate().length));
      for (final f in fields.evaluate()) {
        final label = (f.widget as TextField).decoration!.labelText!;
        final real = tester.getRect(find.byWidget(f.widget));
        final (said, rect) = found.singleWhere((e) => e.$1.startsWith(label), orElse: () => fail('$label: $found'));
        final logical = Rect.fromLTRB(rect.left / 2.625, rect.top / 2.625, rect.right / 2.625, rect.bottom / 2.625);
        expect(real.inflate(1).contains(logical.center), isTrue, reason: '$said: $logical, really $real');
        expect(logical.height, lessThanOrEqualTo(real.height + 1), reason: said);
      }
      handle.dispose();
    });
  }
}
