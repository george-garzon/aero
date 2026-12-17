import 'package:aero_kit/aero_kit.dart';
import 'package:aero_showcase/demos/carousel_featured.dart';
import 'package:aero_showcase/demos/demos.dart';
import 'package:aero_showcase/demos/refresh_inbox.dart';
import 'package:aero_showcase/demos/scaffold_tabs.dart';
import 'package:aero_showcase/demos/scroll_edge_lists.dart';
import 'package:aero_showcase/demos/top_bar_large.dart';
import 'package:aero_showcase/main.dart';
import 'package:aero_showcase/settings.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> phone(WidgetTester tester, {double textScale = 1}) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> frames(WidgetTester tester, [Duration duration = const Duration(milliseconds: 900)]) async {
  for (var t = Duration.zero; t < duration; t += const Duration(milliseconds: 16)) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

final mine = [
  Demo('top-bar-large', 'Top bar', '', (_) => const TopBarLargeDemo(), fullBleed: true),
  Demo('scaffold-tabs', 'Scaffold', '', (_) => const ScaffoldTabsDemo(), fullBleed: true),
  Demo('carousel-featured', 'Carousel', '', (_) => const CarouselFeaturedDemo()),
  Demo('refresh-inbox', 'Refresh', '', (_) => const RefreshInboxDemo(), fullBleed: true),
  Demo('scroll-edge-lists', 'Scroll edge', '', (_) => const ScrollEdgeListsDemo()),
];

Widget embed(Demo d, {AeroThemeMode mode = AeroThemeMode.light, String preset = 'minimal'}) => ShowcaseApp(
      settings: ValueNotifier(ShowcaseSettings(mode: mode, preset: preset, platform: TargetPlatform.iOS)),
      embedded: d,
    );

void main() {
  for (final d in mine) {
    for (final mode in [AeroThemeMode.light, AeroThemeMode.dark]) {
      testWidgets('${d.id} · ${mode.name}', (tester) async {
        await phone(tester);
        await tester.pumpWidget(embed(d, mode: mode));
        await frames(tester);
        expect(tester.takeException(), isNull);
      });
    }
    testWidgets('${d.id} · native preset, 1.5× text', (tester) async {
      await phone(tester, textScale: 1.5);
      await tester.pumpWidget(embed(d, preset: 'native'));
      await frames(tester);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('refresh demo: pull and button', (tester) async {
    await phone(tester);
    await tester.pumpWidget(embed(mine[3]));
    await frames(tester);
    await tester.timedDrag(find.byType(ListView), const Offset(0, 400), const Duration(milliseconds: 500));
    await frames(tester, const Duration(milliseconds: 2500));
    expect(find.text('New message 1'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Refresh').last);
    await frames(tester, const Duration(milliseconds: 2500));
    expect(find.text('New message 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('top bar + scaffold demos scroll', (tester) async {
    await phone(tester);
    for (final d in [mine[0], mine[1]]) {
      await tester.pumpWidget(embed(d));
      await frames(tester);
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await frames(tester);
      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await frames(tester);
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('carousel demo swipes and autoplays', (tester) async {
    await phone(tester);
    await tester.pumpWidget(embed(mine[2]));
    await frames(tester);
    await tester.drag(find.byType(PageView), const Offset(-250, 0));
    await frames(tester);
    await frames(tester, const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
