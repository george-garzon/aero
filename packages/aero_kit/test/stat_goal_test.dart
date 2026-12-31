import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const _steps = AeroStat(
  label: 'Today',
  value: 6240,
  unit: 'steps',
  goal: 9000,
  goalDetail: '3,773 behind usual',
  numberSize: AeroStatNumberSize.lg,
  icon: SizedBox(),
  iconColor: AeroColor.success,
  className: 'p-5',
);

const _items = [
  AeroStatRowItem(value: '8', label: 'days on track'),
  AeroStatRowItem(value: '0', label: 'in a row'),
  AeroStatRowItem(value: '−3.1 kg', label: 'weight', color: AeroColor.success),
];

Widget _screen() => const SizedBox(
  width: 360,
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _steps,
      SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: AeroStat(
              label: 'Streak',
              value: 7,
              unit: 'weeks',
              numberSize: AeroStatNumberSize.xl,
              icon: SizedBox(),
              iconColor: AeroColor.destructive,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: AeroStat(label: 'Books', value: 12, unit: 'books', numberSize: AeroStatNumberSize.xl, icon: SizedBox()),
          ),
        ],
      ),
      SizedBox(height: 12),
      AeroCard(child: AeroStatRow(items: _items)),
      AeroStatRow(items: _items, divided: true, className: 'py-3'),
      AeroStat(label: 'Water', value: 5, unit: 'glasses', goal: 8, variant: AeroStatVariant.compact),
    ],
  ),
);

double _barValue(WidgetTester t) => t.widget<AeroProgress>(find.byType(AeroProgress)).value!;

void main() {
  group('AeroStat goal', () {
    test('sentence includes the unit and goal progress', () {
      expect(_steps.describe(), 'Today, 6,240 of 9,000 steps, 2,760 to go, 3,773 behind usual');
      expect(const AeroStat(label: 'Streak', value: 7, unit: 'weeks').describe(), 'Streak, 7 weeks');
      expect(
        const AeroStat(label: 'Pages', value: 30, delta: 5, goal: 30).describe(),
        'Pages, 30 of 30, up 5%, Goal reached',
      );
      expect(const AeroStat(label: 'X', value: 1, goal: 3, goalLabel: 'Two left').effectiveGoalLabel, 'Two left');
      expect(const AeroStat(label: 'X', value: 1).effectiveGoalLabel, isNull);
      final km = AeroStat(label: 'Run', value: 3.5, goal: 5, format: (v) => '${v.toStringAsFixed(1)} km');
      expect(km.effectiveGoalLabel, '1.5 km to go');
    });

    testWidgets('unset parameters add nothing', (tester) async {
      await tester.pumpWidget(
        harness(const SizedBox(width: 200, child: AeroStat(label: 'A', value: 5, goalDetail: 'hidden'))),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AeroProgress), findsNothing);
      expect(find.text('hidden'), findsNothing);
      expect(tester.widget<Text>(find.text('5')).style!.fontSize, 24);
    });

    testWidgets('bar counts up with the number; one merged label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const SizedBox(width: 360, child: _steps)));
      expect(_barValue(tester), 0);
      await tester.pumpAndSettle();
      expect(_barValue(tester), closeTo(6240 / 9000, 1e-9));
      expect(tester.widget<AeroProgress>(find.byType(AeroProgress)).color, AeroColor.success);
      expect(find.text('2,760 to go'), findsOneWidget);
      expect(find.bySemanticsLabel(_steps.describe()), findsOneWidget);
      expect(find.bySemanticsLabel('2,760 to go'), findsNothing);
      handle.dispose();
    });

    testWidgets('reduced motion shows the final state at once', (tester) async {
      await tester.pumpWidget(harness(const SizedBox(width: 360, child: _steps), systemReduceMotion: true));
      expect(find.text('6,240'), findsOneWidget);
      expect(_barValue(tester), closeTo(6240 / 9000, 1e-9));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('past, zero and negative values keep the bar in range', (tester) async {
      for (final (value, goal, bar) in [(12, 10, 1.0), (-3, 10, 0.0), (0, 0, 1.0)]) {
        await tester.pumpWidget(
          harness(
            SizedBox(width: 200, child: AeroStat(key: UniqueKey(), label: 'A', value: value, goal: goal, countUp: false)),
          ),
        );
        await tester.pumpAndSettle();
        expect(_barValue(tester), bar);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('unit sits on the number baseline, on the reading side', (tester) async {
      double baseline(String s) {
        final box = tester.renderObject<RenderBox>(
          find.descendant(of: find.text(s), matching: find.byType(RichText)),
        );
        return box.localToGlobal(Offset(0, box.getDryBaseline(box.constraints, TextBaseline.alphabetic)!)).dy;
      }

      for (final dir in TextDirection.values) {
        await tester.pumpWidget(
          harness(Directionality(textDirection: dir, child: const SizedBox(width: 360, child: _steps))),
        );
        await tester.pumpAndSettle();
        expect(baseline('steps'), closeTo(baseline('6,240'), 0.5));
        final unit = tester.getCenter(find.text('steps')).dx;
        final number = tester.getCenter(find.text('6,240')).dx;
        expect(unit > number, dir == TextDirection.ltr);
        final left = tester.getCenter(find.text('2,760 to go')).dx;
        final right = tester.getCenter(find.text('3,773 behind usual')).dx;
        expect(right > left, dir == TextDirection.ltr);
      }
    });

    testWidgets('a compact goal stat stays pressable by tap and keyboard', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        harness(
          SizedBox(
            width: 300,
            child: AeroStat(
              label: 'Water',
              value: 5,
              goal: 8,
              variant: AeroStatVariant.compact,
              onPressed: () => taps++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(AeroPressable)).height, greaterThanOrEqualTo(44));
      await tester.tap(find.byType(AeroStat));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(taps, 2);
    });
  });

  testWidgets('large tiles stay level when one number scales down', (tester) async {
    Widget tile(num v) => Expanded(
      child: AeroStat(label: 'A', value: v, unit: 'days', numberSize: AeroStatNumberSize.xl, countUp: false),
    );
    await tester.pumpWidget(harness(SizedBox(width: 440, child: Row(children: [tile(7), tile(123456)]))));
    final stats = find.byType(AeroStat);
    expect(tester.getSize(stats.first).height, tester.getSize(stats.last).height);
    // The one that fits is drawn at full size: the unit adds no height.
    expect(tester.getRect(find.text('7')).height, closeTo(56 * 1.4, 0.5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('AeroStatRow spreads columns evenly and reads one phrase each', (tester) async {
    final handle = tester.ensureSemantics();
    final theme = AeroThemeData.logbook(platform: TargetPlatform.iOS);
    for (final divided in [false, true]) {
      await tester.pumpWidget(
        harness(SizedBox(width: 300, child: AeroStatRow(items: _items, divided: divided)), theme: theme),
      );
      final xs = [for (final i in _items) tester.getCenter(find.text(i.value)).dx];
      expect(xs[1] - xs[0], closeTo(100, 1));
      expect(xs[2] - xs[1], closeTo(100, 1));
      expect(find.bySemanticsLabel('8 days on track'), findsOneWidget);
      expect(find.bySemanticsLabel('days on track'), findsNothing);
      expect(tester.widget<Text>(find.text('−3.1 kg')).style!.color, theme.colors.success);
    }
    handle.dispose();
  });

  testWidgets('renders across presets and at 1.5x text', (tester) async {
    tester.view.physicalSize = const Size(390, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const ios = TargetPlatform.iOS;
    for (final (theme, scale) in [
      (AeroThemeData.logbook(platform: ios), 1.0),
      (AeroThemeData.logbook(platform: ios, brightness: Brightness.dark), 1.0),
      (AeroThemeData.native(platform: ios), 1.5),
    ]) {
      await tester.pumpWidget(
        harness(
          MediaQuery(
            data: MediaQueryData(size: const Size(390, 1100), textScaler: TextScaler.linear(scale)),
            child: _screen(),
          ),
          theme: theme,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
