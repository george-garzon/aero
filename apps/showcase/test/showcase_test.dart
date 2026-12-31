import 'package:aero_kit/aero_kit.dart';
import 'package:aero_showcase/bridge/bridge.dart';
import 'package:aero_showcase/demos/bottom_sheet_basic.dart';
import 'package:aero_showcase/demos/demos.dart';
import 'package:aero_showcase/main.dart';
import 'package:aero_showcase/screens/travel/travel_dashboard.dart';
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

/// Pumps real frames for [duration]: the travel screen never settles (its
/// clock ticks and the route flows), so pumpAndSettle would time out.
Future<void> frames(WidgetTester tester, [Duration duration = const Duration(milliseconds: 900)]) async {
  for (var t = Duration.zero; t < duration; t += const Duration(milliseconds: 16)) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Widget embed(Demo d, {AeroThemeMode mode = AeroThemeMode.light, String preset = 'minimal'}) => ShowcaseApp(
      settings: ValueNotifier(ShowcaseSettings(mode: mode, preset: preset, platform: TargetPlatform.iOS)),
      embedded: d,
    );

void main() {
  group('every demo renders cleanly', () {
    for (final d in demos) {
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
  });

  testWidgets('demo ids match the registry contract', (tester) async {
    expect(demos.map((d) => d.id), containsAll(['area-chart-interactive', 'area-chart-default', 'area-chart-linear', 'area-chart-step', 'area-chart-legend', 'area-chart-stacked', 'area-chart-stacked-expanded', 'area-chart-icons', 'area-chart-gradient', 'area-chart-axes', 'button-variants', 'button-states', 'card-basic', 'tabs-basic', 'bottom-sheet-basic', 'style-utilities', 'travel-dashboard',
      'glass-surfaces', 'glass-map', 'badge-variants', 'switch-settings', 'checkbox-extras', 'input-form', 'skeleton-loading',
      'dialog-confirm', 'toast-feedback', 'nav-bar-floating']));
  });

  testWidgets('gallery renders and switches theme', (tester) async {
    await phone(tester);
    final settings = ValueNotifier(const ShowcaseSettings(mode: AeroThemeMode.light, platform: TargetPlatform.iOS));
    await tester.pumpWidget(ShowcaseApp(settings: settings));
    await frames(tester);
    await tester.tap(find.text('Dark'));
    await frames(tester);
    expect(settings.value.mode, AeroThemeMode.dark);
    expect(tester.takeException(), isNull);
  });

  group('travel dashboard', () {
    testWidgets('tabs switch sections', (tester) async {
      await phone(tester);
      await tester.pumpWidget(embed(demoById('travel-dashboard')!));
      await frames(tester);
      expect(find.text('Departs in'), findsOneWidget);
      await tester.tap(find.text('Itinerary'));
      await frames(tester);
      expect(find.text('Layover in Doha'), findsOneWidget);
      await tester.tap(find.text('Prices'));
      await frames(tester);
      expect(find.text('Track price'), findsOneWidget);
      await tester.ensureVisible(find.text('Track price'));
      await frames(tester);
      await tester.tap(find.text('Track price'));
      await frames(tester);
      expect(find.text('Tracking price'), findsOneWidget);
    });

    testWidgets('change seat through the sheet', (tester) async {
      await phone(tester);
      await tester.pumpWidget(embed(demoById('travel-dashboard')!));
      await frames(tester);
      await tester.ensureVisible(find.text('Change seat'));
      await frames(tester);
      await tester.tap(find.text('Change seat'));
      await frames(tester);
      // At the medium detent, the end of the list must be reachable by scrolling.
      await tester.scrollUntilVisible(
        find.text('Seat 28F'),
        120,
        scrollable: find.descendant(of: find.byType(SeatList), matching: find.byType(Scrollable)).first,
      );
      await tester.ensureVisible(find.text('Seat 28F'));
      await frames(tester);
      expect(tester.getBottomLeft(find.text('Seat 28F')).dy, lessThan(844));
      await tester.scrollUntilVisible(
        find.text('Seat 21F'),
        -120,
        scrollable: find.descendant(of: find.byType(SeatList), matching: find.byType(Scrollable)).first,
      );
      await frames(tester);
      await tester.tap(find.text('Seat 21F'));
      await frames(tester);
      expect(find.text('21F'), findsOneWidget);
      expect(find.byType(TravelDashboard), findsOneWidget);
    });
  });

  testWidgets('glass map: glass sheet picks a stop', (tester) async {
    await phone(tester);
    await tester.pumpWidget(embed(demoById('glass-map')!));
    await frames(tester);
    await tester.tap(find.text('Choose a stop'));
    await frames(tester);
    final sheetGlass = find.ancestor(of: find.text('Nearby stops'), matching: find.byType(AeroGlass));
    expect(tester.widget<AeroGlass>(sheetGlass.first).material, AeroGlassMaterial.thick);
    await tester.tap(find.text('Rossio'));
    await frames(tester);
    expect(find.text('Stop: Rossio'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('docs message contract', () {
    test('accepts only the exact theme message', () {
      expect(themeFromMessage({'source': 'aero-docs', 'type': 'aero:theme', 'theme': 'dark'}), 'dark');
      expect(themeFromMessage({'source': 'aero-docs', 'type': 'aero:theme', 'theme': 'neon'}), isNull);
      expect(themeFromMessage({'source': 'evil', 'type': 'aero:theme', 'theme': 'dark'}), isNull);
      expect(themeFromMessage('aero:theme dark'), isNull);
      expect(themeFromMessage(null), isNull);
    });

    test('settings read from the query string', () {
      final s = ShowcaseSettings.fromQuery({'theme': 'dark', 'preset': 'native', 'platform': 'android'});
      expect(s.mode, AeroThemeMode.dark);
      expect(s.preset, 'native');
      expect(s.platform, TargetPlatform.android);
      expect(ShowcaseSettings.fromQuery({'theme': '<script>'}).mode, AeroThemeMode.system);
    });
  });
}
