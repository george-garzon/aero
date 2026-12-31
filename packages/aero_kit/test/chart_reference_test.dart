import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

typedef Hour = (String, num usual, num? today);

const hours = <Hour>[
  ('6 AM', 0, 0),
  ('9 AM', 13, 9),
  ('12 PM', 19, 13),
  ('3 PM', 31, 20),
  ('6 PM', 40, null),
  ('9 PM', 58, null),
];

const goal = AeroChartReferenceLine(value: 75, label: 'Goal', color: AeroColor.success);

final theme = AeroThemeData.minimal(platform: TargetPlatform.iOS);
final green = theme.colors.success;

List<AeroChartSeries<Hour>> pace({bool endDot = true, bool endAtNull = false}) => [
      AeroChartSeries(label: 'Usual', value: (h) => h.$2, dashed: true, filled: false, strokeWidth: 1),
      AeroChartSeries(
        label: 'Today',
        value: (h) => h.$3,
        color: AeroColor.success,
        endDot: endDot,
        endAtNull: endAtNull,
      ),
    ];

const box = Key('box');

Widget area({
  List<Hour> data = hours,
  List<AeroChartSeries<Hour>>? series,
  List<AeroChartReferenceLine> lines = const [goal],
  AeroChartAxisSide side = AeroChartAxisSide.trailing,
}) =>
    SizedBox(
      key: box,
      width: 340,
      child: AeroAreaChart<Hour>(
        data: data,
        x: (h) => h.$1,
        series: series ?? pace(),
        referenceLines: lines,
        padding: EdgeInsets.zero,
        height: 200,
        yAxis: AeroChartYAxis(side: side),
        xAxis: const AeroChartXAxis(grid: true, tickInterval: 2, labelAlign: AeroChartLabelAlign.start),
      ),
    );

Widget line({List<Hour> data = hours, List<AeroChartSeries<Hour>>? series}) => SizedBox(
      key: box,
      width: 340,
      child: AeroLineChart<Hour>(
        data: data,
        x: (h) => h.$1,
        series: series ?? pace(),
        referenceLines: const [goal],
        padding: EdgeInsets.zero,
        height: 200,
        yAxis: const AeroChartYAxis(side: AeroChartAxisSide.trailing),
        xAxis: const AeroChartXAxis(grid: true),
      ),
    );

Widget bars({
  List<AeroChartReferenceLine> lines = const [
    AeroChartReferenceLine(value: 75, label: 'Goal', color: AeroColor.success, dashed: true),
  ],
  Axis direction = Axis.vertical,
}) =>
    SizedBox(
      key: box,
      width: 340,
      child: AeroBarChart<Hour>(
        data: hours,
        x: (h) => h.$1,
        referenceLines: lines,
        direction: direction,
        height: 200,
        yAxis: const AeroChartYAxis(side: AeroChartAxisSide.trailing),
        series: [
          AeroChartSeries(
            label: 'Read',
            value: (h) => h.$2,
            color: AeroColor.success,
            colorBy: (v) => v >= 40 ? null : AeroColor.success.withOpacity(0.25),
          ),
        ],
      ),
    );

/// The chart's own canvas.
Finder canvas(WidgetTester tester) => find.descendant(
      of: find.byKey(box),
      matching: find.byWidgetPredicate((w) => w is CustomPaint && '${w.painter.runtimeType}'.endsWith('ChartPainter')),
    );

String value(WidgetTester tester, String label) => tester.getSemantics(find.bySemanticsLabel(label)).value;

void main() {
  test('drawn count: all rows, or up to the last value', () {
    expect(aeroChartDrawnCount([1, null, 3, null], endAtNull: false), 4);
    expect(aeroChartDrawnCount([1, null, 3, null, double.nan], endAtNull: true), 3);
    expect(aeroChartDrawnCount([null, null], endAtNull: true), 0);
  });

  test('reference marks outside the axis are dropped and default to muted', () {
    final marks = AeroChartReferenceMark.resolve(
      const [AeroChartReferenceLine(value: 5), AeroChartReferenceLine(value: 50)],
      colors: theme.colors,
      min: 0,
      max: 10,
      position: (v) => v * 2,
    );
    expect(marks.single.at, 10);
    expect(marks.single.color, theme.colors.muted);
  });

  testWidgets('reference lines are read out and widen the value axis', (tester) async {
    final handle = tester.ensureSemantics();
    for (final (chart, label) in [(area(), 'Area chart'), (line(), 'Line chart'), (bars(), 'Bar chart')]) {
      await tester.pumpWidget(harness(chart));
      await tester.pumpAndSettle();
      expect(value(tester, label), endsWith('. Goal 75'));
      // Data tops out at 58; the goal at 75 is still inside the plot.
      expect(canvas(tester), paints..something((method, args) {
        if (method != #drawPath) return false;
        final b = (args[0] as Path).getBounds();
        return (args[1] as Paint).color.toARGB32() == green.toARGB32() && b.height == 0 && b.top >= 0 && b.top < 100 && b.width > 200;
      }));
    }
    await tester.pumpWidget(harness(area(lines: const [])));
    expect(value(tester, 'Area chart'), isNot(contains('Goal')));
    handle.dispose();
  });

  testWidgets('a series ends at its last value, with a dot there', (tester) async {
    for (final chart in [area(), line()]) {
      await tester.pumpWidget(harness(chart));
      await tester.pumpAndSettle();
      final plotWidth = tester.getSize(canvas(tester)).width -
          aeroChartMeasureText(
            '80',
            theme.typography.textStyle(size: AeroTextSize.xs, color: theme.colors.muted),
            TextScaler.noScaling,
          ).width -
          8;
      // Row 3 of 0–5.
      expect(
        canvas(tester),
        paints
          ..something((method, args) =>
              method == #drawCircle &&
              ((args[0] as Offset).dx - plotWidth * 3 / 5).abs() < 1 &&
              (args[2] as Paint).color.toARGB32() == green.toARGB32()),
      );
    }
  });

  testWidgets('without endDot a null still counts as zero; endAtNull ends without a dot', (tester) async {
    double greenRight(WidgetTester tester) {
      var right = 0.0;
      expect(canvas(tester), paints..everything((method, args) {
        if (method == #drawPath && (args[1] as Paint).color.toARGB32() == green.toARGB32()) {
          right = (args[0] as Path).getBounds().right;
        }
        return true;
      }));
      return right;
    }

    await tester.pumpWidget(harness(area(series: pace(endDot: false), lines: const [])));
    await tester.pumpAndSettle();
    final full = greenRight(tester);
    await tester.pumpWidget(harness(area(series: pace(endDot: false, endAtNull: true), lines: const [])));
    await tester.pumpAndSettle();
    expect(greenRight(tester), closeTo(full * 3 / 5, 1));
    expect(canvas(tester), isNot(paints..circle()));
  });

  testWidgets('filled: false leaves only the line', (tester) async {
    int fills(WidgetTester tester) {
      var n = 0;
      expect(canvas(tester), paints..everything((method, args) {
        if (method == #drawPath && (args[1] as Paint).style == PaintingStyle.fill) n++;
        return true;
      }));
      return n;
    }

    await tester.pumpWidget(harness(area()));
    await tester.pumpAndSettle();
    expect(fills(tester), 1);
  });

  testWidgets('past its end a series is left out of the tooltip and said to have no data', (tester) async {
    final handle = tester.ensureSemantics();
    for (final (chart, label) in [(area(), 'Area chart'), (line(), 'Line chart')]) {
      await tester.pumpWidget(harness(chart));
      await tester.pumpAndSettle();
      final node = Focus.of(tester.element(canvas(tester)));
      node.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(find.text('Today'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(find.text('Usual'), findsOneWidget);
      expect(find.text('Today'), findsNothing);
      expect(value(tester, label), '9 PM. Usual 58, Today no data');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
    }
    handle.dispose();
  });

  testWidgets('no tooltip where every series has ended', (tester) async {
    await tester.pumpWidget(harness(area(series: [pace()[1]])));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getTopLeft(find.byKey(box)) + const Offset(300, 100));
    await tester.pump();
    expect(find.byType(AeroChartTooltipCard), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the next hour grows on from the old end; all-null series are safe', (tester) async {
    const later = <Hour>[
      ('6 AM', 0, 0),
      ('9 AM', 13, 9),
      ('12 PM', 19, 13),
      ('3 PM', 31, 20),
      ('6 PM', 40, 33),
      ('9 PM', 58, null),
    ];
    Offset dot(WidgetTester tester) {
      Offset? at;
      expect(canvas(tester), paints..something((method, args) {
        if (method != #drawCircle) return false;
        at = args[0] as Offset;
        return true;
      }));
      return at!;
    }

    for (final build in [(List<Hour> d) => area(data: d), (List<Hour> d) => line(data: d)]) {
      await tester.pumpWidget(harness(build(hours)));
      await tester.pumpAndSettle();
      final before = dot(tester);
      await tester.pumpWidget(harness(build(later)));
      expect((dot(tester) - before).distance, lessThan(1));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pumpWidget(harness(build([for (final h in hours) (h.$1, h.$2, null)])));
      await tester.pumpAndSettle();
      await tester.pumpWidget(harness(build(hours)));
      await tester.pumpAndSettle();
      expect((dot(tester) - before).distance, lessThan(1));
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('reduced motion: the end dot is there at once', (tester) async {
    await tester.pumpWidget(harness(area(), systemReduceMotion: true));
    expect(canvas(tester), paints..circle(color: green));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('colorBy colors each bar and its tooltip swatch', (tester) async {
    await tester.pumpWidget(harness(bars()));
    await tester.pumpAndSettle();
    final pale = AeroColor.success.withOpacity(0.25).resolve(theme.colors);
    expect(
      canvas(tester),
      paints
        ..rrect(color: pale)
        ..rrect(color: pale)
        ..rrect(color: pale)
        ..rrect(color: pale)
        ..rrect(color: green)
        ..rrect(color: green),
    );
    await tester.tapAt(tester.getTopLeft(find.byKey(box)) + const Offset(30, 100));
    await tester.pump();
    expect(tester.widget<AeroChartSwatch>(find.byType(AeroChartSwatch)).color, pale);
  });

  final looks = {
    'logbook light': (AeroThemeData.logbook(platform: TargetPlatform.iOS), 1.0),
    'logbook dark': (AeroThemeData.logbook(platform: TargetPlatform.iOS, brightness: Brightness.dark), 1.0),
    'native at 1.5× text': (AeroThemeData.native(platform: TargetPlatform.iOS), 1.5),
  };
  for (final MapEntry(key: name, value: (look, scale)) in looks.entries) {
    testWidgets('lays out in $name, left to right and right to left', (tester) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(harness(
          theme: look,
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
              child: Directionality(
                textDirection: direction,
                child: SingleChildScrollView(
                  child: Column(children: [
                    area(),
                    KeyedSubtree(key: UniqueKey(), child: line()),
                    KeyedSubtree(key: UniqueKey(), child: bars()),
                    KeyedSubtree(key: UniqueKey(), child: bars(direction: Axis.horizontal)),
                  ]),
                ),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }
}
