import 'dart:ui' show Tristate;

import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/gestures.dart';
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
  await tester.pump();
  await tester.pump(Duration(milliseconds: ms));
}

/// Records haptic calls sent to the platform.
List<String> _recordHaptics(WidgetTester tester) {
  final calls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') calls.add(call.arguments as String);
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return calls;
}

/// Holds a value the way an app would.
class _Host<V> extends StatefulWidget {
  const _Host({required this.initial, required this.build});
  final V initial;
  final Widget Function(V value, ValueChanged<V> onChanged) build;

  @override
  State<_Host<V>> createState() => _HostState<V>();
}

class _HostState<V> extends State<_Host<V>> {
  late V value = widget.initial;

  @override
  Widget build(BuildContext context) => widget.build(value, (v) => setState(() => value = v));
}

void _keyboardMode() {
  FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
  addTearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);
}

void main() {
  // ── Placement ───────────────────────────────────────────────────────────
  group('aeroPlaceAnchored', () {
    const bounds = Rect.fromLTWH(12, 12, 376, 820);

    test('sits below the anchor, centered, by default', () {
      final p = aeroPlaceAnchored(anchor: const Rect.fromLTWH(150, 100, 100, 40), size: const Size(200, 100), bounds: bounds);
      expect(p.side, AeroPlacement.below);
      expect(p.rect, const Rect.fromLTWH(100, 148, 200, 100));
      expect(p.origin, const Alignment(0, -1));
    });

    test('flips above when there is no room below', () {
      final p = aeroPlaceAnchored(anchor: const Rect.fromLTWH(150, 780, 100, 40), size: const Size(200, 100), bounds: bounds);
      expect(p.side, AeroPlacement.above);
      expect(p.rect.bottom, 772);
    });

    test('keeps the preferred side when the other has less room', () {
      final p = aeroPlaceAnchored(
        anchor: const Rect.fromLTWH(150, 60, 100, 40),
        size: const Size(200, 100),
        bounds: bounds,
        placement: AeroPlacement.above,
      );
      expect(p.side, AeroPlacement.below);
      final q = aeroPlaceAnchored(
        anchor: const Rect.fromLTWH(150, 400, 100, 40),
        size: const Size(200, 100),
        bounds: bounds,
        placement: AeroPlacement.above,
      );
      expect(q.side, AeroPlacement.above);
    });

    test('clamps into the bounds and moves the origin towards the anchor', () {
      final p = aeroPlaceAnchored(anchor: const Rect.fromLTWH(0, 100, 40, 40), size: const Size(200, 100), bounds: bounds);
      expect(p.rect.left, 12);
      expect(p.origin.x, lessThan(0));
    });

    test('start and end follow the text direction', () {
      const anchor = Rect.fromLTWH(180, 400, 40, 40);
      const size = Size(100, 60);
      final ltr = aeroPlaceAnchored(anchor: anchor, size: size, bounds: bounds, placement: AeroPlacement.start);
      expect(ltr.rect.right, lessThanOrEqualTo(anchor.left));
      final rtl = aeroPlaceAnchored(
        anchor: anchor,
        size: size,
        bounds: bounds,
        placement: AeroPlacement.start,
        textDirection: TextDirection.rtl,
      );
      expect(rtl.rect.left, greaterThanOrEqualTo(anchor.right));
      expect(rtl.direction(TextDirection.rtl), const Offset(1, 0));
    });

    test('bounds leave out the safe area and the keyboard', () {
      final b = aeroAnchoredBounds(
        const Size(400, 800),
        padding: const EdgeInsets.only(top: 40, bottom: 30),
        viewInsets: const EdgeInsets.only(bottom: 300),
        margin: 10,
      );
      expect(b, const Rect.fromLTRB(10, 50, 390, 490));
      final c = aeroAnchoredConstraints(anchor: const Rect.fromLTWH(0, 100, 10, 10), bounds: b);
      expect(c.maxHeight, 490 - 110 - 8);
    });
  });

  // ── Popover ─────────────────────────────────────────────────────────────
  group('showAeroPopover', () {
    Future<String?>? result;

    Future<void> open(WidgetTester tester, {bool reduce = false, bool glass = true}) async {
      await tester.pumpWidget(launcher((context) {
        result = showAeroPopover<String>(
          context: context,
          glass: glass,
          semanticLabel: 'Fare details',
          builder: (context) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Base fare 412'),
              AeroButton('Keep', onPressed: () => Navigator.of(context).pop('keep')),
            ],
          ),
        );
      }, reduce: reduce));
      await tester.tap(find.text('Open'));
      await settle(tester);
    }

    testWidgets('appears below its trigger and resolves with the popped value', (tester) async {
      await open(tester);
      expect(tester.getTopLeft(find.text('Base fare 412')).dy, greaterThan(tester.getBottomLeft(find.text('Open')).dy));
      await tester.tap(find.text('Keep'));
      await settle(tester);
      expect(await result, 'keep');
      expect(find.text('Base fare 412'), findsNothing);
    });

    testWidgets('tapping outside and Escape dismiss it', (tester) async {
      await open(tester);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      expect(await result, isNull);
      expect(find.text('Base fare 412'), findsNothing);

      await tester.tap(find.text('Open'));
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.text('Base fare 412'), findsNothing);
    });

    testWidgets('names its route for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester);
      expect(
        tester.getSemantics(find.text('Base fare 412')),
        isA<SemanticsNode>(),
      );
      expect(find.bySemanticsLabel('Fare details'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('glass by default, an elevated panel when glass is false', (tester) async {
      await open(tester);
      expect(find.ancestor(of: find.text('Base fare 412'), matching: find.byType(AeroGlass)), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      await open(tester, glass: false);
      expect(find.ancestor(of: find.text('Base fare 412'), matching: find.byType(AeroGlass)), findsNothing);
    });

    testWidgets('springs in from small; reduced motion starts at full size', (tester) async {
      await open(tester);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.widget<AeroAnchoredLayout>(find.byType(AeroAnchoredLayout)).scale, lessThan(1));

      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      await open(tester, reduce: true);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.widget<AeroAnchoredLayout>(find.byType(AeroAnchoredLayout)).scale, 1);
    });
  });

  // ── Menu ────────────────────────────────────────────────────────────────
  group('showAeroMenu', () {
    Future<String?>? result;
    var shared = 0;

    Future<void> open(WidgetTester tester, {AeroHaptic haptic = AeroHaptic.none}) async {
      shared = 0;
      await tester.pumpWidget(launcher((context) {
        result = showAeroMenu<String>(
          context: context,
          haptic: haptic,
          items: [
            AeroMenuItem(label: 'Share trip', value: 'share', onSelected: () => shared++),
            const AeroMenuItem(label: 'Duplicate', value: 'dup', selected: true),
            const AeroMenuItem(label: 'Archive', value: 'archive', enabled: false),
            const AeroMenuDivider(),
            const AeroMenuItem(label: 'Cancel trip', value: 'cancel', destructive: true),
          ],
        );
      }));
      await tester.tap(find.text('Open'));
      await settle(tester);
    }

    testWidgets('tapping an item resolves its value and runs onSelected', (tester) async {
      await open(tester);
      await tester.tap(find.text('Share trip'));
      await settle(tester);
      expect(await result, 'share');
      expect(shared, 1);
      expect(find.text('Share trip'), findsNothing);
    });

    testWidgets('disabled items do nothing; outside dismisses with null', (tester) async {
      await open(tester);
      await tester.tap(find.text('Archive'), warnIfMissed: false);
      await settle(tester);
      expect(find.text('Archive'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      expect(await result, isNull);
    });

    testWidgets('press and slide: the item under the finger on lift is chosen', (tester) async {
      final haptics = _recordHaptics(tester);
      await open(tester, haptic: AeroHaptic.light);
      final g = await tester.startGesture(tester.getCenter(find.text('Share trip')));
      await tester.pump();
      await g.moveTo(tester.getCenter(find.text('Duplicate')));
      await tester.pump();
      await g.moveTo(tester.getCenter(find.text('Cancel trip')));
      await tester.pump();
      await g.up();
      await settle(tester);
      expect(await result, 'cancel');
      expect(haptics, contains('HapticFeedbackType.selectionClick'));
      expect(haptics.last, 'HapticFeedbackType.lightImpact');
    });

    testWidgets('keyboard: arrows skip disabled items, Enter chooses', (tester) async {
      _keyboardMode();
      await open(tester);
      // The selected item has focus first.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(await result, 'cancel');
    });

    testWidgets('keyboard: Home, End and Escape', (tester) async {
      _keyboardMode();
      await open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await settle(tester);
      expect(await result, 'share');

      await tester.tap(find.text('Open'));
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.text('Share trip'), findsNothing);
    });

    testWidgets('semantics, colors and touch targets', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester);
      expect(
        tester.getSemantics(find.text('Duplicate')),
        matchesSemantics(
          label: 'Duplicate',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasSelectedState: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
      expect(tester.getSemantics(find.text('Archive')).flagsCollection.isEnabled, Tristate.isFalse);
      expect(textColor(tester, 'Cancel trip'), _theme.colors.destructive);
      final row = find.ancestor(of: find.text('Share trip'), matching: find.byType(AnimatedContainer)).first;
      expect(tester.getSize(row).height, greaterThanOrEqualTo(_theme.minTouchTarget));
      handle.dispose();
    });
  });

  group('AeroDropdown', () {
    Widget dropdown({ValueChanged<String>? spy, bool enabled = true, AeroDropdownVariant variant = AeroDropdownVariant.field}) =>
        harness(SizedBox(
          width: 300,
          child: _Host<String?>(
            initial: null,
            build: (v, on) => AeroDropdown<String>(
              label: 'Sort by',
              value: v,
              variant: variant,
              items: const [
                AeroMenuItem(label: 'Price', value: 'price'),
                AeroMenuItem(label: 'Departure', value: 'departure'),
              ],
              onChanged: enabled
                  ? (x) {
                      spy?.call(x);
                      on(x);
                    }
                  : null,
            ),
          ),
        ));

    testWidgets('shows the placeholder, opens a menu, and shows the choice', (tester) async {
      String? got;
      await tester.pumpWidget(dropdown(spy: (v) => got = v));
      expect(find.text('Select'), findsOneWidget);
      await tester.tap(find.text('Select'));
      await settle(tester);
      await tester.tap(find.text('Departure'));
      await settle(tester);
      expect(got, 'departure');
      expect(find.text('Departure'), findsOneWidget);

      // The current value is checked when it opens again.
      await tester.tap(find.text('Departure'));
      await settle(tester);
      expect(find.byType(CustomPaint), findsWidgets);
      final handle = tester.ensureSemantics();
      await tester.pump();
      expect(tester.getSemantics(find.text('Departure').last).flagsCollection.isSelected, Tristate.isTrue);
      handle.dispose();
    });

    testWidgets('announced as a button with its value and expanded state', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(dropdown());
      final data = tester.getSemantics(find.byType(AeroDropdown<String>)).getSemanticsData();
      expect(data.label, contains('Sort by'));
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.flagsCollection.isExpanded, Tristate.isFalse);
      handle.dispose();
    });

    testWidgets('keyboard opens it; null onChanged disables it', (tester) async {
      _keyboardMode();
      await tester.pumpWidget(dropdown());
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(find.text('Price'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);

      await tester.pumpWidget(dropdown(enabled: false));
      await tester.tap(find.text('Select'));
      await settle(tester);
      expect(find.text('Price'), findsNothing);
    });

    testWidgets('the button variant shows its label and meets the touch target', (tester) async {
      await tester.pumpWidget(dropdown(variant: AeroDropdownVariant.button));
      expect(find.text('Sort by:'), findsOneWidget);
      expect(tester.getSize(find.byType(AeroDropdown<String>)).height, greaterThanOrEqualTo(_theme.minTouchTarget));
    });
  });

  // ── Tooltip ─────────────────────────────────────────────────────────────
  group('AeroTooltip', () {
    Widget tip({bool reduce = false, bool enabled = true}) => harness(
          AeroTooltip(
            message: 'Add to trip',
            enabled: enabled,
            haptic: AeroHaptic.selection,
            child: AeroIconButton(icon: const SizedBox.square(dimension: 20), semanticLabel: 'Add', onPressed: () {}),
          ),
          systemReduceMotion: reduce,
        );

    testWidgets('long-press shows it above the control; it hides after the finger lifts', (tester) async {
      final haptics = _recordHaptics(tester);
      await tester.pumpWidget(tip());
      expect(find.text('Add to trip'), findsNothing);
      await tester.longPress(find.byType(AeroIconButton));
      await settle(tester, 300);
      expect(find.text('Add to trip'), findsOneWidget);
      expect(tester.getBottomLeft(find.text('Add to trip')).dy, lessThan(tester.getTopLeft(find.byType(AeroIconButton)).dy));
      expect(haptics, contains('HapticFeedbackType.selectionClick'));
      await tester.pump(const Duration(milliseconds: 1600));
      await settle(tester);
      expect(find.text('Add to trip'), findsNothing);
    });

    testWidgets('a tap anywhere hides it, and the label never takes the tap', (tester) async {
      await tester.pumpWidget(tip());
      await tester.longPress(find.byType(AeroIconButton));
      await settle(tester, 300);
      final hit = tester.hitTestOnBinding(tester.getCenter(find.text('Add to trip')));
      expect(hit.path.any((e) => e.target is RenderParagraph), isFalse);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      expect(find.text('Add to trip'), findsNothing);
    });

    testWidgets('hover shows it after the delay; leaving hides it', (tester) async {
      await tester.pumpWidget(tip());
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: const Offset(1, 1));
      await mouse.moveTo(tester.getCenter(find.byType(AeroIconButton)));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Add to trip'), findsNothing);
      await tester.pump(const Duration(milliseconds: 400));
      await settle(tester, 300);
      expect(find.text('Add to trip'), findsOneWidget);
      await mouse.moveTo(const Offset(1, 1));
      await tester.pump(const Duration(milliseconds: 150));
      await settle(tester, 500);
      expect(find.text('Add to trip'), findsNothing);
    });

    testWidgets('keyboard focus shows it; Escape hides it', (tester) async {
      _keyboardMode();
      await tester.pumpWidget(tip());
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await settle(tester, 300);
      expect(find.text('Add to trip'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.text('Add to trip'), findsNothing);
    });

    testWidgets('screen readers get the message as a tooltip', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(tip());
      final data = tester.getSemantics(find.byType(AeroTooltip)).getSemanticsData();
      expect(data.tooltip, 'Add to trip');
      expect(data.label, 'Add');
      handle.dispose();
    });

    testWidgets('reduced motion fades without scaling; disabled never shows', (tester) async {
      await tester.pumpWidget(tip(reduce: true));
      await tester.longPress(find.byType(AeroIconButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final layout = tester.widget<AeroAnchoredLayout>(find.byType(AeroAnchoredLayout));
      expect(layout.scale, 1);
      expect(layout.slide, 0);
      final opacity = tester.widget<Opacity>(find.ancestor(of: find.text('Add to trip'), matching: find.byType(Opacity)).first);
      expect(opacity.opacity, inExclusiveRange(0, 1));

      await tester.pumpWidget(tip(enabled: false));
      await settle(tester);
      await tester.longPress(find.byType(AeroIconButton));
      await settle(tester, 300);
      expect(find.text('Add to trip'), findsNothing);
    });
  });

  // ── Context menu ────────────────────────────────────────────────────────
  group('AeroContextMenu', () {
    const cardKey = ValueKey('card');
    String? chosen;
    var pinned = 0;

    Widget menu({bool reduce = false, bool focusable = false, bool glass = true}) {
      chosen = null;
      pinned = 0;
      return harness(
        AeroContextMenu<String>(
          glass: glass,
          onSelected: (v) => chosen = v,
          items: [
            const AeroMenuItem(label: 'Share', value: 'share'),
            AeroMenuItem(label: 'Pin to top', value: 'pin', onSelected: () => pinned++),
            const AeroMenuDivider(),
            const AeroMenuItem(label: 'Delete', value: 'delete', destructive: true),
          ],
          child: SizedBox(
            key: cardKey,
            width: 200,
            height: 80,
            child: focusable
                ? AeroButton('Lisbon', onPressed: () {})
                : const Center(child: Text('Lisbon')),
          ),
        ),
        systemReduceMotion: reduce,
      );
    }

    testWidgets('long-press lifts a larger preview over a blurred backdrop, with a haptic', (tester) async {
      final haptics = _recordHaptics(tester);
      await tester.pumpWidget(menu(glass: false));
      final before = tester.getRect(find.byKey(cardKey));
      await tester.longPress(find.byKey(cardKey));
      await settle(tester);
      expect(find.text('Share'), findsOneWidget);
      expect(find.byKey(cardKey), findsNWidgets(2));
      expect(find.bySubtype<BackdropFilter>(), findsOneWidget);
      final preview = tester.getRect(find.byKey(cardKey).last);
      expect(preview.width, greaterThan(before.width + 4));
      expect(preview.center.dx, moreOrLessEquals(before.center.dx, epsilon: 1));
      // The original hides while the copy stands in for it.
      expect(tester.widget<Opacity>(find.ancestor(of: find.byKey(cardKey).first, matching: find.byType(Opacity)).first).opacity, 0);
      // The menu sits below the preview.
      expect(tester.getTopLeft(find.text('Share')).dy, greaterThan(preview.bottom));
      expect(haptics, contains('HapticFeedbackType.mediumImpact'));
    });

    testWidgets('choosing runs the item, reports the value, and springs the preview back', (tester) async {
      await tester.pumpWidget(menu());
      await tester.longPress(find.byKey(cardKey));
      await settle(tester);
      await tester.tap(find.text('Pin to top'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      // Mid-way back: still larger than at rest, but shrinking.
      expect(find.byKey(cardKey), findsNWidgets(2));
      await settle(tester);
      expect(chosen, 'pin');
      expect(pinned, 1);
      expect(find.byKey(cardKey), findsOneWidget);
      expect(tester.widget<Opacity>(find.ancestor(of: find.byKey(cardKey), matching: find.byType(Opacity)).first).opacity, 1);
    });

    testWidgets('tapping outside or on the preview, and Escape, close it', (tester) async {
      await tester.pumpWidget(menu());
      await tester.longPress(find.byKey(cardKey));
      await settle(tester);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      expect(find.text('Share'), findsNothing);
      expect(chosen, isNull);

      await tester.longPress(find.byKey(cardKey));
      await settle(tester);
      await tester.tap(find.byKey(cardKey).last, warnIfMissed: false);
      await settle(tester);
      expect(find.text('Share'), findsNothing);

      await tester.longPress(find.byKey(cardKey));
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.text('Share'), findsNothing);
    });

    testWidgets('secondary click opens the menu at the pointer, without a preview', (tester) async {
      await tester.pumpWidget(menu(glass: false));
      final at = tester.getCenter(find.byKey(cardKey)) + const Offset(30, 10);
      await tester.tapAt(at, buttons: kSecondaryMouseButton, kind: PointerDeviceKind.mouse);
      await settle(tester);
      expect(find.text('Share'), findsOneWidget);
      expect(find.byKey(cardKey), findsOneWidget);
      expect(find.bySubtype<BackdropFilter>(), findsNothing);
      final panel = find.ancestor(of: find.text('Share'), matching: find.byType(AeroPopoverPanel));
      expect(tester.getTopLeft(panel).dx, moreOrLessEquals(at.dx, epsilon: 1));
      expect(tester.getTopLeft(panel).dy, moreOrLessEquals(at.dy, epsilon: 1));
      await tester.tap(find.text('Delete'));
      await settle(tester);
      expect(chosen, 'delete');
    });

    testWidgets('Shift+F10 and the context-menu key open it from the keyboard; focus returns', (tester) async {
      _keyboardMode();
      await tester.pumpWidget(menu(focusable: true));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focused = FocusManager.instance.primaryFocus;
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.f10);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await settle(tester);
      expect(find.text('Share'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.text('Share'), findsNothing);
      expect(FocusManager.instance.primaryFocus, focused);

      await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
      await settle(tester);
      expect(find.text('Share'), findsOneWidget);
      // The first item has focus: Enter chooses it.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(chosen, 'share');
    });

    testWidgets('screen readers get a long-press and a Show menu action', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(menu());
      final node = tester.getSemantics(find.text('Lisbon'));
      final data = node.getSemanticsData();
      expect(data.hasAction(SemanticsAction.longPress), isTrue);
      expect(data.customSemanticsActionIds, isNotEmpty);
      tester.semantics.longPress(find.semantics.byLabel('Lisbon'));
      await settle(tester);
      expect(find.text('Share'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('reduced motion: no scale, the backdrop and menu still open', (tester) async {
      await tester.pumpWidget(menu(reduce: true));
      final before = tester.getRect(find.byKey(cardKey));
      await tester.longPress(find.byKey(cardKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getRect(find.byKey(cardKey).last).size, before.size);
      await settle(tester);
      expect(tester.getRect(find.byKey(cardKey).last), before);
      expect(find.text('Share'), findsOneWidget);
      await tester.tap(find.text('Share'));
      await settle(tester);
      expect(chosen, 'share');
      expect(tester.takeException(), isNull);
    });

    testWidgets('a preview near the bottom moves up so the menu fits', (tester) async {
      await tester.pumpWidget(harness(
        Align(
          alignment: Alignment.bottomCenter,
          child: AeroContextMenu<String>(
            items: const [
              AeroMenuItem(label: 'One', value: '1'),
              AeroMenuItem(label: 'Two', value: '2'),
              AeroMenuItem(label: 'Three', value: '3'),
            ],
            child: const SizedBox(key: cardKey, width: 200, height: 80),
          ),
        ),
      ));
      await tester.longPress(find.byKey(cardKey), warnIfMissed: false);
      await settle(tester);
      final preview = tester.getRect(find.byKey(cardKey).last);
      expect(preview.bottom, lessThan(600 - 80));
      expect(tester.getBottomLeft(find.text('Three')).dy, lessThanOrEqualTo(600));
    });
  });
}

Color? textColor(WidgetTester tester, String text) => tester.widget<Text>(find.text(text)).style?.color;
