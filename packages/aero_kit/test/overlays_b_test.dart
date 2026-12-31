import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

final _theme = AeroThemeData.minimal(platform: TargetPlatform.iOS);

/// A button that runs [onPressed] with a context under the app's navigator.
Widget launcher(void Function(BuildContext context) onPressed, {bool reduce = false}) {
  return harness(
    Builder(builder: (context) => AeroButton('Open', onPressed: () => onPressed(context))),
    systemReduceMotion: reduce,
  );
}

/// Pumps one frame (so tickers start) and then [ms] of time.
Future<void> settle(WidgetTester tester, [int ms = 800]) async {
  // The sheet measures itself in the first frame and starts its spring in the next.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(Duration(milliseconds: ms));
}

/// The private painter of the first CustomPaint under [of], read dynamically.
dynamic painterUnder(WidgetTester tester, Finder of) {
  final paints = tester.widgetList<CustomPaint>(find.descendant(of: of, matching: find.byType(CustomPaint)));
  return paints.firstWhere((p) => p.painter != null).painter;
}

Color? textColor(WidgetTester tester, String text) => tester.widget<Text>(find.text(text)).style?.color;

void main() {
  group('showAeroActionSheet', () {
    Future<String?>? result;
    var copied = 0;

    Future<void> open(WidgetTester tester, {bool reduce = false, bool glass = true, int count = 3}) async {
      copied = 0;
      await tester.pumpWidget(launcher((context) {
        result = showAeroActionSheet<String>(
          context: context,
          title: 'Share itinerary',
          message: 'Lisbon to Tokyo',
          glass: glass,
          actions: [
            AeroDialogAction('Copy link', value: 'link', onPressed: () => copied++),
            for (var i = 1; i < count - 1; i++) AeroDialogAction('Option $i', value: 'o$i'),
            const AeroDialogAction('Stop sharing', value: 'stop', variant: AeroButtonVariant.destructive),
          ],
          cancel: const AeroDialogAction('Cancel'),
        );
      }, reduce: reduce));
      await tester.tap(find.text('Open'));
      await settle(tester);
    }

    testWidgets('returns the chosen value after running onPressed', (tester) async {
      await open(tester);
      expect(find.text('Share itinerary'), findsOneWidget);
      await tester.tap(find.text('Copy link'));
      await settle(tester);
      expect(await result, 'link');
      expect(copied, 1);
      expect(find.text('Share itinerary'), findsNothing);
    });

    testWidgets('cancel returns null; the scrim dismisses', (tester) async {
      await open(tester);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(await result, isNull);
      await open(tester);
      await tester.tapAt(const Offset(10, 10));
      await settle(tester);
      expect(await result, isNull);
      expect(find.text('Cancel'), findsNothing);
    });

    testWidgets('title is a header; destructive is tinted; rows meet the touch target', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester);
      expect(tester.getSemantics(find.text('Share itinerary')), matchesSemantics(label: 'Share itinerary', isHeader: true));
      expect(textColor(tester, 'Stop sharing'), _theme.colors.destructive);
      expect(textColor(tester, 'Copy link'), _theme.colors.accent);
      for (final label in ['Copy link', 'Stop sharing', 'Cancel']) {
        final row = find.ancestor(of: find.text(label), matching: find.byType(AeroPressable)).first;
        expect(tester.getSize(row).height, greaterThanOrEqualTo(_theme.minTouchTarget));
      }
      handle.dispose();
    });

    testWidgets('many actions scroll; cancel stays on screen', (tester) async {
      await open(tester, count: 30);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(tester.getBottomLeft(find.text('Cancel')).dy, lessThanOrEqualTo(600));
      await tester.scrollUntilVisible(find.text('Stop sharing'), 200, scrollable: find.byType(Scrollable).last);
      await tester.pump();
      await tester.tap(find.text('Stop sharing'));
      await settle(tester);
      expect(await result, 'stop');
    });

    testWidgets('keyboard: Tab to an action, Enter chooses it', (tester) async {
      await open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(await result, isNotNull);
    });

    testWidgets('Escape dismisses', (tester) async {
      await open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(await result, isNull);
    });

    testWidgets('glass sheet by default, solid when glass is false', (tester) async {
      await open(tester);
      expect(find.ancestor(of: find.text('Copy link'), matching: find.byType(AeroGlass)), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      await open(tester, glass: false);
      expect(find.ancestor(of: find.text('Copy link'), matching: find.byType(AeroGlass)), findsNothing);
    });

    testWidgets('reduced motion: opens and returns a value', (tester) async {
      await open(tester, reduce: true);
      expect(find.text('Copy link'), findsOneWidget);
      await tester.tap(find.text('Stop sharing'));
      await settle(tester);
      expect(await result, 'stop');
      expect(tester.takeException(), isNull);
    });
  });

  group('AeroAlert', () {
    testWidgets('info uses accent; tone is read before the title', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const SizedBox(
        width: 340,
        child: AeroAlert(
          tone: AeroAlertTone.info,
          icon: SizedBox(key: Key('icon'), width: 10, height: 10),
          title: 'Check-in opens at 09:00',
          description: 'We will remind you.',
        ),
      )));
      await settle(tester);
      final icon = tester.element(find.byKey(const Key('icon')));
      expect(IconTheme.of(icon).color, _theme.colors.accent);
      expect(find.bySemanticsLabel(RegExp('^Info, Check-in opens at 09:00')), findsOneWidget);
      handle.dispose();
    });

    testWidgets('grows in with size + fade; reduced motion fades only', (tester) async {
      await tester.pumpWidget(harness(const SizedBox(width: 340, child: AeroAlert(title: 'Offline'))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final size = tester.widget<SizeTransition>(find.byType(SizeTransition));
      expect(size.sizeFactor.value, inExclusiveRange(0, 1));
      await settle(tester);
      expect(size.sizeFactor.value, 1);

      await tester.pumpWidget(harness(const SizedBox(width: 340, child: AeroAlert(key: Key('r'), title: 'Offline')),
          systemReduceMotion: true));
      await tester.pump();
      expect(find.descendant(of: find.byKey(const Key('r')), matching: find.byType(SizeTransition)), findsNothing);
      expect(find.descendant(of: find.byKey(const Key('r')), matching: find.byType(FadeTransition)), findsWidgets);
      await settle(tester);
    });

    testWidgets('dismiss is a real, full-size pressable; onDismiss runs after the collapse', (tester) async {
      final handle = tester.ensureSemantics();
      var dismissed = 0;
      await tester.pumpWidget(harness(SizedBox(
        width: 340,
        child: AeroAlert(title: 'Delayed', tone: AeroAlertTone.warning, onDismiss: () => dismissed++),
      )));
      await settle(tester);
      final button = find.ancestor(of: find.bySemanticsLabel('Dismiss'), matching: find.byType(AeroPressable)).first;
      expect(tester.getSize(button).width, greaterThanOrEqualTo(_theme.minTouchTarget));
      expect(tester.getSize(button).height, greaterThanOrEqualTo(_theme.minTouchTarget));
      expect(tester.getSemantics(find.bySemanticsLabel('Dismiss')), matchesSemantics(label: 'Dismiss', isButton: true, hasTapAction: true, isEnabled: true, hasEnabledState: true, isFocusable: true, hasFocusAction: true));
      await tester.tap(button);
      await tester.pump();
      expect(dismissed, 0);
      await settle(tester);
      expect(dismissed, 1);
      handle.dispose();
    });

    testWidgets('dismiss works from the keyboard', (tester) async {
      var dismissed = 0;
      await tester.pumpWidget(harness(SizedBox(
        width: 340,
        child: AeroAlert(title: 'Delayed', animateIn: false, onDismiss: () => dismissed++),
      )));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(dismissed, 1);
    });

    testWidgets('liveRegion is set when asked', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const SizedBox(
        width: 340,
        child: AeroAlert(title: 'Payment failed', tone: AeroAlertTone.destructive, liveRegion: true),
      )));
      await settle(tester);
      final node = tester.getSemantics(find.bySemanticsLabel('Error, Payment failed'));
      var n = node as SemanticsNode?;
      var live = false;
      while (n != null) {
        if (n.getSemanticsData().flagsCollection.isLiveRegion) live = true;
        n = n.parent;
      }
      expect(live, isTrue);
      handle.dispose();
    });

    testWidgets('every variant and tone renders, at 1.5x text', (tester) async {
      await tester.pumpWidget(harness(MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
        child: SizedBox(
          width: 340,
          child: SingleChildScrollView(
            child: Column(children: [
              for (final v in AeroAlertVariant.values)
                for (final t in AeroAlertTone.values)
                  AeroAlert(title: '${v.name} ${t.name}', description: 'Details', variant: v, tone: t, onDismiss: () {}),
            ]),
          ),
        ),
      )));
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('progress', () {
    test('semantic value moves in 10% steps', () {
      expect(aeroProgressSemanticValue(0), '0%');
      expect(aeroProgressSemanticValue(0.43), '40%');
      expect(aeroProgressSemanticValue(0.499), '40%');
      expect(aeroProgressSemanticValue(0.999), '90%');
      expect(aeroProgressSemanticValue(1), '100%');
    });

    testWidgets('AeroProgress: progress-bar role and value', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const SizedBox(width: 300, child: AeroProgress(value: 0.43, semanticLabel: 'Uploading'))));
      await settle(tester);
      final data = tester.getSemantics(find.byType(AeroProgress)).getSemanticsData();
      expect(data.label, 'Uploading');
      expect(data.value, '40%');
      expect(data.role, SemanticsRole.progressBar);
      handle.dispose();
    });

    Widget bar(double? v, {bool reduce = false}) =>
        harness(SizedBox(width: 300, child: AeroProgress(value: v)), systemReduceMotion: reduce);

    testWidgets('springs to a new value', (tester) async {
      await tester.pumpWidget(bar(0.2));
      await settle(tester);
      await tester.pumpWidget(bar(0.8));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final mid = painterUnder(tester, find.byType(AeroProgress)).end as double;
      expect(mid, inExclusiveRange(0.2, 0.8));
      await tester.pump(const Duration(milliseconds: 1200));
      expect(painterUnder(tester, find.byType(AeroProgress)).end as double, closeTo(0.8, 0.01));
    });

    testWidgets('reduced motion: jumps to the value', (tester) async {
      await tester.pumpWidget(bar(0.2, reduce: true));
      await settle(tester);
      await tester.pumpWidget(bar(0.8, reduce: true));
      await tester.pump();
      expect(painterUnder(tester, find.byType(AeroProgress)).end, 0.8);
    });

    testWidgets('indeterminate sweeps; reduced motion pulses in place', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(bar(null));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final a = painterUnder(tester, find.byType(AeroProgress)).start as double;
      await tester.pump(const Duration(milliseconds: 400));
      final b = painterUnder(tester, find.byType(AeroProgress)).start as double;
      expect(a, isNot(b));
      expect(tester.getSemantics(find.byType(AeroProgress)).getSemanticsData().role, SemanticsRole.loadingSpinner);

      await tester.pumpWidget(bar(null, reduce: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final p1 = painterUnder(tester, find.byType(AeroProgress));
      expect(p1.start, 0);
      expect(p1.end, 1);
      final alpha1 = (p1.fill as Color).a;
      await tester.pump(const Duration(milliseconds: 600));
      final p2 = painterUnder(tester, find.byType(AeroProgress));
      expect(p2.start, 0);
      expect((p2.fill as Color).a, isNot(alpha1));
      handle.dispose();
    });

    testWidgets('ring: center child, springs, indeterminate', (tester) async {
      Widget ring(double? v) => harness(AeroProgressRing(value: v, size: AeroProgressSize.lg, child: const Text('40%')));
      await tester.pumpWidget(ring(0));
      await settle(tester);
      expect(find.text('40%'), findsOneWidget);
      expect(tester.getSize(find.byType(AeroProgressRing)), const Size.square(72));
      await tester.pumpWidget(ring(0.4));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(painterUnder(tester, find.byType(AeroProgressRing)).sweep as double, inExclusiveRange(0, 0.4));
      await tester.pump(const Duration(milliseconds: 1200));
      expect(painterUnder(tester, find.byType(AeroProgressRing)).sweep as double, closeTo(0.4, 0.01));
      await tester.pumpWidget(ring(null));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      final t1 = painterUnder(tester, find.byType(AeroProgressRing)).startTurn as double;
      await tester.pump(const Duration(milliseconds: 200));
      expect(painterUnder(tester, find.byType(AeroProgressRing)).startTurn, isNot(t1));
    });

    testWidgets('segmented: step semantics and sequential fill', (tester) async {
      final handle = tester.ensureSemantics();
      Widget seg(int v) => harness(SizedBox(width: 300, child: AeroSegmentedProgress(count: 5, value: v, semanticLabel: 'Checkout')));
      await tester.pumpWidget(seg(2));
      await settle(tester);
      expect(tester.getSemantics(find.byType(AeroSegmentedProgress)), matchesSemantics(label: 'Checkout', value: 'Step 2 of 5'));
      final painters = tester
          .widgetList<CustomPaint>(find.descendant(of: find.byType(AeroSegmentedProgress), matching: find.byType(CustomPaint)))
          .where((p) => p.painter != null)
          .map((p) => (p.painter as dynamic).end as double)
          .toList();
      expect(painters, [1, 1, 0, 0, 0]);
      await tester.pumpWidget(seg(4));
      await tester.pump();
      expect(tester.takeException(), isNull);
      handle.dispose();
    });

    testWidgets('meter: color follows thresholds', (tester) async {
      Widget meter(double v) => harness(SizedBox(width: 300, child: AeroMeter(value: v, max: 100)));
      Future<Color> fillAt(double v) async {
        await tester.pumpWidget(meter(v));
        await settle(tester, 1500);
        return painterUnder(tester, find.byType(AeroMeter)).fill as Color;
      }

      expect(await fillAt(40), _theme.colors.success);
      expect(await fillAt(80), _theme.colors.warning);
      expect(await fillAt(95), _theme.colors.destructive);
      expect(const AeroMeter(value: 0.5).colorFor(0.75), AeroColor.warning);
    });
  });

  group('AeroEmptyState', () {
    testWidgets('title is a header; actions work', (tester) async {
      final handle = tester.ensureSemantics();
      var planned = 0;
      await tester.pumpWidget(harness(AeroEmptyState(
        title: 'No trips yet',
        description: 'Trips you book appear here.',
        action: AeroButton('Plan a trip', onPressed: () => planned++),
      )));
      await settle(tester);
      expect(tester.getSemantics(find.text('No trips yet')), matchesSemantics(label: 'No trips yet', isHeader: true));
      await tester.tap(find.text('Plan a trip'));
      expect(planned, 1);
      handle.dispose();
    });

    testWidgets('scrolls at 1.5x text in a short space', (tester) async {
      await tester.pumpWidget(harness(MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
        child: SizedBox(
          width: 320,
          height: 220,
          child: AeroEmptyState(
            icon: const SizedBox(width: 20, height: 20),
            title: 'Could not load your trips',
            description: 'Check your connection and try again. Saved trips are still available offline.',
            variant: AeroEmptyStateVariant.error,
            action: AeroButton('Try again', onPressed: () {}),
            secondaryAction: AeroButton('Open saved', variant: AeroButtonVariant.ghost, onPressed: () {}),
          ),
        ),
      )));
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Open saved'), 80, scrollable: find.byType(Scrollable));
      expect(find.text('Open saved').hitTestable(), findsOneWidget);
    });

    testWidgets('card and error variants render; reduced motion', (tester) async {
      for (final v in AeroEmptyStateVariant.values) {
        await tester.pumpWidget(harness(
          SizedBox(width: 340, child: AeroEmptyState(title: v.name, variant: v, icon: const SizedBox(key: Key('i')))),
          systemReduceMotion: true,
        ));
        await settle(tester);
        expect(find.text(v.name), findsOneWidget);
        if (v == AeroEmptyStateVariant.error) {
          expect(IconTheme.of(tester.element(find.byKey(const Key('i')))).color, _theme.colors.destructive);
        }
      }
      expect(tester.takeException(), isNull);
    });
  });
}
