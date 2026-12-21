import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/data/settings/app_settings.dart';
import 'package:gatget_node/l10n/generated/app_localizations.dart';
import 'package:gatget_node/ui/format.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../helpers/test_app.dart';

/// Plural categories a language distinguishes for whole numbers (CLDR).
const _categories = {
  'en': {'other'},
  'de': {'other'},
  'es': {'other'},
  'fr': {'other'},
  'id': {'other'},
  'pt': {'other'},
  'ru': {'one', 'few', 'many', 'other'},
  'zh': {'other'},
};

Map<String, String> _load(String lang) {
  final json = jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;
  if (json['@@locale'] != lang) throw StateError('app_$lang.arb is marked as ${json['@@locale']}');
  return {
    for (final MapEntry(:key, :value) in json.entries)
      if (!key.startsWith('@')) key: value as String,
  };
}

/// Placeholder names, and the branches of every plural.
({Set<String> names, List<Set<String>> plurals}) _parse(String message) {
  final names = <String>{};
  final plurals = <Set<String>>[];
  int close(String s, int open) {
    var depth = 0;
    for (var i = open; i < s.length; i++) {
      if (s[i] == '{') depth++;
      if (s[i] == '}' && --depth == 0) return i;
    }
    throw FormatException('unbalanced braces', s);
  }

  void walk(String s) {
    for (var i = s.indexOf('{'); i >= 0; i = s.indexOf('{', i)) {
      final end = close(s, i);
      final inner = s.substring(i + 1, end);
      final plural = RegExp(r'^\s*(\w+)\s*,\s*plural\s*,').firstMatch(inner);
      if (plural == null) {
        if (!RegExp(r'^\w+$').hasMatch(inner)) throw FormatException('bad placeholder', s);
        names.add(inner);
      } else {
        names.add(plural[1]!);
        final branches = <String>{};
        var rest = inner.substring(plural.end);
        while (rest.trim().isNotEmpty) {
          final open = rest.indexOf('{');
          final to = close(rest, open);
          branches.add(rest.substring(0, open).trim());
          walk(rest.substring(open + 1, to));
          rest = rest.substring(to + 1);
        }
        plurals.add(branches);
      }
      i = end + 1;
    }
  }

  walk(message);
  return (names: names, plurals: plurals);
}

void main() {
  final english = _load('en');

  test('every offered language has its file and the other way round', () {
    final files = {
      for (final f in Directory('lib/l10n').listSync().whereType<File>())
        if (RegExp(r'app_(\w+)\.arb$').firstMatch(f.path) case final m?) m[1]!,
    };
    expect(files, AppSettings.supportedLanguages.toSet());
    expect(AppLocalizations.supportedLocales.map((l) => l.languageCode).toSet(), files);
    expect(_categories.keys.toSet(), files);
    // First in the list is what unsupported system languages get.
    expect(AppLocalizations.supportedLocales.first, const Locale('en'));
  });

  for (final lang in AppSettings.supportedLanguages) {
    test('$lang is complete and its placeholders and plurals are right', () {
      final own = _load(lang);
      expect(english.keys.toSet().difference(own.keys.toSet()), isEmpty, reason: 'missing');
      expect(own.keys.toSet().difference(english.keys.toSet()), isEmpty, reason: 'unknown');
      final problems = <String>[];
      for (final MapEntry(:key, value: text) in own.entries) {
        if (text.trim().isEmpty) problems.add('$key: empty');
        final source = _parse(english[key]!);
        final ({Set<String> names, List<Set<String>> plurals}) parsed;
        try {
          parsed = _parse(text);
        } on FormatException catch (e) {
          problems.add('$key: ${e.message}');
          continue;
        }
        if (parsed.names.length != source.names.length || !parsed.names.containsAll(source.names)) {
          problems.add('$key: placeholders ${parsed.names}, expected ${source.names}');
        }
        // A language may need a plural where English does not.
        if (parsed.plurals.length < source.plurals.length) problems.add('$key: plural lost');
        for (final branches in parsed.plurals) {
          if (!branches.containsAll(_categories[lang]!)) problems.add('$key: plural has only $branches');
        }
      }
      expect(problems, isEmpty);
    });
  }

  test('only names and technical terms may equal the English text', () {
    for (final lang in AppSettings.supportedLanguages.where((l) => l != 'en')) {
      final own = _load(lang);
      final same = [
        for (final MapEntry(:key, value: text) in own.entries)
          // Sentences are never the same in two languages.
          if (text == english[key] && RegExp(r'(^| )[A-Za-z]+').allMatches(text).length > 3) key,
      ];
      expect(same, isEmpty, reason: '$lang: not translated');
    }
  });

  test('Russian numbers use the right form', () {
    final l = lookupAppLocalizations(const Locale('ru'));
    final forms = {
      for (final n in [1, 2, 5, 11, 21, 22, 25]) n: l.updatesCount(n),
    };
    for (final MapEntry(key: n, value: text) in forms.entries) {
      expect(text, contains('$n'));
    }
    String word(int n) => forms[n]!.replaceAll(RegExp(r'\d'), '').trim();
    expect(word(21), word(1));
    expect(word(22), word(2));
    expect(word(11), word(5));
    expect({word(1), word(2), word(5)}, hasLength(3));
  });

  test('dates and numbers follow the language', () async {
    await initializeDateFormatting();
    final day = DateTime(2026, 12, 21, 9, 5);
    for (final lang in AppSettings.supportedLanguages) {
      final f = Fmt(lang);
      expect(f.date(day), contains('21'));
      expect(f.time(day), matches(RegExp(r'^0?9[:.]05$')));
      expect(f.month(day), contains('2026'));
      expect(f.bytes(1536 * 1024 * 1024), endsWith('GiB'));
    }
  });

  group('language of the app', () {
    Future<AppLocalizations> start(WidgetTester tester, List<Locale> system, {String? chosen}) async {
      tester.platformDispatcher.localesTestValue = system;
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      final app = await pumpApp(tester, prefs: {if (chosen != null) 'settings': '{"lang":"$chosen"}'});
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      addTearDown(() => app.read(settingsProvider));
      final l = AppLocalizations.of(tester.element(find.byType(Navigator).first));
      await unmountApp(tester);
      return l;
    }

    testWidgets('follows the system, also with a region or script', (tester) async {
      for (final (locale, expected) in [
        (const Locale('ru'), 'ru'),
        (const Locale('pt', 'BR'), 'pt'),
        (const Locale('fr', 'CA'), 'fr'),
        (const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans', countryCode: 'CN'), 'zh'),
      ]) {
        expect((await start(tester, [locale])).localeName, expected);
      }
    });

    testWidgets('uses English for other languages, or the next one the user speaks', (tester) async {
      expect((await start(tester, const [Locale('ja')])).localeName, 'en');
      expect((await start(tester, const [Locale('it', 'IT'), Locale('es', 'ES')])).localeName, 'es');
    });

    testWidgets('a chosen language wins; an unknown one is ignored', (tester) async {
      expect((await start(tester, const [Locale('de')], chosen: 'id')).localeName, 'id');
      expect((await start(tester, const [Locale('de')], chosen: 'xx')).localeName, 'de');
    });
  });
}
