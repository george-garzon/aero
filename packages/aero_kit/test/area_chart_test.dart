import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

class Visits {
  const Visits(this.month, this.desktop, this.mobile);
  final String month;
  final num desktop;
  final num mobile;
}

const sixMonths = [
  Visits('January', 186, 80),
  Visits('February', 305, 200),
  Visits('March', 237, 120),
  Visits('April', 73, 190),
  Visits('May', 209, 130),
  Visits('June', 214, 140),
];

Widget chart({
  List<Visits> data = sixMonths,
  AeroChartStack stack = AeroChartStack.stacked,
  AeroChartTooltip? tooltip = const AeroChartTooltip(),
  AeroChartLegend? legend,
  FocusNode? focusNode,
}) {
  return SizedBox(
    width: 320,
    child: AeroAreaChart<Visits>(
      data: data,
      x: (v) => v.month,
      stack: stack,
      tooltip: tooltip,
      legend: legend,
      focusNode: focusNode,
      semanticLabel: 'Visitors',
      series: [
        AeroChartSeries(label: 'Mobile', value: (v) => v.mobile),
        AeroChartSeries(label: 'Desktop', value: (v) => v.desktop),
      ],
    ),
  );
}

/// A host whose data can be swapped, to exercise morphing.
class Host extends StatefulWidget {
  const Host({super.key});

  @override
  State<Host> createState() => HostState();
}

class HostState extends State<Host> {
  List<Visits> data = sixMonths;

  void swap(List<Visits> next) => setState(() => data = next);

  @override
  Widget build(BuildContext context) => chart(data: data);
}

Offset pointOf(WidgetTester tester, int index, {int count = 6}) {
  // Default padding: 12 on both sides, no vertical axis.
  final box = tester.getRect(find.byType(AeroAreaChart<Visits>));
  final plotLeft = box.left + 12;
  final plotWidth = box.width - 24;
  return Offset(plotLeft + plotWidth * index / (count - 1), box.center.dy);
}

void main() {
  group('AeroAreaChart', () {
    testWidgets('takes 16:9 of its width and settles after the reveal', (tester) async {
      await tester.pumpWidget(harness(chart()));
      expect(tester.getSize(find.byType(AeroAreaChart<Visits>)), const Size(320, 180));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('tap shows the tooltip for the nearest point', (tester) async {
      await tester.pumpWidget(harness(chart()));
      await tester.pumpAndSettle();
      expect(find.text('February'), findsNothing);
      await tester.tapAt(pointOf(tester, 1));
      await tester.pump();
      expect(find.text('February'), findsOneWidget);
      expect(find.text('Mobile'), findsOneWidget);
      expect(find.text('200'), findsOneWidget);
      expect(find.text('305'), findsOneWidget);
    });

    testWidgets('dragging scrubs across points', (tester) async {
      await tester.pumpWidget(harness(chart()));
      await tester.pumpAndSettle();
      final gesture = await tester.startGesture(pointOf(tester, 0));
      await gesture.moveBy(const Offset(20, 0));
      await tester.pump();
      expect(find.text('January'), findsOneWidget);
      await gesture.moveTo(pointOf(tester, 5));
      await tester.pump();
      expect(find.text('June'), findsOneWidget);
      expect(find.text('January'), findsNothing);
      await gesture.up();
    });

    testWidgets('keyboard: arrows, Home and End move between points, Escape hides', (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(harness(chart(focusNode: focus)));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(focus.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(find.text('January'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(find.text('February'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(find.text('June'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(find.text('January'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.text('January'), findsNothing);
    });

    testWidgets('shows a focus ring when focused from the keyboard', (tester) async {
      await tester.pumpWidget(harness(chart()));
      await tester.pumpAndSettle();
      bool ringed() => tester
          .widgetList<DecoratedBox>(find.descendant(of: find.byType(AeroAreaChart<Visits>), matching: find.byType(DecoratedBox)))
          .any((d) => d.position == DecorationPosition.foreground && (d.decoration as BoxDecoration).border != null);
      expect(ringed(), isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(ringed(), isTrue);
    });

    testWidgets('semantics: a summary, the active point, and adjust actions', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(chart()));
      await tester.pumpAndSettle();
      final node = tester.getSemantics(find.bySemanticsLabel('Visitors'));
      var data = node.getSemanticsData();
      expect(data.value, '6 points, January to June. Mobile, Desktop');
      expect(data.hasAction(SemanticsAction.increase), isTrue);
      expect(data.hasAction(SemanticsAction.decrease), isTrue);

      tester.semantics.increase(find.semantics.byLabel('Visitors'));
      await tester.pump();
      data = tester.getSemantics(find.bySemanticsLabel('Visitors')).getSemanticsData();
      expect(data.value, 'January. Mobile 80, Desktop 186');
      expect(data.increasedValue, 'February. Mobile 200, Desktop 305');
      handle.dispose();
    });

    testWidgets('the hit area is the whole chart, well above the touch target', (tester) async {
      await tester.pumpWidget(harness(chart()));
      final size = tester.getSize(find.byType(AeroAreaChart<Visits>));
      final theme = AeroThemeData.minimal(platform: TargetPlatform.iOS);
      expect(size.height, greaterThanOrEqualTo(theme.minTouchTarget));
    });

    testWidgets('reduced motion: no reveal or morph animation', (tester) async {
      await tester.pumpWidget(harness(const Host(), systemReduceMotion: true));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      tester.state<HostState>(find.byType(Host)).swap(sixMonths.sublist(3));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('new data morphs, and a change mid-flight is picked up without error', (tester) async {
      await tester.pumpWidget(harness(const Host()));
      await tester.pumpAndSettle();
      final host = tester.state<HostState>(find.byType(Host));
      host.swap(sixMonths.sublist(2));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.hasRunningAnimations, isTrue);
      host.swap(sixMonths.reversed.toList());
      await tester.pump(const Duration(milliseconds: 30));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('the same values again do not restart the animation', (tester) async {
      await tester.pumpWidget(harness(const Host()));
      await tester.pumpAndSettle();
      tester.state<HostState>(find.byType(Host)).swap([...sixMonths]);
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('values get thousands separators; expanded stacks show raw values', (tester) async {
      await tester.pumpWidget(harness(chart(
        stack: AeroChartStack.expand,
        data: const [Visits('Q1', 12840, 3200.5), Visits('Q2', 9100, 4100)],
      )));
      await tester.pumpAndSettle();
      await tester.tapAt(pointOf(tester, 0, count: 2));
      await tester.pump();
      expect(find.text('12,840'), findsOneWidget);
      expect(find.text('3,200.5'), findsOneWidget);
    });

    testWidgets('hideLabel drops the title; the legend lists every series', (tester) async {
      await tester.pumpWidget(harness(chart(
        tooltip: const AeroChartTooltip(hideLabel: true),
        legend: const AeroChartLegend(),
      )));
      await tester.pumpAndSettle();
      expect(find.text('Mobile'), findsOneWidget);
      expect(find.text('Desktop'), findsOneWidget);
      await tester.tapAt(pointOf(tester, 2));
      await tester.pump();
      expect(find.text('March'), findsNothing);
      expect(find.text('Mobile'), findsNWidgets(2));
    });

    testWidgets('handles empty and single-row data', (tester) async {
      await tester.pumpWidget(harness(chart(data: const [])));
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(find.byType(AeroAreaChart<Visits>)));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(harness(chart(data: const [Visits('Only', 4, 2)])));
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(find.byType(AeroAreaChart<Visits>)));
      await tester.pump();
      expect(find.text('Only'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  test('chart colors are theme roles', () {
    final c = AeroThemeData.minimal(platform: TargetPlatform.iOS).colors;
    expect(AeroColor.chart1.resolve(c), c.chart1);
    expect(c.chart(5), c.chart1);
    expect(c.copyWith(chart2: const Color(0xFF00FF00)).chart(1), const Color(0xFF00FF00));
  });
}
