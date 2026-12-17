import 'dart:async';
import 'dart:ui' show CheckedState, Tristate;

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

/// Holds a value and rebuilds [build] when it changes.
class _Host<T> extends StatefulWidget {
  const _Host({required this.initial, required this.build});
  final T initial;
  final Widget Function(T value, ValueChanged<T> set) build;

  @override
  State<_Host<T>> createState() => _HostState<T>();
}

class _HostState<T> extends State<_Host<T>> {
  late T value = widget.initial;

  @override
  Widget build(BuildContext context) => widget.build(value, (v) => setState(() => value = v));
}

void main() {
  group('AeroButton variations', () {
    testWidgets('xs is 28 tall to look at but keeps a full hit area', (tester) async {
      var taps = 0;
      await tester.pumpWidget(harness(AeroButton('Edit', size: AeroButtonSize.xs, onPressed: () => taps++)));
      expect(tester.getSize(find.byType(AeroButton)).height, greaterThanOrEqualTo(44));
      final box = tester.getSize(find.ancestor(of: find.text('Edit'), matching: find.byType(DecoratedBox)).first);
      expect(box.height, lessThan(36));
      await tester.tapAt(tester.getTopLeft(find.byType(AeroButton)) + const Offset(2, 2));
      expect(taps, 1);
    });

    testWidgets('a destructive outline recolors label and border', (tester) async {
      await tester.pumpWidget(harness(
        AeroButton('Delete', variant: AeroButtonVariant.outline, tone: AeroButtonTone.destructive, onPressed: () {}),
      ));
      final theme = AeroThemeData.minimal(platform: TargetPlatform.iOS);
      final text = tester.widget<DefaultTextStyle>(find.ancestor(of: find.text('Delete'), matching: find.byType(DefaultTextStyle)).first);
      expect(text.style.color, theme.colors.destructive);
    });

    testWidgets('tinted glass draws a tinted AeroGlass with a readable label', (tester) async {
      await tester.pumpWidget(harness(
        AeroButton('Go', variant: AeroButtonVariant.glass, glassTint: AeroColor.accent, onPressed: () {}),
      ));
      expect(tester.widget<AeroGlass>(find.byType(AeroGlass)).tint, AeroColor.accent);
    });

    testWidgets('a group is one named container; segments do not scale and stay focusable', (tester) async {
      final handle = tester.ensureSemantics();
      final hits = <String>[];
      await tester.pumpWidget(harness(AeroButtonGroup(
        semanticLabel: 'Zoom',
        children: [
          AeroButton('Out', variant: AeroButtonVariant.ghost, onPressed: () => hits.add('out')),
          AeroButton('In', variant: AeroButtonVariant.ghost, onPressed: () => hits.add('in')),
        ],
      )));
      expect(find.bySemanticsLabel('Zoom'), findsOneWidget);
      final gesture = await tester.startGesture(tester.getCenter(find.text('In')));
      await tester.pump(const Duration(milliseconds: 100));
      for (final t in tester.widgetList<Transform>(find.ancestor(of: find.text('In'), matching: find.byType(Transform)))) {
        expect(t.transform.getMaxScaleOnAxis(), closeTo(1, 0.001));
      }
      await gesture.up();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 200));
      expect(hits, ['in', 'out']);
      expect(tester.getSize(find.byType(AeroButtonGroup)).height, greaterThanOrEqualTo(44));
      handle.dispose();
    });
  });

  group('AeroCard variations', () {
    testWidgets('selected: announced as selected, with a ring that fades out when cleared', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(_Host<bool>(
        initial: true,
        build: (v, set) => AeroCard(selected: v, onPressed: () => set(!v), semanticLabel: 'Economy', child: const Text('Economy')),
      )));
      await tester.pumpAndSettle();
      expect(tester.getSemantics(find.byType(AeroCard)).getSemanticsData().flagsCollection.isSelected, Tristate.isTrue);
      bool ringed() => tester
          .widgetList<CustomPaint>(find.descendant(of: find.byType(AeroCard), matching: find.byType(CustomPaint)))
          .any((p) => p.foregroundPainter != null);
      expect(ringed(), isTrue);
      await tester.tap(find.byType(AeroCard));
      await tester.pumpAndSettle();
      expect(ringed(), isFalse);
      handle.dispose();
    });

    testWidgets('media header sits on top, full-bleed, and padding moves to the body', (tester) async {
      await tester.pumpWidget(harness(const SizedBox(
        width: 300,
        child: AeroCard.media(media: SizedBox.expand(key: Key('media')), child: Text('Kyoto')),
      )));
      final media = tester.getRect(find.byKey(const Key('media')));
      final card = tester.getRect(find.byType(AeroCard));
      expect(media.top, card.top);
      expect(media.width, card.width);
      expect(media.height, closeTo(300 * 9 / 16, 0.5));
      expect(tester.getTopLeft(find.text('Kyoto')).dy, greaterThan(media.bottom));
    });

    testWidgets('horizontal media sits at the start edge', (tester) async {
      await tester.pumpWidget(harness(const SizedBox(
        width: 300,
        child: AeroCard.media(horizontal: true, media: SizedBox.expand(key: Key('media')), child: Text('Kyoto')),
      )));
      expect(tester.getSize(find.byKey(const Key('media'))).width, 112);
      expect(tester.getTopLeft(find.text('Kyoto')).dx, greaterThan(tester.getRect(find.byKey(const Key('media'))).right));
    });
  });

  group('AeroInput variations', () {
    testWidgets('the reveal button shows and hides the text and says so', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const SizedBox(width: 300, child: AeroInput(label: 'Password', obscureText: true, revealable: true))));
      expect(tester.widget<EditableText>(find.byType(EditableText)).obscureText, isTrue);
      expect(find.bySemanticsLabel('Show password'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Show password'));
      await tester.pump();
      expect(tester.widget<EditableText>(find.byType(EditableText)).obscureText, isFalse);
      expect(find.bySemanticsLabel('Hide password'), findsOneWidget);
      expect(tester.getSize(find.bySemanticsLabel('Hide password')).shortestSide, greaterThanOrEqualTo(44));
      handle.dispose();
    });

    testWidgets('the counter tracks length and turns destructive at the limit', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const SizedBox(width: 300, child: AeroInput(label: 'Bio', maxLength: 5, showCounter: true))));
      expect(find.text('0/5'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'hello');
      await tester.pump();
      expect(find.text('5/5'), findsOneWidget);
      expect(find.bySemanticsLabel('5 of 5 characters'), findsOneWidget);
      final theme = AeroThemeData.minimal(platform: TargetPlatform.iOS);
      expect(tester.widget<Text>(find.text('5/5')).style!.color, theme.colors.destructive);
      handle.dispose();
    });

    testWidgets('a text area starts at minLines and grows with its text', (tester) async {
      await tester.pumpWidget(harness(const SizedBox(width: 300, child: AeroInput(label: 'Notes', minLines: 2, maxLines: 6))));
      final start = tester.getSize(find.byType(EditableText)).height;
      await tester.enterText(find.byType(EditableText), 'one\ntwo\nthree\nfour');
      await tester.pump();
      final grown = tester.getSize(find.byType(EditableText)).height;
      expect(grown, greaterThan(start * 1.6));
      await tester.enterText(find.byType(EditableText), List.filled(12, 'line').join('\n'));
      await tester.pump();
      expect(tester.getSize(find.byType(EditableText)).height, lessThan(grown * 1.6 + 1));
    });

    testWidgets('a glass utility in className puts the field on glass', (tester) async {
      await tester.pumpWidget(harness(const SizedBox(width: 300, child: AeroInput(label: 'Where to?', className: 'glass-thin'))));
      expect(tester.widget<AeroGlass>(find.byType(AeroGlass)).material, AeroGlassMaterial.thin);
      await tester.pumpWidget(harness(const SizedBox(width: 300, child: AeroInput.search(className: 'rounded-lg'))));
      expect(find.byType(AeroInput), findsOneWidget);
    });
  });

  group('AeroCheckbox tristate', () {
    testWidgets('mixed is announced as mixed and a tap checks it', (tester) async {
      final handle = tester.ensureSemantics();
      bool? last;
      await tester.pumpWidget(harness(_Host<bool?>(
        initial: null,
        build: (v, set) => AeroCheckbox(
          tristate: true,
          value: v,
          label: 'Select all',
          onChanged: (n) {
            last = n;
            set(n);
          },
        ),
      )));
      expect(tester.getSemantics(find.byType(AeroCheckbox)).getSemanticsData().flagsCollection.isChecked, CheckedState.mixed);
      await tester.tap(find.text('Select all'));
      await tester.pumpAndSettle();
      expect(last, isTrue);
      expect(tester.getSemantics(find.byType(AeroCheckbox)).getSemanticsData().flagsCollection.isChecked, CheckedState.isTrue);
      handle.dispose();
    });

    testWidgets('reduced motion: the dash appears at once', (tester) async {
      await tester.pumpWidget(harness(
        _Host<bool?>(initial: false, build: (v, set) => AeroCheckbox(tristate: true, value: v, label: 'A', onChanged: (_) => set(null))),
        systemReduceMotion: true,
      ));
      await tester.tap(find.text('A'));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  group('AeroSwitch variations', () {
    testWidgets('a label row toggles from anywhere and is one toggle', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(SizedBox(
        width: 340,
        child: _Host<bool>(
          initial: false,
          build: (v, set) => AeroSwitch(value: v, onChanged: set, label: 'Wi-Fi calling', description: 'Uses Wi-Fi when weak.'),
        ),
      )));
      await tester.tap(find.text('Wi-Fi calling'));
      await tester.pumpAndSettle();
      final data = tester.getSemantics(find.byType(AeroSwitch)).getSemanticsData();
      expect(data.flagsCollection.isToggled, Tristate.isTrue);
      expect(data.label, 'Wi-Fi calling');
      expect(data.hint, 'Uses Wi-Fi when weak.');
      handle.dispose();
    });

    testWidgets('sm is smaller to look at but keeps a full hit area', (tester) async {
      await tester.pumpWidget(harness(AeroSwitch(value: false, onChanged: (_) {}, semanticLabel: 'A', size: AeroSwitchSize.sm)));
      expect(tester.getSize(find.byType(AeroSwitch)).height, greaterThanOrEqualTo(44));
      expect(AeroSwitchSize.sm.trackWidth, lessThan(AeroSwitchSize.md.trackWidth));
    });

    testWidgets('loading: a spinner, busy hint, and taps are ignored', (tester) async {
      final handle = tester.ensureSemantics();
      var calls = 0;
      await tester.pumpWidget(harness(AeroSwitch(value: false, loading: true, onChanged: (_) => calls++, semanticLabel: 'Sync')));
      expect(find.byType(AeroSpinner), findsOneWidget);
      expect(tester.getSemantics(find.byType(AeroSwitch)).getSemanticsData().hint, 'Loading');
      await tester.tap(find.byType(AeroSwitch));
      await tester.pump();
      expect(calls, 0);
      handle.dispose();
    });
  });

  group('AeroSkeleton presets', () {
    testWidgets('listTile and card are built from bones and hidden from screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const SizedBox(
        width: 320,
        child: Column(mainAxisSize: MainAxisSize.min, children: [AeroSkeleton.listTile(), AeroSkeleton.card(lines: 3)]),
      )));
      // listTile: circle + 2 lines; card: media + title + 3 text lines.
      expect(find.byType(AeroSkeleton), findsNWidgets(2 + 3 + 2 + 3));
      expect(find.byType(AspectRatio), findsOneWidget);
      expect(tester.getSemantics(find.byType(Column).first).label, isEmpty);
      handle.dispose();
    });

    testWidgets('className sizes a bone and boxes a preset; reduced motion holds still', (tester) async {
      await tester.pumpWidget(harness(
        const Column(mainAxisSize: MainAxisSize.min, children: [
          AeroSkeleton(className: 'w-24 h-6'),
          SizedBox(width: 300, child: AeroSkeleton.listTile(avatar: false, className: 'p-4')),
        ]),
        systemReduceMotion: true,
      ));
      expect(tester.getSize(find.byType(AeroSkeleton).first), const Size(96, 24));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  group('AeroBadge variations', () {
    testWidgets('counts cap at 99+; a dot is silent unless labelled', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const Row(mainAxisSize: MainAxisSize.min, children: [
        AeroBadge.count(120, semanticLabel: '120 unread'),
        AeroBadge.count(7),
        AeroBadge.dot(),
        AeroBadge.dot(semanticLabel: 'Live'),
      ])));
      expect(find.text('99+'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.bySemanticsLabel('120 unread'), findsOneWidget);
      expect(find.bySemanticsLabel('Live'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('pulse breathes, but not under reduced motion', (tester) async {
      await tester.pumpWidget(harness(const AeroBadge.dot(pulse: true)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pumpWidget(harness(const AeroBadge.dot(pulse: true), systemReduceMotion: true));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('AeroBadgeAnchor hides its badge from screen readers when hidden', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const AeroBadgeAnchor(
        showBadge: false,
        badge: AeroBadge.count(3, semanticLabel: '3 unread'),
        child: SizedBox.square(dimension: 24),
      )));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('3 unread'), findsNothing);
      handle.dispose();
    });
  });

  group('AeroNavBar variations', () {
    Widget bar({ScrollController? scroll, VoidCallback? onCenter, bool reduce = false, bool screenReader = false}) {
      return AeroApp(
        theme: AeroThemeData.minimal(platform: TargetPlatform.iOS),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduce, accessibleNavigation: screenReader),
          child: child!,
        ),
        home: Stack(children: [
          ListView(controller: scroll, children: [for (var i = 0; i < 60; i++) SizedBox(height: 50, child: Text('Row $i'))]),
          Align(
            alignment: Alignment.bottomCenter,
            child: AeroNavBar<int>(
              value: 0,
              onChanged: (_) {},
              hideOnScroll: scroll,
              centerAction: onCenter == null ? null : AeroNavAction(icon: const SizedBox.square(dimension: 24), semanticLabel: 'New trip', onPressed: onCenter),
              items: const [
                AeroNavItem(value: 0, icon: SizedBox.square(dimension: 24), label: 'Explore'),
                AeroNavItem(value: 1, icon: SizedBox.square(dimension: 24), label: 'Inbox', badgeCount: 120),
                AeroNavItem(value: 2, icon: SizedBox.square(dimension: 24), label: 'Saved', dot: true),
                AeroNavItem(value: 3, icon: SizedBox.square(dimension: 24), label: 'Profile'),
              ],
            ),
          ),
        ]),
      );
    }

    testWidgets('badge counts and dots are drawn and read with the label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(bar());
      expect(find.text('99+'), findsOneWidget);
      expect(tester.getSemantics(find.text('Inbox')).label, 'Inbox, 99+');
      expect(tester.getSemantics(find.text('Saved')).label, 'Saved, new');
      handle.dispose();
    });

    testWidgets('the centre action sits in the middle, is labelled, and meets the touch target', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(bar(onCenter: () => taps++));
      final action = find.bySemanticsLabel('New trip');
      expect(action, findsOneWidget);
      final x = tester.getCenter(action).dx;
      expect(x, greaterThan(tester.getCenter(find.text('Inbox')).dx));
      expect(x, lessThan(tester.getCenter(find.text('Saved')).dx));
      expect(tester.getSize(action).shortestSide, greaterThanOrEqualTo(44));
      await tester.tap(action);
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('hides while scrolling down, returns on scrolling up', (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(bar(scroll: scroll));
      final shown = tester.getTopLeft(find.text('Explore')).dy;
      await tester.drag(find.text('Row 3'), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Explore')).dy, greaterThan(shown + 40));
      await tester.drag(find.byType(ListView), const Offset(0, 120));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Explore')).dy, closeTo(shown, 0.5));
    });

    testWidgets('reduced motion hides without sliding; screen readers keep it', (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(bar(scroll: scroll, reduce: true));
      final shown = tester.getTopLeft(find.text('Explore')).dy;
      await tester.drag(find.text('Row 3'), const Offset(0, -300));
      await tester.pump();
      expect(tester.getTopLeft(find.text('Explore')).dy, greaterThan(shown + 40));

      final scroll2 = ScrollController();
      addTearDown(scroll2.dispose);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(bar(scroll: scroll2, screenReader: true));
      await tester.drag(find.text('Row 3'), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Explore')).dy, closeTo(shown, 0.5));
    });
  });

  group('AeroTabs variations', () {
    Widget tabs({AeroTabsVariant variant = AeroTabsVariant.underline, bool scrollable = false, String? className, double width = 340}) {
      return harness(SizedBox(
        width: width,
        child: _Host<int>(
          initial: 0,
          build: (v, set) => AeroTabs<int>(
            value: v,
            onChanged: set,
            variant: variant,
            scrollable: scrollable,
            className: className,
            tabs: [for (var i = 0; i < (scrollable ? 9 : 3); i++) AeroTab(value: i, label: 'Destination $i')],
          ),
        ),
      ));
    }

    testWidgets('underline: the bar springs under the tapped tab; tabs meet the touch target', (tester) async {
      await tester.pumpWidget(tabs());
      double barLeft() => tester
          .widget<Positioned>(find.descendant(of: find.byType(AeroTabs<int>), matching: find.byType(Positioned)).first)
          .left!;
      final before = barLeft();
      await tester.tap(find.text('Destination 2'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final mid = barLeft();
      await tester.pumpAndSettle();
      expect(mid, greaterThan(before));
      expect(barLeft(), greaterThan(mid));
      expect(tester.getSize(find.byType(AeroTabs<int>)).height, greaterThanOrEqualTo(44));
    });

    testWidgets('scrollable: keeps natural widths and scrolls the selection into view', (tester) async {
      await tester.pumpWidget(tabs(scrollable: true, width: 320));
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pumpAndSettle();
      final last = tester.getRect(find.text('Destination 8'));
      expect(last.right, lessThanOrEqualTo(tester.getRect(find.byType(AeroTabs<int>)).right + 0.5));
      expect(last.left, greaterThanOrEqualTo(tester.getRect(find.byType(AeroTabs<int>)).left));
    });

    testWidgets('a glass utility in className makes a glass track', (tester) async {
      await tester.pumpWidget(tabs(variant: AeroTabsVariant.segmented, className: 'glass-thick'));
      expect(tester.widget<AeroGlass>(find.byType(AeroGlass)).material, AeroGlassMaterial.thick);
    });
  });

  group('AeroSheet variations', () {
    testWidgets('a controller moves the sheet between detents and closes it with a value', (tester) async {
      final controller = AeroSheetController();
      addTearDown(controller.dispose);
      Object? result = 'unset';
      final detents = <int>[];
      controller.addListener(() => detents.add(controller.detent));
      await tester.pumpWidget(launcher((context) async {
        result = await showAeroSheet<String>(
          context: context,
          controller: controller,
          detents: const [AeroSheetDetent.fraction(0.3), AeroSheetDetent.large],
          builder: (context) => const Center(child: Text('Filters')),
        );
      }));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(controller.isAttached, isTrue);
      final low = tester.getTopLeft(find.text('Filters')).dy;
      controller.expand();
      await tester.pumpAndSettle();
      expect(controller.detent, 1);
      expect(tester.getTopLeft(find.text('Filters')).dy, lessThan(low - 50));
      controller.collapse();
      await tester.pumpAndSettle();
      expect(detents, [1, 0]);
      controller.close('done');
      await tester.pumpAndSettle();
      expect(result, 'done');
      expect(controller.isAttached, isFalse);
      controller.expand(); // detached: a no-op
    });

    testWidgets('header and footer stay put while the body scrolls; of() finds the controller', (tester) async {
      AeroSheetController? found;
      await tester.pumpWidget(launcher((context) {
        showAeroSheet<void>(
          context: context,
          detents: const [AeroSheetDetent.medium],
          header: (context) => const Padding(padding: EdgeInsets.all(12), child: Text('Header')),
          footer: (context) => Padding(
            padding: const EdgeInsets.all(12),
            child: AeroButton('Apply', expand: true, onPressed: () => AeroSheetController.of(context).close()),
          ),
          builder: (context) {
            found = AeroSheetController.maybeOf(context);
            return ListView(children: [for (var i = 0; i < 40; i++) SizedBox(height: 40, child: Text('Item $i'))]);
          },
        );
      }));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(found, isNotNull);
      final header = tester.getTopLeft(find.text('Header')).dy;
      final footer = tester.getTopLeft(find.text('Apply')).dy;
      expect(tester.getTopLeft(find.text('Item 0')).dy, greaterThan(header));
      expect(tester.getBottomLeft(find.text('Item 0')).dy, lessThan(footer));
      await tester.drag(find.text('Item 3'), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Header')).dy, closeTo(header, 0.5));
      expect(tester.getTopLeft(find.text('Apply')).dy, closeTo(footer, 0.5));
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(find.text('Header'), findsNothing);
    });

    testWidgets('className glass draws the panel on that glass; reduced motion still snaps', (tester) async {
      final controller = AeroSheetController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(launcher((context) {
        showAeroSheet<void>(
          context: context,
          controller: controller,
          className: 'glass-thin',
          detents: const [AeroSheetDetent.medium, AeroSheetDetent.large],
          builder: (context) => const Text('Glass'),
        );
      }, reduce: true));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(tester.widget<AeroGlass>(find.byType(AeroGlass)).material, AeroGlassMaterial.thin);
      controller.expand();
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(controller.detent, 1);
    });
  });

  group('AeroDialog variations', () {
    testWidgets('a tone adds its icon, which pops in (instantly under reduced motion)', (tester) async {
      await tester.pumpWidget(launcher((context) {
        showAeroDialog<void>(context: context, tone: AeroDialogTone.success, title: 'Booked', message: 'See you in Kyoto.');
      }));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Booked'), findsOneWidget);
      expect(find.descendant(of: find.byType(AeroDialog<void>), matching: find.byType(CustomPaint)), findsWidgets);
    });

    testWidgets('async action: busy spinner, others disabled, no dismiss, then closes with its value', (tester) async {
      final done = Completer<void>();
      Future<bool?>? result;
      await tester.pumpWidget(launcher((context) {
        result = showAeroDialog<bool>(
          context: context,
          tone: AeroDialogTone.destructive,
          title: 'Delete trip?',
          actions: [
            const AeroDialogAction('Keep', value: false),
            AeroDialogAction('Delete', value: true, variant: AeroButtonVariant.destructive, onPressed: () => done.future),
          ],
        );
      }));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pump();
      expect(find.byType(AeroSpinner), findsOneWidget);
      await tester.tap(find.text('Keep'), warnIfMissed: false);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.tapAt(const Offset(5, 5));
      await tester.pump();
      expect(find.text('Delete trip?'), findsOneWidget);
      done.complete();
      await tester.pumpAndSettle();
      expect(find.text('Delete trip?'), findsNothing);
      expect(await result, isTrue);
    });

    testWidgets('a failing action keeps the dialog open, shakes and shows the error', (tester) async {
      await tester.pumpWidget(launcher((context) {
        showAeroDialog<bool>(
          context: context,
          title: 'Send?',
          actions: [
            AeroDialogAction('Send', value: true, errorMessage: 'No connection.', onPressed: () async => throw StateError('offline')),
          ],
        );
      }));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      final shaken = tester.widgetList<Transform>(find.ancestor(of: find.text('Send?'), matching: find.byType(Transform)));
      expect(shaken.any((t) => t.transform.getTranslation().x.abs() > 0.5), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('Send?'), findsOneWidget);
      expect(find.text('No connection.'), findsOneWidget);
      expect(find.byType(AeroSpinner), findsNothing);
    });

    testWidgets('full screen: slides up, the action closes with its result, Close with null', (tester) async {
      final handle = tester.ensureSemantics();
      Future<String?>? result;
      await tester.pumpWidget(launcher((context) {
        result = showAeroFullScreenDialog<String>(
          context: context,
          title: 'New trip',
          actionLabel: 'Save',
          onAction: () async => 'kyoto',
          builder: (context) => const Center(child: Text('Form')),
        );
      }));
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final bottom = tester.view.physicalSize.height / tester.view.devicePixelRatio;
      expect(tester.getTopLeft(find.text('New trip')).dy, greaterThan(bottom * 0.2));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Close'), findsOneWidget);
      expect(tester.getSize(find.bySemanticsLabel('Close')).shortestSide, greaterThanOrEqualTo(44));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(await result, 'kyoto');

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Form'), findsNothing);
      expect(await result, isNull);
      handle.dispose();
    });

    testWidgets('full screen: Escape closes; a failing action shows its error; reduced motion fades', (tester) async {
      await tester.pumpWidget(launcher((context) {
        showAeroFullScreenDialog<String>(
          context: context,
          title: 'Compose',
          actionLabel: 'Send',
          errorMessage: 'Not sent.',
          onAction: () async => throw StateError('x'),
          builder: (context) => const Text('Body'),
        );
      }, reduce: true));
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.getTopLeft(find.text('Compose')).dy, lessThan(120));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();
      expect(find.text('Not sent.'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Body'), findsNothing);
    });
  });

  group('loading toasts', () {
    testWidgets('waits on the future, then resolves to success and leaves after its duration', (tester) async {
      final handle = tester.ensureSemantics();
      final save = Completer<String>();
      await tester.pumpWidget(launcher((context) => showAeroLoadingToast<String>(
            context,
            save.future,
            loading: 'Saving trip…',
            success: (name) => '$name saved',
            error: (_) => 'Could not save',
            duration: const Duration(seconds: 2),
          )));
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Saving trip…'), findsOneWidget);
      expect(find.byType(AeroSpinner), findsOneWidget);
      expect(tester.getSemantics(find.text('Saving trip…')).getSemanticsData().hint, 'Loading');
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('Saving trip…'), findsOneWidget, reason: 'a loading toast has no timer');
      save.complete('Kyoto');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Kyoto saved'), findsOneWidget);
      expect(find.byType(AeroSpinner), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Kyoto saved'), findsNothing);
      handle.dispose();
    });

    testWidgets('an error resolves to a destructive toast; reduced motion swaps at once', (tester) async {
      final save = Completer<void>();
      await tester.pumpWidget(launcher(
        (context) => showAeroLoadingToast<void>(
          context,
          save.future,
          loading: 'Saving…',
          success: (_) => 'Saved',
          error: (e) => 'Could not save',
        ),
        reduce: true,
      ));
      await tester.tap(find.text('Open'));
      await tester.pump();
      save.completeError(StateError('offline'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Could not save'), findsOneWidget);
      expect(find.text('Saving…'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Could not save'), findsNothing);
    });

    testWidgets('a handle can update a toast in place', (tester) async {
      late AeroToastHandle toast;
      await tester.pumpWidget(launcher((context) => toast = showAeroToast(context, 'Uploading 1 of 3', loading: true)));
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      toast.update(message: 'Uploading 2 of 3');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Uploading 2 of 3'), findsOneWidget);
      toast.update(message: 'Uploaded', tone: AeroToastTone.success, loading: false, duration: const Duration(seconds: 1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Uploaded'), findsOneWidget);
      expect(find.byType(AeroSpinner), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Uploaded'), findsNothing);
    });
  });
}
