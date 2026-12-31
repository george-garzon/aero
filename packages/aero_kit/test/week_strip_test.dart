import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// A strip that keeps its own value, in a 336 px wide box (48 px a day).
class _Host extends StatefulWidget {
  const _Host({
    super.key,
    required this.value,
    this.first,
    this.last,
    this.firstWeekday = DateTime.sunday,
    this.enabled = true,
    this.log,
    this.weeks,
    this.focusNode,
  });
  final DateTime value;
  final DateTime? first;
  final DateTime? last;
  final int firstWeekday;
  final bool enabled;
  final List<DateTime>? log;
  final List<DateTime>? weeks;
  final FocusNode? focusNode;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late DateTime value = widget.value;
  void set(DateTime d) => setState(() => value = d);

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 336,
        child: AeroWeekStrip(
          semanticLabel: 'Journal day',
          value: value,
          today: DateTime(2026, 12, 15),
          firstDate: widget.first,
          lastDate: widget.last,
          firstWeekday: widget.firstWeekday,
          focusNode: widget.focusNode,
          hasEntry: (d) => d == DateTime(2026, 12, 14),
          onWeekChanged: widget.weeks?.add,
          onChanged: widget.enabled
              ? (d) {
                  widget.log?.add(d);
                  set(d);
                }
              : null,
        ),
      );
}

Finder get _strip => find.byType(AeroWeekStrip);

/// The filled circle's left edge, from the left of the strip.
double _circleX(WidgetTester t) {
  final circle = find.descendant(
    of: _strip,
    matching: find.byWidgetPredicate((w) =>
        w is PositionedDirectional && w.key == null && w.child is DecoratedBox),
  );
  return t.getTopLeft(find.descendant(of: circle.first, matching: find.byType(DecoratedBox))).dx -
      t.getTopLeft(_strip).dx;
}

void main() {
  final tuesday = DateTime(2026, 12, 15);

  testWidgets('shows the week of value and picks a tapped day', (tester) async {
    final log = <DateTime>[];
    await tester.pumpWidget(harness(_Host(value: tuesday, log: log)));
    for (var d = 13; d <= 19; d++) {
      expect(find.text('$d'), findsOneWidget);
    }
    expect(find.text('20'), findsNothing);
    expect(_circleX(tester), moreOrLessEquals(2 * 48 + 8, epsilon: 0.1));

    await tester.tap(find.text('17'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    // On its way, not there yet.
    expect(_circleX(tester), inExclusiveRange(2 * 48 + 8, 4 * 48 + 8));
    await tester.pumpAndSettle();
    expect(log, [DateTime(2026, 12, 17)]);
    expect(_circleX(tester), moreOrLessEquals(4 * 48 + 8, epsilon: 0.1));

    // The chosen day again is not a change.
    await tester.tap(find.text('17'));
    await tester.pumpAndSettle();
    expect(log.length, 1);
  });

  testWidgets('the circle can be sent elsewhere mid-flight without a jump', (tester) async {
    await tester.pumpWidget(harness(_Host(value: tuesday)));
    await tester.tap(find.text('19'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final before = _circleX(tester);
    await tester.tap(find.text('13'));
    await tester.pump();
    expect(_circleX(tester), moreOrLessEquals(before, epsilon: 1));
    await tester.pumpAndSettle();
    expect(_circleX(tester), moreOrLessEquals(8, epsilon: 0.1));
  });

  testWidgets('swiping looks at other weeks and keeps the value', (tester) async {
    final log = <DateTime>[], weeks = <DateTime>[];
    await tester.pumpWidget(harness(_Host(value: tuesday, log: log, weeks: weeks)));
    await tester.fling(_strip, const Offset(-120, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('20'), findsOneWidget);
    expect(find.text('19'), findsNothing);
    expect(log, isEmpty);
    expect(weeks, [DateTime(2026, 12, 20)]);

    // A short, slow drag springs back.
    await tester.timedDrag(_strip, const Offset(60, 0), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('20'), findsOneWidget);
    expect(weeks.length, 1);
  });

  testWidgets('a swipe can catch the strip mid-spring', (tester) async {
    await tester.pumpWidget(harness(_Host(value: tuesday)));
    await tester.fling(_strip, const Offset(-120, 0), 900);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final g = await tester.startGesture(tester.getCenter(_strip));
    await g.moveBy(const Offset(30, 0));
    await tester.pump();
    final x = tester.getTopLeft(find.byKey(ValueKey(_weekKey(tester)))).dx;
    await tester.pump(const Duration(milliseconds: 300));
    // Held: nothing moves on its own.
    expect(tester.getTopLeft(find.byKey(ValueKey(_weekKey(tester)))).dx, x);
    await g.moveBy(const Offset(300, 0));
    await tester.pump(const Duration(milliseconds: 300));
    await g.up();
    await tester.pumpAndSettle();
    expect(find.text('15'), findsOneWidget);
  });

  testWidgets('days out of range are disabled and stop the swipe', (tester) async {
    final handle = tester.ensureSemantics();
    final log = <DateTime>[];
    await tester.pumpWidget(harness(_Host(value: tuesday, first: DateTime(2026, 12, 14), last: tuesday, log: log)));
    await tester.tap(find.text('16'));
    await tester.tap(find.text('13'));
    await tester.pumpAndSettle();
    expect(log, isEmpty);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Wednesday, December 16, 2026')),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false, hasTapAction: false),
    );
    await tester.fling(_strip, const Offset(-120, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('15'), findsOneWidget);
    await tester.fling(_strip, const Offset(120, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('15'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('follows value from outside, near and far', (tester) async {
    final key = GlobalKey<_HostState>();
    await tester.pumpWidget(harness(_Host(key: key, value: tuesday)));
    key.currentState!.set(DateTime(2026, 12, 20));
    await tester.pumpAndSettle();
    expect(find.text('26'), findsOneWidget);
    expect(_circleX(tester), moreOrLessEquals(8, epsilon: 0.1));
    key.currentState!.set(DateTime(2024, 2, 29));
    await tester.pumpAndSettle();
    expect(find.text('29'), findsOneWidget);
    expect(_circleX(tester), moreOrLessEquals(4 * 48 + 8, epsilon: 0.1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reads full dates, state and the group', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(harness(_Host(value: tuesday)));
    expect(find.bySemanticsLabel('Journal day'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Tuesday, December 15, 2026, today')),
      isSemantics(isButton: true, isEnabled: true, hasEnabledState: true, isSelected: true, hasTapAction: true),
    );
    final monday = find.bySemanticsLabel('Monday, December 14, 2026, has entries');
    expect(tester.getSemantics(monday), isSemantics(isSelected: false, hasSelectedState: true));
    tester.semantics.tap(find.semantics.byLabel('Monday, December 14, 2026, has entries'));
    await tester.pumpAndSettle();
    expect(tester.getSemantics(monday), isSemantics(isSelected: true));
    tester.semantics.scrollLeft(scrollable: find.semantics.byLabel('Journal day'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Sunday, December 20, 2026'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('arrow keys move the day and page at the edges', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    final log = <DateTime>[];
    await tester.pumpWidget(harness(
        _Host(value: DateTime(2026, 12, 18), last: DateTime(2026, 12, 20), log: log, focusNode: node)));
    Finder ring() => find.descendant(
        of: _strip,
        matching: find.byWidgetPredicate((w) =>
            w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).border != null));
    expect(ring(), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(node.hasPrimaryFocus, isTrue);
    expect(ring(), findsOneWidget);

    Future<void> press(LogicalKeyboardKey k) async {
      await tester.sendKeyEvent(k);
      await tester.pumpAndSettle();
    }

    await press(LogicalKeyboardKey.arrowRight);
    await press(LogicalKeyboardKey.arrowRight);
    expect(log, [DateTime(2026, 12, 19), DateTime(2026, 12, 20)]);
    expect(find.text('26'), findsOneWidget);
    // Stops at the last day.
    await press(LogicalKeyboardKey.arrowRight);
    expect(log.length, 2);
    await press(LogicalKeyboardKey.arrowLeft);
    expect(log.last, DateTime(2026, 12, 19));
    await press(LogicalKeyboardKey.home);
    expect(log.last, DateTime(2026, 12, 13));
    await press(LogicalKeyboardKey.pageUp);
    expect(log.last, DateTime(2026, 12, 6));
    await press(LogicalKeyboardKey.end);
    expect(log.last, DateTime(2026, 12, 12));

    // Enter comes back after looking around.
    await tester.fling(_strip, const Offset(120, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('12'), findsNothing);
    await press(LogicalKeyboardKey.enter);
    expect(find.text('12'), findsOneWidget);
  });

  testWidgets('RTL mirrors the days, the swipe and the arrows', (tester) async {
    final log = <DateTime>[];
    await tester.pumpWidget(harness(
        Directionality(textDirection: TextDirection.rtl, child: _Host(value: tuesday, log: log))));
    expect(tester.getCenter(find.text('13')).dx, greaterThan(tester.getCenter(find.text('19')).dx));
    expect(_circleX(tester), moreOrLessEquals(4 * 48 + 8, epsilon: 0.1));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(log.last, DateTime(2026, 12, 16));
    await tester.fling(_strip, const Offset(120, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('20'), findsOneWidget);
  });

  testWidgets('reduced motion jumps', (tester) async {
    await tester.pumpWidget(harness(_Host(value: tuesday), systemReduceMotion: true));
    await tester.tap(find.text('17'));
    await tester.pump();
    expect(_circleX(tester), moreOrLessEquals(4 * 48 + 8, epsilon: 0.1));
    await tester.fling(_strip, const Offset(-120, 0), 900);
    await tester.pump();
    expect(find.text('20'), findsOneWidget);
    expect(find.text('19'), findsNothing);
  });

  testWidgets('null onChanged shows but does not pick', (tester) async {
    final log = <DateTime>[];
    await tester.pumpWidget(harness(_Host(value: tuesday, enabled: false, log: log)));
    await tester.tap(find.text('16'));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(log, isEmpty);
    expect(_circleX(tester), moreOrLessEquals(2 * 48 + 8, epsilon: 0.1));
  });

  testWidgets('every day is a full touch target', (tester) async {
    for (final p in [TargetPlatform.iOS, TargetPlatform.android]) {
      final theme = AeroThemeData.logbook(platform: p);
      await tester.pumpWidget(harness(_Host(value: tuesday), theme: theme));
      await tester.pumpAndSettle();
      final days = find.descendant(of: _strip, matching: find.byType(AeroPressable));
      expect(days, findsNWidgets(7));
      for (final e in days.evaluate()) {
        expect(e.size!.height, greaterThanOrEqualTo(theme.minTouchTarget));
        expect(e.size!.width, greaterThanOrEqualTo(theme.minTouchTarget));
      }
    }
  });

  testWidgets('weeks stay whole across a year, whatever day they start on', (tester) async {
    for (final first in [DateTime.monday, DateTime.saturday, DateTime.sunday]) {
      final log = <DateTime>[];
      // Through both daylight saving changes, in whatever zone tests run in.
      await tester.pumpWidget(harness(
        _Host(key: ValueKey(first), value: DateTime(2026, 1, 1), firstWeekday: first, log: log),
        systemReduceMotion: true,
      ));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      for (var i = 1; i <= 365; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        final d = DateTime(2026, 1, 1 + i);
        expect(log.last, d);
        expect(_circleX(tester), moreOrLessEquals(((d.weekday - first) % 7) * 48 + 8, epsilon: 0.1));
      }
    }
  });

  testWidgets('a UTC value gets UTC days back', (tester) async {
    final log = <DateTime>[];
    await tester.pumpWidget(harness(_Host(value: DateTime.utc(2026, 12, 15, 23), log: log)));
    await tester.tap(find.text('16'));
    await tester.pumpAndSettle();
    expect(log, [DateTime.utc(2026, 12, 16)]);
  });

  Widget card() => SizedBox(
        width: 360,
        child: AeroCard(
          className: 'p-4',
          child: AeroWeekStrip(
            value: tuesday,
            today: tuesday,
            lastDate: tuesday,
            hasEntry: (d) => d.day > 12,
            onChanged: (_) {},
          ),
        ),
      );

  testWidgets('fits in every preset with large text', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final (theme, scale) in [
      (AeroThemeData.logbook(platform: TargetPlatform.iOS), 1.0),
      (AeroThemeData.logbook(brightness: Brightness.dark, platform: TargetPlatform.iOS), 1.0),
      (AeroThemeData.native(platform: TargetPlatform.iOS), 1.5),
    ]) {
      await tester.pumpWidget(harness(
        MediaQuery(data: MediaQueryData(textScaler: TextScaler.linear(scale)), child: card()),
        theme: theme,
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}

/// The key of the first week page in view.
int _weekKey(WidgetTester t) => (t
        .widgetList<PositionedDirectional>(find.descendant(of: _strip, matching: find.byType(PositionedDirectional)))
        .firstWhere((w) => w.key != null)
        .key! as ValueKey<int>)
    .value;
