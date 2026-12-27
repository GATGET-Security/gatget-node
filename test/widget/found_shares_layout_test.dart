import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/data/files/share_finder.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/features/files/found_shares.dart';
import 'package:gatget_node/features/files/share_page.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_shares.dart';
import '../helpers/files_app.dart';
import 'backup_flows_test.dart' show settle;

/// Long names, narrow phones, large text: whatever does not fit fails the test.
void main() {
  for (final lang in ['de', 'en', 'es', 'fr', 'id', 'pt', 'ru', 'zh']) {
    testWidgets('setting up a connection, $lang', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const long = 'a-system-with-a-rather-long-name.home.example';
      final finder = FakeShareFinder(
        there: {
          'Fileserver': [FakeShareFinder.smb(long, 'fd00:1234:5678:9abc:def0:1234:5678:9abc')],
          'Nextcloud': [
            FakeShareFinder.cloud(long, 'cloud.$long'),
            FakeShareFinder.cloud('b', '192.0.2.4', confirmed: false),
          ],
        },
      );
      final (:app, backend: _) = await realFilesApp(
        tester,
        finder: finder,
        size: const Size(320, 568),
        settings: '{"lang":"$lang","refresh":0}',
      );
      app.read(routerProvider).go(Routes.files);
      await settle(tester);
      await tester.tap(find.byType(FilledButton).first);
      await settle(tester);
      Navigator.of(tester.element(find.byType(ListTile).last)).pop();
      await settle(tester);
      for (final kind in [FileHostKind.smb, FileHostKind.webdav]) {
        for (final (near, there) in [
          (true, finder.there),
          (true, <String, List<FoundShare>>{}),
          (false, finder.there),
        ]) {
          finder.near = near;
          final kept = {...finder.there};
          if (there.isEmpty) finder.there.clear();
          unawaited(openSharePage(tester.element(find.byType(Scaffold).last), kind: kind));
          await settle(tester);
          expect(find.descendant(of: find.byType(FoundShares), matching: find.byType(ListTile)), findsWidgets);
          Navigator.of(tester.element(find.byType(SharePage))).pop();
          await settle(tester);
          finder.there.addAll(kept);
        }
      }
    });
  }
}
