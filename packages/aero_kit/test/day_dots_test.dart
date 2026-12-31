import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const _week = [false, true, true, false, true, false, false];

final Finder _dots = find.descendant(
  of: find.byType(AeroDayDots),
  matching: find.byWidgetPredicate((w) => w is CustomPaint && w.painter != null),
);

class _Toggles extends StatefulWidget {
  const _Toggles();

  @override
  State<_Toggles> createState() => _TogglesState();
}

class _TogglesState extends State<_Toggles> {
  final week = [..._week];

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 350,
        child: AeroDayDots(done: week, today: 4, onToggle: (i) => setState(() => week[i] = !week[i])),
      );
}

List<bool> _state(WidgetTester t) => t.widget<AeroDayDots>(find.byType(AeroDayDots)).done;

void main() {
  testWidgets('display-only reads as one sentence', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(harness(const SizedBox(width: 130, child: AeroDayDots(done: _week, today: 4))));
    expect(
      find.bySemanticsLabel('3 of 7 days done: Monday, Tuesday, Thursday; today is Thursday'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Monday'), findsNothing);
    expect(find.byType(AeroPressable), findsNothing);
    handle.dispose();
  });

  test('the sentence uses custom names and copes with none done', () {
    expect(const AeroDayDots(done: [false, false], labels: ['A', 'B']).describe(), '0 of 2 days done');
    expect(
      const AeroDayDots(done: [true, false], labels: ['L', 'M'], semanticLabels: ['lundi', 'mardi']).describe(),
      '1 of 2 days done: lundi',
    );
    expect(const AeroDayDots(done: [true], labels: ['Fri']).describe(), '1 of 1 day done: Fri');
  });

  testWidgets('semanticLabel replaces the sentence', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(harness(const SizedBox(width: 130, child: AeroDayDots(done: _week, semanticLabel: 'Good week'))));
    expect(find.bySemanticsLabel('Good week'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('fits a 130 wide card and spaces days evenly', (t) async {
    await t.pumpWidget(harness(const SizedBox(width: 130, child: AeroDayDots(done: _week))));
    expect(t.takeException(), isNull);
    expect(t.getRect(_dots.first).width, closeTo(16, 0.01));
    final xs = [for (var i = 0; i < 7; i++) t.getCenter(_dots.at(i)).dx];
    for (var i = 1; i < 7; i++) {
      expect(xs[i] - xs[i - 1], closeTo(130 / 7, 0.01));
    }
  });

  testWidgets('dots shrink instead of overflowing, for any count', (t) async {
    await t.pumpWidget(harness(SizedBox(
      width: 130,
      child: AeroDayDots(done: List.filled(14, true), labels: List.filled(14, 'W')),
    )));
    expect(t.takeException(), isNull);
    expect(t.getRect(_dots.first).width, closeTo(130 / 14 - 2, 0.01));
  });

  testWidgets("today's label is accent, the rest muted unless restyled", (t) async {
    final theme = AeroThemeData.logbook(platform: TargetPlatform.iOS);
    Color? colorOf(String label) => t.widget<Text>(find.text(label)).style!.color;
    await t.pumpWidget(harness(
      theme: theme,
      const SizedBox(width: 130, child: AeroDayDots(done: [true, false], labels: ['A', 'B'], today: 1)),
    ));
    expect(colorOf('B'), theme.colors.accent);
    expect(colorOf('A'), theme.colors.muted);
    await t.pumpWidget(harness(
      theme: theme,
      const SizedBox(
        width: 130,
        child: AeroDayDots(done: [true, false], labels: ['A', 'B'], className: 'text-foreground p-2'),
      ),
    ));
    expect(colorOf('A'), theme.colors.foreground);
    expect(t.getSize(find.byType(AeroDayDots)).width, 130);
  });

  testWidgets('right to left puts the first day on the right', (t) async {
    await t.pumpWidget(harness(const Directionality(
      textDirection: TextDirection.rtl,
      child: SizedBox(width: 130, child: AeroDayDots(done: _week)),
    )));
    expect(t.getCenter(_dots.first).dx, greaterThan(t.getCenter(_dots.last).dx));
  });

  testWidgets('interactive days toggle and announce their checked state', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(harness(const _Toggles()));
    expect(
      t.getSemantics(find.bySemanticsLabel('Monday')),
      matchesSemantics(
        label: 'Monday',
        hasCheckedState: true,
        isChecked: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    expect(find.bySemanticsLabel('Thursday, today'), findsOneWidget);
    await t.tap(find.byType(AeroPressable).first);
    await t.pumpAndSettle();
    expect(_state(t).first, isTrue);
    handle.dispose();
  });

  testWidgets('hit areas are minTouchTarget high and fill their share', (t) async {
    for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
      final theme = AeroThemeData.minimal(platform: platform);
      await t.pumpWidget(harness(const _Toggles(), theme: theme));
      await t.pumpAndSettle();
      final size = t.getSize(find.byType(AeroPressable).first);
      expect(size.height, greaterThanOrEqualTo(theme.minTouchTarget));
      expect(size.width, closeTo(50, 0.01));
    }
    // The very corner of a day's cell counts.
    await t.tapAt(t.getRect(find.byType(AeroPressable).at(3)).topLeft + const Offset(1, 1));
    expect(_state(t)[3], isTrue);
    await t.pumpAndSettle();
  });

  testWidgets('keyboard focus shows a ring and Space toggles', (t) async {
    await t.pumpWidget(harness(const _Toggles()));
    Finder ring() => find.descendant(
          of: find.byType(AeroDayDots),
          matching: find.byWidgetPredicate((w) =>
              w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).border != null),
        );
    expect(ring(), findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pumpAndSettle();
    expect(ring(), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.space);
    await t.pumpAndSettle();
    expect(_state(t).first, isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(_state(t)[1], isFalse);
  });

  testWidgets('completing a dot animates and can be reversed midway', (t) async {
    Widget at(bool done) => harness(SizedBox(width: 60, child: AeroDayDots(done: [done], labels: const ['M'])));
    await t.pumpWidget(at(false));
    await t.pumpWidget(at(true));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    expect(t.hasRunningAnimations, isTrue);
    await t.pumpWidget(at(false));
    await t.pump(const Duration(milliseconds: 16));
    expect(t.hasRunningAnimations, isTrue);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('reduced motion sets the dot at once', (t) async {
    Widget at(bool done) => harness(
          SizedBox(width: 60, child: AeroDayDots(done: [done], labels: const ['M'])),
          systemReduceMotion: true,
        );
    await t.pumpWidget(at(false));
    await t.pumpAndSettle();
    await t.pumpWidget(at(true));
    expect(t.hasRunningAnimations, isFalse);
    final theme = AeroThemeData.minimal(platform: TargetPlatform.iOS);
    // Fully covered: no resting dot, just the fill and the check.
    expect(_dots, paints..circle(radius: 8, color: theme.colors.success)..path(color: theme.colors.surface));
  });

  for (final (name, theme, scale) in [
    ('logbook light', AeroThemeData.logbook(), 1.0),
    ('logbook dark', AeroThemeData.logbook(brightness: Brightness.dark), 1.0),
    ('native at 1.5x text', AeroThemeData.native(platform: TargetPlatform.iOS), 1.5),
  ]) {
    testWidgets('a pair of cards renders in $name', (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(harness(
        theme: theme,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
            child: const SizedBox(
              width: 360,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    Expanded(child: AeroCard(child: AeroText('7 weeks'))),
                    Expanded(child: AeroCard(className: 'p-3.5', child: AeroDayDots(done: _week, today: 4))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(_dots, findsNWidgets(7));
    });
  }
}
