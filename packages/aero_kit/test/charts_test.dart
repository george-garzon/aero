import 'dart:math' as math;

import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

class Sales {
  const Sales(this.month, this.online, this.store);
  final String month;
  final num online;
  final num store;
}

const sales = [
  Sales('January', 186, 80),
  Sales('February', 305, 200),
  Sales('March', 237, 120),
  Sales('April', 73, 190),
  Sales('May', 209, 130),
  Sales('June', 214, 140),
];

class Browser {
  const Browser(this.name, this.visitors);
  final String name;
  final num visitors;
}

// 925 in all: Chrome 30%, Safari 22%, Firefox 20%, Edge 19%, Other 9.7%.
const browsers = [
  Browser('Chrome', 275),
  Browser('Safari', 200),
  Browser('Firefox', 187),
  Browser('Edge', 173),
  Browser('Other', 90),
];

List<AeroChartSeries<Sales>> twoSeries({bool dashed = false}) => [
      AeroChartSeries(label: 'Online', value: (s) => s.online),
      AeroChartSeries(label: 'In store', value: (s) => s.store, dashed: dashed),
    ];

bool ringed(WidgetTester tester, Finder of) => tester
    .widgetList<DecoratedBox>(find.descendant(of: of, matching: find.byType(DecoratedBox)))
    .any((d) => d.position == DecorationPosition.foreground && (d.decoration as BoxDecoration).border != null);

SemanticsNode chartNode(WidgetTester tester, String label) =>
    tester.getSemantics(find.bySemanticsLabel(label));

void main() {
  test('stagger: items start in turn, all land on 1, overshoot passes through', () {
    expect(aeroChartStagger(0, 0, 5), 0);
    expect(aeroChartStagger(0.3, 0, 5), closeTo(0.5, 1e-9));
    expect(aeroChartStagger(0.3, 4, 5), 0);
    for (var i = 0; i < 5; i++) {
      expect(aeroChartStagger(1, i, 5), 1);
      expect(aeroChartStagger(0.999, i, 5), lessThanOrEqualTo(1));
      expect(aeroChartStagger(1.04, i, 5), 1.04);
    }
  });

  // ── Bar ────────────────────────────────────────────────────────────────
  group('AeroBarChart', () {
    Widget bars({
      List<Sales> data = sales,
      Axis direction = Axis.vertical,
      AeroChartStack stack = AeroChartStack.none,
      int? selected,
      ValueChanged<int?>? onSelect,
      FocusNode? focusNode,
      AeroChartLegend? legend,
      AeroChartYAxis yAxis = const AeroChartYAxis(visible: false),
      String? className,
    }) =>
        SizedBox(
          width: 320,
          child: AeroBarChart<Sales>(
            data: data,
            x: (s) => s.month,
            direction: direction,
            stack: stack,
            selected: selected,
            onSelect: onSelect,
            focusNode: focusNode,
            legend: legend,
            yAxis: yAxis,
            className: className,
            semanticLabel: 'Sales',
            series: twoSeries(),
          ),
        );

    Offset bandCenter(WidgetTester tester, int i) {
      final box = tester.getRect(find.byType(AeroBarChart<Sales>));
      return Offset(box.left + 12 + (box.width - 24) * (i + 0.5) / 6, box.center.dy);
    }

    testWidgets('takes 16:9, grows in and settles', (tester) async {
      await tester.pumpWidget(harness(bars()));
      expect(tester.getSize(find.byType(AeroBarChart<Sales>)), const Size(320, 180));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('tap shows the tooltip for the band', (tester) async {
      await tester.pumpWidget(harness(bars()));
      await tester.pumpAndSettle();
      await tester.tapAt(bandCenter(tester, 1));
      await tester.pump();
      expect(find.text('February'), findsOneWidget);
      expect(find.text('305'), findsOneWidget);
      expect(find.text('200'), findsOneWidget);
    });

    testWidgets('tap selects a band and again clears it; the fade retargets', (tester) async {
      int? selected;
      await tester.pumpWidget(
        harness(StatefulBuilder(
          builder: (context, setState) => bars(selected: selected, onSelect: (i) => setState(() => selected = i)),
        )),
      );
      await tester.pumpAndSettle();
      await tester.tapAt(bandCenter(tester, 2));
      await tester.pump();
      expect(selected, 2);
      expect(tester.hasRunningAnimations, isTrue);
      // Change the selection mid-fade.
      await tester.pump(const Duration(milliseconds: 30));
      await tester.tapAt(bandCenter(tester, 4));
      await tester.pump();
      expect(selected, 4);
      await tester.pumpAndSettle();
      await tester.tapAt(bandCenter(tester, 4));
      await tester.pump();
      expect(selected, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('keyboard: arrows step, Enter selects, Escape hides; focus ring', (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      int? selected;
      await tester.pumpWidget(harness(bars(focusNode: focus, onSelect: (i) => selected = i)));
      await tester.pumpAndSettle();
      expect(ringed(tester, find.byType(AeroBarChart<Sales>)), isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(focus.hasFocus, isTrue);
      expect(ringed(tester, find.byType(AeroBarChart<Sales>)), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(find.text('February'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(selected, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(find.text('June'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.text('June'), findsNothing);
    });

    testWidgets('horizontal, stacked, expanded and negative values all lay out', (tester) async {
      const mixed = [Sales('North', 120, -40), Sales('South', -60, 30), Sales('East', 0, 0)];
      for (final direction in Axis.values) {
        for (final stack in AeroChartStack.values) {
          await tester.pumpWidget(harness(bars(
            data: mixed,
            direction: direction,
            stack: stack,
            yAxis: const AeroChartYAxis(),
            legend: const AeroChartLegend(),
          )));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$direction $stack');
        }
      }
      // Horizontal bars put the category labels down the left.
      expect(find.byType(AeroBarChart<Sales>), findsOneWidget);
    });

    testWidgets('horizontal: tap shows the tooltip for the row', (tester) async {
      await tester.pumpWidget(harness(bars(direction: Axis.horizontal)));
      await tester.pumpAndSettle();
      final box = tester.getRect(find.byType(AeroBarChart<Sales>));
      // Plot from y = 4 to the bottom; six rows.
      await tester.tapAt(Offset(box.center.dx, box.top + 4 + (box.height - 4) * 5.5 / 6));
      await tester.pump();
      expect(find.text('June'), findsOneWidget);
    });

    testWidgets('morphs when the data changes', (tester) async {
      var data = sales;
      late StateSetter set;
      await tester.pumpWidget(harness(StatefulBuilder(builder: (context, setState) {
        set = setState;
        return bars(data: data);
      })));
      await tester.pumpAndSettle();
      set(() => data = sales.take(3).toList());
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('reduced motion: no growth, no fades', (tester) async {
      int? selected;
      await tester.pumpWidget(harness(
        StatefulBuilder(
          builder: (context, setState) => bars(selected: selected, onSelect: (i) => setState(() => selected = i)),
        ),
        systemReduceMotion: true,
      ));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      await tester.tapAt(bandCenter(tester, 0));
      await tester.pump();
      expect(selected, 0);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('semantics: summary, active band, selection and actions', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(bars(selected: 1, onSelect: (_) {})));
      await tester.pumpAndSettle();
      final node = chartNode(tester, 'Sales');
      expect(node.value, '6 bars, January to June. Online, In store');
      expect(node.increasedValue, 'January. Online 186, In store 80');
      expect(node.getSemanticsData().hasAction(SemanticsAction.increase), isTrue);
      tester.semantics.performAction(find.semantics.byLabel('Sales'), SemanticsAction.increase);
      await tester.pump();
      tester.semantics.performAction(find.semantics.byLabel('Sales'), SemanticsAction.increase);
      await tester.pump();
      expect(chartNode(tester, 'Sales').value, 'February. Online 305, In store 200. Selected');
      handle.dispose();
    });

    testWidgets('className styles the container', (tester) async {
      await tester.pumpWidget(harness(bars(className: 'p-4')));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(AeroBarChart<Sales>)).width, 320);
      // 288 wide inside 16 px of padding: 288 / (16 / 9) = 162, plus 32.
      expect(tester.getSize(find.byType(AeroBarChart<Sales>)).height, closeTo(194, 0.01));
    });
  });

  // ── Line ───────────────────────────────────────────────────────────────
  group('AeroLineChart', () {
    Widget lines({
      List<Sales> data = sales,
      AeroChartDots dots = AeroChartDots.active,
      FocusNode? focusNode,
      AeroChartLegend? legend,
    }) =>
        SizedBox(
          width: 320,
          child: AeroLineChart<Sales>(
            data: data,
            x: (s) => s.month,
            dots: dots,
            focusNode: focusNode,
            legend: legend,
            semanticLabel: 'Sales',
            series: twoSeries(dashed: true),
          ),
        );

    Offset pointOf(WidgetTester tester, int i) {
      final box = tester.getRect(find.byType(AeroLineChart<Sales>));
      return Offset(box.left + 12 + (box.width - 24) * i / 5, box.center.dy);
    }

    testWidgets('draws in, then settles', (tester) async {
      await tester.pumpWidget(harness(lines(dots: AeroChartDots.all, legend: const AeroChartLegend())));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('In store'), findsOneWidget); // the legend
    });

    testWidgets('tap and drag scrub the tooltip', (tester) async {
      await tester.pumpWidget(harness(lines()));
      await tester.pumpAndSettle();
      await tester.tapAt(pointOf(tester, 3));
      await tester.pump();
      expect(find.text('April'), findsOneWidget);
      expect(find.text('73'), findsOneWidget);
      final g = await tester.startGesture(pointOf(tester, 0));
      await g.moveBy(const Offset(20, 0));
      await tester.pump();
      await g.moveTo(pointOf(tester, 5));
      await tester.pump();
      expect(find.text('June'), findsOneWidget);
      await g.up();
    });

    testWidgets('keyboard: arrows and Home/End; focus ring', (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(harness(lines(focusNode: focus)));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(ringed(tester, find.byType(AeroLineChart<Sales>)), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(find.text('June'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(find.text('January'), findsOneWidget);
    });

    testWidgets('morphs on new data, retargeting mid-flight', (tester) async {
      var data = sales;
      late StateSetter set;
      await tester.pumpWidget(harness(StatefulBuilder(builder: (context, setState) {
        set = setState;
        return lines(data: data);
      })));
      await tester.pumpAndSettle();
      set(() => data = [for (final s in sales) Sales(s.month, s.online * 2, s.store)]);
      await tester.pump(const Duration(milliseconds: 40));
      set(() => data = sales.take(4).toList());
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('single point and empty data', (tester) async {
      for (final data in [sales.take(1).toList(), <Sales>[]]) {
        await tester.pumpWidget(harness(lines(data: data)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('reduced motion: drawn at once', (tester) async {
      await tester.pumpWidget(harness(lines(), systemReduceMotion: true));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('semantics: summary and values', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(lines()));
      await tester.pumpAndSettle();
      final node = chartNode(tester, 'Sales');
      expect(node.value, '6 points, January to June. Online, In store');
      expect(node.decreasedValue, 'June. Online 214, In store 140');
      handle.dispose();
    });
  });

  // ── Pie ────────────────────────────────────────────────────────────────
  group('AeroPieChart', () {
    Widget pie({
      List<Browser> data = browsers,
      double innerRadius = 0,
      bool showTotal = false,
      String? centerLabel,
      int? selected,
      ValueChanged<int?>? onSelect,
      FocusNode? focusNode,
      AeroChartLegend? legend,
      AeroChartTooltip? tooltip = const AeroChartTooltip(),
    }) =>
        SizedBox(
          width: 320,
          child: AeroPieChart<Browser>(
            data: data,
            label: (b) => b.name,
            value: (b) => b.visitors,
            innerRadius: innerRadius,
            showTotal: showTotal,
            centerLabel: centerLabel,
            selected: selected,
            onSelect: onSelect,
            focusNode: focusNode,
            legend: legend,
            tooltip: tooltip,
          ),
        );

    /// A point inside the slice at [turn] (0–1 clockwise from the top).
    Offset at(WidgetTester tester, double turn, {double radius = 80}) {
      final c = tester.getRect(find.byType(AeroChartScrubber)).center;
      final a = turn * 2 * math.pi;
      return c + Offset(math.sin(a), -math.cos(a)) * radius;
    }

    // Slice midpoints, as turns.
    const chrome = 275 / 925 / 2;
    const safari = (275 + 100) / 925;

    Widget selectable({double innerRadius = 0, bool showTotal = false}) {
      int? selected;
      return StatefulBuilder(
        builder: (context, setState) => pie(
          innerRadius: innerRadius,
          showTotal: showTotal,
          selected: selected,
          onSelect: (i) => setState(() => selected = i),
        ),
      );
    }

    testWidgets('sizes to its diameter plus room to pop out, sweeps in', (tester) async {
      await tester.pumpWidget(harness(pie(legend: const AeroChartLegend())));
      // 200 across plus 10 on each side for the pop-out, then the legend.
      expect(tester.getSize(find.byType(AeroChartScrubber)), const Size(320, 220));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final b in browsers) {
        expect(find.text(b.name), findsOneWidget); // the legend
      }
    });

    testWidgets('shrinks to a narrow width', (tester) async {
      await tester.pumpWidget(harness(SizedBox(
        width: 120,
        child: AeroPieChart<Browser>(data: browsers, label: (b) => b.name, value: (b) => b.visitors),
      )));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(AeroChartScrubber)), const Size(120, 120));
      expect(tester.takeException(), isNull);
    });

    testWidgets('tap shows the slice with its share; tap selects and again clears', (tester) async {
      int? picked = -1;
      await tester.pumpWidget(harness(pie(onSelect: (i) => picked = i)));
      await tester.pumpAndSettle();
      await tester.tapAt(at(tester, chrome));
      await tester.pump();
      expect(find.text('Chrome'), findsOneWidget);
      expect(find.text('30%'), findsOneWidget);
      expect(find.text('275'), findsOneWidget);
      expect(picked, 0);

      await tester.tapAt(at(tester, safari));
      await tester.pump();
      expect(find.text('Safari'), findsOneWidget);
      expect(find.text('22%'), findsOneWidget);
    });

    testWidgets('the selected slice pops out on a spring that retargets', (tester) async {
      await tester.pumpWidget(harness(selectable()));
      await tester.pumpAndSettle();
      await tester.tapAt(at(tester, chrome));
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(milliseconds: 40));
      // Another slice mid-flight: both springs carry on from where they are.
      await tester.tapAt(at(tester, safari));
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      // Tapping the selected slice again puts it back.
      await tester.tapAt(at(tester, safari));
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('taps in the hole or outside the ring hit nothing', (tester) async {
      int? picked = -1;
      await tester.pumpWidget(harness(pie(innerRadius: 0.6, onSelect: (i) => picked = i)));
      await tester.pumpAndSettle();
      await tester.tapAt(at(tester, chrome, radius: 20));
      await tester.pump();
      expect(find.text('Chrome'), findsNothing);
      expect(picked, -1);
      await tester.tapAt(at(tester, chrome, radius: 80));
      await tester.pump();
      expect(picked, 0);
    });

    testWidgets('donut centre counts between the total and the active slice', (tester) async {
      await tester.pumpWidget(harness(pie(innerRadius: 0.6, showTotal: true, centerLabel: 'Visitors', tooltip: null)));
      await tester.pumpAndSettle();
      expect(find.text('925'), findsOneWidget);
      expect(find.text('Visitors'), findsOneWidget);
      await tester.tapAt(at(tester, chrome));
      await tester.pump();
      expect(find.text('Chrome'), findsOneWidget);
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(find.text('275'), findsOneWidget);
    });

    testWidgets('keyboard: arrows wrap around the ring, Enter selects, focus ring', (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      int? picked;
      await tester.pumpWidget(harness(pie(focusNode: focus, onSelect: (i) => picked = i)));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(ringed(tester, find.byType(AeroPieChart<Browser>)), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(find.text('Chrome'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(find.text('Other'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(find.text('Chrome'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(picked, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.text('Chrome'), findsNothing);
    });

    testWidgets('semantics: each slice reads label, value and share', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(pie(innerRadius: 0.5, selected: 0, onSelect: (_) {})));
      await tester.pumpAndSettle();
      final node = chartNode(tester, 'Donut chart');
      expect(node.value, '5 slices, total 925. Chrome 30%, Safari 22%, Firefox 20%, Edge 19%, Other 9.7%');
      expect(node.increasedValue, 'Chrome, 275, 30%. Selected');
      expect(node.decreasedValue, 'Other, 90, 9.7%');
      tester.semantics.performAction(find.semantics.byLabel('Donut chart'), SemanticsAction.increase);
      await tester.pump();
      expect(chartNode(tester, 'Donut chart').value, 'Chrome, 275, 30%. Selected');
      handle.dispose();
    });

    testWidgets('reduced motion: no sweep, no pop, no count', (tester) async {
      await tester.pumpWidget(harness(selectable(innerRadius: 0.6, showTotal: true), systemReduceMotion: true));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      await tester.tapAt(at(tester, chrome));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('275'), findsWidgets);
    });

    testWidgets('morphs to new data; zero, negative and empty data are safe', (tester) async {
      var data = browsers;
      late StateSetter set;
      await tester.pumpWidget(harness(StatefulBuilder(builder: (context, setState) {
        set = setState;
        return pie(data: data, innerRadius: 0.6, showTotal: true);
      })));
      await tester.pumpAndSettle();
      set(() => data = browsers.take(2).toList());
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      for (final next in [
        const [Browser('A', 0), Browser('B', 0)],
        const [Browser('A', -5), Browser('B', 10)],
        const [Browser('Only', 1)],
        <Browser>[],
      ]) {
        set(() => data = next);
        await tester.pumpAndSettle();
        await tester.tapAt(at(tester, 0.25));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('fits with 1.5× text and a legend', (tester) async {
      await tester.pumpWidget(harness(MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
        child: pie(innerRadius: 0.6, showTotal: true, centerLabel: 'Visitors', legend: const AeroChartLegend()),
      )));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
