import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/features/provisioning/form_widgets.dart';
import 'package:gatget_node/l10n/generated/app_localizations.dart';
import 'package:gatget_node/ui/theme.dart';
import 'package:gatget_node/ui/widgets/choice_segments.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(Widget child, {double width = 400, double scale = 1.0}) => MaterialApp(
  theme: AppTheme.light(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: MediaQuery(
    data: MediaQueryData(size: Size(width, 800), textScaler: TextScaler.linear(scale)),
    child: Scaffold(
      body: Center(
        child: SizedBox(width: width, child: child),
      ),
    ),
  ),
);

const _ipv6 = [Choice('auto', 'SLAAC'), Choice('dhcp', 'DHCP'), Choice('static', 'Statisch'), Choice('off', 'Aus')];

void main() {
  group('ChoiceSegments', () {
    testWidgets('is a segmented button when all labels fit', (tester) async {
      String? picked;
      // The test font is much wider than Roboto, hence the generous width.
      await tester.pumpWidget(
        _host(ChoiceSegments<String>(choices: _ipv6, selected: 'auto', onChanged: (v) => picked = v), width: 700),
      );
      expect(find.byType(SegmentedButton<String>), findsOneWidget);
      expect(tester.widget<SegmentedButton<String>>(find.byType(SegmentedButton<String>)).showSelectedIcon, isTrue);
      expect(find.byType(ChoiceChip), findsNothing);
      await tester.tap(find.text('DHCP'));
      expect(picked, 'dhcp');
    });

    testWidgets('drops the check mark before giving up the segmented look', (tester) async {
      await tester.pumpWidget(
        _host(ChoiceSegments<String>(choices: _ipv6, selected: 'auto', onChanged: (_) {}), width: 560),
      );
      final button = tester.widget<SegmentedButton<String>>(find.byType(SegmentedButton<String>));
      expect(button.showSelectedIcon, isFalse);
    });

    testWidgets('falls back to chips instead of breaking "SLAAC" on a narrow phone', (tester) async {
      String? picked;
      // 320 dp phone minus page and section padding, large system font.
      await tester.pumpWidget(
        _host(
          ChoiceSegments<String>(choices: _ipv6, selected: 'auto', onChanged: (v) => picked = v),
          width: 256,
          scale: 1.3,
        ),
      );
      expect(find.byType(SegmentedButton<String>), findsNothing);
      expect(find.byType(ChoiceChip), findsNWidgets(4));
      // Every label stays on one line: same height as a one-word label.
      final slaac = tester.getSize(find.text('SLAAC')).height;
      final off = tester.getSize(find.text('Aus')).height;
      expect(slaac, off);
      await tester.tap(find.text('Statisch'));
      expect(picked, 'static');
      expect(tester.takeException(), isNull);
    });

    testWidgets('disabled choices cannot be picked', (tester) async {
      bool? picked;
      await tester.pumpWidget(
        _host(
          ChoiceSegments<bool>(
            choices: const [Choice(true, 'Full clone'), Choice(false, 'Linked clone', enabled: false)],
            selected: true,
            onChanged: (v) => picked = v,
          ),
          width: 200,
          scale: 1.5,
        ),
      );
      await tester.tap(find.text('Linked clone'));
      expect(picked, isNull);
    });
  });

  testWidgets('NumberField opens a plain digit keypad and only accepts digits', (tester) async {
    final controller = TextEditingController(text: '2');
    addTearDown(controller.dispose);
    await tester.pumpWidget(_host(NumberField(controller: controller, label: 'Cores', min: 1, max: 512)));
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.keyboardType, TextInputType.number);
    expect(field.keyboardType, const TextInputType.numberWithOptions());
    await tester.enterText(find.byType(TextField), '4,5-x');
    expect(controller.text, '45');
    await tester.tap(find.byTooltip('Increase'));
    expect(controller.text, '46');
  });
}
