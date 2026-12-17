import 'dart:async';

import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// A full-screen Aero app around [home] at 390 × 844.
Future<void> pumpPage(
  WidgetTester tester,
  Widget home, {
  bool reduce = false,
  AeroThemeData? theme,
  EdgeInsets padding = const EdgeInsets.only(top: 47, bottom: 34),
  double keyboard = 0,
}) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AeroApp(
      theme: theme ?? AeroThemeData.minimal(platform: TargetPlatform.iOS),
      builder: (context, inner) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: padding,
          viewPadding: padding,
          viewInsets: EdgeInsets.only(bottom: keyboard),
          disableAnimations: reduce,
        ),
        child: inner!,
      ),
      home: home,
    ),
  );
}

/// Records haptic calls sent to the platform.
List<String> recordHaptics(WidgetTester tester) {
  final calls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') calls.add(call.arguments as String);
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return calls;
}

Widget rows({ScrollController? controller, ScrollPhysics? physics, int count = 40}) => ListView.builder(
  controller: controller,
  physics: physics,
  itemCount: count,
  itemBuilder: (context, i) => SizedBox(height: 60, child: Text('Row $i')),
);

double glassOpacity(WidgetTester tester) {
  final glass = find.descendant(of: find.byType(AeroTopBar), matching: find.byType(AeroGlass));
  if (glass.evaluate().isEmpty) return 0;
  final o = tester.widget<Opacity>(find.ancestor(of: glass, matching: find.byType(Opacity)).first);
  return o.opacity;
}

void main() {
  // ── Top bar ─────────────────────────────────────────────────────────────
  group('AeroTopBar', () {
    testWidgets('glass and hairline fade in once content scrolls under', (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await pumpPage(
        tester,
        Stack(
          children: [
            rows(controller: scroll),
            AeroTopBar(title: 'Inbox', controller: scroll),
          ],
        ),
      );
      expect(glassOpacity(tester), 0);
      scroll.jumpTo(100);
      await tester.pumpAndSettle();
      expect(glassOpacity(tester), closeTo(1, 0.01));
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(glassOpacity(tester), 0);
    });

    testWidgets('reduced motion: glass appears without animating', (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await pumpPage(
        tester,
        Stack(
          children: [
            rows(controller: scroll),
            AeroTopBar(title: 'Inbox', controller: scroll),
          ],
        ),
        reduce: true,
      );
      scroll.jumpTo(100);
      await tester.pump();
      expect(glassOpacity(tester), 1);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('large title collapses into the row and hands over the heading', (tester) async {
      final handle = tester.ensureSemantics();
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await pumpPage(
        tester,
        Stack(
          children: [
            rows(controller: scroll),
            AeroTopBar(title: 'Trips', variant: AeroTopBarStyle.large, controller: scroll),
          ],
        ),
      );
      await tester.pumpAndSettle();
      // At rest the big title is the heading; the row title is hidden.
      expect(find.bySemanticsLabel('Trips'), findsOneWidget);
      final big = tester.getRect(find.text('Trips').last);
      expect(big.top, greaterThan(47 + 44 - 1));
      expect(tester.getSemantics(find.bySemanticsLabel('Trips')).getSemanticsData().flagsCollection.isHeader, isTrue);

      scroll.jumpTo(200);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Trips'), findsOneWidget);
      // Now the inline title speaks, and sits inside the row.
      final inline = tester.getRect(find.text('Trips').first);
      expect(inline.center.dy, closeTo(47 + 22, 2));
      expect(glassOpacity(tester), closeTo(1, 0.01));
      handle.dispose();
    });

    testWidgets('heightOf covers status bar, row and large title', (tester) async {
      late double standard, large, floating;
      await pumpPage(
        tester,
        Builder(
          builder: (context) {
            standard = AeroTopBar.heightOf(context);
            large = AeroTopBar.heightOf(context, variant: AeroTopBarStyle.large);
            floating = AeroTopBar.heightOf(context, variant: AeroTopBarStyle.floating);
            return const SizedBox();
          },
        ),
      );
      expect(standard, 47 + 44);
      expect(large, 47 + 44 + AeroTopBar.largeTitleHeight);
      expect(floating, 47 + 8 + 44 + 8);
    });

    testWidgets('back button: labelled, big enough, pops by tap and keyboard', (tester) async {
      final handle = tester.ensureSemantics();
      final nav = GlobalKey<NavigatorState>();
      await pumpPage(tester, const SizedBox());
      await tester.pumpWidget(
        AeroApp(
          theme: AeroThemeData.minimal(platform: TargetPlatform.iOS),
          navigatorKey: nav,
          home: const SizedBox(),
        ),
      );
      unawaited(
        nav.currentState!.push(
          PageRouteBuilder<void>(
            pageBuilder: (_, _, _) => AeroTopBar(title: 'Detail', leading: AeroTopBar.back()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final back = find.bySemanticsLabel('Back');
      expect(back, findsOneWidget);
      final size = tester.getSize(find.byType(AeroIconButton));
      expect(size.width, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(44));
      await tester.tap(find.byType(AeroIconButton));
      await tester.pumpAndSettle();
      expect(find.text('Detail'), findsNothing);

      unawaited(
        nav.currentState!.push(
          PageRouteBuilder<void>(
            pageBuilder: (_, _, _) => AeroTopBar(title: 'Detail', leading: AeroTopBar.back()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Detail'), findsNothing);
      handle.dispose();
    });

    testWidgets('bg-* paints a solid bar instead of glass', (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await pumpPage(
        tester,
        Stack(
          children: [
            rows(controller: scroll),
            AeroTopBar(title: 'Inbox', controller: scroll, className: 'bg-surface'),
          ],
        ),
      );
      scroll.jumpTo(100);
      await tester.pumpAndSettle();
      expect(glassOpacity(tester), 0);
      expect(find.descendant(of: find.byType(AeroTopBar), matching: find.byType(ColoredBox)), findsWidgets);
    });
  });

  // ── Scaffold ────────────────────────────────────────────────────────────
  group('AeroScaffold', () {
    testWidgets('body starts under the top bar and ends above the nav bar', (tester) async {
      late EdgeInsets bodyPadding;
      await pumpPage(
        tester,
        AeroScaffold(
          topBar: const AeroTopBar(title: 'Trips'),
          navBar: AeroNavBar<int>(
            value: 0,
            onChanged: (_) {},
            items: const [
              AeroNavItem(value: 0, icon: SizedBox(), label: 'One'),
              AeroNavItem(value: 1, icon: SizedBox(), label: 'Two'),
            ],
          ),
          body: Builder(
            builder: (context) {
              bodyPadding = MediaQuery.paddingOf(context);
              return rows();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(bodyPadding.top, 47 + 44);
      expect(bodyPadding.bottom, AeroNavBar.barHeight + 34 + 8);
      // The ListView pads itself by that, so row 0 starts below the bar...
      expect(tester.getTopLeft(find.text('Row 0')).dy, 47 + 44);
      // ...and the body itself still fills the screen behind the bars.
      expect(tester.getRect(find.byType(ListView)).top, 0);
    });

    testWidgets('top bar follows the body scroll without a controller', (tester) async {
      await pumpPage(
        tester,
        AeroScaffold(
          topBar: const AeroTopBar(title: 'Inbox'),
          body: rows(),
        ),
      );
      await tester.pumpAndSettle();
      expect(glassOpacity(tester), 0);
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(glassOpacity(tester), closeTo(1, 0.01));
    });

    testWidgets('extendBody false places the body between the bars', (tester) async {
      await pumpPage(
        tester,
        AeroScaffold(
          topBar: const AeroTopBar(title: 'Inbox'),
          extendBody: false,
          body: rows(),
        ),
      );
      expect(tester.getRect(find.byType(ListView)).top, 47 + 44);
      expect(tester.getTopLeft(find.text('Row 0')).dy, 47 + 44);
    });

    testWidgets('body shrinks above the keyboard', (tester) async {
      await pumpPage(tester, AeroScaffold(body: rows()), keyboard: 300);
      expect(tester.getRect(find.byType(ListView)).bottom, 844 - 300);
      await pumpPage(tester, AeroScaffold(resizeToAvoidKeyboard: false, body: rows()), keyboard: 300);
      expect(tester.getRect(find.byType(ListView)).bottom, 844);
    });

    testWidgets('other top bars are measured', (tester) async {
      await pumpPage(
        tester,
        AeroScaffold(
          topBar: const SizedBox(height: 120, child: Text('Custom')),
          body: rows(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Row 0')).dy, 120);
    });

    testWidgets('className sets the page background', (tester) async {
      await pumpPage(tester, AeroScaffold(className: 'bg-surface', body: const SizedBox()));
      final theme = AeroThemeData.minimal(platform: TargetPlatform.iOS);
      final box = tester.widget<DecoratedBox>(
        find.descendant(of: find.byType(AeroScaffold), matching: find.byType(DecoratedBox)).first,
      );
      expect((box.decoration as BoxDecoration).color, theme.colors.surface);
    });
  });

  // ── Carousel ────────────────────────────────────────────────────────────
  group('AeroCarousel', () {
    Widget carousel({ValueChanged<int>? onPage, Duration? autoplay, AeroHaptic haptic = AeroHaptic.none}) => SizedBox(
      width: 360,
      child: AeroCarousel(
        itemCount: 4,
        semanticLabel: 'Places',
        onPageChanged: onPage,
        autoplayInterval: autoplay,
        haptic: haptic,
        itemBuilder: (context, i) => Center(child: Text('Slide $i')),
      ),
    );

    testWidgets('swipe snaps to the next slide; dots follow', (tester) async {
      final pages = <int>[];
      await tester.pumpWidget(harness(carousel(onPage: pages.add)));
      await tester.drag(find.byType(PageView), const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(pages, [1]);
      final center = tester.getCenter(find.text('Slide 1'));
      expect(center.dx, closeTo(400, 2)); // 800-wide test window, centred
      expect(find.byType(AeroPageDots), findsOneWidget);
    });

    testWidgets('neighbours peek in and are scaled down', (tester) async {
      await tester.pumpWidget(harness(carousel()));
      await tester.pumpAndSettle();
      expect(find.text('Slide 1'), findsOneWidget);
      final scales = tester.widgetList<Transform>(
        find.ancestor(of: find.text('Slide 1'), matching: find.byType(Transform)),
      );
      expect(scales.first.transform.storage[0], lessThan(1));
    });

    testWidgets('one adjustable element for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      final pages = <int>[];
      await tester.pumpWidget(harness(carousel(onPage: pages.add)));
      final node = tester.getSemantics(find.bySemanticsLabel('Places'));
      final data = node.getSemanticsData();
      expect(data.value, '1 of 4');
      expect(data.increasedValue, '2 of 4');
      expect(data.hasAction(SemanticsAction.increase), isTrue);
      expect(data.hasAction(SemanticsAction.decrease), isFalse);
      // ignore: deprecated_member_use
      tester.binding.pipelineOwner.semanticsOwner!.performAction(node.id, SemanticsAction.increase);
      await tester.pumpAndSettle();
      expect(pages, [1]);
      expect(tester.getSemantics(find.bySemanticsLabel('Places')).getSemanticsData().value, '2 of 4');
      handle.dispose();
    });

    testWidgets('arrow keys change slides, focus ring shows', (tester) async {
      final pages = <int>[];
      await tester.pumpWidget(harness(carousel(onPage: pages.add)));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(pages, [1, 2, 3, 2]);
      final ring = find.descendant(
        of: find.byType(AeroCarousel),
        matching: find.byWidgetPredicate(
          (w) => w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).border != null,
        ),
      );
      expect(ring, findsOneWidget);
    });

    testWidgets('autoplay advances, pauses while touched', (tester) async {
      final pages = <int>[];
      await tester.pumpWidget(harness(carousel(onPage: pages.add, autoplay: const Duration(seconds: 3))));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(pages, [1]);
      final gesture = await tester.startGesture(tester.getCenter(find.byType(PageView)));
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      expect(pages, [1]); // held: no advance
      await gesture.up();
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(pages, [1, 2]);
    });

    testWidgets('no autoplay under reduced motion', (tester) async {
      final pages = <int>[];
      await tester.pumpWidget(
        harness(carousel(onPage: pages.add, autoplay: const Duration(seconds: 2)), systemReduceMotion: true),
      );
      await tester.pump(const Duration(seconds: 10));
      expect(pages, isEmpty);
    });

    testWidgets('reduced motion: keys jump without animating or scaling', (tester) async {
      final pages = <int>[];
      await tester.pumpWidget(harness(carousel(onPage: pages.add), systemReduceMotion: true));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(pages, [1]);
      expect(tester.hasRunningAnimations, isFalse);
      final scales = tester.widgetList<Transform>(
        find.ancestor(of: find.text('Slide 1'), matching: find.byType(Transform)),
      );
      expect(scales.every((t) => t.transform.storage[0] == 1), isTrue);
    });
  });

  group('AeroPageDots', () {
    testWidgets('tap either side of the current dot to step; big hit area', (tester) async {
      final calls = <int>[];
      await tester.pumpWidget(harness(AeroPageDots(count: 5, index: 2, onChanged: calls.add)));
      final rect = tester.getRect(find.byType(AeroPageDots));
      expect(rect.height, greaterThanOrEqualTo(44));
      await tester.tapAt(Offset(rect.right - 4, rect.center.dy));
      await tester.tapAt(Offset(rect.left + 4, rect.center.dy));
      expect(calls, [3, 1]);
    });

    testWidgets('adjustable semantics and arrow keys', (tester) async {
      final handle = tester.ensureSemantics();
      final calls = <int>[];
      await tester.pumpWidget(harness(AeroPageDots(count: 3, index: 0, onChanged: calls.add)));
      final data = tester.getSemantics(find.byType(AeroPageDots)).getSemanticsData();
      expect(data.label, 'Page');
      expect(data.value, '1 of 3');
      expect(data.hasAction(SemanticsAction.increase), isTrue);
      expect(data.hasAction(SemanticsAction.decrease), isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(calls, [1]);
      handle.dispose();
    });

    testWidgets('display only without onChanged', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(const AeroPageDots(count: 3, index: 1)));
      final data = tester.getSemantics(find.byType(AeroPageDots)).getSemanticsData();
      expect(data.value, '2 of 3');
      expect(data.hasAction(SemanticsAction.increase), isFalse);
      handle.dispose();
    });

    testWidgets('springs to a new index; jumps under reduced motion', (tester) async {
      Widget dots(int i, {bool reduce = false}) =>
          harness(AeroPageDots(count: 4, index: i), systemReduceMotion: reduce);
      await tester.pumpWidget(dots(0));
      await tester.pumpWidget(dots(2));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      await tester.pumpWidget(dots(0, reduce: true));
      await tester.pumpWidget(dots(3, reduce: true));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  // ── Refresh ─────────────────────────────────────────────────────────────
  group('AeroRefresh', () {
    Widget refresher(Future<void> Function() onRefresh, {ScrollPhysics? physics, Key? key}) => AeroRefresh(
      key: key,
      onRefresh: onRefresh,
      edgeOffset: 0,
      child: rows(physics: physics),
    );

    for (final (name, physics) in [
      ('bouncing', const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics())),
      ('clamping', const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics())),
    ]) {
      testWidgets('pull past the trigger refreshes ($name physics)', (tester) async {
        final haptics = recordHaptics(tester);
        final done = Completer<void>();
        var calls = 0;
        await pumpPage(
          tester,
          refresher(() {
            calls++;
            return done.future;
          }, physics: physics),
        );
        await tester.timedDrag(find.byType(ListView), const Offset(0, 400), const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 400));
        expect(calls, 1);
        expect(haptics, contains('HapticFeedbackType.mediumImpact'));
        expect(find.byType(AeroSpinner), findsOneWidget);
        done.complete();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(AeroSpinner), findsNothing);
      });
    }

    testWidgets('a short pull springs back without refreshing', (tester) async {
      var calls = 0;
      await pumpPage(
        tester,
        refresher(() async => calls++, physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics())),
      );
      await tester.timedDrag(find.byType(ListView), const Offset(0, 40), const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(calls, 0);
      expect(find.byType(AeroGlass), findsNothing);
    });

    testWidgets('pulling from the middle of the list does nothing', (tester) async {
      var calls = 0;
      final scroll = ScrollController(initialScrollOffset: 600);
      addTearDown(scroll.dispose);
      await pumpPage(
        tester,
        AeroRefresh(
          onRefresh: () async => calls++,
          child: ListView.builder(
            controller: scroll,
            itemCount: 40,
            itemBuilder: (_, i) => SizedBox(height: 60, child: Text('Row $i')),
          ),
        ),
      );
      await tester.timedDrag(find.byType(ListView), const Offset(0, 300), const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(calls, 0);
    });

    testWidgets('screen readers get a Refresh action; refreshing is announced', (tester) async {
      final handle = tester.ensureSemantics();
      final done = Completer<void>();
      var calls = 0;
      await pumpPage(
        tester,
        refresher(() {
          calls++;
          return done.future;
        }),
      );
      final action = CustomSemanticsAction(label: 'Refresh');
      final node = tester.getSemantics(
        find.byWidgetPredicate((w) => w is Semantics && w.properties.customSemanticsActions != null),
      );
      expect(node.getSemanticsData().customSemanticsActionIds, contains(CustomSemanticsAction.getIdentifier(action)));
      // ignore: deprecated_member_use
      tester.binding.pipelineOwner.semanticsOwner!.performAction(
        node.id,
        SemanticsAction.customAction,
        CustomSemanticsAction.getIdentifier(action),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(calls, 1);
      final spinner = tester.getSemantics(find.bySemanticsLabel('Refreshing'));
      expect(spinner.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
      done.complete();
      await tester.pump(const Duration(seconds: 1));
      handle.dispose();
    });

    testWidgets('F5 refreshes while focus is inside', (tester) async {
      var calls = 0;
      await pumpPage(
        tester,
        AeroRefresh(
          onRefresh: () async => calls++,
          child: Focus(autofocus: true, child: rows()),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.f5);
      await tester.pump(const Duration(seconds: 1));
      expect(calls, 1);
    });

    testWidgets('state.refresh() runs once at a time', (tester) async {
      final key = GlobalKey<AeroRefreshState>();
      final done = Completer<void>();
      var calls = 0;
      await pumpPage(
        tester,
        refresher(() {
          calls++;
          return done.future;
        }, key: key),
      );
      unawaited(key.currentState!.refresh());
      unawaited(key.currentState!.refresh());
      await tester.pump();
      expect(calls, 1);
      expect(key.currentState!.status, AeroRefreshStatus.refreshing);
      done.complete();
      await tester.pump(const Duration(seconds: 1));
      expect(key.currentState!.status, AeroRefreshStatus.idle);
    });

    testWidgets('reduced motion: the disc settles at once', (tester) async {
      final key = GlobalKey<AeroRefreshState>();
      final done = Completer<void>();
      await pumpPage(tester, refresher(() => done.future, key: key), reduce: true);
      unawaited(key.currentState!.refresh());
      await tester.pump();
      final top = tester.getTopLeft(find.byType(AeroGlass)).dy;
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getTopLeft(find.byType(AeroGlass)).dy, top);
      expect(top, 16); // at rest: indicator size + 16 below the edge
      done.complete();
      await tester.pump();
      await tester.pump();
      expect(find.byType(AeroGlass), findsNothing);
    });

    testWidgets('disabled: no pull and no action', (tester) async {
      final handle = tester.ensureSemantics();
      var calls = 0;
      await pumpPage(
        tester,
        AeroRefresh(
          enabled: false,
          onRefresh: () async => calls++,
          edgeOffset: 0,
          child: rows(physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics())),
        ),
      );
      await tester.timedDrag(find.byType(ListView), const Offset(0, 400), const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(calls, 0);
      handle.dispose();
    });
  });

  // ── Scroll edge ─────────────────────────────────────────────────────────
  group('AeroScrollEdge', () {
    int filters(WidgetTester tester) => find.byType(BackdropFilter).evaluate().length;

    testWidgets('blur shows only on edges with content past them', (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await pumpPage(
        tester,
        AeroScrollEdge(
          effect: AeroScrollEdgeEffect.blur,
          child: rows(controller: scroll),
        ),
      );
      await tester.pump();
      expect(filters(tester), 3); // bottom only
      scroll.jumpTo(300);
      await tester.pump();
      expect(filters(tester), 6); // both
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pump();
      expect(filters(tester), 3); // top only
    });

    testWidgets('strength grows with the distance scrolled', (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await pumpPage(
        tester,
        AeroScrollEdge(
          effect: AeroScrollEdgeEffect.blur,
          sides: const {AeroScrollEdgeSide.top},
          child: rows(controller: scroll),
        ),
      );
      await tester.pump();
      expect(filters(tester), 0);
      scroll.jumpTo(8);
      await tester.pump();
      final weak = (tester.widget<BackdropFilter>(find.byType(BackdropFilter).first).filter);
      scroll.jumpTo(100);
      await tester.pump();
      final strong = (tester.widget<BackdropFilter>(find.byType(BackdropFilter).first).filter);
      expect(weak, isNot(strong));
    });

    testWidgets('solid glass quality: wash only, no blur', (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await pumpPage(
        tester,
        AeroScrollEdge(
          effect: AeroScrollEdgeEffect.blur,
          child: rows(controller: scroll),
        ),
        theme: AeroThemeData.minimal(platform: TargetPlatform.iOS).copyWith(glassQuality: AeroGlassQuality.solid),
      );
      scroll.jumpTo(300);
      await tester.pump();
      expect(filters(tester), 0);
    });

    testWidgets('fade keeps the scroll position and ignores touches', (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      var taps = 0;
      await pumpPage(
        tester,
        AeroScrollEdge(
          child: ListView.builder(
            controller: scroll,
            itemCount: 40,
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => taps++,
              child: SizedBox(height: 60, child: Text('Row $i')),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(ShaderMask), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      final offset = scroll.offset;
      expect(offset, greaterThan(0));
      await tester.pump();
      expect(scroll.offset, offset);
      await tester.tap(find.text('Row 8'));
      expect(taps, 1);
    });

    testWidgets('horizontal lists use the left and right sides', (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await pumpPage(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            height: 80,
            child: AeroScrollEdge(
              effect: AeroScrollEdgeEffect.blur,
              sides: const {AeroScrollEdgeSide.left},
              child: ListView.builder(
                controller: scroll,
                scrollDirection: Axis.horizontal,
                itemCount: 30,
                itemBuilder: (_, i) => SizedBox(width: 80, child: Text('C$i')),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(filters(tester), 0); // right side not allowed, left has nothing past it
      scroll.jumpTo(200);
      await tester.pump();
      expect(filters(tester), 3);
      final band = tester.getRect(find.byType(BackdropFilter).first);
      expect(band.left, 0);
      expect(band.height, 80);
    });
  });
}
