import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import '../helpers/layout.dart';
import '../helpers/main_layout.dart';

/// Small and common phone sizes (logical pixels), text scales and languages.
/// German labels are the longest, so the narrowest phones run in German too.
const _configs = <LayoutConfig>[
  // Next to another app: narrower than any phone.
  (size: Size(240, 480), scale: 1.0, lang: 'en'),
  (size: Size(320, 568), scale: 1.0, lang: 'en'),
  (size: Size(320, 568), scale: 1.0, lang: 'de'),
  (size: Size(320, 568), scale: 1.3, lang: 'de'),
  (size: Size(360, 640), scale: 1.0, lang: 'en'),
  (size: Size(360, 640), scale: 1.5, lang: 'en'),
  (size: Size(360, 640), scale: 1.3, lang: 'de'),
  (size: Size(393, 852), scale: 1.0, lang: 'de'),
  (size: Size(393, 852), scale: 1.3, lang: 'en'),
];

/// Other languages: layout_*_test.dart.
void main() {
  for (final c in _configs) {
    testWidgets('no overflow: ${c.label}', (tester) => checkMainLayout(tester, c));
  }
}
