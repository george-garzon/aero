// Aero design tokens.
//
// Part of the Aero core. This file is copied into your project by `aero init`
// and is yours to edit. Only relative imports are allowed between Aero files.

import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// Semantic color roles. Components never use raw colors; they ask for a role.
enum AeroColorRole {
  background,
  surface,
  elevated,
  foreground,
  muted,
  subtle,
  border,
  accent,
  onAccent,
  success,
  warning,
  destructive,
  onDestructive,
  scrim,

  /// The chart palette, in series order.
  chart1,
  chart2,
  chart3,
  chart4,
  chart5,
}

/// The semantic color palette of a theme.
@immutable
class AeroColors {
  const AeroColors({
    required this.background,
    required this.surface,
    required this.elevated,
    required this.foreground,
    required this.muted,
    required this.subtle,
    required this.border,
    required this.accent,
    required this.onAccent,
    required this.success,
    required this.warning,
    required this.destructive,
    required this.onDestructive,
    required this.scrim,
    this.chart1 = defaultChart1,
    this.chart2 = defaultChart2,
    this.chart3 = defaultChart3,
    this.chart4 = defaultChart4,
    this.chart5 = defaultChart5,
  });

  // The default chart palette: one hue in five steps, light to deep, so
  // stacked series read as one family. Override it per theme with copyWith.
  static const defaultChart1 = Color(0xFF8EC5FF);
  static const defaultChart2 = Color(0xFF2B7FFF);
  static const defaultChart3 = Color(0xFF155DFC);
  static const defaultChart4 = Color(0xFF1447E6);
  static const defaultChart5 = Color(0xFF193CB8);

  /// The page behind everything.
  final Color background;

  /// Cards, sheets and grouped content.
  final Color surface;

  /// Surfaces that sit above [surface]: popovers, the selected segment.
  final Color elevated;

  /// Primary text and icons.
  final Color foreground;

  /// Secondary text. Meets 4.5:1 against [background] and [surface].
  final Color muted;

  /// A quiet fill for tracks, pressed states and secondary buttons.
  final Color subtle;

  /// Hairlines and outlines.
  final Color border;

  /// The brand color: primary actions, selection, focus.
  final Color accent;

  /// Text and icons drawn on [accent].
  final Color onAccent;
  final Color success;
  final Color warning;
  final Color destructive;

  /// Text and icons drawn on [destructive].
  final Color onDestructive;

  /// The dimming layer behind modal surfaces.
  final Color scrim;

  /// Chart series colors. Series `n` uses `chart(n)` unless it names a color.
  final Color chart1;
  final Color chart2;
  final Color chart3;
  final Color chart4;
  final Color chart5;

  /// The color of chart series [index], cycling through the five steps.
  Color chart(int index) => switch (index % 5) {
        0 => chart1,
        1 => chart2,
        2 => chart3,
        3 => chart4,
        _ => chart5,
      };

  Color resolve(AeroColorRole role) => switch (role) {
        AeroColorRole.background => background,
        AeroColorRole.surface => surface,
        AeroColorRole.elevated => elevated,
        AeroColorRole.foreground => foreground,
        AeroColorRole.muted => muted,
        AeroColorRole.subtle => subtle,
        AeroColorRole.border => border,
        AeroColorRole.accent => accent,
        AeroColorRole.onAccent => onAccent,
        AeroColorRole.success => success,
        AeroColorRole.warning => warning,
        AeroColorRole.destructive => destructive,
        AeroColorRole.onDestructive => onDestructive,
        AeroColorRole.scrim => scrim,
        AeroColorRole.chart1 => chart1,
        AeroColorRole.chart2 => chart2,
        AeroColorRole.chart3 => chart3,
        AeroColorRole.chart4 => chart4,
        AeroColorRole.chart5 => chart5,
      };

  AeroColors copyWith({
    Color? background,
    Color? surface,
    Color? elevated,
    Color? foreground,
    Color? muted,
    Color? subtle,
    Color? border,
    Color? accent,
    Color? onAccent,
    Color? success,
    Color? warning,
    Color? destructive,
    Color? onDestructive,
    Color? scrim,
    Color? chart1,
    Color? chart2,
    Color? chart3,
    Color? chart4,
    Color? chart5,
  }) {
    return AeroColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      elevated: elevated ?? this.elevated,
      foreground: foreground ?? this.foreground,
      muted: muted ?? this.muted,
      subtle: subtle ?? this.subtle,
      border: border ?? this.border,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      destructive: destructive ?? this.destructive,
      onDestructive: onDestructive ?? this.onDestructive,
      scrim: scrim ?? this.scrim,
      chart1: chart1 ?? this.chart1,
      chart2: chart2 ?? this.chart2,
      chart3: chart3 ?? this.chart3,
      chart4: chart4 ?? this.chart4,
      chart5: chart5 ?? this.chart5,
    );
  }

  static AeroColors lerp(AeroColors a, AeroColors b, double t) {
    Color l(Color x, Color y) => Color.lerp(x, y, t)!;
    return AeroColors(
      background: l(a.background, b.background),
      surface: l(a.surface, b.surface),
      elevated: l(a.elevated, b.elevated),
      foreground: l(a.foreground, b.foreground),
      muted: l(a.muted, b.muted),
      subtle: l(a.subtle, b.subtle),
      border: l(a.border, b.border),
      accent: l(a.accent, b.accent),
      onAccent: l(a.onAccent, b.onAccent),
      success: l(a.success, b.success),
      warning: l(a.warning, b.warning),
      destructive: l(a.destructive, b.destructive),
      onDestructive: l(a.onDestructive, b.onDestructive),
      scrim: l(a.scrim, b.scrim),
      chart1: l(a.chart1, b.chart1),
      chart2: l(a.chart2, b.chart2),
      chart3: l(a.chart3, b.chart3),
      chart4: l(a.chart4, b.chart4),
      chart5: l(a.chart5, b.chart5),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AeroColors &&
      other.background == background &&
      other.surface == surface &&
      other.elevated == elevated &&
      other.foreground == foreground &&
      other.muted == muted &&
      other.subtle == subtle &&
      other.border == border &&
      other.accent == accent &&
      other.onAccent == onAccent &&
      other.success == success &&
      other.warning == warning &&
      other.destructive == destructive &&
      other.onDestructive == onDestructive &&
      other.scrim == scrim &&
      other.chart1 == chart1 &&
      other.chart2 == chart2 &&
      other.chart3 == chart3 &&
      other.chart4 == chart4 &&
      other.chart5 == chart5;

  @override
  int get hashCode => Object.hash(background, surface, elevated, foreground,
      muted, subtle, border, accent, onAccent, success, warning, destructive,
      onDestructive, scrim, chart1, chart2, chart3, chart4, chart5);
}

/// Named steps of the type scale, smallest to largest.
enum AeroTextSize { xs, sm, base, lg, xl, xl2, xl3, xl4, xl5 }

/// One step of the type scale.
@immutable
class AeroTextMetrics {
  const AeroTextMetrics(this.fontSize, this.height, [this.letterSpacing = 0]);

  final double fontSize;

  /// Line height as a multiple of [fontSize].
  final double height;
  final double letterSpacing;

  static AeroTextMetrics lerp(AeroTextMetrics a, AeroTextMetrics b, double t) =>
      AeroTextMetrics(
        lerpDouble(a.fontSize, b.fontSize, t)!,
        lerpDouble(a.height, b.height, t)!,
        lerpDouble(a.letterSpacing, b.letterSpacing, t)!,
      );

  @override
  bool operator ==(Object other) =>
      other is AeroTextMetrics &&
      other.fontSize == fontSize &&
      other.height == height &&
      other.letterSpacing == letterSpacing;

  @override
  int get hashCode => Object.hash(fontSize, height, letterSpacing);
}

/// Typography tokens. Fonts default to the platform's system font: Aero ships
/// no font files.
@immutable
class AeroTypography {
  const AeroTypography({
    this.fontFamily,
    this.fontFamilyFallback,
    this.displayFamily,
    this.scale = defaultScale,
    this.bodyWeight = FontWeight.w400,
    this.strongWeight = FontWeight.w600,
  });

  /// `null` uses the platform default (San Francisco on iOS, Roboto on Android).
  final String? fontFamily;
  final List<String>? fontFamilyFallback;

  /// Used by `font-display` and large numerals. Falls back to [fontFamily].
  final String? displayFamily;
  final Map<AeroTextSize, AeroTextMetrics> scale;
  final FontWeight bodyWeight;
  final FontWeight strongWeight;

  /// Sized and tracked like text in iOS apps: 15 for body, 13.5 beside it,
  /// tighter as it grows. Flutter applies no optical tracking to San
  /// Francisco by itself, so the scale carries it.
  static const Map<AeroTextSize, AeroTextMetrics> defaultScale = {
    AeroTextSize.xs: AeroTextMetrics(11.5, 1.35, 0.05),
    AeroTextSize.sm: AeroTextMetrics(13.5, 1.38, -0.1),
    AeroTextSize.base: AeroTextMetrics(15, 1.4, -0.23),
    AeroTextSize.lg: AeroTextMetrics(17.5, 1.3, -0.4),
    AeroTextSize.xl: AeroTextMetrics(20, 1.25, -0.5),
    AeroTextSize.xl2: AeroTextMetrics(24, 1.2, -0.6),
    AeroTextSize.xl3: AeroTextMetrics(32, 1.15, -0.9),
    AeroTextSize.xl4: AeroTextMetrics(40, 1.1, -1.2),
    AeroTextSize.xl5: AeroTextMetrics(56, 1.0, -2),
  };

  AeroTextMetrics metrics(AeroTextSize size) =>
      scale[size] ?? defaultScale[size]!;

  /// The base text style: family, weight and the `base` step of the scale.
  TextStyle textStyle({Color? color, AeroTextSize size = AeroTextSize.base}) {
    final m = metrics(size);
    return TextStyle(
      inherit: false,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: m.fontSize,
      height: m.height,
      letterSpacing: m.letterSpacing,
      fontWeight: bodyWeight,
      color: color,
      textBaseline: TextBaseline.alphabetic,
      leadingDistribution: TextLeadingDistribution.even,
      decoration: TextDecoration.none,
    );
  }

  AeroTypography copyWith({
    String? fontFamily,
    List<String>? fontFamilyFallback,
    String? displayFamily,
    Map<AeroTextSize, AeroTextMetrics>? scale,
    FontWeight? bodyWeight,
    FontWeight? strongWeight,
  }) {
    return AeroTypography(
      fontFamily: fontFamily ?? this.fontFamily,
      fontFamilyFallback: fontFamilyFallback ?? this.fontFamilyFallback,
      displayFamily: displayFamily ?? this.displayFamily,
      scale: scale ?? this.scale,
      bodyWeight: bodyWeight ?? this.bodyWeight,
      strongWeight: strongWeight ?? this.strongWeight,
    );
  }

  static AeroTypography lerp(AeroTypography a, AeroTypography b, double t) {
    return AeroTypography(
      fontFamily: t < 0.5 ? a.fontFamily : b.fontFamily,
      fontFamilyFallback: t < 0.5 ? a.fontFamilyFallback : b.fontFamilyFallback,
      displayFamily: t < 0.5 ? a.displayFamily : b.displayFamily,
      scale: {
        for (final s in AeroTextSize.values)
          s: AeroTextMetrics.lerp(a.metrics(s), b.metrics(s), t),
      },
      bodyWeight: FontWeight.lerp(a.bodyWeight, b.bodyWeight, t)!,
      strongWeight: FontWeight.lerp(a.strongWeight, b.strongWeight, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AeroTypography &&
      other.fontFamily == fontFamily &&
      listEquals(other.fontFamilyFallback, fontFamilyFallback) &&
      other.displayFamily == displayFamily &&
      mapEquals(other.scale, scale) &&
      other.bodyWeight == bodyWeight &&
      other.strongWeight == strongWeight;

  @override
  int get hashCode => Object.hash(fontFamily, displayFamily, bodyWeight,
      strongWeight, Object.hashAll(scale.values));
}

/// Named corner radii.
enum AeroRadius { none, sm, md, lg, xl, xl2, xl3, full }

/// Corner radius tokens. Presets differ here: the native iOS preset rounds more.
@immutable
class AeroRadii {
  const AeroRadii({
    this.sm = 6,
    this.md = 10,
    this.lg = 14,
    this.xl = 18,
    this.xl2 = 24,
    this.xl3 = 32,
  });

  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double xl2;
  final double xl3;

  double resolve(AeroRadius r) => switch (r) {
        AeroRadius.none => 0,
        AeroRadius.sm => sm,
        AeroRadius.md => md,
        AeroRadius.lg => lg,
        AeroRadius.xl => xl,
        AeroRadius.xl2 => xl2,
        AeroRadius.xl3 => xl3,
        AeroRadius.full => 9999,
      };

  static AeroRadii lerp(AeroRadii a, AeroRadii b, double t) => AeroRadii(
        sm: lerpDouble(a.sm, b.sm, t)!,
        md: lerpDouble(a.md, b.md, t)!,
        lg: lerpDouble(a.lg, b.lg, t)!,
        xl: lerpDouble(a.xl, b.xl, t)!,
        xl2: lerpDouble(a.xl2, b.xl2, t)!,
        xl3: lerpDouble(a.xl3, b.xl3, t)!,
      );

  @override
  bool operator ==(Object other) =>
      other is AeroRadii &&
      other.sm == sm &&
      other.md == md &&
      other.lg == lg &&
      other.xl == xl &&
      other.xl2 == xl2 &&
      other.xl3 == xl3;

  @override
  int get hashCode => Object.hash(sm, md, lg, xl, xl2, xl3);
}

/// Named elevation steps. Shadows are derived from the theme's brightness.
enum AeroElevation { none, sm, md, lg }

/// Spacing: a 4 px grid. `p-4` is `4 * unit` = 16 logical pixels.
@immutable
class AeroSpacing {
  const AeroSpacing({this.unit = 4});

  final double unit;

  double call(num steps) => steps * unit;

  @override
  bool operator ==(Object other) => other is AeroSpacing && other.unit == unit;

  @override
  int get hashCode => unit.hashCode;
}

/// Motion tokens: durations, curves and springs.
///
/// Springs are [SpringDescription]s so they can drive interruptible
/// [SpringSimulation]s that keep their velocity when retargeted.
@immutable
class AeroMotion {
  const AeroMotion({
    this.fast = const Duration(milliseconds: 120),
    this.normal = const Duration(milliseconds: 220),
    this.slow = const Duration(milliseconds: 360),
    this.standard = const Cubic(0.2, 0, 0, 1),
    this.exit = const Cubic(0.3, 0, 1, 1),
    this.snappy = const SpringDescription(mass: 1, stiffness: 520, damping: 42),
    this.smooth = const SpringDescription(mass: 1, stiffness: 260, damping: 30),
    this.bouncy = const SpringDescription(mass: 1, stiffness: 340, damping: 22),
    this.pressScale = 0.97,
  });

  /// Spring-forward defaults: the press, tab and sheet motion use springs.
  static const AeroMotion spring = AeroMotion();

  /// Calmer, curve-led motion with softer springs.
  static const AeroMotion gentle = AeroMotion(
    normal: Duration(milliseconds: 260),
    slow: Duration(milliseconds: 420),
    snappy: SpringDescription(mass: 1, stiffness: 380, damping: 38),
    smooth: SpringDescription(mass: 1, stiffness: 200, damping: 28),
    bouncy: SpringDescription(mass: 1, stiffness: 260, damping: 24),
    pressScale: 0.98,
  );

  final Duration fast;
  final Duration normal;
  final Duration slow;

  /// Enter and on-screen movement.
  final Curve standard;

  /// Leaving the screen.
  final Curve exit;

  /// Small, quick things: press feedback, toggles.
  final SpringDescription snappy;

  /// Medium travel: segment thumbs, sheets settling on a detent.
  final SpringDescription smooth;

  /// Playful overshoot. Use sparingly.
  final SpringDescription bouncy;

  /// How far a pressable shrinks while held.
  final double pressScale;

  @override
  bool operator ==(Object other) =>
      other is AeroMotion &&
      other.fast == fast &&
      other.normal == normal &&
      other.slow == slow &&
      other.standard == standard &&
      other.exit == exit &&
      _springEq(other.snappy, snappy) &&
      _springEq(other.smooth, smooth) &&
      _springEq(other.bouncy, bouncy) &&
      other.pressScale == pressScale;

  static bool _springEq(SpringDescription a, SpringDescription b) =>
      a.mass == b.mass && a.stiffness == b.stiffness && a.damping == b.damping;

  @override
  int get hashCode =>
      Object.hash(fast, normal, slow, standard, exit, pressScale);
}

// ── Glass ─────────────────────────────────────────────────────────────────

/// How dark and how light the backdrop may get behind glass: black is lifted to
/// [black], white is held to [white], and [chroma] scales its colour. This is
/// what keeps text on glass readable over anything.
typedef AeroGlassFace = ({double black, double white, double chroma});

/// How much of the page a glass surface lets through. Thicker glass blurs
/// more and evens out the backdrop more, so text on it stays readable over
/// busy content.
enum AeroGlassMaterial {
  /// Crystal: almost no blur, and the page shows at close to full contrast. For
  /// lenses and icon buttons over photos. Text on it has no contrast guarantee.
  clear(
    blur: 0.4,
    lightTint: 0.1,
    darkTint: 0.1,
    light: (black: 0.1, white: 1, chroma: 1.06),
    dark: (black: 0.08, white: 0.96, chroma: 1.06),
  ),

  /// Light blur, mostly clear. For small controls over calm backgrounds.
  thin(
    blur: 4,
    lightTint: 0.5,
    darkTint: 0.5,
    light: (black: 0.36, white: 0.98, chroma: 1.02),
    dark: (black: 0.1, white: 0.56, chroma: 1.15),
  ),

  /// The default: bars, floating buttons, toasts.
  regular(
    blur: 8,
    lightTint: 0.68,
    darkTint: 0.7,
    light: (black: 0.52, white: 0.975, chroma: 0.98),
    dark: (black: 0.125, white: 0.46, chroma: 1.15),
  ),

  /// Heavy blur, mostly opaque. For dialogs and anything with body text.
  thick(
    blur: 18,
    lightTint: 0.82,
    darkTint: 0.84,
    light: (black: 0.7, white: 0.98, chroma: 0.8),
    dark: (black: 0.12, white: 0.32, chroma: 0.9),
  );

  const AeroGlassMaterial({
    required this.blur,
    required this.lightTint,
    required this.darkTint,
    required this.light,
    required this.dark,
  });

  /// Gaussian blur sigma applied to the backdrop.
  final double blur;

  /// Opacity of the surface color over the blurred backdrop at
  /// [AeroGlassQuality.reduced], which has no face tone.
  final double lightTint;
  final double darkTint;

  /// The face tone in each brightness.
  final AeroGlassFace light;
  final AeroGlassFace dark;
}

/// How glass is rendered. Set it on the theme; `AeroGlass` also drops to
/// [solid] when the system asks for more contrast.
enum AeroGlassQuality {
  /// [full] with a lens: the backdrop folds at the rim, and neighbouring
  /// surfaces can merge. Needs Impeller and `aero_glass.frag` declared in pubspec.yaml; anywhere else,
  /// Flutter web included, it draws as [full].
  liquid,

  /// Blur, face tone, rim light and a cut-out shadow.
  full,

  /// Blur and tint only, at a smaller blur radius: cheaper on older phones.
  reduced,

  /// No backdrop sampling at all: an opaque surface with the same rim.
  solid,
}
