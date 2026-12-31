import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

final _themes = <String, AeroThemeData>{
  for (final b in Brightness.values)
    for (final p in [TargetPlatform.iOS, TargetPlatform.android]) ...{
      'minimal ${b.name} ${p.name}': AeroThemeData.minimal(brightness: b, platform: p),
      'native ${b.name} ${p.name}': AeroThemeData.native(brightness: b, platform: p),
      'logbook ${b.name} ${p.name}': AeroThemeData.logbook(brightness: b, platform: p),
    },
};

BoxDecoration _decoration(WidgetTester tester) => tester
    .widget<DecoratedBox>(find.descendant(of: find.byType(AeroIconTile), matching: find.byType(DecoratedBox)).first)
    .decoration as BoxDecoration;

Color? _iconColor(WidgetTester tester) => IconTheme.of(tester.element(find.byType(Icon))).color;

Widget _list() => AeroListSection(
      footer: 'Pick what to log.',
      children: [
        for (final hue in AeroIconTileHue.values)
          AeroListTile(
            leading: AeroIconTile(icon: const Icon(Icons.bedtime_outlined), hue: hue),
            title: 'Entry ${hue.name}',
            subtitle: 'A longer line that says what this kind of entry is',
            chevron: true,
            onPressed: () {},
          ),
      ],
    );

void main() {
  group('contrast', () {
    for (final MapEntry(key: name, value: theme) in _themes.entries) {
      test('every hue holds 3:1 in $name', () {
        for (final hue in AeroIconTileHue.values) {
          final c = AeroIconTile.colorsFor(theme, hue);
          expect(c.tile.a, 1, reason: hue.name);
          expect(AeroThemeData.contrastRatio(c.icon, c.tile), greaterThanOrEqualTo(3), reason: hue.name);
        }
      });

      test('hues stay distinct in $name', () {
        final tiles = {for (final hue in AeroIconTileHue.values) AeroIconTile.colorsFor(theme, hue).tile};
        expect(tiles, hasLength(AeroIconTileHue.values.length));
      });

      test('any custom color holds 3:1 in $name', () {
        for (final v in [0xFFFFFFFF, 0xFF000000, 0xFFFFFF00, 0xFF0000FF, 0xFF808080, 0x33FF8800]) {
          final c = AeroIconTile.colorsFor(theme, AeroIconTileHue.accent, color: Color(v));
          expect(AeroThemeData.contrastRatio(c.icon, c.tile), greaterThanOrEqualTo(3), reason: v.toRadixString(16));
        }
      });
    }

    test('derived hues keep their hue under a grey accent', () {
      final theme = AeroThemeData.minimal(accent: const Color(0xFF444444));
      for (final hue in [AeroIconTileHue.teal, AeroIconTileHue.violet, AeroIconTileHue.yellow]) {
        final c = AeroIconTile.colorsFor(theme, hue);
        expect(HSLColor.fromColor(c.icon).saturation, greaterThan(0.5), reason: hue.name);
        expect(AeroThemeData.contrastRatio(c.icon, c.tile), greaterThanOrEqualTo(3), reason: hue.name);
      }
    });
  });

  testWidgets('sizes are 28, 34 and 40 with matching icons', (tester) async {
    for (final (size, extent, icon) in [
      (AeroIconTileSize.sm, 28.0, 16.0),
      (AeroIconTileSize.md, 34.0, 20.0),
      (AeroIconTileSize.lg, 40.0, 24.0),
    ]) {
      await tester.pumpWidget(harness(AeroIconTile(icon: const Icon(Icons.bedtime_outlined), size: size)));
      expect(tester.getSize(find.byType(AeroIconTile)), Size.square(extent));
      expect(tester.getSize(find.byType(Icon)), Size.square(icon));
      expect(tester.getCenter(find.byType(Icon)), tester.getCenter(find.byType(AeroIconTile)));
    }
  });

  testWidgets('paints the hue, and color overrides it', (tester) async {
    final theme = AeroThemeData.logbook(platform: TargetPlatform.iOS);
    await tester.pumpWidget(harness(
      const AeroIconTile(icon: Icon(Icons.bedtime_outlined), hue: AeroIconTileHue.green),
      theme: theme,
    ));
    expect(_decoration(tester).color, AeroIconTile.colorsFor(theme, AeroIconTileHue.green).tile);
    expect(_decoration(tester).borderRadius, BorderRadius.circular(10));
    expect(_iconColor(tester), theme.colors.success);

    const pink = Color(0xFFC2185B);
    await tester.pumpWidget(harness(
      const AeroIconTile(icon: Icon(Icons.bedtime_outlined), hue: AeroIconTileHue.green, color: pink),
      theme: theme,
    ));
    expect(_decoration(tester).color, AeroIconTile.colorsFor(theme, AeroIconTileHue.accent, color: pink).tile);
  });

  testWidgets('className overrides defaults and style overrides className', (tester) async {
    final theme = AeroThemeData.minimal(platform: TargetPlatform.iOS);
    await tester.pumpWidget(harness(
      const AeroIconTile(
        icon: Icon(Icons.bedtime_outlined),
        className: 'bg-subtle text-foreground rounded-full',
        style: AeroStyle(background: AeroColor.border),
      ),
      theme: theme,
    ));
    expect(_decoration(tester).color, theme.colors.border);
    expect(_decoration(tester).borderRadius, BorderRadius.circular(9999));
    expect(_iconColor(tester), theme.colors.foreground);
  });

  testWidgets('silent by default, announced with a semanticLabel', (tester) async {
    final handle = tester.ensureSemantics();
    const icon = Icon(Icons.bedtime_outlined, semanticLabel: 'moon');
    await tester.pumpWidget(harness(const AeroIconTile(icon: icon)));
    expect(find.bySemanticsLabel('moon'), findsNothing);

    await tester.pumpWidget(harness(const AeroIconTile(icon: icon, semanticLabel: 'Sleep')));
    expect(find.bySemanticsLabel('Sleep'), findsOneWidget);
    expect(find.bySemanticsLabel('moon'), findsNothing);
    handle.dispose();
  });

  for (final (name, theme, scale, direction) in [
    ('logbook light', AeroThemeData.logbook(platform: TargetPlatform.iOS), 1.0, TextDirection.ltr),
    ('logbook dark', AeroThemeData.logbook(brightness: Brightness.dark, platform: TargetPlatform.iOS), 1.0, TextDirection.ltr),
    ('native at 1.5x text', AeroThemeData.native(platform: TargetPlatform.iOS), 1.5, TextDirection.ltr),
    ('native at 1.5x text, RTL', AeroThemeData.native(platform: TargetPlatform.iOS), 1.5, TextDirection.rtl),
  ]) {
    testWidgets('a list of every hue fits: $name', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
            child: Directionality(textDirection: direction, child: SingleChildScrollView(child: _list())),
          ),
        ),
        theme: theme,
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(AeroIconTile).first), const Size.square(34));
      final tileX = tester.getCenter(find.byType(AeroIconTile).first).dx;
      expect(tileX, direction == TextDirection.ltr ? lessThan(195) : greaterThan(195));
    });
  }
}
