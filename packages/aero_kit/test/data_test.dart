import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const _fares = [1204, 1180, 1232, 1260, 1310, 1290, 1402, 1388, 1450, 1501, 1544, 1580];

const _flight = [
  AeroTimelineEntry(title: 'Checked in', time: '06:10', state: AeroTimelineState.done),
  AeroTimelineEntry(title: 'Boarding', subtitle: 'Gate B12', time: '07:40', state: AeroTimelineState.current),
  AeroTimelineEntry(title: 'Departure', time: '08:15'),
];

void main() {
  group('AeroAvatar', () {
    test('initials take the first and last word', () {
      expect(AeroAvatar.initials('Ana Ribeiro'), 'AR');
      expect(AeroAvatar.initials('  ana  maria ribeiro '), 'AR');
      expect(AeroAvatar.initials('Kyoto'), 'K');
      expect(AeroAvatar.initials(''), '?');
    });

    test('fallback color is a stable chart role', () {
      const charts = [AeroColor.chart1, AeroColor.chart2, AeroColor.chart3, AeroColor.chart4, AeroColor.chart5];
      expect(AeroAvatar.colorFor('Ana Ribeiro'), AeroAvatar.colorFor('ana ribeiro '));
      final seen = {
        for (final n in ['Ana', 'Ben', 'Chloé', 'Dmitri', 'Eun-ji', 'Femi', 'Goro', 'Hana']) AeroAvatar.colorFor(n),
      };
      expect(charts.toSet().containsAll(seen), isTrue);
      expect(seen.length, greaterThan(1));
    });

    testWidgets('shows initials and reads name and status', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        harness(const AeroAvatar(name: 'Ana Ribeiro', status: AeroAvatarStatus.online, ring: true)),
      );
      expect(find.text('AR'), findsOneWidget);
      expect(find.bySemanticsLabel('Ana Ribeiro, online'), findsOneWidget);
      expect(tester.getSize(find.byType(AeroAvatar)).width, greaterThanOrEqualTo(40));
      handle.dispose();
    });

    testWidgets('image fades in, or appears at once under reduced motion', (tester) async {
      final image = MemoryImage(Uint8List.fromList(List.filled(16, 0)));
      await tester.pumpWidget(harness(AeroAvatar(name: 'Ana', image: image)));
      var fade = tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity));
      expect(fade.duration, greaterThan(Duration.zero));
      expect(fade.opacity, 0);
      // The initials stay underneath until the image arrives.
      expect(find.text('A'), findsOneWidget);

      await tester.pumpWidget(
        // A fresh provider: the first one is already resolved (or failed) in
        // the image cache, which would skip the frame builder's fade.
        harness(
          AeroAvatar(key: UniqueKey(), name: 'Ana', image: MemoryImage(Uint8List.fromList(List.filled(16, 1)))),
          systemReduceMotion: true,
        ),
      );
      fade = tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity));
      expect(fade.duration, Duration.zero);
    });

    testWidgets('group collapses the rest into +N', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        harness(
          AeroAvatarGroup(
            max: 3,
            children: [
              for (final n in ['Ana', 'Ben', 'Cy', 'Di', 'Ed', 'Flo']) AeroAvatar(name: n),
            ],
          ),
        ),
      );
      expect(find.byType(AeroAvatar), findsNWidgets(3));
      expect(find.text('+3'), findsOneWidget);
      expect(find.bySemanticsLabel('+3 more'), findsOneWidget);
      // Overlapped: narrower than four avatars side by side.
      expect(tester.getSize(find.byType(AeroAvatarGroup)).width, lessThan(4 * 44));
      expect(tester.takeException(), isNull);
      handle.dispose();
    });
  });

  group('AeroSparkline', () {
    test('describes the trend', () {
      expect(AeroSparkline.describe(_fares), 'Trend, 12 points, from 1,204 to 1,580, up 31%');
      expect(AeroSparkline.describe([10, 9.5], label: 'Pace'), 'Pace, 2 points, from 10 to 9.5, down 5%');
      expect(AeroSparkline.describe([3, 3]), 'Trend, 2 points, from 3 to 3, flat');
      expect(AeroSparkline.describe([]), 'Trend, no data');
      expect(AeroSparkline.describe([0, 4]), 'Trend, 2 points, from 0 to 4, up');
    });

    testWidgets('reveals once with motion and reads a summary', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        harness(
          const SizedBox(
            width: 200,
            child: AeroSparkline(values: _fares, type: AeroSparklineType.area, showLast: true, semanticLabel: 'Fares'),
          ),
        ),
      );
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Fares, 12 points, from 1,204 to 1,580, up 31%'), findsOneWidget);
      expect(tester.getSize(find.byType(AeroSparkline)), const Size(200, 32));
      handle.dispose();
    });

    testWidgets('no motion under reduced motion', (tester) async {
      await tester.pumpWidget(
        // In a Row the width is unbounded, so the sparkline takes 96.
        harness(
          const Row(mainAxisSize: MainAxisSize.min, children: [AeroSparkline(values: _fares, type: AeroSparklineType.bar)]),
          systemReduceMotion: true,
        ),
      );
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.getSize(find.byType(AeroSparkline)).width, 96);
    });

    testWidgets('handles empty, single and flat values', (tester) async {
      for (final values in const [
        <num>[],
        [5],
        [2, 2, 2],
      ]) {
        for (final type in AeroSparklineType.values) {
          await tester.pumpWidget(harness(AeroSparkline(key: UniqueKey(), values: values, type: type, showLast: true)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    });
  });

  group('AeroStat', () {
    test('derives the trend and the sentence', () {
      const up = AeroStat(label: 'Steps', value: 8432, delta: 12, deltaLabel: 'vs last week');
      expect(up.effectiveTrend, AeroStatTrend.up);
      expect(up.describe(), 'Steps, 8,432, up 12% vs last week');
      const down = AeroStat(label: 'Fare', value: 612, delta: -4.5, format: _eur);
      expect(down.effectiveTrend, AeroStatTrend.down);
      expect(down.describe(), 'Fare, €612, down 4.5%');
      expect(const AeroStat(label: 'X', value: 1, delta: 0).describe(), 'X, 1, no change');
      expect(const AeroStat(label: 'X', value: 1).effectiveTrend, AeroStatTrend.flat);
      expect(
        const AeroStat(label: 'X', value: 1, delta: 5, trend: AeroStatTrend.flat).effectiveTrend,
        AeroStatTrend.flat,
      );
    });

    testWidgets('counts up from zero, with one merged label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        harness(
          const SizedBox(
            width: 180,
            child: AeroStat(label: 'Steps', value: 8432, delta: 12, spark: [1, 3, 2, 5]),
          ),
        ),
      );
      expect(find.text('0'), findsOneWidget);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('8,432'), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('8,432'), findsOneWidget);
      expect(find.bySemanticsLabel('Steps, 8,432, up 12%'), findsOneWidget);
      expect(find.bySemanticsLabel('Steps'), findsNothing);
      handle.dispose();
    });

    testWidgets('shows the final value at once under reduced motion', (tester) async {
      await tester.pumpWidget(
        harness(const SizedBox(width: 180, child: AeroStat(label: 'Steps', value: 8432)), systemReduceMotion: true),
      );
      expect(find.text('8,432'), findsOneWidget);
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('delta badge uses success for good news, destructive for bad', (tester) async {
      final theme = AeroThemeData.minimal(platform: TargetPlatform.iOS);
      Color badgeColor() => tester.widget<Text>(find.text('4%')).style!.color!;
      await tester.pumpWidget(
        harness(
          const SizedBox(width: 200, child: AeroStat(label: 'Fare', value: 600, delta: -4)),
          theme: theme,
        ),
      );
      expect(badgeColor(), theme.colors.destructive);
      await tester.pumpWidget(
        harness(
          const SizedBox(width: 200, child: AeroStat(label: 'Fare', value: 600, delta: -4, higherIsBetter: false)),
          theme: theme,
        ),
      );
      expect(badgeColor(), theme.colors.success);
    });

    testWidgets('pressable: tap, keyboard and hit area', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        harness(
          SizedBox(
            width: 300,
            child: AeroStat(
              label: 'Pace',
              value: 5,
              variant: AeroStatVariant.compact,
              countUp: false,
              onPressed: () => taps++,
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(AeroPressable)).height, greaterThanOrEqualTo(44));
      await tester.tap(find.byType(AeroStat));
      expect(taps, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 200));
      expect(taps, 2);
    });

    testWidgets('every variant renders; glass uses AeroGlass', (tester) async {
      for (final v in AeroStatVariant.values) {
        await tester.pumpWidget(
          harness(
            SizedBox(
              width: 200,
              child: AeroStat(
                key: UniqueKey(),
                label: 'Distance',
                value: 12.4,
                fractionDigits: 1,
                delta: 3,
                icon: const SizedBox(),
                spark: const [1, 2, 3],
                variant: v,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('12.4'), findsOneWidget);
        expect(find.byType(AeroGlass), v == AeroStatVariant.glass ? findsWidgets : findsNothing);
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('AeroTimeline', () {
    test('progress reaches the current entry, else the last done one', () {
      expect(AeroTimeline.progressIndex(_flight), 1);
      expect(
        AeroTimeline.progressIndex(const [
          AeroTimelineEntry(title: 'a', state: AeroTimelineState.done),
          AeroTimelineEntry(title: 'b', state: AeroTimelineState.done),
          AeroTimelineEntry(title: 'c'),
        ]),
        1,
      );
      expect(AeroTimeline.progressIndex(const [AeroTimelineEntry(title: 'a')]), 0);
    });

    testWidgets('reads as a list of described steps', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        harness(
          const SizedBox(
            width: 320,
            child: AeroTimeline(entries: _flight, semanticLabel: 'Flight status'),
          ),
        ),
      );
      await tester.pump();
      expect(find.bySemanticsLabel('Step 2 of 3, Boarding, Gate B12, 07:40, current'), findsOneWidget);
      expect(find.bySemanticsLabel('Step 1 of 3, Checked in, 06:10, done'), findsOneWidget);
      expect(find.bySemanticsLabel('Step 3 of 3, Departure, 08:15, upcoming'), findsOneWidget);
      expect(find.text('Gate B12'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('current dot pulses; the connector retargets mid-flight', (tester) async {
      await tester.pumpWidget(harness(const SizedBox(width: 320, child: AeroTimeline(entries: _flight))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpWidget(
        harness(
          const SizedBox(
            width: 320,
            child: AeroTimeline(
              entries: [
                AeroTimelineEntry(title: 'Checked in', state: AeroTimelineState.done),
                AeroTimelineEntry(title: 'Boarding', state: AeroTimelineState.done),
                AeroTimelineEntry(title: 'Departure', state: AeroTimelineState.current),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('no pulse and no growth under reduced motion', (tester) async {
      await tester.pumpWidget(
        harness(const SizedBox(width: 320, child: AeroTimeline(entries: _flight)), systemReduceMotion: true),
      );
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('icons and large text fit', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        harness(
          SizedBox(
            width: 320,
            child: AeroTimeline(
              entries: [
                for (final s in AeroTimelineState.values)
                  AeroTimelineEntry(
                    title: 'Leg ${s.name}',
                    subtitle: 'Lisbon → Doha',
                    time: '23:55',
                    icon: const SizedBox(),
                    state: s,
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  });
}

String _eur(num v) => '€${AeroAnimatedNumber.groupDigits(v)}';
