import 'package:aero_kit/aero_kit.dart';
import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

class TabsHost extends StatefulWidget {
  const TabsHost({super.key, this.onChanged});
  final ValueChanged<String>? onChanged;

  @override
  State<TabsHost> createState() => _TabsHostState();
}

class _TabsHostState extends State<TabsHost> {
  String value = 'week';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 300,
      child: AeroTabs<String>(
        value: value,
        onChanged: (v) {
          setState(() => value = v);
          widget.onChanged?.call(v);
        },
        tabs: const [
          AeroTab(value: 'week', label: 'Week'),
          AeroTab(value: 'month', label: 'Month'),
          AeroTab(value: 'year', label: 'Year'),
        ],
      ),
    );
  }
}

/// The thumb's left edge, from the Positioned that holds it.
double thumbLeft(WidgetTester tester) =>
    tester.widget<Positioned>(find.descendant(of: find.byType(AeroTabs<String>), matching: find.byType(Positioned)).first).left!;

void main() {
  group('AeroTabs', () {
    testWidgets('tap selects and the thumb springs to it', (tester) async {
      final seen = <String>[];
      await tester.pumpWidget(harness(TabsHost(onChanged: seen.add)));
      final start = thumbLeft(tester);
      await tester.tap(find.text('Year'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final moving = thumbLeft(tester);
      expect(moving, greaterThan(start));
      await tester.pumpAndSettle();
      expect(seen, ['year']);
      expect(thumbLeft(tester), closeTo(3 + 2 * (294 / 3), 0.5));
    });

    testWidgets('keyboard: arrows, Home and End move the selection', (tester) async {
      final seen = <String>[];
      await tester.pumpWidget(harness(TabsHost(onChanged: seen.add)));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pumpAndSettle();
      expect(seen, ['month', 'year', 'week']);
    });

    testWidgets('drag the thumb to another segment', (tester) async {
      final seen = <String>[];
      await tester.pumpWidget(harness(TabsHost(onChanged: seen.add)));
      final from = tester.getCenter(find.text('Week'));
      final to = tester.getCenter(find.text('Year'));
      await tester.dragFrom(from, to - from);
      await tester.pumpAndSettle();
      expect(seen, ['year']);
    });

    testWidgets('exposes a tab bar of selectable tabs', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const TabsHost()));
      final week = tester.getSemantics(find.text('Week'));
      expect(week.getSemanticsData().role, SemanticsRole.tab);
      expect(week.getSemanticsData().flagsCollection.isSelected, Tristate.isTrue);
      expect(tester.getSemantics(find.text('Month')).getSemanticsData().flagsCollection.isSelected, Tristate.isFalse);
      handle.dispose();
    });

    testWidgets('disabled tabs ignore input', (tester) async {
      await tester.pumpWidget(harness(SizedBox(
        width: 300,
        child: AeroTabs<int>(
          value: 0,
          onChanged: null,
          tabs: const [AeroTab(value: 0, label: 'A'), AeroTab(value: 1, label: 'B')],
        ),
      )));
      await tester.tap(find.text('B'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('showAeroSheet', () {
    Widget opener({List<AeroSheetDetent> detents = const [AeroSheetDetent.content], bool dismissible = true, void Function(Object?)? onResult}) {
      return Builder(builder: (context) {
        return AeroButton('Open', onPressed: () async {
          final r = await showAeroSheet<String>(
            context: context,
            detents: detents,
            dismissible: dismissible,
            builder: (context) => Padding(
              padding: const EdgeInsets.all(16),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Seat 14A'),
                AeroButton('Choose', onPressed: () => Navigator.of(context).pop('14A')),
              ]),
            ),
          );
          onResult?.call(r);
        });
      });
    }

    testWidgets('opens from below and returns the popped value', (tester) async {
      Object? result = 'unset';
      await tester.pumpWidget(harness(opener(onResult: (r) => result = r)));
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump();
      final bottom = tester.view.physicalSize.height / tester.view.devicePixelRatio;
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.getTopLeft(find.text('Seat 14A')).dy, greaterThan(bottom - 160));
      await tester.pumpAndSettle();
      expect(find.text('Seat 14A'), findsOneWidget);
      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      expect(find.text('Seat 14A'), findsNothing);
      expect(result, '14A');
    });

    testWidgets('the scrim dismisses with null', (tester) async {
      Object? result = 'unset';
      await tester.pumpWidget(harness(opener(onResult: (r) => result = r)));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text('Seat 14A'), findsNothing);
      expect(result, isNull);
    });

    testWidgets('Escape dismisses', (tester) async {
      await tester.pumpWidget(harness(opener()));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Seat 14A'), findsNothing);
    });

    testWidgets('dragging down dismisses; a short drag springs back', (tester) async {
      await tester.pumpWidget(harness(opener()));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final rest = tester.getTopLeft(find.text('Seat 14A')).dy;
      await tester.drag(find.text('Seat 14A'), const Offset(0, 20));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Seat 14A')).dy, closeTo(rest, 0.5));
      await tester.drag(find.text('Seat 14A'), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(find.text('Seat 14A'), findsNothing);
    });

    testWidgets('non-dismissible sheets stay on scrim tap, Escape and drag', (tester) async {
      await tester.pumpWidget(harness(opener(dismissible: false)));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(20, 20));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.drag(find.text('Seat 14A'), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(find.text('Seat 14A'), findsOneWidget);
    });

    testWidgets('detents: rests at the first, a flick up reaches the next', (tester) async {
      await tester.pumpWidget(harness(opener(detents: const [AeroSheetDetent.medium, AeroSheetDetent.large])));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final medium = tester.getTopLeft(find.text('Seat 14A')).dy;
      await tester.fling(find.text('Seat 14A'), const Offset(0, -200), 1200);
      await tester.pumpAndSettle();
      final large = tester.getTopLeft(find.text('Seat 14A')).dy;
      expect(large, lessThan(medium - 100));
    });

    testWidgets('is a named route scope for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(opener()));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Sheet'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('works under reduced motion', (tester) async {
      await tester.pumpWidget(harness(opener(), systemReduceMotion: true));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Seat 14A'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Seat 14A'), findsNothing);
    });
  });
}
