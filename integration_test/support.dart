import 'dart:ui' show channelBuffers;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/app.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:gatget_node/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Starts the app with nothing stored.
typedef Boot = Future<void> Function(WidgetTester tester);

/// Uses the app like a person: only what is visible can be tapped, and
/// everything else has to be scrolled to first. Texts come from the
/// language the app itself has chosen.
final class Robot {
  Robot(this.tester);
  final WidgetTester tester;

  ProviderContainer get app => ProviderScope.containerOf(tester.element(find.byType(GatgetApp)));
  ProxmoxRepository get repo => app.read(repositoryProvider);
  AppLocalizations get l => AppLocalizations.of(tester.element(find.byType(Navigator).first));

  Future<void> settle([int ms = 600]) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Asks the server directly, while the app goes on.
  Future<T> ask<T>(Future<T> Function(ProxmoxRepository repo) question) async {
    T? answer;
    var done = false;
    final waiting = question(repo).then((a) {
      answer = a;
      done = true;
    });
    await until('answer of the server', () => done);
    await waiting;
    return answer as T;
  }

  Future<void> until(String what, bool Function() check, {int seconds = 30}) async {
    for (var t = 0; t < seconds * 10; t++) {
      if (check()) return;
      await tester.pump(const Duration(milliseconds: 100));
    }
    fail('$what\nOn screen: ${_texts()}');
  }

  String _texts() => find
      .byType(Text)
      .hitTestable()
      .evaluate()
      .map((e) => (e.widget as Text).data ?? (e.widget as Text).textSpan?.toPlainText() ?? '')
      .where((t) => t.isNotEmpty)
      .take(60)
      .join(' | ');

  Finder _found(Object what) => switch (what) {
    final Finder f => f,
    final String s => find.text(s),
    final IconData i => find.byIcon(i),
    _ => throw ArgumentError(what),
  };

  bool shows(Object what) => _found(what).hitTestable().evaluate().isNotEmpty;

  /// Waits for [what] and scrolls to it if necessary.
  Future<Finder> see(Object what, {int seconds = 15}) async {
    final f = _found(what);
    Finder visible() => f.hitTestable();
    for (var t = 0; t < 8 && visible().evaluate().isEmpty; t++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (var round = 0; visible().evaluate().isEmpty; round++) {
      if (round * 2 >= seconds) fail('not found: $what\nOn screen: ${_texts()}');
      for (final step in const [-220.0, 220.0]) {
        for (var i = 0; i < 40 && visible().evaluate().isEmpty; i++) {
          if (!await _drag(step)) break;
        }
      }
      await settle(300);
    }
    await _clearOfEdges(visible().first);
    return visible();
  }

  /// Moves the topmost page or sheet; false at its end.
  Future<bool> _drag(double dy) async {
    final page = _page();
    if (page == null) return false;
    final position = page.position;
    final before = position.pixels;
    position.jumpTo((before - dy).clamp(position.minScrollExtent, position.maxScrollExtent));
    await settle(100);
    return position.pixels != before;
  }

  /// The largest vertically scrollable area that can be touched.
  ScrollableState? _page() {
    ScrollableState? best;
    var size = 0.0;
    for (final e in find.byType(Scrollable).hitTestable().evaluate()) {
      final s = (e as StatefulElement).state as ScrollableState;
      if (axisDirectionToAxis(s.axisDirection) != Axis.vertical || !s.position.hasContentDimensions) continue;
      if (find.ancestor(of: find.byWidget(e.widget), matching: find.byType(EditableText)).evaluate().isNotEmpty) {
        continue;
      }
      if (s.position.maxScrollExtent <= s.position.minScrollExtent) continue;
      final box = e.renderObject! as RenderBox;
      final area = box.size.width * box.size.height;
      if (area >= size) (best, size) = (s, area);
    }
    return best;
  }

  /// Half-covered by a bar or at the very edge: a little further in.
  Future<void> _clearOfEdges(Finder f) async {
    final height = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final y = tester.getCenter(f).dy;
    if (y > height - 110) await _drag(-120);
    if (y < 110) await _drag(80);
  }

  /// Until [f] stays where it is: sheets slide, and the keyboard moves them.
  Future<void> _still(Finder f) async {
    Offset? before;
    for (var i = 0; i < 40; i++) {
      final now = f.evaluate().isEmpty ? null : tester.getCenter(f.first);
      if (now != null && now == before) return;
      before = now;
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(Object what, {int ms = 600, bool last = false}) async {
    await _still(await see(what));
    final f = await see(what);
    await tester.tap(last ? f.last : f.first);
    await settle(ms);
  }

  Finder button(String label) =>
      find.ancestor(of: find.text(label), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));

  bool enabled(String label) => tester.widgetList<ButtonStyleButton>(button(label)).any((b) => b.onPressed != null);

  /// The button of a sheet or page, never a heading of the same name.
  Future<void> press(String label, {int ms = 600}) async {
    await see(button(label));
    await until('can be pressed: $label', () => enabled(label), seconds: 10);
    await tap(button(label), ms: ms, last: true);
  }

  Future<void> tab(String label) async {
    final target = find.descendant(of: find.byType(NavigationBar), matching: find.text(label));
    await until('navigation bar with $label', () => target.hitTestable().evaluate().isNotEmpty, seconds: 10);
    await tester.tap(target);
    await settle();
  }

  Future<void> type(Object field, String text) async {
    final f = switch (field) {
      final String label => find.ancestor(of: find.text(label), matching: find.byType(TextField)),
      final Finder f => f,
      _ => throw ArgumentError(field),
    };
    // The keyboard of the device may still hand back what stood there before.
    for (var i = 0; i < 3; i++) {
      await see(f);
      final field = f.hitTestable().first;
      final input = tester.widget<TextField>(field).controller;
      // Otherwise the framework believes a field it filled before still has
      // the keyboard, and drops the text.
      tester.binding.focusedEditable = null;
      await tester.enterText(field, text);
      await settle(300);
      if (input == null || input.text == text) break;
      debugPrint('typed "$text", the field shows "${input.text}"');
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(500);
    // A slow phone may miss it if it opens its keyboard only now.
    for (var i = 0; i < 5 && tester.view.viewInsets.bottom != 0; i++) {
      await settle(1500);
      if (tester.view.viewInsets.bottom != 0) await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    }
    await until('keyboard closed', () => tester.view.viewInsets.bottom == 0, seconds: 10);
  }

  /// The back gesture.
  Future<void> back() async {
    await tester.binding.handlePopRoute();
    await settle();
  }

  /// Waits for the result of a task sheet and closes it.
  Future<void> done(String message, {int seconds = 60}) async {
    await until('task: $message', () => find.text(message).evaluate().isNotEmpty, seconds: seconds);
    if (shows(button(l.close))) await press(l.close);
    await settle(1200);
  }
}

/// One flow from a fresh start, in the demo unless [demo] is false.
void flow(String name, Boot boot, Future<void> Function(Robot r) body, {bool demo = true, int minutes = 6}) {
  testWidgets(name, (tester) async {
    final onError = FlutterError.onError;
    // At once, while the widgets concerned still exist.
    FlutterError.onError = (details) {
      debugPrint('$details\nView: ${tester.view.physicalSize} / ${tester.view.devicePixelRatio}');
      onError?.call(details);
    };
    // The binding listened for "in the background" before the test began, in
    // another error zone. An error of a request that is dropped on return
    // would never reach the code that waits for it. The app has one zone.
    final messenger = tester.binding.defaultBinaryMessenger;
    final lifecycle = SystemChannels.lifecycle.name;
    channelBuffers.setListener(
      lifecycle,
      (data, reply) async => messenger.handlePlatformMessage(lifecycle, data, reply),
    );
    await boot(tester);
    final r = Robot(tester);
    await r.until('app started', () => find.byType(Navigator).evaluate().isNotEmpty);
    await r.settle(1000);
    if (demo) {
      await r.press(r.l.tryDemo);
      await r.until('demo', () => find.byType(NavigationBar).evaluate().isNotEmpty);
      await r.settle(1500);
    }
    await body(r);
    await tester.pumpWidget(const SizedBox.shrink());
    await r.settle(500);
    FlutterError.onError = onError;
  }, timeout: Timeout(Duration(minutes: minutes)));
}
