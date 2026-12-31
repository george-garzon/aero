import 'dart:ui' show Tristate;

import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _items = [
  AeroNavItem(value: 0, icon: Icon(Icons.home_rounded), label: 'Today'),
  AeroNavItem(value: 1, icon: Icon(Icons.menu_book_rounded), label: 'Reading'),
  AeroNavItem(value: 2, icon: Icon(Icons.bar_chart_rounded), label: 'Trends'),
  AeroNavItem(value: 3, icon: Icon(Icons.event_note_rounded), label: 'Plans'),
];

/// A 390 × 844 screen with a list under the bar.
Future<void> _pump(
  WidgetTester tester, {
  AeroThemeData? theme,
  AeroNavBarStyle style = AeroNavBarStyle.floating,
  AeroNavBarTone tone = AeroNavBarTone.tinted,
  VoidCallback? onAdd,
  bool action = true,
  ValueChanged<int>? onChanged,
  ScrollController? scroll,
  int value = 0,
  double textScale = 1,
  bool reduce = false,
  bool rtl = false,
  String? className,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AeroApp(
    theme: theme ?? AeroThemeData.minimal(platform: TargetPlatform.iOS),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduce, textScaler: TextScaler.linear(textScale)),
      child: Directionality(textDirection: rtl ? TextDirection.rtl : TextDirection.ltr, child: child!),
    ),
    home: Stack(children: [
      ListView(controller: scroll, children: [
        for (var i = 0; i < 40; i++)
          Padding(padding: const EdgeInsets.all(8), child: AeroCard(child: AeroText('Entry $i'))),
      ]),
      Align(
        alignment: Alignment.bottomCenter,
        child: AeroNavBar<int>(
          value: value,
          onChanged: onChanged ?? (_) {},
          style: style,
          tone: tone,
          className: className,
          hideOnScroll: scroll,
          trailingAction: action ? AeroNavAction(icon: const Icon(Icons.add_rounded), semanticLabel: 'Add entry', onPressed: onAdd) : null,
          items: _items,
        ),
      ),
    ]),
  ));
}

final _add = find.bySemanticsLabel('Add entry');

/// The bar's glass and, when floating with an action, the circle's.
Finder get _glass => find.descendant(of: find.byType(AeroNavBar<int>), matching: find.byType(AeroGlass));

BoxDecoration _pill(WidgetTester tester) => tester
    .widget<DecoratedBox>(find
        .descendant(
          of: find.descendant(of: find.byType(AeroNavBar<int>), matching: find.byType(Positioned)),
          matching: find.byType(DecoratedBox),
        )
        .first)
    .decoration as BoxDecoration;

void main() {
  testWidgets('floating: a circle of the bar\'s height and glass, 8 px after it', (tester) async {
    await _pump(tester, onAdd: () {}, className: 'glass-thin bg-accent');
    expect(_glass, findsNWidgets(2));
    final bar = tester.getRect(_glass.first);
    final circle = tester.getRect(_glass.last);
    expect(circle.size, const Size.square(AeroNavBar.barHeight));
    expect(circle.top, bar.top);
    expect(circle.height, bar.height);
    expect(circle.left - bar.right, 8);
    expect(bar.left, 16);
    expect(circle.right, 390 - 16);
    final a = tester.widget<AeroGlass>(_glass.first);
    final b = tester.widget<AeroGlass>(_glass.last);
    expect((b.material, b.tint, b.shadow, b.borderRadius), (a.material, a.tint, a.shadow, a.borderRadius));
  });

  testWidgets('without the action the bar is one full-width surface', (tester) async {
    await _pump(tester, action: false);
    expect(_glass, findsOneWidget);
    expect(tester.getRect(_glass), const Rect.fromLTWH(16, 844 - 12 - AeroNavBar.barHeight, 358, AeroNavBar.barHeight));
  });

  testWidgets('docked: a round button inside the bar, at its end', (tester) async {
    var taps = 0;
    await _pump(tester, style: AeroNavBarStyle.docked, onAdd: () => taps++);
    expect(_glass, findsOneWidget);
    final bar = tester.getRect(_glass);
    final button = tester.getRect(_add);
    expect(bar.width, 390);
    expect(bar.height, AeroNavBar.barHeight);
    expect(button.width, button.height);
    expect(button.shortestSide, greaterThanOrEqualTo(48));
    expect(button.right, 390 - 12);
    expect(button.center.dy, bar.center.dy);
    expect(button.left, greaterThan(tester.getRect(find.text('Plans')).right));
    await tester.tap(_add);
    expect(taps, 1);
  });

  testWidgets('right-to-left puts it on the left', (tester) async {
    for (final style in AeroNavBarStyle.values) {
      await _pump(tester, style: style, rtl: true, onAdd: () {});
      await tester.pumpAndSettle();
      expect(tester.getRect(_add).right, lessThan(tester.getRect(find.text('Plans')).left), reason: '$style');
      expect(tester.getCenter(find.text('Plans')).dx, lessThan(tester.getCenter(find.text('Today')).dx));
    }
  });

  testWidgets('is a labelled button outside the tab bar, never selected', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    int? picked;
    await _pump(tester, onAdd: () => taps++, onChanged: (v) => picked = v);
    final node = tester.getSemantics(_add);
    final data = node.getSemanticsData();
    expect(data.label, 'Add entry');
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.flagsCollection.isSelected, Tristate.none);
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    for (var p = node.parent; p != null; p = p.parent) {
      expect(p.role, isNot(SemanticsRole.tabBar));
    }
    await tester.tap(_add);
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(picked, isNull);
    expect(tester.getSemantics(find.text('Today')).getSemanticsData().flagsCollection.isSelected, Tristate.isTrue);
    handle.dispose();
  });

  testWidgets('a null onPressed disables it', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    final data = tester.getSemantics(_add).getSemanticsData();
    expect(data.flagsCollection.isEnabled, Tristate.isFalse);
    expect(data.hasAction(SemanticsAction.tap), isFalse);
    handle.dispose();
  });

  testWidgets('arrow keys reach it from the last item; Enter and Space press it; focus shows', (tester) async {
    for (final style in AeroNavBarStyle.values) {
      var taps = 0;
      await tester.pumpWidget(const SizedBox());
      await _pump(tester, style: style, onAdd: () => taps++);
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      final ring = find.descendant(
        of: _add,
        matching: find.byWidgetPredicate(
          (w) => w is DecoratedBox && w.position == DecorationPosition.foreground && (w.decoration as BoxDecoration).border != null,
        ),
      );
      expect(ring, findsOneWidget, reason: '$style');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(taps, 2, reason: '$style');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(ring, findsNothing);
    }
  });

  testWidgets('hides and returns with the bar, and is out of reach while hidden', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    var taps = 0;
    await _pump(tester, scroll: scroll, onAdd: () => taps++);
    final shown = tester.getRect(_glass.last);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.getRect(_glass.last).top, greaterThanOrEqualTo(844));
    expect(tester.getRect(_glass.last).top, tester.getRect(_glass.first).top);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(taps, 0);
    await tester.drag(find.byType(ListView), const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(tester.getRect(_glass.last).top, closeTo(shown.top, 0.5));
  });

  testWidgets('reduced motion: no press scale, hides at once', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await _pump(tester, scroll: scroll, reduce: true, onAdd: () {});
    final rect = tester.getRect(_glass.last);
    final press = await tester.startGesture(rect.center);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getRect(_glass.last), rect);
    await press.up();
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pump();
    expect(tester.getRect(_glass.last).top, greaterThanOrEqualTo(844));
  });

  test('a centre and a trailing action together are refused', () {
    const action = AeroNavAction(icon: SizedBox(), semanticLabel: 'Add', onPressed: null);
    expect(
      () => AeroNavBar<int>(value: 0, onChanged: (_) {}, items: _items, centerAction: action, trailingAction: action),
      throwsAssertionError,
    );
  });

  testWidgets('neutral tone: grey pill, ink items, small semibold labels; tinted: accent pill, faded items', (tester) async {
    final theme = AeroThemeData.logbook(platform: TargetPlatform.iOS);
    final c = theme.colors;
    TextStyle label(String s) => tester.widget<Text>(find.text(s)).style!;

    await _pump(tester, theme: theme, tone: AeroNavBarTone.neutral, onAdd: () {});
    expect(_pill(tester).color, c.foreground.withValues(alpha: 0.1));
    expect(label('Today').color, c.accent);
    expect(label('Trends').color, c.foreground);
    expect(label('Trends').fontWeight, FontWeight.w600);
    expect(label('Trends').fontSize, inInclusiveRange(10, 11));

    await _pump(tester, theme: theme, onAdd: () {});
    await tester.pumpAndSettle();
    expect(_pill(tester).color, c.accent.withValues(alpha: 0.12));
    expect(label('Trends').color, c.foreground.withValues(alpha: 0.75));
    expect(label('Trends').fontWeight, FontWeight.w500);
    expect(label('Trends').fontSize, 10);
  });

  testWidgets('neutral pill stays inside the bar while it stretches', (tester) async {
    Future<void> at(int v) => _pump(tester, tone: AeroNavBarTone.neutral, value: v, onAdd: () {});
    await at(0);
    await at(3);
    final pill = find.descendant(of: find.byType(AeroNavBar<int>), matching: find.byType(Positioned)).at(1);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final r = tester.getRect(pill);
      final bar = tester.getRect(_glass.first);
      expect(r.left, greaterThanOrEqualTo(bar.left + 3.99));
      expect(r.right, lessThanOrEqualTo(bar.right - 3.99));
    }
  });

  testWidgets('renders in every look at 390 wide', (tester) async {
    const ios = TargetPlatform.iOS;
    for (final style in AeroNavBarStyle.values) {
      for (final (theme, scale) in [
        (AeroThemeData.logbook(platform: ios), 1.0),
        (AeroThemeData.logbook(brightness: Brightness.dark, platform: ios), 1.0),
        (AeroThemeData.native(platform: ios), 1.5),
      ]) {
        await _pump(tester, theme: theme, textScale: scale, style: style, tone: AeroNavBarTone.neutral, onAdd: () {});
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });
}
