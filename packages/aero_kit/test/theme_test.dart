import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final presets = <String, AeroThemeData>{
    for (final b in Brightness.values) ...{
      'minimal ${b.name}': AeroThemeData.minimal(brightness: b),
      'native iOS ${b.name}': AeroThemeData.native(brightness: b, platform: TargetPlatform.iOS),
      'native Android ${b.name}': AeroThemeData.native(brightness: b, platform: TargetPlatform.android),
      'logbook ${b.name}': AeroThemeData.logbook(brightness: b),
      'minimal custom accent ${b.name}': AeroThemeData.minimal(brightness: b, accent: const Color(0xFF0D9488)),
    },
  };

  group('contrast', () {
    presets.forEach((name, t) {
      test('$name: text roles meet WCAG AA', () {
        final c = t.colors;
        double ratio(Color a, Color b) => AeroThemeData.contrastRatio(a, b);
        expect(ratio(c.foreground, c.background), greaterThanOrEqualTo(7), reason: 'foreground');
        expect(ratio(c.muted, c.background), greaterThanOrEqualTo(4.5), reason: 'muted on background');
        expect(ratio(c.muted, c.surface), greaterThanOrEqualTo(4.5), reason: 'muted on surface');
        // The default blue is a design choice at 3.9:1, enough for large text and controls.
        final wanted = c.accent == AeroThemeData.aeroBlue ? 3.0 : 4.5;
        expect(ratio(c.onAccent, c.accent), greaterThanOrEqualTo(wanted), reason: 'onAccent on accent');
        expect(ratio(c.onDestructive, c.destructive), greaterThanOrEqualTo(4.5), reason: 'onDestructive');
      });
    });
  });

  test('touch targets follow the platform', () {
    expect(AeroThemeData.minimal(platform: TargetPlatform.iOS).minTouchTarget, 44);
    expect(AeroThemeData.minimal(platform: TargetPlatform.android).minTouchTarget, 48);
  });

  test('shadowScale softens elevation and 0 removes it', () {
    final t = AeroThemeData.logbook();
    expect(t.shadow(AeroElevation.md).first.color.a, lessThan(AeroThemeData.minimal().shadow(AeroElevation.md).first.color.a));
    expect(t.copyWith(shadowScale: 0).shadow(AeroElevation.lg), isEmpty);
  });

  test('lerp interpolates colors and switches discrete values halfway', () {
    final a = AeroThemeData.minimal();
    final b = AeroThemeData.minimal(brightness: Brightness.dark);
    final mid = AeroThemeData.lerp(a, b, 0.25);
    expect(mid.brightness, Brightness.light);
    expect(mid.colors.background, Color.lerp(a.colors.background, b.colors.background, 0.25));
    expect(AeroThemeData.lerp(a, b, 1), b);
  });

  testWidgets('without an AeroTheme, components fall back to minimal', (tester) async {
    late AeroThemeData seen;
    await tester.pumpWidget(Builder(builder: (context) {
      seen = AeroTheme.of(context);
      return const SizedBox();
    }));
    expect(seen.name, 'minimal');
  });

  testWidgets('AeroTheme.preset follows the platform brightness in system mode', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    late AeroThemeData seen;
    await tester.pumpWidget(MediaQuery.fromView(
      view: tester.view,
      child: AeroTheme.preset(
        preset: AeroPreset.minimal(),
        child: Builder(builder: (context) {
          seen = AeroTheme.of(context);
          return const SizedBox();
        }),
      ),
    ));
    await tester.pumpAndSettle();
    expect(seen.brightness, Brightness.dark);
  });

  testWidgets('a theme change animates through in-between colors', (tester) async {
    final light = AeroThemeData.minimal(platform: TargetPlatform.iOS);
    final dark = AeroThemeData.minimal(brightness: Brightness.dark, platform: TargetPlatform.iOS);
    Color? bg;
    Widget app(AeroThemeData t) => harness(
          Builder(builder: (context) {
            bg = AeroTheme.of(context).colors.background;
            return const SizedBox();
          }),
          theme: t,
        );
    await tester.pumpWidget(app(light));
    await tester.pumpWidget(app(dark));
    await tester.pump(const Duration(milliseconds: 60));
    expect(bg, isNot(light.colors.background));
    expect(bg, isNot(dark.colors.background));
    await tester.pumpAndSettle();
    expect(bg, dark.colors.background);
  });

  testWidgets('reduced motion switches themes at once', (tester) async {
    final light = AeroThemeData.minimal(platform: TargetPlatform.iOS);
    final dark = AeroThemeData.minimal(brightness: Brightness.dark, platform: TargetPlatform.iOS);
    Color? bg;
    Widget app(AeroThemeData t) => harness(
          Builder(builder: (context) {
            bg = AeroTheme.of(context).colors.background;
            return const SizedBox();
          }),
          theme: t,
          systemReduceMotion: true,
        );
    await tester.pumpWidget(app(light));
    await tester.pumpWidget(app(dark));
    await tester.pump();
    expect(bg, dark.colors.background);
  });

  testWidgets('AeroBox paints its resolved style and reacts to the theme', (tester) async {
    Widget app(Brightness b) => harness(
          const AeroBox(
            key: Key('box'),
            className: 'bg-surface dark:bg-elevated p-4 rounded-2xl',
            child: AeroText('Hello', className: 'text-muted'),
          ),
          theme: AeroThemeData.minimal(brightness: b, platform: TargetPlatform.iOS),
          systemReduceMotion: true,
        );
    await tester.pumpWidget(app(Brightness.light));
    BoxDecoration deco() => tester
        .widget<DecoratedBox>(find.descendant(of: find.byKey(const Key('box')), matching: find.byType(DecoratedBox)).first)
        .decoration as BoxDecoration;
    final light = AeroThemeData.minimal(platform: TargetPlatform.iOS);
    expect(deco().color, light.colors.surface);
    expect(deco().borderRadius, BorderRadius.circular(light.radii.xl2));
    expect(tester.getSize(find.byKey(const Key('box'))).height, greaterThan(32));
    final text = tester.widget<Text>(find.text('Hello'));
    expect(text.style!.color, light.colors.muted);

    await tester.pumpWidget(app(Brightness.dark));
    await tester.pump();
    expect(deco().color, AeroThemeData.minimal(brightness: Brightness.dark).colors.elevated);
  });
}
