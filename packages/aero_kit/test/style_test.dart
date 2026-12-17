import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

AeroStyleContext ctx({
  Brightness b = Brightness.light,
  TargetPlatform p = TargetPlatform.iOS,
  double width = 390,
  Set<AeroState> states = const {},
}) =>
    AeroStyleContext(
      theme: AeroThemeData.minimal(brightness: b, platform: p),
      width: width,
      states: states,
      isWeb: false,
    );

void main() {
  setUp(AeroStyle.clearCache);

  group('parser', () {
    test('spacing is on a 4 px grid and merges side by side', () {
      final s = AeroStyle.parse('p-4 px-2 pt-[13] gap-1.5');
      expect(s.padding, const AeroInsets(top: 13, bottom: 16, start: 8, end: 8));
      expect(s.gap, 6);
    });

    test('colors resolve to semantic roles, with opacity', () {
      final s = AeroStyle.parse('bg-accent/10 text-muted border-border');
      expect(s.background, const AeroColor.role(AeroColorRole.accent, 0.1));
      expect(s.foreground, AeroColor.muted);
      expect(s.borderColor, AeroColor.border);
      final colors = AeroThemeData.minimal().colors;
      expect(s.background!.resolve(colors).a, closeTo(colors.accent.a * 0.1, 1e-6));
    });

    test('literal colors', () {
      expect(AeroStyle.parse('bg-[#0EA5E9]').background, const AeroColor.value(Color(0xFF0EA5E9)));
    });

    test('text-* means size, alignment or color', () {
      final s = AeroStyle.parse('text-3xl text-center text-accent');
      expect(s.textSize, AeroTextSize.xl3);
      expect(s.textAlign, TextAlign.center);
      expect(s.foreground, AeroColor.accent);
    });

    test('layout utilities', () {
      final s = AeroStyle.parse('row items-center justify-between flex-1 w-full rounded-2xl shadow-lg');
      expect(s.direction, Axis.horizontal);
      expect(s.crossAxisAlignment, CrossAxisAlignment.center);
      expect(s.mainAxisAlignment, MainAxisAlignment.spaceBetween);
      expect(s.flex, 1);
      expect(s.width, double.infinity);
      expect(s.radius, const AeroCorner.token(AeroRadius.xl2));
      expect(s.elevation, AeroElevation.lg);
    });

    test('a later utility wins over an earlier one for the same property', () {
      expect(AeroStyle.parse('p-2 p-6').padding, const AeroInsets.all(24));
      expect(AeroStyle.parse('bg-surface bg-elevated').background, AeroColor.elevated);
    });

    test('unknown utilities are reported with the closest match and skipped', () {
      final r = AeroStyle.analyze('bg-surfce p-4 hovr:bg-accent');
      expect(r.diagnostics, hasLength(2));
      expect(r.diagnostics[0].token, 'bg-surfce');
      expect(r.diagnostics[0].suggestion, 'bg-surface');
      expect(r.diagnostics[1].message, contains('unknown variant'));
      expect(r.diagnostics[1].suggestion, 'hover');
      expect(r.style.padding, const AeroInsets.all(16));
    });

    test('out-of-range values are rejected, not clamped', () {
      expect(AeroStyle.analyze('opacity-150').diagnostics, hasLength(1));
      expect(AeroStyle.analyze('flex-0').diagnostics, hasLength(1));
      expect(AeroStyle.analyze('bg-accent/300').diagnostics, hasLength(1));
    });

    test('results are cached', () {
      expect(identical(AeroStyle.analyze('p-4 bg-surface'), AeroStyle.analyze(' p-4 bg-surface ')), isTrue);
    });

    test('diagnostics are routed through onDiagnostic', () {
      final seen = <AeroStyleDiagnostic>[];
      final previous = AeroStyle.onDiagnostic;
      AeroStyle.onDiagnostic = seen.add;
      addTearDown(() => AeroStyle.onDiagnostic = previous);
      AeroStyle.parse('p-4 nope');
      expect(seen.single.token, 'nope');
    });
  });

  group('variants', () {
    test('apply after unconditional utilities, whatever the order', () {
      final s = AeroStyle.parse('dark:bg-elevated bg-surface');
      expect(s.flatten(ctx()).background, AeroColor.surface);
      expect(s.flatten(ctx(b: Brightness.dark)).background, AeroColor.elevated);
    });

    test('platform variants', () {
      final s = AeroStyle.parse('rounded-2xl ios:rounded-3xl android:rounded-full');
      expect(s.flatten(ctx(p: TargetPlatform.iOS)).radius, const AeroCorner.token(AeroRadius.xl3));
      expect(s.flatten(ctx(p: TargetPlatform.android)).radius, const AeroCorner.token(AeroRadius.full));
      expect(s.flatten(ctx(p: TargetPlatform.windows)).radius, const AeroCorner.token(AeroRadius.xl2));
    });

    test('breakpoints are minimum widths', () {
      final s = AeroStyle.parse('p-4 sm:p-6 md:p-8');
      expect(s.needsWidth, isTrue);
      expect(s.flatten(ctx(width: 390)).padding, const AeroInsets.all(16));
      expect(s.flatten(ctx(width: 700)).padding, const AeroInsets.all(24));
      expect(s.flatten(ctx(width: 1000)).padding, const AeroInsets.all(32));
    });

    test('stacked variants need every condition', () {
      final s = AeroStyle.parse('bg-surface dark:pressed:bg-subtle');
      expect(s.needsStates, isTrue);
      expect(s.flatten(ctx(b: Brightness.dark)).background, AeroColor.surface);
      expect(s.flatten(ctx(states: {AeroState.pressed})).background, AeroColor.surface);
      expect(s.flatten(ctx(b: Brightness.dark, states: {AeroState.pressed})).background, AeroColor.subtle);
    });

    test('typed styles and class strings are interchangeable', () {
      const typed = AeroStyle(padding: AeroInsets.all(16), background: AeroColor.surface);
      final parsed = AeroStyle.parse('p-4 bg-surface');
      expect(parsed.padding, typed.padding);
      expect(parsed.background, typed.background);
      final withVariant = typed.when(AeroCondition.dark, const AeroStyle(background: AeroColor.elevated));
      expect(withVariant.flatten(ctx(b: Brightness.dark)).background, AeroColor.elevated);
    });

    test('merge: the other style wins, padding merges per side', () {
      final a = AeroStyle.parse('p-4 bg-surface');
      final b = AeroStyle.parse('pt-0 bg-accent');
      final m = a.merge(b);
      expect(m.background, AeroColor.accent);
      expect(m.padding, const AeroInsets(top: 0, bottom: 16, start: 16, end: 16));
    });
  });
}
