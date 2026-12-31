import 'dart:ui' show Tristate;

import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// A button that runs [onPressed] with a context under the app's navigator.
Widget launcher(void Function(BuildContext context) onPressed, {bool reduce = false}) {
  return harness(
    Builder(builder: (context) => AeroButton('Open', onPressed: () => onPressed(context))),
    systemReduceMotion: reduce,
  );
}

void main() {
  group('showAeroDialog', () {
    Future<bool?>? result;

    Future<void> open(WidgetTester tester, {bool reduce = false, bool dismissible = true}) async {
      await tester.pumpWidget(launcher((context) {
        result = showAeroDialog<bool>(
          context: context,
          title: 'Cancel this trip?',
          message: 'Seats are released.',
          dismissible: dismissible,
          actions: const [
            AeroDialogAction('Keep', value: false),
            AeroDialogAction('Cancel trip', value: true, variant: AeroButtonVariant.destructive),
          ],
        );
      }, reduce: reduce));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    testWidgets('returns the chosen action', (tester) async {
      await open(tester);
      await tester.tap(find.text('Cancel trip'));
      await tester.pumpAndSettle();
      expect(await result, isTrue);
      expect(find.text('Cancel this trip?'), findsNothing);
    });

    testWidgets('Escape dismisses with null and names the route', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester);
      expect(find.bySemanticsLabel('Cancel this trip?'), findsWidgets);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(await result, isNull);
      expect(find.text('Cancel this trip?'), findsNothing);
      handle.dispose();
    });

    testWidgets('not dismissible: the scrim does nothing', (tester) async {
      await open(tester, dismissible: false);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Cancel this trip?'), findsOneWidget);
    });

    testWidgets('stacks actions at large text sizes', (tester) async {
      await tester.pumpWidget(AeroApp(
        theme: AeroThemeData.minimal(platform: TargetPlatform.iOS),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => AeroButton('Open', onPressed: () {
            showAeroDialog<void>(context: context, title: 'T', actions: const [AeroDialogAction('One'), AeroDialogAction('Two')]);
          }),
        ),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final one = tester.getCenter(find.text('One'));
      final two = tester.getCenter(find.text('Two'));
      expect((one.dy - two.dy).abs(), greaterThan(20));
      expect(tester.takeException(), isNull);
    });

    testWidgets('reduced motion: fades, never scales', (tester) async {
      await tester.pumpWidget(launcher((context) => showAeroDialog<void>(context: context, title: 'Hi'), reduce: true));
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.ancestor(of: find.text('Hi'), matching: find.byType(ScaleTransition)), findsNothing);
      expect(find.ancestor(of: find.text('Hi'), matching: find.byType(FadeTransition)), findsWidgets);
    });
  });

  group('showAeroToast', () {
    testWidgets('appears as a live region and leaves after its duration', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(launcher((context) => showAeroToast(context, 'Seat saved', duration: const Duration(seconds: 2))));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Seat saved'), findsOneWidget);
      final node = tester.getSemantics(find.text('Seat saved'));
      expect(node.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Seat saved'), findsNothing);
      handle.dispose();
    });

    testWidgets('older toasts are blank slivers of the front one’s size', (tester) async {
      var n = 0;
      await tester.pumpWidget(launcher((context) => showAeroToast(
            context,
            'Toast ${++n}',
            description: n == 2 ? null : 'A second line',
            duration: const Duration(minutes: 1),
          )));
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
      }
      final glass = find.byType(AeroGlass);
      final back = tester.getRect(glass.first), front = tester.getRect(glass.last);
      expect(back.width, lessThan(front.width));
      expect(back.bottom - front.bottom, closeTo(9, 0.5));
      final shown = tester.widget<Opacity>(find.ancestor(of: find.text('Toast 1'), matching: find.byType(Opacity)).first);
      expect(shown.opacity, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('holding it pauses the timer', (tester) async {
      await tester.pumpWidget(launcher((context) => showAeroToast(context, 'Hold me', duration: const Duration(seconds: 1))));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final g = await tester.startGesture(tester.getCenter(find.text('Hold me')));
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Hold me'), findsOneWidget);
      await g.up();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Hold me'), findsNothing);
    });

    testWidgets('swipe toward the edge dismisses', (tester) async {
      await tester.pumpWidget(launcher((context) => showAeroToast(context, 'Swipe me', duration: const Duration(minutes: 1))));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.fling(find.text('Swipe me'), const Offset(0, -80), 800);
      await tester.pumpAndSettle();
      expect(find.text('Swipe me'), findsNothing);
    });

    testWidgets('the action runs and closes the toast; three at most', (tester) async {
      final handle = tester.ensureSemantics();
      var undone = 0;
      var n = 0;
      await tester.pumpWidget(launcher((context) {
        n++;
        showAeroToast(context, 'Toast $n', actionLabel: 'Undo', onAction: () => undone++, duration: const Duration(minutes: 1));
      }));
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.text('Open'));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('Toast 1'), findsNothing);
      expect(find.text('Toast 4'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Undo').last);
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.text('Toast 4'), findsNothing);
      handle.dispose();
    });

    testWidgets('with a screen reader, toasts with an action wait', (tester) async {
      await tester.pumpWidget(AeroApp(
        theme: AeroThemeData.minimal(platform: TargetPlatform.iOS),
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(accessibleNavigation: true), child: child!),
        home: Builder(
          builder: (context) => AeroButton('Open', onPressed: () {
            showAeroToast(context, 'Stays', actionLabel: 'Undo', duration: const Duration(seconds: 1));
          }),
        ),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('Stays'), findsOneWidget);
    });
  });

  group('AeroNavBar', () {
    Widget bar({int value = 0, ValueChanged<int>? onChanged, AeroNavBarStyle style = AeroNavBarStyle.floating, EdgeInsets safe = EdgeInsets.zero}) {
      return AeroApp(
        theme: AeroThemeData.minimal(platform: TargetPlatform.iOS),
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(padding: safe), child: child!),
        home: Align(
          alignment: Alignment.bottomCenter,
          child: AeroNavBar<int>(
            value: value,
            onChanged: onChanged ?? (_) {},
            style: style,
            items: const [
              AeroNavItem(value: 0, icon: SizedBox.square(dimension: 24), label: 'Explore'),
              AeroNavItem(value: 1, icon: SizedBox.square(dimension: 24), label: 'Trips', badge: '2'),
              AeroNavItem(value: 2, icon: SizedBox.square(dimension: 24), label: 'Profile'),
            ],
          ),
        ),
      );
    }

    testWidgets('a tab bar of tabs; the badge is read with the label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(bar(value: 1));
      final trips = tester.getSemantics(find.text('Trips'));
      expect(trips.label, 'Trips, 2');
      expect(trips.getSemanticsData().flagsCollection.isSelected, Tristate.isTrue);
      expect(tester.getSemantics(find.text('Explore')).getSemanticsData().flagsCollection.isSelected, Tristate.isFalse);
      handle.dispose();
    });

    testWidgets('tapping a destination reports it', (tester) async {
      int? picked;
      await tester.pumpWidget(bar(onChanged: (v) => picked = v));
      await tester.tap(find.text('Profile'));
      expect(picked, 2);
    });

    testWidgets('sits above the home indicator', (tester) async {
      await tester.pumpWidget(bar(safe: const EdgeInsets.only(bottom: 34)));
      final bottom = tester.getBottomLeft(find.byType(AeroGlass)).dy;
      expect(bottom, lessThanOrEqualTo(844 - 34));
      await tester.pumpWidget(bar(style: AeroNavBarStyle.docked, safe: const EdgeInsets.only(bottom: 34)));
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(find.text('Trips')).dy, lessThan(844 - 34));
    });

    testWidgets('items meet the touch target and fit at 390 wide with large text', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(AeroApp(
        theme: AeroThemeData.minimal(platform: TargetPlatform.iOS),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Align(
          alignment: Alignment.bottomCenter,
          child: AeroNavBar<int>(value: 0, onChanged: (_) {}, items: const [
            AeroNavItem(value: 0, icon: SizedBox.square(dimension: 24), label: 'Explore'),
            AeroNavItem(value: 1, icon: SizedBox.square(dimension: 24), label: 'Trips'),
            AeroNavItem(value: 2, icon: SizedBox.square(dimension: 24), label: 'Saved'),
            AeroNavItem(value: 3, icon: SizedBox.square(dimension: 24), label: 'Profile'),
          ]),
        ),
      ));
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.text('Trips')).height, lessThanOrEqualTo(11 * 1.3 * 1.5));
      final item = find.ancestor(of: find.text('Trips'), matching: find.byType(AeroPressable));
      expect(tester.getSize(item).height, greaterThanOrEqualTo(44));
    });
  });
}
