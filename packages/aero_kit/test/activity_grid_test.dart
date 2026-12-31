import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

// Wednesday September 9 to Wednesday December 9, 2026: 92 days in 14 weeks,
// across the end of daylight saving time in Europe and the US.
final start = DateTime(2026, 9, 9);
final end = DateTime(2026, 12, 9);
final today = DateTime(2026, 10, 20);

double? value(DateTime d) => d.day % 5 == 0 ? null : (d.day % 3 + 1) / 3;

class Host extends StatefulWidget {
  const Host({super.key, this.selected, this.log, this.width = 332, this.rtl = false});
  final DateTime? selected;
  final List<DateTime>? log;
  final double width;
  final bool rtl;

  @override
  State<Host> createState() => HostState();
}

class HostState extends State<Host> {
  late DateTime? selected = widget.selected;
  void select(DateTime? d) => setState(() => selected = d);

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: widget.rtl ? TextDirection.rtl : TextDirection.ltr,
        child: SizedBox(
          width: widget.width,
          child: AeroActivityGrid(
            start: start,
            end: end,
            today: today,
            value: value,
            selected: selected,
            onDaySelected: (d) {
              widget.log?.add(d);
              select(d);
            },
          ),
        ),
      );
}

final grid = find.descendant(of: find.byType(AeroActivityGrid), matching: find.byType(CustomPaint)).first;

/// The center of the square at [col], [row] in a 332 wide grid of 14 weeks.
Offset at(WidgetTester tester, int col, int row) {
  const cell = (332 - 13 * 4) / 14;
  return tester.getTopLeft(grid) + Offset(col * (cell + 4) + cell / 2, row * (cell + 4) + cell / 2);
}

DateTime d(int month, int day) => DateTime(2026, month, day);

SemanticsNode node(WidgetTester tester) => tester.getSemantics(find.bySemanticsLabel(RegExp('days active')));

void main() {
  testWidgets('sizes squares to the width and caps them at maxCell', (tester) async {
    await tester.pumpWidget(harness(const Host()));
    // 14 columns of 20 with 4 between.
    expect(tester.getSize(grid), const Size(332, 164));
    await tester.pumpWidget(harness(const Host(width: 380, key: ValueKey(1))));
    expect(tester.getSize(grid).width, lessThanOrEqualTo(14 * 24 + 13 * 4));
  });

  testWidgets('a year fits a phone; one week keeps a full touch target', (tester) async {
    Widget build(DateTime from, DateTime to) => harness(SizedBox(
          width: 320,
          child: AeroActivityGrid(start: from, end: to, value: value, onDaySelected: (_) {}),
        ));
    await tester.pumpWidget(build(DateTime(2026), DateTime(2026, 12, 31)));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(grid).width, closeTo(320, 0.01));
    expect(tester.getSize(grid).height, greaterThanOrEqualTo(44));
    await tester.pumpWidget(build(d(9, 6), d(9, 12)));
    expect(tester.getSize(grid).width, greaterThanOrEqualTo(44));
  });

  testWidgets('tap picks the day under the finger, across a clock change', (tester) async {
    final log = <DateTime>[];
    await tester.pumpWidget(harness(Host(log: log)));
    await tester.tapAt(at(tester, 0, 3)); // Wednesday, the first day
    await tester.tapAt(at(tester, 8, 0)); // Sunday, eight weeks on
    await tester.tapAt(at(tester, 13, 3)); // the last day
    expect(log, [d(9, 9), d(11, 1), d(12, 9)]);
    await tester.pumpAndSettle();
  });

  testWidgets('a tap in a ragged corner or a gap picks the nearest day', (tester) async {
    final log = <DateTime>[];
    await tester.pumpWidget(harness(Host(log: log)));
    await tester.tapAt(at(tester, 0, 0)); // empty; the next column is closest
    await tester.tapAt(at(tester, 13, 6)); // empty; Saturday of the week before
    expect(log, [d(9, 13), d(12, 5)]);
    await tester.pumpAndSettle();
  });

  testWidgets('dragging scrubs, reporting each day once', (tester) async {
    final log = <DateTime>[];
    await tester.pumpWidget(harness(Host(log: log)));
    final g = await tester.startGesture(at(tester, 2, 1));
    await g.moveTo(at(tester, 3, 1));
    await g.moveTo(at(tester, 3, 1) + const Offset(1, 0));
    await g.moveTo(at(tester, 4, 2));
    await g.up();
    expect(log, [d(9, 21), d(9, 28), d(10, 6)]);
    await tester.pumpAndSettle();
  });

  testWidgets('a vertical swipe still scrolls the page', (tester) async {
    final log = <DateTime>[];
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(harness(SingleChildScrollView(
      controller: scroll,
      child: Column(children: [Host(log: log), const SizedBox(height: 2000)]),
    )));
    await tester.drag(find.byType(AeroActivityGrid), const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(50));
    expect(log, isEmpty);
  });

  testWidgets('right-to-left: weeks and arrow keys are mirrored', (tester) async {
    final log = <DateTime>[];
    await tester.pumpWidget(harness(Host(log: log, rtl: true)));
    await tester.tapAt(at(tester, 13, 3));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    expect(log, [d(9, 9), d(9, 16)]);
    await tester.pumpAndSettle();
  });

  testWidgets('keyboard: arrows move by day and week, focus is visible', (tester) async {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    addTearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);
    final log = <DateTime>[];
    await tester.pumpWidget(harness(Host(log: log)));
    await tester.pumpAndSettle();
    final accent = AeroThemeData.minimal(platform: TargetPlatform.iOS).colors.accent;
    final focusRing = paints
      ..something((method, args) {
        if (method != #drawRRect) return false;
        final paint = args[1] as Paint;
        return paint.style == PaintingStyle.stroke && paint.color.toARGB32() == accent.toARGB32();
      });
    expect(grid, isNot(focusRing));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(grid, focusRing);

    for (final key in [
      LogicalKeyboardKey.arrowDown, // the first move lands on today
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.home,
      LogicalKeyboardKey.arrowUp, // already at the start
      LogicalKeyboardKey.end,
    ]) {
      await tester.sendKeyEvent(key);
      await tester.pump();
    }
    expect(log, [d(10, 20), d(10, 21), d(10, 28), d(10, 27), d(10, 20), d(10, 20), d(9, 9), d(12, 9)]);
    await tester.pumpAndSettle();
  });

  testWidgets('screen readers get a summary and step through days', (tester) async {
    final handle = tester.ensureSemantics();
    final log = <DateTime>[];
    await tester.pumpWidget(harness(Host(log: log, selected: d(10, 20))));
    await tester.pumpAndSettle();
    expect(node(tester).label, 'Activity, 33 of 92 days active');
    expect(node(tester).value, 'Tuesday, October 20, no activity');
    expect(node(tester).decreasedValue, 'Monday, October 19, 67%');
    tester.binding.performSemanticsAction(SemanticsActionEvent(
        type: SemanticsAction.decrease, viewId: tester.view.viewId, nodeId: node(tester).id));
    await tester.pumpAndSettle();
    expect(log, [d(10, 19)]);
    expect(node(tester).value, 'Monday, October 19, 67%');
    expect(node(tester).increasedValue, 'Tuesday, October 20, no activity');
    handle.dispose();
  });

  testWidgets('without onDaySelected it is a picture', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(harness(
      AeroActivityGrid(start: start, end: end, today: today, value: value, semanticLabel: 'Runs'),
    ));
    await tester.pumpAndSettle();
    final data = node(tester).getSemanticsData();
    expect(data.label, 'Runs, 33 of 92 days active');
    expect(data.flagsCollection.isImage, isTrue);
    expect(data.hasAction(SemanticsAction.increase), isFalse);
    expect(data.hasAction(SemanticsAction.tap), isFalse);
    handle.dispose();
  });

  testWidgets('value is never asked about the future; levels map to the ramp', (tester) async {
    final asked = <DateTime>[];
    final theme = AeroThemeData.logbook(platform: TargetPlatform.iOS);
    await tester.pumpWidget(harness(
      theme: theme,
      AeroActivityGrid(
        start: d(10, 18), // a Sunday
        end: d(10, 24),
        today: d(10, 22),
        value: (day) {
          asked.add(day);
          return [0.0, 1 / 3, 2 / 3, 1.0, 9.0][day.day - 18];
        },
      ),
    ));
    await tester.pumpAndSettle();
    expect(asked.toSet(), {for (var i = 18; i <= 22; i++) d(10, i)});
    final c = theme.colors;
    expect(
      grid,
      paints
        ..rrect(color: c.subtle)
        ..rrect(color: c.chart2)
        ..rrect(color: c.chart3)
        ..rrect(color: c.chart5)
        ..rrect(color: c.chart5)
        ..rrect(color: c.subtle)
        ..rrect(color: c.subtle),
    );
  });

  testWidgets('one level and an empty range are fine', (tester) async {
    await tester.pumpWidget(harness(
      AeroActivityGrid(start: start, end: end, today: today, levels: 1, value: (_) => double.nan),
    ));
    await tester.pumpAndSettle();
    await tester.pumpWidget(harness(
      AeroActivityGrid(start: end, end: start, value: value, onDaySelected: (_) {}),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the ring springs, and can be retargeted midway', (tester) async {
    final key = GlobalKey<HostState>();
    await tester.pumpWidget(harness(Host(key: key, selected: d(9, 9))));
    await tester.pumpAndSettle();
    key.currentState!.select(d(12, 9));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.binding.hasScheduledFrame, isTrue);
    key.currentState!.select(d(9, 16));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    key.currentState!.select(null);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion: no entrance and no spring', (tester) async {
    final key = GlobalKey<HostState>();
    await tester.pumpWidget(harness(Host(key: key), systemReduceMotion: true));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    key.currentState!.select(d(10, 1));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    // Control: with motion on, the same change does animate.
    await tester.pumpWidget(harness(const Host(key: ValueKey('motion'))));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpAndSettle();
  });

  final themes = {
    'logbook light': AeroThemeData.logbook(platform: TargetPlatform.iOS),
    'logbook dark': AeroThemeData.logbook(brightness: Brightness.dark, platform: TargetPlatform.iOS),
    'native': AeroThemeData.native(platform: TargetPlatform.iOS),
  };
  Widget card({DateTime? selected}) => AeroBox(
        className: 'gap-3 items-stretch',
        children: [
          const Row(children: [
            Expanded(child: AeroText('Reading', className: 'font-semibold text-muted')),
            AeroText('Sep 9 to Dec 9', className: 'font-semibold text-muted'),
          ]),
          AeroCard(child: Host(selected: selected)),
        ],
      );
  for (final MapEntry(key: name, value: theme) in themes.entries) {
    testWidgets('renders in $name at 1.5× text', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(
        theme: theme,
        MediaQuery(
          data: const MediaQueryData(size: Size(390, 844), textScaler: TextScaler.linear(1.5)),
          child: SizedBox(width: 360, child: card(selected: d(10, 7))),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
