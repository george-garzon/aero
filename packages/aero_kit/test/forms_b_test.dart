import 'dart:ui' show CheckedState, Tristate;

import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show TextField;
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

const _countries = [
  AeroSelectOption(value: 'pt', label: 'Portugal', description: 'Europe'),
  AeroSelectOption(value: 'jp', label: 'Japan', description: 'Asia'),
  AeroSelectOption(value: 'ca', label: 'Canada', description: 'North America'),
  AeroSelectOption(value: 'ma', label: 'Morocco', description: 'Africa', enabled: false),
];

void main() {
  // ── Select ──────────────────────────────────────────────────────────────
  group('AeroSelect', () {
    Widget select({
      String? initial,
      bool searchable = false,
      bool glassSheet = false,
      String? error,
      bool enabled = true,
      bool reduce = false,
      ValueChanged<String>? spy,
    }) =>
        harness(
          SizedBox(
            width: 320,
            child: _Host<String?>(
              initial: initial,
              build: (v, on) => AeroSelect<String>(
                label: 'Country',
                options: _countries,
                value: v,
                searchable: searchable,
                glassSheet: glassSheet,
                error: error,
                onChanged: enabled
                    ? (x) {
                        spy?.call(x);
                        on(x);
                      }
                    : null,
              ),
            ),
          ),
          systemReduceMotion: reduce,
        );

    testWidgets('announces a button with its label and value', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(select(initial: 'jp'));
      final node = tester.getSemantics(find.byType(AeroPressable).first);
      final data = node.getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.label, 'Country');
      expect(data.value, 'Japan');
      handle.dispose();
    });

    testWidgets('tap opens a checkmarked list; picking closes it and returns focus', (tester) async {
      String? picked;
      await tester.pumpWidget(select(initial: 'jp', spy: (v) => picked = v));
      expect(find.text('Select'), findsNothing);
      await tester.tap(find.text('Japan'));
      await tester.pumpAndSettle();
      expect(find.text('Portugal'), findsOneWidget);
      expect(find.text('Europe'), findsOneWidget);
      await tester.tap(find.text('Portugal'));
      await tester.pumpAndSettle();
      expect(picked, 'pt');
      expect(find.text('Europe'), findsNothing); // sheet closed
      expect(find.text('Portugal'), findsOneWidget); // now in the field
      final focused = FocusManager.instance.primaryFocus;
      expect(focused?.debugLabel, 'AeroSelect');
    });

    testWidgets('selected option is checked in the list', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(select(initial: 'ca'));
      await tester.tap(find.text('Canada'));
      await tester.pumpAndSettle();
      final row = tester.getSemantics(find.text('North America'));
      final data = row.getSemanticsData();
      expect(data.flagsCollection.isChecked, CheckedState.isTrue);
      expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      handle.dispose();
    });

    testWidgets('disabled options cannot be picked', (tester) async {
      String? picked;
      await tester.pumpWidget(select(spy: (v) => picked = v));
      await tester.tap(find.text('Select'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Morocco'));
      await tester.pumpAndSettle();
      expect(picked, isNull);
      expect(find.text('Africa'), findsOneWidget); // still open
    });

    testWidgets('searchable filters as you type', (tester) async {
      await tester.pumpWidget(select(searchable: true));
      await tester.tap(find.text('Select'));
      await tester.pumpAndSettle();
      expect(find.byType(AeroInput), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'jap');
      await tester.pumpAndSettle();
      expect(find.text('Japan'), findsOneWidget);
      expect(find.text('Portugal'), findsNothing);
      await tester.enterText(find.byType(TextField), 'asia');
      await tester.pumpAndSettle();
      expect(find.text('Japan'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No matches'), findsOneWidget);
    });

    testWidgets('glassSheet opens a glass sheet', (tester) async {
      await tester.pumpWidget(select(glassSheet: true));
      await tester.tap(find.text('Select'));
      await tester.pumpAndSettle();
      final glass = find.ancestor(of: find.text('Portugal'), matching: find.byType(AeroGlass));
      expect(tester.widget<AeroGlass>(glass.first).material, AeroGlassMaterial.thick);
    });

    testWidgets('error is a live region', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(select(error: 'Choose a country'));
      final data = tester.getSemantics(find.text('Choose a country')).getSemanticsData();
      expect(data.flagsCollection.isLiveRegion, isTrue);
      handle.dispose();
    });

    testWidgets('disabled: tapping does nothing', (tester) async {
      await tester.pumpWidget(select(enabled: false));
      await tester.tap(find.text('Select'));
      await tester.pumpAndSettle();
      expect(find.text('Europe'), findsNothing);
    });

    testWidgets('keyboard: Tab to focus, Enter opens', (tester) async {
      await tester.pumpWidget(select());
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Europe'), findsOneWidget);
    });

    testWidgets('trigger is at least the touch target tall', (tester) async {
      await tester.pumpWidget(select());
      expect(tester.getSize(find.byType(AeroPressable).first).height, greaterThanOrEqualTo(44));
    });

    testWidgets('reduced motion: opens and picks', (tester) async {
      String? picked;
      await tester.pumpWidget(select(reduce: true, spy: (v) => picked = v));
      await tester.tap(find.text('Select'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Canada'));
      await tester.pumpAndSettle();
      expect(picked, 'ca');
    });
  });

  // ── OTP ─────────────────────────────────────────────────────────────────
  group('AeroOtpField', () {
    testWidgets('typing fills cells and fires onCompleted once', (tester) async {
      final done = <String>[];
      await tester.pumpWidget(harness(SizedBox(width: 360, child: AeroOtpField(onCompleted: done.add))));
      await tester.enterText(find.byType(TextField), '12a3');
      await tester.pump();
      expect(find.text('1'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('a'), findsNothing);
      expect(done, isEmpty);
      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      expect(done, ['123456']);
      await tester.enterText(find.byType(TextField), '1234567'); // over length: ignored
      await tester.pump();
      expect(done, ['123456']);
    });

    testWidgets('pasted text is filtered to digits and clipped', (tester) async {
      final ctrl = TextEditingController();
      addTearDown(ctrl.dispose);
      await tester.pumpWidget(harness(SizedBox(width: 360, child: AeroOtpField(controller: ctrl, length: 4))));
      await tester.enterText(find.byType(TextField), '98-76 54');
      await tester.pump();
      expect(ctrl.text, '9876');
    });

    testWidgets('one text field with the one-time-code hint and number keyboard', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const SizedBox(width: 360, child: AeroOtpField(semanticLabel: 'Code'))));
      final tf = tester.widget<TextField>(find.byType(TextField));
      expect(tf.autofillHints, contains(AutofillHints.oneTimeCode));
      expect(tf.keyboardType, TextInputType.number);
      final data = tester.getSemantics(find.byType(TextField)).getSemanticsData();
      expect(data.flagsCollection.isTextField, isTrue);
      expect(data.label, contains('Code'));
      handle.dispose();
    });

    testWidgets('obscure shows no characters', (tester) async {
      await tester.pumpWidget(harness(const SizedBox(width: 360, child: AeroOtpField(obscure: true))));
      await tester.enterText(find.byType(TextField), '42');
      await tester.pump();
      expect(find.text('4'), findsNothing);
      expect(tester.widget<TextField>(find.byType(TextField)).obscureText, isTrue);
    });

    testWidgets('groupSize widens the gap between groups', (tester) async {
      await tester.pumpWidget(harness(const SizedBox(width: 360, child: AeroOtpField(groupSize: 3))));
      final gaps = tester.widgetList<SizedBox>(find.byWidgetPredicate((w) => w is SizedBox && w.height == null && w.child == null && (w.width ?? 0) > 0));
      expect(gaps.where((g) => g.width == 20).length, 1);
      expect(gaps.where((g) => g.width == 8).length, 4);
    });

    Widget otp(String? error, {bool reduce = false}) =>
        harness(SizedBox(width: 360, child: AeroOtpField(error: error)), systemReduceMotion: reduce);

    double shakeX(WidgetTester tester) {
      final t = tester.widget<Transform>(find.descendant(of: find.byType(AeroOtpField), matching: find.byType(Transform)).first);
      return t.transform.getTranslation().x;
    }

    testWidgets('error shakes with a haptic and is announced', (tester) async {
      final haptics = _recordHaptics(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(otp(null));
      await tester.pumpWidget(otp('Wrong code'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(shakeX(tester).abs(), greaterThan(2));
      expect(haptics, ['HapticFeedbackType.mediumImpact']);
      await tester.pumpAndSettle();
      expect(shakeX(tester).abs(), lessThan(0.5));
      expect(tester.getSemantics(find.text('Wrong code')).getSemanticsData().flagsCollection.isLiveRegion, isTrue);
      handle.dispose();
    });

    testWidgets('reduced motion: error changes color only', (tester) async {
      final haptics = _recordHaptics(tester);
      await tester.pumpWidget(otp(null, reduce: true));
      await tester.pumpWidget(otp('Wrong code', reduce: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(shakeX(tester), 0);
      expect(haptics, hasLength(1));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('the caret cell pulses while focused, not under reduced motion', (tester) async {
      await tester.pumpWidget(otp(null));
      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pumpWidget(otp(null, reduce: true));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(otp(null, reduce: true));
      await tester.tap(find.byType(TextField));
      await tester.pump();
      // Past the text field's own 167 ms focus transition.
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('fits a narrow width with 1.5x text', (tester) async {
      await tester.pumpWidget(MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
        child: harness(const SizedBox(width: 280, child: AeroOtpField(groupSize: 3))),
      ));
      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  // ── Chips ───────────────────────────────────────────────────────────────
  group('AeroChip', () {
    testWidgets('selectable chip toggles and announces selection', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(_Host<bool>(
        initial: false,
        build: (v, on) => AeroChip(label: 'Nonstop', selected: v, onSelected: on),
      )));
      var data = tester.getSemantics(find.byType(AeroChip)).getSemanticsData();
      expect(data.flagsCollection.isSelected, Tristate.isFalse);
      expect(data.label, 'Nonstop');
      await tester.tap(find.text('Nonstop'));
      await tester.pumpAndSettle();
      data = tester.getSemantics(find.byType(AeroChip)).getSemanticsData();
      expect(data.flagsCollection.isSelected, Tristate.isTrue);
      handle.dispose();
    });

    testWidgets('keyboard activates a chip', (tester) async {
      bool? last;
      await tester.pumpWidget(harness(AeroChip(label: 'Wi-Fi', onSelected: (v) => last = v)));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump(const Duration(milliseconds: 200));
      expect(last, isTrue);
    });

    testWidgets('removable chip: remove button and semantics action', (tester) async {
      final handle = tester.ensureSemantics();
      var removed = 0;
      await tester.pumpWidget(harness(AeroChip(label: 'Lisbon', onRemove: () => removed++)));
      final remove = find.bySemanticsLabel('Remove Lisbon');
      expect(remove, findsOneWidget);
      final size = tester.getSize(find.ancestor(of: find.byType(SizedBox).last, matching: find.byType(AeroPressable)).first);
      expect(size.height, greaterThanOrEqualTo(44));
      expect(size.width, greaterThanOrEqualTo(44));
      await tester.tap(remove);
      expect(removed, 1);
      // The custom action on the chip itself.
      final chipNode = tester.getSemantics(find.text('Lisbon'));
      final actions = chipNode.getSemanticsData().customSemanticsActionIds ?? const [];
      expect(actions, isNotEmpty);
      // ignore: deprecated_member_use
      tester.binding.pipelineOwner.semanticsOwner!.performAction(chipNode.id, SemanticsAction.customAction, actions.first);
      expect(removed, 2);
      handle.dispose();
    });

    testWidgets('selectable chips are at least the touch target tall', (tester) async {
      await tester.pumpWidget(harness(AeroChip(label: 'A', onSelected: (_) {})));
      expect(tester.getSize(find.byType(AeroChip)).height, greaterThanOrEqualTo(44));
    });

    testWidgets('className and style override the variant', (tester) async {
      await tester.pumpWidget(harness(const AeroChip(label: 'X', className: 'px-6', style: AeroStyle(minHeight: 40))));
      expect(tester.takeException(), isNull);
      final box = tester.getSize(find.text('X'));
      expect(box.width, greaterThan(0));
    });

    testWidgets('glass variant renders glass', (tester) async {
      await tester.pumpWidget(harness(AeroChip(label: 'Map', variant: AeroChipVariant.glass, onSelected: (_) {})));
      expect(find.byType(AeroGlass), findsOneWidget);
    });
  });

  group('AeroChipGroup', () {
    const options = [
      AeroChipOption(value: 'a', label: 'Alpha'),
      AeroChipOption(value: 'b', label: 'Bravo'),
      AeroChipOption(value: 'c', label: 'Charlie'),
    ];

    testWidgets('multiple selection adds and removes', (tester) async {
      Set<String>? last;
      await tester.pumpWidget(harness(_Host<Set<String>>(
        initial: const {'a'},
        build: (v, on) => AeroChipGroup<String>(
          options: options,
          value: v,
          onChanged: (x) {
            last = x;
            on(x);
          },
        ),
      )));
      await tester.tap(find.text('Bravo'));
      await tester.pumpAndSettle();
      expect(last, {'a', 'b'});
      await tester.tap(find.text('Alpha'));
      await tester.pumpAndSettle();
      expect(last, {'b'});
    });

    testWidgets('single choice replaces and stays chosen', (tester) async {
      final handle = tester.ensureSemantics();
      Set<String>? last;
      await tester.pumpWidget(harness(_Host<Set<String>>(
        initial: const {'a'},
        build: (v, on) => AeroChipGroup<String>(
          options: options,
          value: v,
          multiple: false,
          layout: AeroChipLayout.scroll,
          onChanged: (x) {
            last = x;
            on(x);
          },
        ),
      )));
      expect(
        tester.getSemantics(find.text('Bravo')).getSemanticsData().flagsCollection.isInMutuallyExclusiveGroup,
        isTrue,
      );
      await tester.tap(find.text('Charlie'));
      await tester.pumpAndSettle();
      expect(last, {'c'});
      last = null;
      await tester.tap(find.text('Charlie'));
      await tester.pumpAndSettle();
      expect(last, isNull);
      handle.dispose();
    });

    testWidgets('a selection plays one haptic', (tester) async {
      final haptics = _recordHaptics(tester);
      await tester.pumpWidget(harness(AeroChipGroup<String>(options: options, value: const {}, onChanged: (_) {})));
      await tester.tap(find.text('Alpha'));
      await tester.pumpAndSettle();
      expect(haptics, ['HapticFeedbackType.selectionClick']);
    });

    testWidgets('scroll layout does not overflow at narrow widths', (tester) async {
      await tester.pumpWidget(harness(SizedBox(
        width: 120,
        child: AeroChipGroup<String>(options: options, value: const {}, onChanged: (_) {}, layout: AeroChipLayout.scroll),
      )));
      expect(tester.takeException(), isNull);
    });
  });

  group('AeroTagInput', () {
    Widget tags(List<String> initial, {bool reduce = false, int? maxTags}) => harness(
          SizedBox(
            width: 320,
            child: _Host<List<String>>(
              initial: initial,
              build: (v, on) => AeroTagInput(label: 'Cities', tags: v, onChanged: on, maxTags: maxTags),
            ),
          ),
          systemReduceMotion: reduce,
        );

    testWidgets('Enter adds a trimmed tag; duplicates are ignored', (tester) async {
      await tester.pumpWidget(tags(['Lisbon']));
      await tester.enterText(find.byType(TextField), '  Porto ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Porto'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Porto');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Porto'), findsOneWidget);
    });

    testWidgets('a comma adds the tag and keeps typing', (tester) async {
      await tester.pumpWidget(tags([]));
      await tester.enterText(find.byType(TextField), 'Kyoto,Os');
      await tester.pumpAndSettle();
      expect(find.text('Kyoto'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Os');
    });

    testWidgets('new chips animate in; existing ones do not', (tester) async {
      await tester.pumpWidget(tags(['Lisbon']));
      expect(find.ancestor(of: find.text('Lisbon'), matching: find.byType(AeroAnimateIn)), findsNothing);
      await tester.enterText(find.byType(TextField), 'Rome,');
      await tester.pump();
      expect(find.ancestor(of: find.text('Rome'), matching: find.byType(AeroAnimateIn)), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('Backspace in the empty field removes the last tag', (tester) async {
      await tester.pumpWidget(tags(['Lisbon', 'Porto']));
      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pumpAndSettle();
      expect(find.text('Porto'), findsNothing);
      expect(find.text('Lisbon'), findsOneWidget);
    });

    testWidgets('chip remove button removes that tag', (tester) async {
      await tester.pumpWidget(tags(['Lisbon', 'Porto']));
      await tester.tap(find.bySemanticsLabel('Remove Lisbon'));
      await tester.pumpAndSettle();
      expect(find.text('Lisbon'), findsNothing);
    });

    testWidgets('maxTags stops accepting', (tester) async {
      await tester.pumpWidget(tags(['A'], maxTags: 2));
      await tester.enterText(find.byType(TextField), 'B,C,');
      await tester.pumpAndSettle();
      expect(find.text('B'), findsOneWidget);
      expect(find.text('C'), findsNothing);
      expect(find.text('Limit reached'), findsOneWidget);
    });

    testWidgets('reduced motion: adds without errors', (tester) async {
      await tester.pumpWidget(tags([], reduce: true));
      await tester.enterText(find.byType(TextField), 'Oslo,');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Oslo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  // ── Rating ──────────────────────────────────────────────────────────────
  group('AeroRating', () {
    Widget rating({double initial = 0, bool half = false, bool reduce = false, List<double>? log}) => harness(
          _Host<double>(
            initial: initial,
            build: (v, on) => AeroRating(
              value: v,
              allowHalf: half,
              semanticLabel: 'Stay',
              onChanged: (x) {
                log?.add(x);
                on(x);
              },
            ),
          ),
          systemReduceMotion: reduce,
        );

    Offset at(WidgetTester tester, double fraction) {
      final r = tester.getRect(find.byType(CustomPaint).last);
      return Offset(r.left + r.width * fraction, r.center.dy);
    }

    testWidgets('tap picks a star', (tester) async {
      final log = <double>[];
      await tester.pumpWidget(rating(log: log));
      await tester.tapAt(at(tester, 0.5)); // middle of star 3
      await tester.pumpAndSettle();
      expect(log, [3]);
    });

    testWidgets('half stars', (tester) async {
      final log = <double>[];
      await tester.pumpWidget(rating(half: true, log: log));
      await tester.tapAt(at(tester, 0.42)); // left half of star 3
      await tester.pumpAndSettle();
      expect(log.last, 2.5);
    });

    testWidgets('drag across plays one haptic per change', (tester) async {
      final haptics = _recordHaptics(tester);
      final log = <double>[];
      await tester.pumpWidget(rating(log: log));
      final g = await tester.startGesture(at(tester, 0.05));
      for (var f = 0.1; f <= 0.95; f += 0.05) {
        await g.moveTo(at(tester, f));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(log, [1, 2, 3, 4, 5]);
      expect(haptics, hasLength(5));
    });

    testWidgets('slider semantics with increase and decrease', (tester) async {
      final handle = tester.ensureSemantics();
      final log = <double>[];
      await tester.pumpWidget(rating(initial: 3, log: log));
      final node = tester.getSemantics(find.byType(AeroRating));
      final data = node.getSemanticsData();
      expect(data.flagsCollection.isSlider, isTrue);
      expect(data.label, 'Stay');
      expect(data.value, '3 of 5 stars');
      expect(data.increasedValue, '4 of 5 stars');
      // ignore: deprecated_member_use
      tester.binding.pipelineOwner.semanticsOwner!.performAction(node.id, SemanticsAction.increase);
      await tester.pumpAndSettle();
      expect(log, [4]);
      handle.dispose();
    });

    testWidgets('arrow keys, Home and End', (tester) async {
      final log = <double>[];
      await tester.pumpWidget(rating(initial: 2, log: log));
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
      expect(log, [3, 2, 5, 1]);
    });

    testWidgets('read-only: no actions, no changes', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const AeroRating(value: 4.3)));
      final data = tester.getSemantics(find.byType(AeroRating)).getSemanticsData();
      expect(data.flagsCollection.isReadOnly, isTrue);
      expect(data.value, '4.3 of 5 stars');
      expect(data.hasAction(SemanticsAction.increase), isFalse);
      handle.dispose();
    });

    testWidgets('the chosen star pops; not under reduced motion', (tester) async {
      await tester.pumpWidget(rating());
      await tester.tapAt(at(tester, 0.5));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(rating(reduce: true));
      await tester.tapAt(at(tester, 0.5));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('touch area is at least the touch target tall', (tester) async {
      await tester.pumpWidget(rating());
      expect(tester.getSize(find.byType(AeroRating)).height, greaterThanOrEqualTo(44));
    });
  });
}
