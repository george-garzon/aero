import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

BackdropFilter filterOf(WidgetTester tester) =>
    tester.widget<BackdropFilter>(find.descendant(of: find.byType(AeroGlass), matching: find.bySubtype<BackdropFilter>()).first);

void main() {
  group('AeroGlass', () {
    testWidgets('samples the backdrop at full quality', (tester) async {
      await tester.pumpWidget(harness(const AeroGlass(child: SizedBox.square(dimension: 80))));
      expect(filterOf(tester).enabled, isTrue);
    });

    testWidgets('solid quality keeps the filter in the tree but switched off', (tester) async {
      await tester.pumpWidget(harness(
        const AeroGlass(child: SizedBox.square(dimension: 80)),
        theme: AeroThemeData.minimal(platform: TargetPlatform.iOS).copyWith(glassQuality: AeroGlassQuality.solid),
      ));
      expect(filterOf(tester).enabled, isFalse);
    });

    testWidgets('drops to solid when the system asks for more contrast', (tester) async {
      await tester.pumpWidget(AeroApp(
        theme: AeroThemeData.minimal(platform: TargetPlatform.iOS),
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(highContrast: true), child: child!),
        home: const Center(child: AeroGlass(child: SizedBox.square(dimension: 80))),
      ));
      expect(filterOf(tester).enabled, isFalse);
    });

    testWidgets('shares one backdrop inside AeroGlassGroup', (tester) async {
      await tester.pumpWidget(harness(const AeroGlassGroup(
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          AeroGlass(child: SizedBox.square(dimension: 40)),
          AeroGlass(child: SizedBox.square(dimension: 40)),
        ]),
      )));
      final keys = tester
          .renderObjectList<RenderBackdropFilter>(find.bySubtype<BackdropFilter>())
          .map((r) => r.backdropKey)
          .toSet();
      expect(keys, hasLength(1));
      expect(keys.single, isNotNull);
    });

    testWidgets('standalone glass does not join a group', (tester) async {
      await tester.pumpWidget(harness(const AeroGlass(child: SizedBox.square(dimension: 40))));
      expect(tester.renderObject<RenderBackdropFilter>(find.bySubtype<BackdropFilter>()).backdropKey, isNull);
    });

    testWidgets('accent tint switches text to onAccent', (tester) async {
      final theme = AeroThemeData.minimal(platform: TargetPlatform.iOS);
      await tester.pumpWidget(harness(const AeroGlass(tint: AeroColor.accent, child: Text('Board'))));
      final style = DefaultTextStyle.of(tester.element(find.text('Board'))).style;
      expect(style.color, theme.colors.onAccent);
    });

    test('materials get thicker', () {
      expect(AeroGlassMaterial.thin.blur, lessThan(AeroGlassMaterial.regular.blur));
      expect(AeroGlassMaterial.regular.lightTint, lessThan(AeroGlassMaterial.thick.lightTint));
    });
  });

  group('glass utilities', () {
    test('parse to materials', () {
      expect(AeroStyle.parse('glass').glass, AeroGlassMaterial.regular);
      expect(AeroStyle.parse('glass-thin').glass, AeroGlassMaterial.thin);
      expect(AeroStyle.parse('glass-thick rounded-2xl').glass, AeroGlassMaterial.thick);
      expect(AeroStyle.analyze('glass-thickk').diagnostics.single.suggestion, 'glass-thick');
    });

    testWidgets('AeroBox with `glass` renders an AeroGlass', (tester) async {
      await tester.pumpWidget(harness(const AeroBox(className: 'glass rounded-full p-4', child: Text('Gate B12'))));
      expect(find.byType(AeroGlass), findsOneWidget);
      expect(find.text('Gate B12'), findsOneWidget);
    });

    testWidgets('a glass button swells while pressed', (tester) async {
      await tester.pumpWidget(harness(AeroButton('Share', variant: AeroButtonVariant.glass, onPressed: () {})));
      final button = find.byType(AeroButton);
      final g = await tester.startGesture(tester.getCenter(button));
      await tester.pumpAndSettle();
      final t = tester.widget<Transform>(find.descendant(of: button, matching: find.byType(Transform)).first);
      expect(t.transform.storage[0], closeTo(1.05, 0.005));
      await g.up();
      await tester.pumpAndSettle();
    });
  });

  group('glass on more components', () {
    Widget tabs({bool reduce = false}) => harness(
          SizedBox(
            width: 300,
            child: AeroTabs<int>(
              glass: true,
              value: 0,
              onChanged: (_) {},
              tabs: const [AeroTab(value: 0, label: 'Map'), AeroTab(value: 1, label: 'List'), AeroTab(value: 2, label: 'Saved')],
            ),
          ),
          systemReduceMotion: reduce,
        );

    testWidgets('glass tabs: a glass track, and a lens only while dragging', (tester) async {
      await tester.pumpWidget(tabs());
      expect(find.byType(AeroGlass), findsOneWidget); // the track
      final g = await tester.startGesture(tester.getCenter(find.text('Map')));
      await g.moveBy(const Offset(30, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(AeroGlass), findsNWidgets(2)); // track + lens
      await g.up();
      await tester.pumpAndSettle();
      expect(find.byType(AeroGlass), findsOneWidget);
    });

    testWidgets('glass tabs under reduced motion never grow a lens', (tester) async {
      await tester.pumpWidget(tabs(reduce: true));
      final g = await tester.startGesture(tester.getCenter(find.text('Map')));
      await g.moveBy(const Offset(30, 0));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(AeroGlass), findsOneWidget);
      await g.up();
      await tester.pumpAndSettle();
    });

    testWidgets('a glass bottom sheet is drawn on thick glass', (tester) async {
      await tester.pumpWidget(harness(Builder(
        builder: (context) => AeroButton('Open', onPressed: () {
          showAeroSheet<void>(context: context, glass: true, builder: (_) => const SizedBox(height: 200, child: Text('Seats')));
        }),
      )));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final glass = tester.widget<AeroGlass>(find.ancestor(of: find.text('Seats'), matching: find.byType(AeroGlass)));
      expect(glass.material, AeroGlassMaterial.thick);
    });

    testWidgets('checkbox rises under a glass lens only while held', (tester) async {
      await tester.pumpWidget(harness(AeroCheckbox(value: true, onChanged: (_) {}, semanticLabel: 'Bag')));
      double maxScale() => tester
          .widgetList<Transform>(find.descendant(of: find.byType(AeroCheckbox), matching: find.byType(Transform)))
          .map((t) => t.transform.storage[0])
          .fold(0, (a, b) => a > b ? a : b);
      final g = await tester.startGesture(tester.getCenter(find.byType(AeroCheckbox)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(maxScale(), greaterThan(1.05));
      expect(find.byType(AeroGlass), findsOneWidget);
      await g.up();
      await tester.pumpAndSettle();
      expect(maxScale(), lessThanOrEqualTo(1.0));
      expect(find.byType(AeroGlass), findsNothing);
    });
  });
}
