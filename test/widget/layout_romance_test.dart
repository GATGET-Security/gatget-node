import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import '../helpers/access_layout.dart';
import '../helpers/files_layout.dart';
import '../helpers/layout.dart';
import '../helpers/main_layout.dart';
import '../helpers/maintenance_layout.dart';

/// Split over two files, so they run in parallel.
void main() {
  for (final lang in ['es', 'fr', 'pt']) {
    for (final c in <LayoutConfig>[
      (size: const Size(320, 568), scale: 1.0, lang: lang),
      (size: const Size(360, 640), scale: 1.3, lang: lang),
    ]) {
      testWidgets('main views: ${c.label}', (tester) => checkMainLayout(tester, c));
      testWidgets('maintenance: ${c.label}', (tester) => checkMaintenanceLayout(tester, c));
      testWidgets('access and restart: ${c.label}', (tester) => checkAccessLayout(tester, c));
      testWidgets('files: ${c.label}', (tester) => checkFilesLayout(tester, c));
    }
  }
}
