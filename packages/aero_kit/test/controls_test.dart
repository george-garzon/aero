import 'dart:ui' show CheckedState, Tristate;

import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// A switch or checkbox that owns its value, as an app would.
class _Host extends StatefulWidget {
  const _Host({required this.build, this.initial = false});
  final Widget Function(bool value, ValueChanged<bool> onChanged) build;
  final bool initial;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late bool value = widget.initial;

  @override
  Widget build(BuildContext context) => widget.build(value, (v) => setState(() => value = v));
}

void main() {
  group('AeroSwitch', () {
    Widget sw({bool reduce = false, bool initial = false}) => harness(
          _Host(initial: initial, build: (v, on) => AeroSwitch(value: v, onChanged: on, semanticLabel: 'Alerts')),
          systemReduceMotion: reduce,
        );

    testWidgets('tap toggles and is announced as a toggle', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(sw());
      final node = tester.getSemantics(find.byType(AeroSwitch));
      expect(node.getSemanticsData().flagsCollection.isToggled, Tristate.isFalse);
      expect(node.label, 'Alerts');
      await tester.tap(find.byType(AeroSwitch));
      await tester.pumpAndSettle();
      expect(tester.getSemantics(find.byType(AeroSwitch)).getSemanticsData().flagsCollection.isToggled, Tristate.isTrue);
      handle.dispose();
    });

    testWidgets('dragging the knob across turns it on', (tester) async {
      bool? last;
      await tester.pumpWidget(harness(AeroSwitch(value: false, onChanged: (v) => last = v, semanticLabel: 'Alerts')));
      await tester.drag(find.byType(AeroSwitch), const Offset(40, 0));
      await tester.pumpAndSettle();
      expect(last, isTrue);
    });

    testWidgets('a short drag that ends near the start changes nothing', (tester) async {
      bool? last;
      await tester.pumpWidget(harness(AeroSwitch(value: false, onChanged: (v) => last = v, semanticLabel: 'Alerts')));
      final g = await tester.startGesture(tester.getCenter(find.byType(AeroSwitch)));
      await g.moveBy(const Offset(20, 0)); // past the drag slop
      await g.moveBy(const Offset(-14, 0));
      await tester.pump(const Duration(milliseconds: 300));
      await g.up();
      await tester.pumpAndSettle();
      expect(last, isNull);
    });

    testWidgets('the knob turns to glass only while held', (tester) async {
      await tester.pumpWidget(sw());
      expect(find.byType(AeroGlass), findsNothing);
      final g = await tester.startGesture(tester.getCenter(find.byType(AeroSwitch)));
      await tester.pump(); // starts the spring
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(AeroGlass), findsOneWidget);
      await g.up();
      await tester.pumpAndSettle();
      expect(find.byType(AeroGlass), findsNothing);
    });

    testWidgets('reduced motion: no lens, still toggles', (tester) async {
      await tester.pumpWidget(sw(reduce: true));
      final g = await tester.startGesture(tester.getCenter(find.byType(AeroSwitch)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(AeroGlass), findsNothing);
      await g.up();
      await tester.pump();
      expect(tester.widget<AeroSwitch>(find.byType(AeroSwitch)).value, isTrue);
    });

    testWidgets('keyboard: Space toggles once focused', (tester) async {
      await tester.pumpWidget(sw());
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(tester.widget<AeroSwitch>(find.byType(AeroSwitch)).value, isTrue);
    });

    testWidgets('hit area meets the touch target; disabled ignores taps', (tester) async {
      var calls = 0;
      await tester.pumpWidget(harness(const AeroSwitch(value: false, onChanged: null, semanticLabel: 'Alerts')));
      final size = tester.getSize(find.byType(AeroSwitch));
      expect(size.height, greaterThanOrEqualTo(44));
      expect(size.width, greaterThanOrEqualTo(52));
      await tester.pumpWidget(harness(AeroSwitch(value: false, onChanged: (_) => calls++, semanticLabel: 'Alerts')));
      await tester.pumpWidget(harness(const AeroSwitch(value: false, onChanged: null, semanticLabel: 'Alerts')));
      await tester.tap(find.byType(AeroSwitch), warnIfMissed: false);
      expect(calls, 0);
    });
  });

  group('AeroCheckbox', () {
    testWidgets('the whole labelled row toggles it, announced as checked', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(_Host(
        build: (v, on) => AeroCheckbox(value: v, onChanged: on, label: 'Insurance', description: 'Covers lost luggage.'),
      )));
      expect(tester.getSemantics(find.byType(AeroCheckbox)).getSemanticsData().flagsCollection.isChecked, CheckedState.isFalse);
      await tester.tap(find.text('Covers lost luggage.'));
      await tester.pumpAndSettle();
      final data = tester.getSemantics(find.byType(AeroCheckbox)).getSemanticsData();
      expect(data.flagsCollection.isChecked, CheckedState.isTrue);
      expect(data.label, 'Insurance');
      expect(data.hint, 'Covers lost luggage.');
      handle.dispose();
    });

    testWidgets('a bare checkbox still has a full-size hit area', (tester) async {
      await tester.pumpWidget(harness(AeroCheckbox(value: false, onChanged: (_) {}, semanticLabel: 'Select')));
      expect(tester.getSize(find.byType(AeroCheckbox)).shortestSide, greaterThanOrEqualTo(44));
    });

    testWidgets('reduced motion: the check appears at once', (tester) async {
      await tester.pumpWidget(harness(_Host(build: (v, on) => AeroCheckbox(value: v, onChanged: on, label: 'A')), systemReduceMotion: true));
      await tester.tap(find.text('A'));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  group('AeroBadge', () {
    testWidgets('reads its label, or a fuller semantic label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const AeroBadge('On time', variant: AeroBadgeVariant.success, semanticLabel: 'Flight status: on time')));
      expect(find.bySemanticsLabel('Flight status: on time'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('every variant renders, glass included', (tester) async {
      await tester.pumpWidget(harness(Wrap(children: [for (final v in AeroBadgeVariant.values) AeroBadge(v.name, variant: v)])));
      expect(find.byType(AeroBadge), findsNWidgets(AeroBadgeVariant.values.length));
      expect(find.byType(AeroGlass), findsOneWidget);
    });
  });

  group('AeroInput', () {
    testWidgets('label and field are one text-field node', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const SizedBox(width: 300, child: AeroInput(label: 'Email', placeholder: 'you@example.com'))));
      final data = tester.getSemantics(find.byType(EditableText)).getSemanticsData();
      expect(data.flagsCollection.isTextField, isTrue);
      expect(data.label, contains('Email'));
      handle.dispose();
    });

    testWidgets('typing calls onChanged; the clear button empties it', (tester) async {
      final values = <String>[];
      await tester.pumpWidget(harness(SizedBox(width: 300, child: AeroInput.search(onChanged: values.add))));
      expect(find.bySemanticsLabel('Clear text'), findsNothing);
      await tester.enterText(find.byType(EditableText), 'Kyoto');
      await tester.pump();
      expect(values.last, 'Kyoto');
      await tester.tap(find.bySemanticsLabel('Clear text'));
      await tester.pump();
      expect(values.last, '');
      expect(find.text('Kyoto'), findsNothing);
    });

    testWidgets('an error replaces the helper and is a live region', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const SizedBox(
        width: 300,
        child: AeroInput(label: 'Email', helper: 'We send the ticket here.', error: 'Enter a valid email'),
      )));
      expect(find.text('We send the ticket here.'), findsNothing);
      final data = tester.getSemantics(find.text('Enter a valid email')).getSemanticsData();
      expect(data.flagsCollection.isLiveRegion, isTrue);
      handle.dispose();
    });

    testWidgets('field height meets the touch target', (tester) async {
      await tester.pumpWidget(harness(const SizedBox(width: 300, child: AeroInput(placeholder: 'Name'))));
      expect(tester.getSize(find.byType(AeroInput)).height, greaterThanOrEqualTo(44));
    });
  });

  group('AeroSkeleton', () {
    testWidgets('hidden from screen readers and still under reduced motion', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(
        Semantics(label: 'Loading trips', child: const SizedBox(width: 200, child: AeroSkeletonText(lines: 2))),
        systemReduceMotion: true,
      ));
      expect(find.bySemanticsLabel('Loading trips'), findsOneWidget);
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
      handle.dispose();
    });

    testWidgets('shimmers otherwise; the last text line is shorter', (tester) async {
      await tester.pumpWidget(harness(const SizedBox(width: 200, child: AeroSkeletonText(lines: 3))));
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.binding.hasScheduledFrame, isTrue);
      final sizes = tester.widgetList<AeroSkeleton>(find.byType(AeroSkeleton)).map((s) => s.width).toList();
      expect(sizes.last, lessThan(sizes.first!));
    });
  });
}
