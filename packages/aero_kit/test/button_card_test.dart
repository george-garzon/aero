import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

double scaleOf(WidgetTester tester, Finder f) {
  final t = tester.widget<Transform>(find.descendant(of: f, matching: find.byType(Transform)).first);
  return t.transform.storage[0]; // x scale (getMaxScaleOnAxis includes z, which stays 1)
}

void main() {
  group('AeroButton', () {
    testWidgets('calls onPressed on tap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(harness(AeroButton('Book', onPressed: () => taps++)));
      await tester.tap(find.text('Book'));
      expect(taps, 1);
    });

    testWidgets('springs down while held and back when released', (tester) async {
      await tester.pumpWidget(harness(AeroButton('Book', onPressed: () {})));
      final button = find.byType(AeroButton);
      final g = await tester.startGesture(tester.getCenter(button));
      await tester.pumpAndSettle();
      expect(scaleOf(tester, button), closeTo(0.97, 0.005));
      await g.up();
      await tester.pumpAndSettle();
      expect(scaleOf(tester, button), closeTo(1, 0.001));
    });

    testWidgets('reduced motion keeps the press but not the scale', (tester) async {
      var taps = 0;
      await tester.pumpWidget(harness(AeroButton('Book', onPressed: () => taps++), systemReduceMotion: true));
      final button = find.byType(AeroButton);
      final g = await tester.startGesture(tester.getCenter(button));
      await tester.pump(const Duration(milliseconds: 200));
      expect(scaleOf(tester, button), 1);
      await g.up();
      expect(taps, 1);
    });

    testWidgets('disabled: no callback, announced as disabled', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const AeroButton('Book', onPressed: null)));
      await tester.tap(find.text('Book'), warnIfMissed: false);
      expect(
        tester.getSemantics(find.byType(AeroButton)),
        matchesSemantics(isButton: true, hasEnabledState: true, isEnabled: false, label: 'Book', isFocusable: false),
      );
      handle.dispose();
    });

    testWidgets('loading: keeps its width, ignores presses, says it is busy', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      Widget app(bool loading) => harness(AeroButton('Pay now', loading: loading, onPressed: () => taps++));
      await tester.pumpWidget(app(false));
      final idle = tester.getSize(find.byType(AeroButton));
      await tester.pumpWidget(app(true));
      await tester.pump();
      expect(tester.getSize(find.byType(AeroButton)), idle);
      expect(find.byType(AeroSpinner), findsOneWidget);
      await tester.tap(find.byType(AeroButton));
      expect(taps, 0);
      expect(tester.getSemantics(find.byType(AeroButton)).getSemanticsData().hint, 'Loading');
      handle.dispose();
    });

    testWidgets('meets the minimum touch target even when small', (tester) async {
      await tester.pumpWidget(harness(AeroButton('Go', size: AeroButtonSize.sm, onPressed: () {})));
      final size = tester.getSize(find.byType(AeroButton));
      expect(size.height, greaterThanOrEqualTo(44));
      expect(size.width, greaterThanOrEqualTo(44));
      await tester.pumpWidget(harness(AeroButton('Go', size: AeroButtonSize.sm, onPressed: () {}),
          theme: AeroThemeData.minimal(platform: TargetPlatform.android)));
      await tester.pumpAndSettle(); // The theme animates; discrete values switch halfway.
      expect(tester.getSize(find.byType(AeroButton)).height, greaterThanOrEqualTo(48));
    });

    testWidgets('keyboard: focus with Tab, activate with Enter and Space', (tester) async {
      var taps = 0;
      await tester.pumpWidget(harness(AeroButton('Book', onPressed: () => taps++)));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(taps, 2);
    });

    testWidgets('long labels truncate instead of overflowing', (tester) async {
      await tester.pumpWidget(harness(SizedBox(
        width: 160,
        child: AeroButton('A very long label that cannot possibly fit in this button', expand: true, onPressed: () {}),
      )));
      expect(tester.takeException(), isNull);
      expect(tester.widget<Text>(find.textContaining('A very long')).overflow, TextOverflow.ellipsis);
    });

    testWidgets('large text scale does not overflow', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(harness(AeroButton('Continue', leading: const SizedBox.square(dimension: 16), onPressed: () {})));
      expect(tester.takeException(), isNull);
    });

    testWidgets('className overrides the variant', (tester) async {
      await tester.pumpWidget(harness(AeroButton('Go', className: 'bg-success', onPressed: () {}), systemReduceMotion: true));
      final container = tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
      expect((container.decoration! as BoxDecoration).color, AeroThemeData.minimal(platform: TargetPlatform.iOS).colors.success);
    });

    testWidgets('icon buttons require and expose a label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(AeroIconButton(
        icon: const SizedBox.square(dimension: 18),
        semanticLabel: 'Share trip',
        onPressed: () {},
      )));
      expect(find.bySemanticsLabel('Share trip'), findsOneWidget);
      handle.dispose();
    });
  });

  group('AeroCard', () {
    testWidgets('is a plain container without onPressed', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const AeroCard(child: Text('Lisbon'))));
      expect(find.byType(AeroPressable), findsNothing);
      expect(tester.getSemantics(find.text('Lisbon')).getSemanticsData().flagsCollection.isButton, isFalse);
      handle.dispose();
    });

    testWidgets('becomes one pressable button with onPressed', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(harness(AeroCard(onPressed: () => taps++, child: const Text('Lisbon'))));
      await tester.tap(find.text('Lisbon'));
      expect(taps, 1);
      expect(
        tester.getSemantics(find.byType(AeroCard)),
        matchesSemantics(isButton: true, label: 'Lisbon', hasTapAction: true, hasEnabledState: true, isEnabled: true, isFocusable: true, hasFocusAction: true),
      );
      handle.dispose();
    });

    testWidgets('variants change the surface', (tester) async {
      final theme = AeroThemeData.minimal(platform: TargetPlatform.iOS);
      await tester.pumpWidget(harness(const AeroCard(variant: AeroCardVariant.outlined, child: Text('x')), theme: theme));
      final deco = tester.widget<DecoratedBox>(find.descendant(of: find.byType(AeroCard), matching: find.byType(DecoratedBox))).decoration as BoxDecoration;
      expect(deco.border, isNotNull);
      expect(deco.color, theme.colors.surface);
    });
  });

  group('motion helpers', () {
    testWidgets('animateIn fades and slides in, then rests', (tester) async {
      await tester.pumpWidget(harness(const Text('Hi').animateIn(slide: 12)));
      final opacity = find.descendant(of: find.byType(AeroAnimateIn), matching: find.byType(Opacity));
      expect(tester.widget<Opacity>(opacity).opacity, lessThan(0.1));
      await tester.pumpAndSettle();
      expect(tester.widget<Opacity>(opacity).opacity, 1);
    });

    testWidgets('AeroAnimatedNumber counts up and announces only the final value', (tester) async {
      final handle = tester.ensureSemantics();
      Widget app(num v) => harness(AeroAnimatedNumber(value: v));
      await tester.pumpWidget(app(0));
      await tester.pumpWidget(app(12482));
      await tester.pump(const Duration(milliseconds: 200));
      final mid = tester.widget<Text>(find.byType(Text)).data!;
      expect(mid, isNot('12,482'));
      expect(find.bySemanticsLabel('12,482'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('12,482'), findsOneWidget);
      handle.dispose();
    });

    test('groupDigits', () {
      expect(AeroAnimatedNumber.groupDigits(1234567), '1,234,567');
      expect(AeroAnimatedNumber.groupDigits(-1234.5, 1), '-1,234.5');
      expect(AeroAnimatedNumber.groupDigits(12), '12');
    });

    testWidgets('pressed: styles apply inside a pressable', (tester) async {
      final theme = AeroThemeData.minimal(platform: TargetPlatform.iOS);
      await tester.pumpWidget(harness(
        AeroPressable(
          onPressed: () {},
          child: const AeroBox(key: Key('b'), className: 'bg-surface pressed:bg-subtle p-4', child: Text('x')),
        ),
        theme: theme,
      ));
      Color? bg() => (tester.widget<DecoratedBox>(find.descendant(of: find.byKey(const Key('b')), matching: find.byType(DecoratedBox)).first).decoration as BoxDecoration).color;
      expect(bg(), theme.colors.surface);
      final g = await tester.startGesture(tester.getCenter(find.byKey(const Key('b'))));
      await tester.pump(const Duration(milliseconds: 150));
      expect(bg(), theme.colors.subtle);
      await g.up();
      await tester.pumpAndSettle();
      expect(bg(), theme.colors.surface);
    });
  });
}
