import 'dart:ui' show Tristate;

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

void main() {
  // ── List ────────────────────────────────────────────────────────────────
  group('AeroListSection / AeroListTile', () {
    testWidgets('shows header, rows and footer; header is a heading', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const SizedBox(
        width: 360,
        child: AeroListSection(
          header: 'Notifications',
          footer: 'Alerts arrive even when the app is closed.',
          children: [
            AeroListTile(title: 'Gate changes'),
            AeroListTile(title: 'Language', value: 'English', chevron: true),
          ],
        ),
      )));
      expect(find.text('NOTIFICATIONS'), findsOneWidget);
      expect(find.text('Alerts arrive even when the app is closed.'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      final data = tester.getSemantics(find.text('NOTIFICATIONS')).getSemanticsData();
      expect(data.flagsCollection.isHeader, isTrue);
      expect(data.label, 'Notifications');
      handle.dispose();
    });

    testWidgets('interactive row: tap, merged button semantics, touch target', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(harness(SizedBox(
        width: 360,
        child: AeroListSection(children: [
          AeroListTile(
            title: 'Language',
            value: 'English',
            chevron: true,
            size: AeroListTileSize.dense,
            onPressed: () => taps++,
          ),
        ]),
      )));
      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      expect(taps, 1);
      final data = tester.getSemantics(find.text('Language')).getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.label, contains('Language'));
      expect(data.label, contains('English'));
      // Dense rows still keep the minimum touch target when interactive.
      expect(tester.getSize(find.byType(AeroListTile)).height, greaterThanOrEqualTo(44));
      handle.dispose();
    });

    testWidgets('keyboard: focus shows a ring, Enter and Space activate', (tester) async {
      var taps = 0;
      await tester.pumpWidget(harness(SizedBox(
        width: 360,
        child: AeroListSection(children: [AeroListTile(title: 'Language', onPressed: () => taps++)]),
      )));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final ring = find.descendant(
        of: find.byType(AeroListTile),
        matching: find.byWidgetPredicate((w) => w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).border != null),
      );
      expect(ring, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(taps, 2);
    });

    testWidgets('toggle row announces a switch and flips from anywhere on the row', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(SizedBox(
        width: 360,
        child: _Host<bool>(
          initial: false,
          build: (v, on) => AeroListSection(children: [
            AeroListTile(
              title: 'Gate changes',
              toggled: v,
              onPressed: () => on(!v),
              trailing: AeroSwitch(value: v, onChanged: on),
            ),
          ]),
        ),
      )));
      var data = tester.getSemantics(find.text('Gate changes')).getSemanticsData();
      expect(data.flagsCollection.isToggled, Tristate.isFalse);
      await tester.tap(find.text('Gate changes'));
      await tester.pumpAndSettle();
      data = tester.getSemantics(find.text('Gate changes')).getSemanticsData();
      expect(data.flagsCollection.isToggled, Tristate.isTrue);
      handle.dispose();
    });

    testWidgets('disabled row ignores taps and is announced disabled', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(harness(SizedBox(
        width: 360,
        child: AeroListSection(children: [AeroListTile(title: 'Delete account', destructive: true, enabled: false, onPressed: () => taps++)]),
      )));
      await tester.tap(find.text('Delete account'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(taps, 0);
      final data = tester.getSemantics(find.text('Delete account')).getSemanticsData();
      expect(data.flagsCollection.isEnabled, Tristate.isFalse);
      handle.dispose();
    });

    testWidgets('renders plain and inset in RTL and under reduced motion', (tester) async {
      var taps = 0;
      await tester.pumpWidget(harness(
        Directionality(
          textDirection: TextDirection.rtl,
          child: SizedBox(
            width: 360,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AeroListSection(variant: AeroListVariant.plain, children: [
                AeroListTile(title: 'One', chevron: true, leading: const SizedBox.square(dimension: 20), onPressed: () => taps++),
                const AeroListTile(title: 'Two', subtitle: 'Second'),
              ]),
            ]),
          ),
        ),
        systemReduceMotion: true,
      ));
      await tester.tap(find.text('One'));
      await tester.pump();
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    });
  });

  // ── Swipe actions ───────────────────────────────────────────────────────
  group('AeroSwipeActions', () {
    Widget swipe({
      List<String>? log,
      bool fullSwipe = true,
      bool reduce = false,
      TextDirection dir = TextDirection.ltr,
      AeroSwipeController? controller,
      double actionExtent = 76,
      bool focusable = false,
      VoidCallback? onRowPressed,
    }) =>
        harness(
          Directionality(
            textDirection: dir,
            child: SizedBox(
              width: 360,
              child: AeroListSection(children: [
                AeroSwipeActions(
                  fullSwipe: fullSwipe,
                  controller: controller,
                  actionExtent: actionExtent,
                  focusable: focusable,
                  leading: [AeroSwipeAction(label: 'Pin', tone: AeroSwipeActionTone.accent, onPressed: () => log?.add('pin'))],
                  trailing: [
                    AeroSwipeAction(label: 'Delete', tone: AeroSwipeActionTone.destructive, onPressed: () => log?.add('delete')),
                    AeroSwipeAction(label: 'More', onPressed: () => log?.add('more')),
                  ],
                  child: focusable
                      ? const AeroListTile(title: 'Lisbon')
                      : AeroListTile(title: 'Lisbon', onPressed: onRowPressed ?? () => log?.add('row')),
                ),
              ]),
            ),
          ),
          systemReduceMotion: reduce,
        );

    double rowX(WidgetTester tester) => tester.getTopLeft(find.text('Lisbon')).dx;

    testWidgets('swipe left reveals trailing actions; tapping one runs it and closes', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(swipe(log: log));
      final x0 = rowX(tester);
      await tester.timedDrag(find.text('Lisbon'), const Offset(-140, 0), const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(rowX(tester), closeTo(x0 - 152, 0.5)); // two actions × 76
      expect(find.text('Delete'), findsOneWidget);
      expect(find.text('More'), findsOneWidget);
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      expect(log, ['more']);
      expect(rowX(tester), closeTo(x0, 0.5));
    });

    testWidgets('a short slow drag springs back; tapping an open row closes it without pressing it', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(swipe(log: log));
      final x0 = rowX(tester);
      await tester.timedDrag(find.text('Lisbon'), const Offset(-40, 0), const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(rowX(tester), closeTo(x0, 0.5));

      await tester.timedDrag(find.text('Lisbon'), const Offset(80, 0), const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(rowX(tester), closeTo(x0 + 76, 0.5));
      await tester.tap(find.text('Lisbon'));
      await tester.pumpAndSettle();
      expect(rowX(tester), closeTo(x0, 0.5));
      expect(log, isEmpty);
    });

    testWidgets('a quick flick opens even when the drag is short', (tester) async {
      await tester.pumpWidget(swipe());
      final x0 = rowX(tester);
      await tester.fling(find.text('Lisbon'), const Offset(-50, 0), 1500);
      await tester.pumpAndSettle();
      expect(rowX(tester), closeTo(x0 - 152, 0.5));
    });

    testWidgets('full swipe arms with a haptic tick and runs the primary action', (tester) async {
      final haptics = _recordHaptics(tester);
      final log = <String>[];
      await tester.pumpWidget(swipe(log: log));
      final x0 = rowX(tester);
      final gesture = await tester.startGesture(tester.getCenter(find.text('Lisbon')));
      for (var i = 0; i < 14; i++) {
        await gesture.moveBy(const Offset(-20, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(haptics, ['HapticFeedbackType.mediumImpact']);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(log, ['delete']);
      expect(rowX(tester), closeTo(x0, 0.5)); // the row stayed, so it came back
    });

    testWidgets('without full swipe the row rubber-bands past its actions', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(swipe(log: log, fullSwipe: false));
      final x0 = rowX(tester);
      final gesture = await tester.startGesture(tester.getCenter(find.text('Lisbon')));
      await gesture.moveBy(const Offset(-20, 0)); // past the touch slop
      await gesture.moveBy(const Offset(-250, 0));
      await tester.pump();
      final shift = x0 - rowX(tester);
      expect(shift, greaterThan(152));
      expect(shift, lessThan(240));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      expect(rowX(tester), closeTo(x0 - 152, 0.5));
    });

    testWidgets('reduced motion: no rubber-band overshoot, snaps without a spring', (tester) async {
      await tester.pumpWidget(swipe(fullSwipe: false, reduce: true));
      final x0 = rowX(tester);
      final gesture = await tester.startGesture(tester.getCenter(find.text('Lisbon')));
      await gesture.moveBy(const Offset(-20, 0));
      await gesture.moveBy(const Offset(-250, 0));
      await tester.pump();
      expect(x0 - rowX(tester), closeTo(152, 0.5));
      await gesture.up();
      await tester.pump(); // one frame: already settled
      expect(x0 - rowX(tester), closeTo(152, 0.001));
      await tester.pump(const Duration(milliseconds: 100));
      expect(x0 - rowX(tester), closeTo(152, 0.001));
    });

    testWidgets('grabbing a moving row catches it where it is (interruptible)', (tester) async {
      await tester.pumpWidget(swipe());
      final x0 = rowX(tester);
      await tester.timedDrag(find.text('Lisbon'), const Offset(-120, 0), const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 40));
      final mid = rowX(tester);
      expect(mid, isNot(closeTo(x0 - 152, 0.5))); // still moving
      final gesture = await tester.startGesture(tester.getCenter(find.text('Lisbon')));
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.moveBy(const Offset(-20, 0));
      await tester.pump();
      // Picked up near where it was, not reset to closed.
      expect((rowX(tester) - mid).abs(), lessThan(40));
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('opening one row closes the other', (tester) async {
      await tester.pumpWidget(harness(SizedBox(
        width: 360,
        child: AeroSwipeGroup(
          child: AeroListSection(children: [
            for (final t in ['First', 'Second'])
              AeroSwipeActions(
                trailing: [AeroSwipeAction(label: 'Delete $t', onPressed: () {})],
                child: AeroListTile(title: t, onPressed: () {}),
              ),
          ]),
        ),
      )));
      final x0 = tester.getTopLeft(find.text('First')).dx;
      await tester.timedDrag(find.text('First'), const Offset(-90, 0), const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('First')).dx, closeTo(x0 - 76, 0.5));
      await tester.timedDrag(find.text('Second'), const Offset(-90, 0), const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('First')).dx, closeTo(x0, 0.5));
      expect(tester.getTopLeft(find.text('Second')).dx, closeTo(x0 - 76, 0.5));
    });

    testWidgets('actions are custom semantics actions on the row', (tester) async {
      final handle = tester.ensureSemantics();
      final log = <String>[];
      await tester.pumpWidget(swipe(log: log));
      final node = tester.getSemantics(find.byType(AeroSwipeActions));
      final data = node.getSemanticsData();
      expect(data.label, contains('Lisbon'));
      expect(data.flagsCollection.isButton, isTrue);
      final ids = data.customSemanticsActionIds ?? const <int>[];
      final delete = CustomSemanticsAction.getIdentifier(const CustomSemanticsAction(label: 'Delete'));
      expect(ids, containsAll([
        CustomSemanticsAction.getIdentifier(const CustomSemanticsAction(label: 'Pin')),
        delete,
        CustomSemanticsAction.getIdentifier(const CustomSemanticsAction(label: 'More')),
      ]));
      node.owner!.performAction(node.id, SemanticsAction.customAction, delete);
      await tester.pumpAndSettle();
      expect(log, ['delete']);
      // The hidden action buttons are not separate nodes.
      expect(find.bySemanticsLabel('Delete'), findsNothing);
      handle.dispose();
    });

    testWidgets('keyboard: arrow opens and focuses the primary action, Escape closes and returns focus', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(swipe(log: log));
      final x0 = rowX(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final rowFocus = FocusManager.instance.primaryFocus;
      expect(rowFocus, isNotNull);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(rowX(tester), closeTo(x0 - 152, 0.5));
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'trailing action 0');

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(rowX(tester), closeTo(x0, 0.5));
      expect(FocusManager.instance.primaryFocus, rowFocus);

      // Open again and run the focused action with Enter.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(log, ['delete']);
      expect(rowX(tester), closeTo(x0, 0.5));
      expect(FocusManager.instance.primaryFocus, rowFocus);
    });

    testWidgets('focusable: a row with nothing focusable gets its own stop and ring', (tester) async {
      await tester.pumpWidget(swipe(focusable: true));
      final x0 = rowX(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'AeroSwipeActions');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(rowX(tester), closeTo(x0 + 76, 0.5));
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'leading action 0');
    });

    testWidgets('controller opens and closes, and reports the open side', (tester) async {
      final controller = AeroSwipeController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(swipe(controller: controller));
      final x0 = rowX(tester);
      controller.open(AeroSwipeSide.leading);
      await tester.pumpAndSettle();
      expect(controller.openSide, AeroSwipeSide.leading);
      expect(rowX(tester), closeTo(x0 + 76, 0.5));
      controller.close();
      await tester.pumpAndSettle();
      expect(controller.isOpen, isFalse);
      expect(rowX(tester), closeTo(x0, 0.5));
    });

    testWidgets('RTL: swiping toward the leading edge (right) reveals trailing actions', (tester) async {
      await tester.pumpWidget(swipe(dir: TextDirection.rtl));
      final x0 = tester.getTopRight(find.text('Lisbon')).dx;
      await tester.timedDrag(find.text('Lisbon'), const Offset(140, 0), const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(tester.getTopRight(find.text('Lisbon')).dx, closeTo(x0 + 152, 0.5));
      expect(find.text('Delete'), findsOneWidget);
    });

    testWidgets('actions keep the minimum touch target', (tester) async {
      await tester.pumpWidget(swipe(actionExtent: 30));
      await tester.timedDrag(find.text('Lisbon'), const Offset(-140, 0), const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      final action = find.ancestor(of: find.text('More'), matching: find.byType(AeroPressable)).first;
      final size = tester.getSize(action);
      expect(size.width, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(44));
    });

    testWidgets('a vertical scroll closes an open row', (tester) async {
      await tester.pumpWidget(harness(SizedBox(
        width: 360,
        height: 300,
        child: ListView(children: [
          AeroSwipeActions(
            trailing: [AeroSwipeAction(label: 'Delete', onPressed: () {})],
            child: AeroListTile(title: 'Lisbon', onPressed: () {}),
          ),
          const SizedBox(height: 800),
        ]),
      )));
      final x0 = rowX(tester);
      await tester.timedDrag(find.text('Lisbon'), const Offset(-90, 0), const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(rowX(tester), closeTo(x0 - 76, 0.5));
      await tester.drag(find.byType(ListView), const Offset(0, -60));
      await tester.pumpAndSettle();
      expect(rowX(tester), closeTo(x0, 0.5));
    });
  });

  // ── Accordion ───────────────────────────────────────────────────────────
  group('AeroAccordion', () {
    const items = [
      AeroAccordionItem(value: 'bags', title: 'Bags', child: Text('One cabin bag.')),
      AeroAccordionItem(value: 'seat', title: 'Seats', child: Text('Change until check-in.')),
      AeroAccordionItem(value: 'pets', title: 'Pets', enabled: false, child: Text('Small pets only.')),
    ];

    Widget accordion({AeroAccordionType type = AeroAccordionType.single, Set<String> initial = const {}, bool reduce = false}) =>
        harness(
          SizedBox(
            width: 360,
            child: _Host<Set<String>>(
              initial: initial,
              build: (v, on) => AeroAccordion<String>(type: type, value: v, onChanged: on, items: items),
            ),
          ),
          systemReduceMotion: reduce,
        );

    bool visible(WidgetTester tester, String text) =>
        find.text(text).hitTestable().evaluate().isNotEmpty;

    testWidgets('single: opening one closes the other', (tester) async {
      await tester.pumpWidget(accordion());
      expect(visible(tester, 'One cabin bag.'), isFalse);
      await tester.tap(find.text('Bags'));
      await tester.pumpAndSettle();
      expect(visible(tester, 'One cabin bag.'), isTrue);
      await tester.tap(find.text('Seats'));
      await tester.pumpAndSettle();
      expect(visible(tester, 'One cabin bag.'), isFalse);
      expect(visible(tester, 'Change until check-in.'), isTrue);
      await tester.tap(find.text('Seats'));
      await tester.pumpAndSettle();
      expect(visible(tester, 'Change until check-in.'), isFalse);
    });

    testWidgets('multiple: items open independently; disabled items do not open', (tester) async {
      await tester.pumpWidget(accordion(type: AeroAccordionType.multiple));
      await tester.tap(find.text('Bags'));
      await tester.pump();
      await tester.tap(find.text('Seats'));
      await tester.pump();
      await tester.tap(find.text('Pets'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(visible(tester, 'One cabin bag.'), isTrue);
      expect(visible(tester, 'Change until check-in.'), isTrue);
      expect(visible(tester, 'Small pets only.'), isFalse);
    });

    testWidgets('headers announce expanded state; closed content is hidden from semantics', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(accordion());
      var data = tester.getSemantics(find.text('Bags')).getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.flagsCollection.isExpanded, Tristate.isFalse);
      expect(find.bySemanticsLabel('One cabin bag.'), findsNothing);
      await tester.tap(find.text('Bags'));
      await tester.pumpAndSettle();
      data = tester.getSemantics(find.text('Bags')).getSemanticsData();
      expect(data.flagsCollection.isExpanded, Tristate.isTrue);
      expect(find.bySemanticsLabel('One cabin bag.'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('keyboard: Enter toggles the focused header; headers meet the touch target', (tester) async {
      await tester.pumpWidget(accordion());
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(visible(tester, 'One cabin bag.'), isTrue);
      final header = find.ancestor(of: find.text('Bags'), matching: find.byType(AeroPressable)).first;
      expect(tester.getSize(header).height, greaterThanOrEqualTo(44));
    });

    testWidgets('a quick second tap reverses mid-flight from where it is', (tester) async {
      await tester.pumpWidget(accordion());
      final closedHeight = tester.getSize(find.byType(AeroAccordion<String>)).height;
      await tester.tap(find.text('Bags'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final mid = tester.getSize(find.byType(AeroAccordion<String>)).height;
      expect(mid, greaterThan(closedHeight));
      await tester.tap(find.text('Bags'));
      await tester.pump(const Duration(milliseconds: 16));
      final after = tester.getSize(find.byType(AeroAccordion<String>)).height;
      expect((after - mid).abs(), lessThan(20)); // no jump
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(AeroAccordion<String>)).height, closeTo(closedHeight, 0.5));
    });

    testWidgets('reduced motion: opens at once', (tester) async {
      await tester.pumpWidget(accordion(reduce: true));
      final closed = tester.getSize(find.byType(AeroAccordion<String>)).height;
      await tester.tap(find.text('Bags'));
      await tester.pump();
      expect(visible(tester, 'One cabin bag.'), isTrue);
      final open = tester.getSize(find.byType(AeroAccordion<String>)).height;
      expect(open, greaterThan(closed));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getSize(find.byType(AeroAccordion<String>)).height, open);
    });
  });

  group('AeroExpandableCard / AeroCollapsible', () {
    testWidgets('uncontrolled card toggles on tap and keyboard, announces expanded', (tester) async {
      final handle = tester.ensureSemantics();
      final changes = <bool>[];
      await tester.pumpWidget(harness(SizedBox(
        width: 360,
        child: AeroExpandableCard(
          header: const Text('Lisbon → Tokyo'),
          onExpandedChanged: changes.add,
          child: const Text('Seat 14A'),
        ),
      )));
      expect(find.text('Seat 14A').hitTestable(), findsNothing);
      await tester.tap(find.text('Lisbon → Tokyo'));
      await tester.pumpAndSettle();
      expect(find.text('Seat 14A').hitTestable(), findsOneWidget);
      final data = tester.getSemantics(find.text('Lisbon → Tokyo')).getSemanticsData();
      expect(data.flagsCollection.isExpanded, Tristate.isTrue);
      expect(data.flagsCollection.isButton, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(changes, [true, false]);
      expect(find.text('Seat 14A').hitTestable(), findsNothing);
      final header = find.ancestor(of: find.text('Lisbon → Tokyo'), matching: find.byType(AeroPressable)).first;
      expect(tester.getSize(header).height, greaterThanOrEqualTo(44));
      handle.dispose();
    });

    testWidgets('controlled card follows its expanded flag; disabled does not toggle', (tester) async {
      await tester.pumpWidget(harness(const SizedBox(
        width: 360,
        child: AeroExpandableCard(expanded: true, header: Text('Head'), child: Text('Body')),
      )));
      expect(find.text('Body').hitTestable(), findsOneWidget);
      var changes = 0;
      await tester.pumpWidget(harness(SizedBox(
        width: 360,
        child: AeroExpandableCard(
          enabled: false,
          onExpandedChanged: (_) => changes++,
          header: const Text('Head'),
          child: const Text('Body'),
        ),
      )));
      await tester.tap(find.text('Head'));
      await tester.pumpAndSettle();
      expect(changes, 0);
    });

    testWidgets('collapsible: hidden and unfocusable while closed; reduced motion jumps', (tester) async {
      final handle = tester.ensureSemantics();
      Widget build(bool open) => harness(
            SizedBox(width: 300, child: AeroCollapsible(open: open, child: const Text('Fare rules'))),
            systemReduceMotion: true,
          );
      await tester.pumpWidget(build(false));
      expect(find.bySemanticsLabel('Fare rules'), findsNothing);
      await tester.pumpWidget(build(true));
      await tester.pump();
      expect(find.bySemanticsLabel('Fare rules'), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pumpWidget(harness(const SizedBox(
        width: 300,
        child: AeroCollapsible(open: false, maintainState: false, child: Text('Fare rules')),
      )));
      await tester.pumpAndSettle();
      expect(find.text('Fare rules'), findsNothing);
      handle.dispose();
    });
  });

  // ── Separator ───────────────────────────────────────────────────────────
  group('AeroSeparator', () {
    testWidgets('a hairline that is hidden from screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const SizedBox(width: 300, child: AeroSeparator())));
      final size = tester.getSize(find.byType(AeroSeparator));
      final dpr = tester.view.devicePixelRatio;
      expect(size.width, 300);
      expect(size.height, closeTo(1 / dpr, 0.001));
      expect(tester.getSemantics(find.byType(AeroSeparator)).getSemanticsData().label, isEmpty);
      handle.dispose();
    });

    testWidgets('a labelled separator reads only its label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const SizedBox(width: 300, child: AeroSeparator(label: 'or'))));
      expect(find.text('or'), findsOneWidget);
      expect(find.bySemanticsLabel('or'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('inset, thickness, vertical length and className margin', (tester) async {
      await tester.pumpWidget(harness(const SizedBox(
        width: 300,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AeroSeparator(key: Key('inset'), inset: 16, thickness: 2, className: 'my-2 bg-accent'),
          Row(mainAxisSize: MainAxisSize.min, children: [AeroSeparator(key: Key('v'), axis: Axis.vertical, length: 20)]),
        ]),
      )));
      final inset = tester.getSize(find.byKey(const Key('inset')));
      expect(inset.width, 300);
      expect(inset.height, 2 + 16); // thickness + my-2 (8 above and below)
      final v = tester.getSize(find.byKey(const Key('v')));
      expect(v.height, 20);
      expect(v.width, closeTo(1 / tester.view.devicePixelRatio, 0.001));
    });

    testWidgets('vertical separator in an IntrinsicHeight row stretches to the row', (tester) async {
      await tester.pumpWidget(harness(const IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [SizedBox(width: 40, height: 30), AeroSeparator(key: Key('v'), axis: Axis.vertical), SizedBox(width: 40, height: 30)],
        ),
      )));
      expect(tester.getSize(find.byKey(const Key('v'))).height, 30);
    });
  });
}
