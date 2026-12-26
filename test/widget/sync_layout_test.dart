import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import '../helpers/layout.dart';
import '../helpers/sync_layout.dart';

void main() {
  for (final lang in ['de', 'en', 'es', 'fr', 'id', 'pt', 'ru', 'zh']) {
    for (final c in <LayoutConfig>[
      (size: const Size(320, 568), scale: 1.0, lang: lang),
      (size: const Size(360, 640), scale: 1.3, lang: lang),
    ]) {
      testWidgets('synchronisation: ${c.label}', (tester) => checkSyncLayout(tester, c));
    }
  }
}
