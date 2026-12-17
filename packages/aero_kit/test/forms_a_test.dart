import 'dart:ui' show CheckedState, Tristate;

import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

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

void _act(WidgetTester tester, Finder f, SemanticsAction action) {
  final node = tester.getSemantics(f);
  // ignore: deprecated_member_use
  tester.binding.pipelineOwner.semanticsOwner!.performAction(node.id, action);
}

void main() {
  // ── Slider ──────────────────────────────────────────────────────────────
  group('AeroSlider', () {
    Widget slider({
      double initial = 0.5,
      int? divisions,
      bool enabled = true,
      bool reduce = false,
      bool glass = false,
      List<double>? log,
      List<String>? events,
      String? className,
      TextDirection direction = TextDirection.ltr,
    }) => harness(
      Directionality(
        textDirection: direction,
        child: SizedBox(
          width: 300,
          child: _Host<double>(
            initial: initial,
            build: (v, on) => AeroSlider(
              value: v,
              divisions: divisions,
              glass: glass,
              className: className,
              semanticLabel: 'Volume',
              onChangeStart: (_) => events?.add('start'),
              onChangeEnd: (_) => events?.add('end'),
              onChanged: enabled
                  ? (x) {
                      log?.add(x);
                      on(x);
                    }
                  : null,
            ),
          ),
        ),
      ),
      systemReduceMotion: reduce,
    );

    Offset at(WidgetTester tester, double fraction) {
      final r = tester.getRect(find.byType(AeroSlider));
      const thumb = 28.0; // md
      return Offset(r.left + thumb / 2 + (r.width - thumb) * fraction, r.center.dy);
    }

    testWidgets('announces an adjustable slider with label and percentage', (tester) async {
      final handle = tester.ensureSemantics();
      final log = <double>[];
      await tester.pumpWidget(slider(log: log));
      final f = find.bySemanticsLabel('Volume');
      final data = tester.getSemantics(f).getSemanticsData();
      expect(data.flagsCollection.isSlider, isTrue);
      expect(data.value, '50%');
      expect(data.increasedValue, '55%');
      expect(data.decreasedValue, '45%');
      _act(tester, f, SemanticsAction.increase);
      await tester.pumpAndSettle();
      expect(log.single, closeTo(0.55, 1e-9));
      handle.dispose();
    });

    testWidgets('keyboard: arrows step, Home and End jump', (tester) async {
      final log = <double>[];
      await tester.pumpWidget(slider(log: log));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pumpAndSettle();
      expect(log.length, 4);
      expect(log[0], closeTo(0.55, 1e-9));
      expect(log[1], closeTo(0.5, 1e-9));
      expect(log[2], 1);
      expect(log[3], 0);
    });

    testWidgets('tap sets the value; drag follows with one start and end', (tester) async {
      final log = <double>[];
      final events = <String>[];
      await tester.pumpWidget(slider(log: log, events: events));
      await tester.tapAt(at(tester, 0.2));
      await tester.pumpAndSettle();
      expect(log.last, closeTo(0.2, 0.01));
      expect(events, ['start', 'end']);

      events.clear();
      final g = await tester.startGesture(at(tester, 0.2));
      for (var k = 5; k <= 18; k++) {
        await g.moveTo(at(tester, k * 0.05));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(log.last, closeTo(0.9, 0.02));
      expect(events, ['start', 'end']);
    });

    testWidgets('divisions snap the value', (tester) async {
      final log = <double>[];
      await tester.pumpWidget(slider(divisions: 4, log: log));
      await tester.tapAt(at(tester, 0.3));
      await tester.pumpAndSettle();
      expect(log.last, 0.25);
    });

    testWidgets('stepped changes play haptics; the ends play a stronger tap', (tester) async {
      final haptics = _recordHaptics(tester);
      await tester.pumpWidget(
        harness(
          SizedBox(
            width: 300,
            child: _Host<double>(
              initial: 0.5,
              build: (v, on) => AeroSlider(
                value: v,
                divisions: 4,
                onChanged: on,
                semanticLabel: 'Volume',
                haptic: AeroHaptic.selection,
              ),
            ),
          ),
          theme: AeroThemeData.minimal(platform: TargetPlatform.iOS),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pumpAndSettle();
      expect(haptics, ['HapticFeedbackType.selectionClick', 'HapticFeedbackType.lightImpact']);
    });

    testWidgets('disabled: no actions and taps do nothing', (tester) async {
      final handle = tester.ensureSemantics();
      final log = <double>[];
      await tester.pumpWidget(slider(enabled: false, log: log));
      final data = tester.getSemantics(find.bySemanticsLabel('Volume')).getSemanticsData();
      expect(data.hasAction(SemanticsAction.increase), isFalse);
      expect(data.flagsCollection.isEnabled, isNot(Tristate.isTrue));
      await tester.tapAt(at(tester, 0.9));
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      handle.dispose();
    });

    testWidgets('touch area is at least the touch target tall', (tester) async {
      await tester.pumpWidget(slider());
      expect(tester.getSize(find.byType(AeroSlider)).height, greaterThanOrEqualTo(44));
    });

    testWidgets('the thumb springs to a tap; jumps under reduced motion', (tester) async {
      await tester.pumpWidget(slider());
      await tester.tapAt(at(tester, 0.1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(slider(reduce: true));
      await tester.tapAt(at(tester, 0.1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('glass: the thumb is a glass lens only while dragged', (tester) async {
      await tester.pumpWidget(slider(glass: true));
      expect(find.byType(AeroGlass), findsNothing);
      final g = await tester.startGesture(at(tester, 0.5));
      await g.moveBy(const Offset(30, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(AeroGlass), findsOneWidget);
      await g.up();
      await tester.pumpAndSettle();
      expect(find.byType(AeroGlass), findsNothing);
    });

    testWidgets('className adds a margin around the slider', (tester) async {
      await tester.pumpWidget(slider(className: 'my-4'));
      final plain = tester.getSize(find.byType(AeroSlider)).height;
      await tester.pumpWidget(slider());
      expect(plain - tester.getSize(find.byType(AeroSlider)).height, 32);
    });

    testWidgets('right to left: dragging toward the left increases', (tester) async {
      final log = <double>[];
      await tester.pumpWidget(slider(log: log, direction: TextDirection.rtl));
      final r = tester.getRect(find.byType(AeroSlider));
      await tester.tapAt(Offset(r.left + 30, r.center.dy));
      await tester.pumpAndSettle();
      expect(log.last, greaterThan(0.85));
    });
  });

  group('AeroRangeSlider', () {
    Widget range({List<(double, double)>? log, double minSeparation = 0}) => harness(
      SizedBox(
        width: 300,
        child: _Host<(double, double)>(
          initial: (200.0, 800.0),
          build: (v, on) => AeroRangeSlider(
            start: v.$1,
            end: v.$2,
            min: 0,
            max: 1000,
            divisions: 10,
            minSeparation: minSeparation,
            semanticLabel: 'Price',
            onChanged: (s, e) {
              log?.add((s, e));
              on((s, e));
            },
          ),
        ),
      ),
    );

    Offset at(WidgetTester tester, double fraction) {
      final r = tester.getRect(find.byType(AeroRangeSlider));
      return Offset(r.left + 14 + (r.width - 28) * fraction, r.center.dy);
    }

    testWidgets('each thumb is its own labelled slider node', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(range());
      final lo = tester.getSemantics(find.bySemanticsLabel('Price, minimum')).getSemanticsData();
      final hi = tester.getSemantics(find.bySemanticsLabel('Price, maximum')).getSemanticsData();
      expect(lo.flagsCollection.isSlider, isTrue);
      expect(lo.value, '200');
      expect(hi.value, '800');
      handle.dispose();
    });

    testWidgets('a tap moves the nearer thumb', (tester) async {
      final log = <(double, double)>[];
      await tester.pumpWidget(range(log: log));
      await tester.tapAt(at(tester, 0.9));
      await tester.pumpAndSettle();
      expect(log.last, (200.0, 900.0));
      await tester.tapAt(at(tester, 0.1));
      await tester.pumpAndSettle();
      expect(log.last, (100.0, 900.0));
    });

    testWidgets('thumbs never cross and keep their separation', (tester) async {
      final log = <(double, double)>[];
      await tester.pumpWidget(range(log: log, minSeparation: 200));
      final g = await tester.startGesture(at(tester, 0.2));
      for (var f = 0.25; f <= 1.0; f += 0.05) {
        await g.moveTo(at(tester, f));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(log.last.$1, 600);
      expect(log.last.$2, 800);
    });

    testWidgets('keyboard: Tab reaches each thumb', (tester) async {
      final log = <(double, double)>[];
      await tester.pumpWidget(range(log: log));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(log, [(300.0, 800.0), (300.0, 700.0)]);
    });
  });

  // ── Radio group ─────────────────────────────────────────────────────────
  group('AeroRadioGroup', () {
    const options = [
      AeroRadioOption(value: 'economy', label: 'Economy', description: 'Carry-on only'),
      AeroRadioOption(value: 'premium', label: 'Premium', enabled: false),
      AeroRadioOption(value: 'business', label: 'Business', trailing: Text('+ 480')),
      AeroRadioOption(value: 'first', label: 'First'),
    ];

    Widget radios({
      String? initial = 'economy',
      AeroRadioVariant variant = AeroRadioVariant.list,
      bool enabled = true,
      bool reduce = false,
      List<String>? log,
      AeroHaptic haptic = AeroHaptic.selection,
    }) => harness(
      SizedBox(
        width: 340,
        child: _Host<String?>(
          initial: initial,
          build: (v, on) => AeroRadioGroup<String>(
            options: options,
            value: v,
            variant: variant,
            haptic: haptic,
            semanticLabel: 'Fare class',
            onChanged: enabled
                ? (x) {
                    log?.add(x);
                    on(x);
                  }
                : null,
          ),
        ),
      ),
      systemReduceMotion: reduce,
    );

    testWidgets('a radio group of checkable rows', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(radios());
      final group = tester.getSemantics(find.bySemanticsLabel('Fare class')).getSemanticsData();
      expect(group.role, SemanticsRole.radioGroup);
      final economy = tester.getSemantics(find.bySemanticsLabel('Economy')).getSemanticsData();
      expect(economy.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      expect(economy.flagsCollection.isChecked, CheckedState.isTrue);
      expect(economy.hint, 'Carry-on only');
      final first = tester.getSemantics(find.bySemanticsLabel('First')).getSemanticsData();
      expect(first.flagsCollection.isChecked, CheckedState.isFalse);
      expect(first.hasAction(SemanticsAction.tap), isTrue);
      final premium = tester.getSemantics(find.bySemanticsLabel('Premium')).getSemanticsData();
      expect(premium.hasAction(SemanticsAction.tap), isFalse);
      handle.dispose();
    });

    testWidgets('tapping a row selects it with one haptic', (tester) async {
      final haptics = _recordHaptics(tester);
      final log = <String>[];
      await tester.pumpWidget(radios(log: log));
      await tester.tap(find.text('Business'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Business')); // already selected: nothing
      await tester.pumpAndSettle();
      expect(log, ['business']);
      expect(haptics, hasLength(1));
    });

    testWidgets('disabled options and groups ignore taps', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(radios(log: log));
      await tester.tap(find.text('Premium'));
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      await tester.pumpWidget(radios(log: log, enabled: false));
      await tester.tap(find.text('First'));
      await tester.pumpAndSettle();
      expect(log, isEmpty);
    });

    testWidgets('keyboard: arrows skip disabled and wrap; Home and End', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(radios(log: log));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown); // skips premium
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown); // wraps
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pumpAndSettle();
      expect(log, ['business', 'first', 'economy', 'first', 'economy']);
    });

    testWidgets('keyboard: Space picks the focused row when nothing is chosen', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(radios(initial: null, log: log));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(log, ['economy']);
    });

    testWidgets('every row is at least the touch target tall', (tester) async {
      await tester.pumpWidget(radios());
      for (final label in ['Economy', 'Premium', 'Business', 'First']) {
        final row = find.ancestor(of: find.text(label), matching: find.byType(GestureDetector)).first;
        expect(tester.getSize(row).height, greaterThanOrEqualTo(44));
      }
    });

    testWidgets('card variant selects the tapped card', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(radios(variant: AeroRadioVariant.card, log: log));
      expect(find.text('+ 480'), findsOneWidget);
      await tester.tap(find.text('First'));
      await tester.pumpAndSettle();
      expect(log, ['first']);
    });

    testWidgets('the dot springs in; jumps under reduced motion', (tester) async {
      await tester.pumpWidget(radios(haptic: AeroHaptic.none));
      await tester.tap(find.text('First'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(radios(haptic: AeroHaptic.none, reduce: true));
      await tester.tap(find.text('First'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  // ── Stepper ─────────────────────────────────────────────────────────────
  group('AeroStepper', () {
    Widget stepper({
      double initial = 2,
      double min = 0,
      double max = 9,
      double step = 1,
      int fractionDigits = 0,
      bool enabled = true,
      bool reduce = false,
      AeroStepperSize size = AeroStepperSize.md,
      AeroStepperVariant variant = AeroStepperVariant.outline,
      String Function(double)? format,
      List<double>? log,
      String? className,
    }) => harness(
      _Host<double>(
        initial: initial,
        build: (v, on) => AeroStepper(
          value: v,
          min: min,
          max: max,
          step: step,
          size: size,
          variant: variant,
          format: format,
          className: className,
          fractionDigits: fractionDigits,
          semanticLabel: 'Adults',
          onChanged: enabled
              ? (x) {
                  log?.add(x);
                  on(x);
                }
              : null,
        ),
      ),
      systemReduceMotion: reduce,
    );

    Offset minus(WidgetTester tester) => tester.getRect(find.byType(AeroStepper)).centerLeft + const Offset(20, 0);
    Offset plus(WidgetTester tester) => tester.getRect(find.byType(AeroStepper)).centerRight - const Offset(20, 0);

    testWidgets('tap + and − step once each', (tester) async {
      final log = <double>[];
      await tester.pumpWidget(stepper(log: log));
      await tester.tapAt(plus(tester));
      await tester.pumpAndSettle();
      await tester.tapAt(minus(tester));
      await tester.pumpAndSettle();
      expect(log, [3, 2]);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('buttons stop at the bounds', (tester) async {
      final log = <double>[];
      await tester.pumpWidget(stepper(initial: 0, max: 1, log: log));
      await tester.tapAt(minus(tester));
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      await tester.tapAt(plus(tester));
      await tester.pumpAndSettle();
      await tester.tapAt(plus(tester));
      await tester.pumpAndSettle();
      expect(log, [1]);
    });

    testWidgets('press and hold repeats, faster and faster, and stops at the bound', (tester) async {
      final log = <double>[];
      await tester.pumpWidget(stepper(initial: 0, max: 100, log: log));
      final g = await tester.startGesture(plus(tester));
      await tester.pump(const Duration(milliseconds: 300));
      expect(log, isEmpty); // still inside the hold delay
      final ticks = <int>[];
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        ticks.add(log.length);
      }
      await g.up();
      await tester.pumpAndSettle();
      final firstHalf = ticks[9] - ticks[0];
      final secondHalf = ticks[19] - ticks[10];
      expect(log, isNotEmpty);
      expect(secondHalf, greaterThan(firstHalf));
      // A hold that repeated does not add an extra step on release.
      expect(log.last, log.length.toDouble());

      log.clear();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(stepper(initial: 7, max: 9, log: log));
      final h = await tester.startGesture(plus(tester));
      await tester.pump(const Duration(seconds: 3));
      await h.up();
      await tester.pumpAndSettle();
      expect(log, [8, 9]);
    });

    testWidgets('one adjustable node with increase and decrease', (tester) async {
      final handle = tester.ensureSemantics();
      final log = <double>[];
      await tester.pumpWidget(stepper(initial: 8, log: log));
      final f = find.bySemanticsLabel('Adults');
      var data = tester.getSemantics(f).getSemanticsData();
      expect(data.value, '8');
      expect(data.increasedValue, '9');
      expect(data.decreasedValue, '7');
      expect(data.hasAction(SemanticsAction.increase), isTrue);
      _act(tester, f, SemanticsAction.increase);
      await tester.pumpAndSettle();
      expect(log, [9]);
      data = tester.getSemantics(f).getSemanticsData();
      expect(data.value, '9');
      expect(data.hasAction(SemanticsAction.increase), isFalse);
      expect(data.hasAction(SemanticsAction.decrease), isTrue);
      handle.dispose();
    });

    testWidgets('keyboard: arrows, Page keys, Home and End', (tester) async {
      final log = <double>[];
      await tester.pumpWidget(stepper(initial: 5, max: 30, log: log));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      for (final k in [
        LogicalKeyboardKey.arrowUp,
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.arrowDown,
        LogicalKeyboardKey.pageUp,
        LogicalKeyboardKey.end,
        LogicalKeyboardKey.home,
      ]) {
        await tester.sendKeyEvent(k);
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(log, [6, 7, 6, 16, 30, 0]);
    });

    testWidgets('each button is at least the touch target, even when small', (tester) async {
      final log = <double>[];
      await tester.pumpWidget(stepper(size: AeroStepperSize.sm, log: log));
      final r = tester.getRect(find.byType(AeroStepper));
      expect(r.height, greaterThanOrEqualTo(44));
      // Just inside the top edge of the hit area, above the 32 px capsule.
      await tester.tapAt(Offset(r.right - 20, r.top + 3));
      await tester.pumpAndSettle();
      expect(log, [3]);
    });

    testWidgets('steps stay clean decimals and use the format', (tester) async {
      final log = <double>[];
      await tester.pumpWidget(
        stepper(
          initial: 0.1,
          step: 0.1,
          max: 1,
          fractionDigits: 1,
          format: (v) => '${v.toStringAsFixed(1)} kg',
          log: log,
        ),
      );
      await tester.tapAt(plus(tester));
      await tester.pumpAndSettle();
      await tester.tapAt(plus(tester));
      await tester.pumpAndSettle();
      expect(log, [0.2, 0.3]);
      expect(find.text('0.3 kg'), findsOneWidget);
    });

    testWidgets('the value rolls in; swaps in place under reduced motion', (tester) async {
      await tester.pumpWidget(stepper());
      await tester.tapAt(plus(tester));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.hasRunningAnimations, isTrue);
      expect(find.text('2'), findsOneWidget); // the old value on its way out
      await tester.pumpAndSettle();
      expect(find.text('2'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(stepper(reduce: true));
      await tester.tapAt(plus(tester));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('2'), findsNothing);
    });

    testWidgets('disabled: no actions, taps do nothing', (tester) async {
      final handle = tester.ensureSemantics();
      final log = <double>[];
      await tester.pumpWidget(stepper(enabled: false, log: log));
      final data = tester.getSemantics(find.bySemanticsLabel('Adults')).getSemanticsData();
      expect(data.hasAction(SemanticsAction.increase), isFalse);
      await tester.tapAt(plus(tester));
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      handle.dispose();
    });

    testWidgets('glass variant draws glass; className adds a margin', (tester) async {
      await tester.pumpWidget(stepper(variant: AeroStepperVariant.glass));
      expect(find.byType(AeroGlass), findsOneWidget);
      final w = tester.getSize(find.byType(AeroStepper)).width;
      await tester.pumpWidget(stepper(className: 'mx-3'));
      expect(tester.getSize(find.byType(AeroStepper)).width, w + 24);
    });
  });

  // ── Toggle group ────────────────────────────────────────────────────────
  group('AeroToggleGroup', () {
    const items = [
      AeroToggleItem(value: 'list', label: 'List'),
      AeroToggleItem(value: 'grid', label: 'Grid', enabled: false),
      AeroToggleItem(value: 'map', label: 'Map'),
      AeroToggleItem(value: 'cal', label: 'Calendar'),
    ];

    Widget toggles({
      Set<String> initial = const {'list'},
      bool multiple = false,
      bool? allowEmpty,
      bool enabled = true,
      bool reduce = false,
      AeroToggleGroupVariant variant = AeroToggleGroupVariant.filled,
      AeroToggleGroupSize size = AeroToggleGroupSize.md,
      AeroHaptic haptic = AeroHaptic.none,
      List<Set<String>>? log,
    }) => harness(
      SizedBox(
        width: 360,
        child: Center(
          child: _Host<Set<String>>(
            initial: initial,
            build: (v, on) => AeroToggleGroup<String>(
              items: items,
              value: v,
              multiple: multiple,
              allowEmpty: allowEmpty,
              variant: variant,
              size: size,
              haptic: haptic,
              semanticLabel: 'View',
              onChanged: enabled
                  ? (x) {
                      log?.add(x);
                      on(x);
                    }
                  : null,
            ),
          ),
        ),
      ),
      systemReduceMotion: reduce,
    );

    testWidgets('single: a tap chooses; the choice stays chosen', (tester) async {
      final log = <Set<String>>[];
      await tester.pumpWidget(toggles(log: log));
      await tester.tap(find.text('Map'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Map'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Grid')); // disabled
      await tester.pumpAndSettle();
      expect(log, [
        {'map'},
      ]);
    });

    testWidgets('single with allowEmpty: tapping the choice clears it', (tester) async {
      final log = <Set<String>>[];
      await tester.pumpWidget(toggles(allowEmpty: true, log: log));
      await tester.tap(find.text('List'));
      await tester.pumpAndSettle();
      expect(log, [<String>{}]);
    });

    testWidgets('multiple: taps add and remove, and it can go empty', (tester) async {
      final log = <Set<String>>[];
      await tester.pumpWidget(toggles(multiple: true, log: log));
      await tester.tap(find.text('Map'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('List'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Map'));
      await tester.pumpAndSettle();
      expect(log, [
        {'list', 'map'},
        {'map'},
        <String>{},
      ]);
    });

    testWidgets('each toggle is a button with its on/off state', (tester) async {
      final handle = tester.ensureSemantics();
      final log = <Set<String>>[];
      await tester.pumpWidget(toggles(log: log));
      final list = tester.getSemantics(find.bySemanticsLabel('List')).getSemanticsData();
      expect(list.flagsCollection.isButton, isTrue);
      expect(list.flagsCollection.isToggled, Tristate.isTrue);
      final map = tester.getSemantics(find.bySemanticsLabel('Map')).getSemanticsData();
      expect(map.flagsCollection.isToggled, Tristate.isFalse);
      final grid = tester.getSemantics(find.bySemanticsLabel('Grid')).getSemanticsData();
      expect(grid.hasAction(SemanticsAction.tap), isFalse);
      _act(tester, find.bySemanticsLabel('Map'), SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(log, [
        {'map'},
      ]);
      handle.dispose();
    });

    testWidgets('icon-only toggles are read by their semantic label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        harness(
          AeroToggleGroup<int>(
            value: const {1},
            onChanged: (_) {},
            multiple: true,
            items: const [
              AeroToggleItem(value: 1, icon: IconData(0xe238), semanticLabel: 'Bold'),
              AeroToggleItem(value: 2, icon: IconData(0xe23f), semanticLabel: 'Italic'),
            ],
          ),
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Bold')).getSemanticsData().flagsCollection.isToggled,
        Tristate.isTrue,
      );
      expect(find.bySemanticsLabel('Italic'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('keyboard, single: arrows move the choice, skipping disabled', (tester) async {
      final log = <Set<String>>[];
      await tester.pumpWidget(toggles(log: log));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pumpAndSettle();
      expect(log, [
        {'map'},
        {'cal'},
        {'list'},
      ]);
    });

    testWidgets('keyboard, multiple: arrows move the ring, Space toggles', (tester) async {
      final log = <Set<String>>[];
      await tester.pumpWidget(toggles(multiple: true, log: log));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(log, isEmpty);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(log, [
        {'list', 'map'},
        {'map'},
      ]);
    });

    testWidgets('a horizontal drag scrubs the single choice', (tester) async {
      final log = <Set<String>>[];
      await tester.pumpWidget(toggles(log: log));
      final from = tester.getCenter(find.text('List'));
      final to = tester.getCenter(find.text('Calendar'));
      final g = await tester.startGesture(from);
      for (var t = 0.1; t <= 1.0; t += 0.1) {
        await g.moveTo(Offset.lerp(from, to, t)!);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(log.last, {'cal'});
      expect(log, isNot(contains({'grid'})));
    });

    testWidgets('haptics are opt-in', (tester) async {
      final haptics = _recordHaptics(tester);
      await tester.pumpWidget(toggles());
      await tester.tap(find.text('Map'));
      await tester.pumpAndSettle();
      expect(haptics, isEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(toggles(haptic: AeroHaptic.selection));
      await tester.tap(find.text('Map'));
      await tester.pumpAndSettle();
      expect(haptics, ['HapticFeedbackType.selectionClick']);
    });

    testWidgets('the hit area is at least the touch target, even when small', (tester) async {
      final log = <Set<String>>[];
      await tester.pumpWidget(toggles(size: AeroToggleGroupSize.sm, log: log));
      final r = tester.getRect(find.byType(AeroToggleGroup<String>));
      expect(r.height, greaterThanOrEqualTo(44));
      final map = tester.getCenter(find.text('Map'));
      await tester.tapAt(Offset(map.dx, r.top + 3));
      await tester.pumpAndSettle();
      expect(log, [
        {'map'},
      ]);
    });

    testWidgets('the pill springs and retargets mid-flight; jumps under reduced motion', (tester) async {
      await tester.pumpWidget(toggles());
      await tester.tap(find.text('Calendar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.tap(find.text('Map'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(toggles(reduce: true));
      await tester.tap(find.text('Calendar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('variants: glass draws glass; outline and filled do not', (tester) async {
      await tester.pumpWidget(toggles(variant: AeroToggleGroupVariant.glass));
      expect(find.byType(AeroGlass), findsOneWidget);
      await tester.pumpWidget(toggles(variant: AeroToggleGroupVariant.outline));
      expect(find.byType(AeroGlass), findsNothing);
    });

    testWidgets('disabled group ignores taps and keys', (tester) async {
      final log = <Set<String>>[];
      await tester.pumpWidget(toggles(enabled: false, log: log));
      await tester.tap(find.text('Map'), warnIfMissed: false);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(log, isEmpty);
    });

    testWidgets('fits a narrow width with 1.5x text', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(toggles());
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(AeroToggleGroup<String>)).width, lessThanOrEqualTo(320));
    });
  });
}
