import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import '../helpers/access_layout.dart';
import '../helpers/files_layout.dart';
import '../helpers/layout.dart';
import '../helpers/maintenance_layout.dart';

const _configs = <LayoutConfig>[
  (size: Size(320, 568), scale: 1.0, lang: 'en'),
  (size: Size(320, 568), scale: 1.3, lang: 'de'),
  (size: Size(360, 640), scale: 1.5, lang: 'en'),
  (size: Size(393, 852), scale: 1.0, lang: 'de'),
];

void main() {
  for (final c in _configs) {
    testWidgets('no overflow: ${c.label}', (tester) => checkMaintenanceLayout(tester, c));
    testWidgets('access and restart: ${c.label}', (tester) => checkAccessLayout(tester, c));
    testWidgets('files: ${c.label}', (tester) => checkFilesLayout(tester, c));
  }
}
