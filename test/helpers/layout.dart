import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/data/connection/server_connector.dart';
import 'package:gatget_node/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'test_app.dart';

typedef LayoutConfig = ({Size size, double scale, String lang});

extension LayoutConfigLabel on LayoutConfig {
  String get label => '${size.width.toInt()} dp, text ×$scale, $lang';
}

/// Walks through the demo app and collects layout overflows instead of
/// failing at the first one.
final class LayoutWalk {
  LayoutWalk._(this.tester, this.app, this.l);
  final WidgetTester tester;
  final ProviderContainer app;
  final AppLocalizations l;

  /// Name of the current view, for the report.
  String screen = 'start';
  final problems = <String>{};

  GoRouter get router => app.read(routerProvider);

  Future<void> settle({int steps = 8}) async {
    for (var i = 0; i < steps; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> scrollThrough(String name) async {
    screen = name;
    await settle(steps: 3);
    final scrollables = find.byType(Scrollable);
    if (scrollables.evaluate().isEmpty) return;
    for (var i = 0; i < 6; i++) {
      await tester.drag(scrollables.first, const Offset(0, -400), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> visit(String route, String name) async {
    router.go(route);
    await scrollThrough(name);
  }

  /// Closes everything above the tabs.
  Future<void> closePushed() async {
    tester.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
    await settle(steps: 3);
  }
}

Future<void> checkLayout(
  WidgetTester tester,
  LayoutConfig c,
  Future<void> Function(LayoutWalk walk) body, {
  List<Override> overrides = const [],
  ServerConnector? connector,

  /// Extra stored values, e.g. a server profile instead of the demo.
  Map<String, String>? prefs,
}) async {
  LayoutWalk? walk;
  final early = <String>{};
  final original = FlutterError.onError;
  FlutterError.onError = (details) {
    final text = details.exceptionAsString();
    if (text.contains('overflowed') || text.contains('OVERFLOWING')) {
      final where = RegExp(r'lib/[\w/]+\.dart:\d+').firstMatch(details.toString())?.group(0) ?? '?';
      (walk?.problems ?? early).add('${walk?.screen ?? 'welcome'}: ${text.split('\n').first} @ $where');
    } else {
      original?.call(details);
    }
  };
  tester.platformDispatcher.textScaleFactorTestValue = c.scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  try {
    final app = await pumpApp(
      tester,
      prefs: {'settings': '{"lang":"${c.lang}"}', ...?prefs},
      size: c.size,
      overrides: overrides,
      connector: connector,
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    walk = LayoutWalk._(tester, app, lookupAppLocalizations(Locale(c.lang)));
    if (prefs == null) await app.read(serversProvider.notifier).addDemo();
    await walk.settle();
    await body(walk);
    await unmountApp(tester);
  } finally {
    FlutterError.onError = original;
  }
  final problems = {...early, ...walk.problems};
  if (problems.isNotEmpty) debugPrint(problems.join('\n'));
  expect(problems, isEmpty);
}
