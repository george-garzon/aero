// Aero themes: theme data, presets and the theme scope.
//
// Part of the Aero core. Copied into your project by `aero init`; yours to edit.

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// Everything a component needs to draw itself.
@immutable
class AeroThemeData {
  const AeroThemeData({
    required this.name,
    required this.brightness,
    required this.platform,
    required this.colors,
    this.typography = const AeroTypography(),
    this.radii = const AeroRadii(),
    this.spacing = const AeroSpacing(),
    this.motion = AeroMotion.spring,
    this.minTouchTarget = 44,
    this.reduceMotion,
    this.hapticsEnabled = true,
    this.glassQuality = AeroGlassQuality.liquid,
    this.shadowScale = 1,
  });

  /// The preset this theme came from: `minimal`, `native`, `logbook`…
  final String name;
  final Brightness brightness;

  /// The platform `ios:` and `android:` style variants match against.
  final TargetPlatform platform;
  final AeroColors colors;
  final AeroTypography typography;
  final AeroRadii radii;
  final AeroSpacing spacing;
  final AeroMotion motion;

  /// The smallest hit area interactive components allow: 44 on iOS, 48 on Android.
  final double minTouchTarget;

  /// Forces reduced motion on or off. `null` follows the system setting.
  final bool? reduceMotion;

  /// Global switch for haptics. Components only play haptics they opted into.
  final bool hapticsEnabled;

  /// How `AeroGlass` surfaces render. The default, `liquid`, draws as `full`
  /// where the lens is not available. Lower it on devices that struggle with
  /// backdrop blur; `solid` removes backdrop sampling entirely.
  final AeroGlassQuality glassQuality;

  /// Multiplies the strength of every elevation shadow. 0 removes them; the
  /// logbook preset keeps them barely visible.
  final double shadowScale;

  bool get isDark => brightness == Brightness.dark;

  /// Shadows for an elevation step, tuned to the brightness.
  List<BoxShadow> shadow(AeroElevation elevation) {
    if (shadowScale <= 0) return const [];
    final double k = (isDark ? 3.2 : 1) * shadowScale;
    Color c(double a) => const Color(0xFF000000).withValues(alpha: math.min(1, a * k));
    return switch (elevation) {
      AeroElevation.none => const [],
      AeroElevation.sm => [
          BoxShadow(color: c(0.06), blurRadius: 2, offset: const Offset(0, 1)),
        ],
      AeroElevation.md => [
          BoxShadow(color: c(0.08), blurRadius: 12, offset: const Offset(0, 4)),
          BoxShadow(color: c(0.05), blurRadius: 3, offset: const Offset(0, 1)),
        ],
      AeroElevation.lg => [
          BoxShadow(color: c(0.12), blurRadius: 32, offset: const Offset(0, 12)),
          BoxShadow(color: c(0.06), blurRadius: 6, offset: const Offset(0, 2)),
        ],
    };
  }

  /// The default accent. White text on it is 3.9:1, like iOS's own blue: enough
  /// for button labels and icons, short of the 4.5:1 that WCAG AA asks of small
  /// text. For that, pass a darker accent such as `Color(0xFF1468EF)`.
  static const Color aeroBlue = Color(0xFF287BFF);

  static Color _onAccent(Color a) => a == aeroBlue ? const Color(0xFFFFFFFF) : onColor(a);

  // ── Presets ──────────────────────────────────────────────────────────────

  /// Restrained neutrals and one accent. The default.
  factory AeroThemeData.minimal({
    Brightness brightness = Brightness.light,
    Color accent = AeroThemeData.aeroBlue,
    AeroMotion motion = AeroMotion.spring,
    TargetPlatform? platform,
  }) {
    final p = platform ?? defaultTargetPlatform;
    final dark = brightness == Brightness.dark;
    final a = dark ? _forDark(accent) : accent;
    final destructive = dark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    return AeroThemeData(
      name: 'minimal',
      brightness: brightness,
      platform: p,
      motion: motion,
      minTouchTarget: p == TargetPlatform.android ? 48 : 44,
      colors: dark
          ? AeroColors(
              background: const Color(0xFF09090B),
              surface: const Color(0xFF141417),
              elevated: const Color(0xFF1E1E22),
              foreground: const Color(0xFFF4F4F5),
              muted: const Color(0xFFA1A1AA),
              subtle: const Color(0xFF232328),
              border: const Color(0xFF2A2A30),
              accent: a,
              onAccent: _onAccent(a),
              success: const Color(0xFF4ADE80),
              warning: const Color(0xFFFBBF24),
              destructive: destructive,
              onDestructive: onColor(destructive),
              scrim: const Color(0x99000000),
            )
          : AeroColors(
              background: const Color(0xFFF7F7F8),
              surface: const Color(0xFFFFFFFF),
              elevated: const Color(0xFFFFFFFF),
              foreground: const Color(0xFF0B0B0C),
              muted: const Color(0xFF5F5F68),
              subtle: const Color(0xFFEFEFF2),
              border: const Color(0xFFE2E2E7),
              accent: a,
              onAccent: _onAccent(a),
              success: const Color(0xFF15803D),
              warning: const Color(0xFFB45309),
              destructive: destructive,
              onDestructive: onColor(destructive),
              scrim: const Color(0x66000000),
            ),
    );
  }

  /// Follows the platform's own conventions: grouped backgrounds, rounder
  /// corners and system blue on iOS; tonal surfaces and stadium shapes on Android.
  ///
  /// This is a Flutter approximation of native styling, not native rendering.
  factory AeroThemeData.native({
    Brightness brightness = Brightness.light,
    Color? accent,
    AeroMotion motion = AeroMotion.spring,
    TargetPlatform? platform,
  }) {
    final p = platform ?? defaultTargetPlatform;
    final dark = brightness == Brightness.dark;
    final apple = p == TargetPlatform.iOS || p == TargetPlatform.macOS;
    if (apple) {
      final a = accent ?? const Color(0xFF0071E3);
      return AeroThemeData(
        name: 'native',
        brightness: brightness,
        platform: p,
        motion: motion,
        minTouchTarget: 44,
        radii: const AeroRadii(sm: 8, md: 12, lg: 16, xl: 22, xl2: 28, xl3: 38),
        typography: const AeroTypography(strongWeight: FontWeight.w600),
        colors: dark
            ? AeroColors(
                background: const Color(0xFF000000),
                surface: const Color(0xFF1C1C1E),
                elevated: const Color(0xFF2C2C2E),
                foreground: const Color(0xFFFFFFFF),
                muted: const Color(0xFF98989F),
                subtle: const Color(0xFF2C2C2E),
                border: const Color(0xFF38383A),
                accent: a,
                onAccent: _onAccent(a),
                success: const Color(0xFF30D158),
                warning: const Color(0xFFFFD60A),
                destructive: const Color(0xFFFF6961),
                onDestructive: onColor(const Color(0xFFFF6961)),
                scrim: const Color(0x8C000000),
              )
            : AeroColors(
                background: const Color(0xFFF2F2F7),
                surface: const Color(0xFFFFFFFF),
                elevated: const Color(0xFFFFFFFF),
                foreground: const Color(0xFF000000),
                muted: const Color(0xFF6C6C70),
                subtle: const Color(0xFFE5E5EA),
                border: const Color(0xFFD8D8DC),
                accent: a,
                onAccent: _onAccent(a),
                success: const Color(0xFF248A3D),
                warning: const Color(0xFFB25000),
                destructive: const Color(0xFFD70015),
                onDestructive: onColor(const Color(0xFFD70015)),
                scrim: const Color(0x52000000),
              ),
      );
    }
    final a = accent ?? (dark ? const Color(0xFFB4C5FF) : const Color(0xFF3550D8));
    return AeroThemeData(
      name: 'native',
      brightness: brightness,
      platform: p,
      motion: motion,
      minTouchTarget: 48,
      radii: const AeroRadii(sm: 8, md: 12, lg: 16, xl: 20, xl2: 28, xl3: 32),
      typography: const AeroTypography(strongWeight: FontWeight.w500),
      colors: dark
          ? AeroColors(
              background: const Color(0xFF111318),
              surface: const Color(0xFF1A1C22),
              elevated: const Color(0xFF24272E),
              foreground: const Color(0xFFE3E2E9),
              muted: const Color(0xFFA9ABB6),
              subtle: const Color(0xFF282A31),
              border: const Color(0xFF3A3D46),
              accent: a,
              onAccent: _onAccent(a),
              success: const Color(0xFF7DDC8F),
              warning: const Color(0xFFF5C56B),
              destructive: const Color(0xFFFFB4AB),
              onDestructive: onColor(const Color(0xFFFFB4AB)),
              scrim: const Color(0x99000000),
            )
          : AeroColors(
              background: const Color(0xFFF8F8FC),
              surface: const Color(0xFFFFFFFF),
              elevated: const Color(0xFFF1F1F8),
              foreground: const Color(0xFF1A1B21),
              muted: const Color(0xFF5A5D69),
              subtle: const Color(0xFFE9E9F2),
              border: const Color(0xFFD9DAE4),
              accent: a,
              onAccent: _onAccent(a),
              success: const Color(0xFF1E7A39),
              warning: const Color(0xFF8F5000),
              destructive: const Color(0xFFBA1A1A),
              onDestructive: onColor(const Color(0xFFBA1A1A)),
              scrim: const Color(0x66000000),
            ),
    );
  }

  /// Bright and quiet, for trackers and journals: a cool grey page, white
  /// borderless cards with 22 px corners, one blue for actions and green for
  /// done. The chart palette is one blue ramp, so heatmaps read by strength.
  factory AeroThemeData.logbook({
    Brightness brightness = Brightness.light,
    Color accent = const Color(0xFF075FC7),
    AeroMotion motion = AeroMotion.spring,
    TargetPlatform? platform,
  }) {
    final p = platform ?? defaultTargetPlatform;
    final dark = brightness == Brightness.dark;
    final a = dark ? _forDark(accent, 7) : accent;
    final destructive = dark ? const Color(0xFFFF7B72) : const Color(0xFFCF2F2B);
    return AeroThemeData(
      name: 'logbook',
      brightness: brightness,
      platform: p,
      motion: motion,
      minTouchTarget: p == TargetPlatform.android ? 48 : 44,
      radii: const AeroRadii(sm: 8, md: 10, lg: 14, xl: 18, xl2: 22, xl3: 28),
      shadowScale: 0.35,
      colors: dark
          ? AeroColors(
              background: const Color(0xFF0E0F12),
              surface: const Color(0xFF1A1C20),
              elevated: const Color(0xFF383C43),
              foreground: const Color(0xFFF2F3F5),
              muted: const Color(0xFFA0A4AC),
              subtle: const Color(0xFF26292E),
              border: const Color(0xFF2E3137),
              accent: a,
              onAccent: _onAccent(a),
              success: const Color(0xFF3FCB76),
              warning: const Color(0xFFF5B54A),
              destructive: destructive,
              onDestructive: onColor(destructive),
              scrim: const Color(0x99000000),
              chart1: const Color(0xFF1D3A5F),
              chart2: const Color(0xFF235590),
              chart3: const Color(0xFF2F74C4),
              chart4: const Color(0xFF4A92E6),
              chart5: const Color(0xFF7DB6FA),
            )
          : AeroColors(
              background: const Color(0xFFF3F5F7),
              surface: const Color(0xFFFFFFFF),
              elevated: const Color(0xFFFFFFFF),
              foreground: const Color(0xFF14151A),
              muted: const Color(0xFF61636A),
              subtle: const Color(0xFFECEEF2),
              border: const Color(0xFFE4E5E7),
              accent: a,
              onAccent: _onAccent(a),
              success: const Color(0xFF14833F),
              warning: const Color(0xFFB25E00),
              destructive: destructive,
              onDestructive: onColor(destructive),
              scrim: const Color(0x66000000),
              chart1: const Color(0xFFBFD6F3),
              chart2: const Color(0xFF8FB7E7),
              chart3: const Color(0xFF528FD7),
              chart4: const Color(0xFF2B75CF),
              chart5: const Color(0xFF075FC7),
            ),
    );
  }

  /// White or near-black, whichever reads better on [background].
  static Color onColor(Color background) {
    const white = Color(0xFFFFFFFF);
    const ink = Color(0xFF0B0B0C);
    return contrastRatio(white, background) >= 4.5 ||
            contrastRatio(white, background) >= contrastRatio(ink, background)
        ? white
        : ink;
  }

  /// WCAG 2.x contrast ratio between two opaque colors (1 to 21).
  static double contrastRatio(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }

  /// Lifts a dark accent until it holds [ratio] against a near-black page.
  static Color _forDark(Color accent, [double ratio = 4.5]) {
    var hsl = HSLColor.fromColor(accent);
    for (var i = 0; i < 12; i++) {
      if (contrastRatio(hsl.toColor(), const Color(0xFF09090B)) >= ratio) break;
      hsl = hsl.withLightness(math.min(0.9, hsl.lightness + 0.05));
    }
    return hsl.toColor();
  }

  AeroThemeData copyWith({
    String? name,
    Brightness? brightness,
    TargetPlatform? platform,
    AeroColors? colors,
    AeroTypography? typography,
    AeroRadii? radii,
    AeroSpacing? spacing,
    AeroMotion? motion,
    double? minTouchTarget,
    bool? reduceMotion,
    bool? hapticsEnabled,
    AeroGlassQuality? glassQuality,
    double? shadowScale,
  }) {
    return AeroThemeData(
      name: name ?? this.name,
      brightness: brightness ?? this.brightness,
      platform: platform ?? this.platform,
      colors: colors ?? this.colors,
      typography: typography ?? this.typography,
      radii: radii ?? this.radii,
      spacing: spacing ?? this.spacing,
      motion: motion ?? this.motion,
      minTouchTarget: minTouchTarget ?? this.minTouchTarget,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      glassQuality: glassQuality ?? this.glassQuality,
      shadowScale: shadowScale ?? this.shadowScale,
    );
  }

  /// Interpolates colors, radii and type; discrete values switch halfway.
  static AeroThemeData lerp(AeroThemeData a, AeroThemeData b, double t) {
    if (identical(a, b) || t == 0) return a;
    if (t == 1) return b;
    final half = t < 0.5;
    return AeroThemeData(
      name: half ? a.name : b.name,
      brightness: half ? a.brightness : b.brightness,
      platform: half ? a.platform : b.platform,
      colors: AeroColors.lerp(a.colors, b.colors, t),
      typography: AeroTypography.lerp(a.typography, b.typography, t),
      radii: AeroRadii.lerp(a.radii, b.radii, t),
      spacing: half ? a.spacing : b.spacing,
      motion: half ? a.motion : b.motion,
      minTouchTarget: half ? a.minTouchTarget : b.minTouchTarget,
      reduceMotion: half ? a.reduceMotion : b.reduceMotion,
      hapticsEnabled: half ? a.hapticsEnabled : b.hapticsEnabled,
      glassQuality: half ? a.glassQuality : b.glassQuality,
      shadowScale: a.shadowScale + (b.shadowScale - a.shadowScale) * t,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AeroThemeData &&
      other.name == name &&
      other.brightness == brightness &&
      other.platform == platform &&
      other.colors == colors &&
      other.typography == typography &&
      other.radii == radii &&
      other.spacing == spacing &&
      other.motion == motion &&
      other.minTouchTarget == minTouchTarget &&
      other.reduceMotion == reduceMotion &&
      other.hapticsEnabled == hapticsEnabled &&
      other.glassQuality == glassQuality &&
      other.shadowScale == shadowScale;

  @override
  int get hashCode => Object.hash(name, brightness, platform, colors,
      typography, radii, spacing, motion, minTouchTarget, reduceMotion,
      hapticsEnabled, glassQuality, shadowScale);
}

/// How a preset picks between its light and dark theme.
enum AeroThemeMode { system, light, dark }

/// A named pair of light and dark themes.
@immutable
class AeroPreset {
  const AeroPreset({required this.name, required this.light, required this.dark});

  factory AeroPreset.minimal({
    Color accent = AeroThemeData.aeroBlue,
    AeroMotion motion = AeroMotion.spring,
    TargetPlatform? platform,
  }) =>
      AeroPreset(
        name: 'minimal',
        light: AeroThemeData.minimal(accent: accent, motion: motion, platform: platform),
        dark: AeroThemeData.minimal(
            brightness: Brightness.dark, accent: accent, motion: motion, platform: platform),
      );

  factory AeroPreset.native({
    Color? accent,
    AeroMotion motion = AeroMotion.spring,
    TargetPlatform? platform,
  }) =>
      AeroPreset(
        name: 'native',
        light: AeroThemeData.native(accent: accent, motion: motion, platform: platform),
        dark: AeroThemeData.native(
            brightness: Brightness.dark, accent: accent, motion: motion, platform: platform),
      );

  factory AeroPreset.logbook({
    Color accent = const Color(0xFF075FC7),
    AeroMotion motion = AeroMotion.spring,
    TargetPlatform? platform,
  }) =>
      AeroPreset(
        name: 'logbook',
        light: AeroThemeData.logbook(accent: accent, motion: motion, platform: platform),
        dark: AeroThemeData.logbook(
            brightness: Brightness.dark, accent: accent, motion: motion, platform: platform),
      );

  final String name;
  final AeroThemeData light;
  final AeroThemeData dark;

  /// This preset set in [family] (and [display] for large numerals).
  ///
  /// San Francisco is only on Apple devices. To get the same look on Android
  /// and the web, bundle a close open face such as Inter and pass its name.
  AeroPreset withFont(String family, {String? display}) {
    AeroThemeData set(AeroThemeData t) =>
        t.copyWith(typography: t.typography.copyWith(fontFamily: family, displayFamily: display));
    return AeroPreset(name: name, light: set(light), dark: set(dark));
  }

  AeroThemeData resolve(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;
}

/// Provides an [AeroThemeData] to its subtree and animates between themes.
///
/// Works anywhere: inside [AeroApp], a `MaterialApp`, a `CupertinoApp`, or a
/// plain `WidgetsApp`. Without any [AeroTheme] above them, Aero components fall
/// back to the minimal preset in the platform brightness.
class AeroTheme extends StatelessWidget {
  const AeroTheme({super.key, required this.data, required this.child});

  /// Picks the light or dark theme of [preset] from [mode] and the platform
  /// brightness.
  static Widget preset({
    Key? key,
    required AeroPreset preset,
    AeroThemeMode mode = AeroThemeMode.system,
    required Widget child,
  }) {
    return Builder(
      key: key,
      builder: (context) {
        final b = switch (mode) {
          AeroThemeMode.light => Brightness.light,
          AeroThemeMode.dark => Brightness.dark,
          AeroThemeMode.system =>
            MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light,
        };
        return AeroTheme(data: preset.resolve(b), child: child);
      },
    );
  }

  final AeroThemeData data;
  final Widget child;

  /// The closest theme, or the minimal fallback in the platform brightness.
  static AeroThemeData of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_AeroThemeScope>();
    if (scope != null) return scope.data;
    final b = MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light;
    return b == Brightness.dark ? _fallbackDark : _fallbackLight;
  }

  static AeroThemeData? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_AeroThemeScope>()?.data;

  static final AeroThemeData _fallbackLight = AeroThemeData.minimal();
  static final AeroThemeData _fallbackDark =
      AeroThemeData.minimal(brightness: Brightness.dark);

  @override
  Widget build(BuildContext context) {
    final reduce = data.reduceMotion ??
        MediaQuery.maybeDisableAnimationsOf(context) ??
        false;
    return _AnimatedAeroTheme(
      data: data,
      duration: reduce ? Duration.zero : data.motion.normal,
      curve: data.motion.standard,
      child: child,
    );
  }
}

class _AeroThemeScope extends InheritedWidget {
  const _AeroThemeScope({required this.data, required super.child});

  final AeroThemeData data;

  @override
  bool updateShouldNotify(_AeroThemeScope old) => old.data != data;
}

class _AnimatedAeroTheme extends ImplicitlyAnimatedWidget {
  const _AnimatedAeroTheme({
    required this.data,
    required this.child,
    required super.duration,
    super.curve,
  });

  final AeroThemeData data;
  final Widget child;

  @override
  AnimatedWidgetBaseState<_AnimatedAeroTheme> createState() =>
      _AnimatedAeroThemeState();
}

class _AeroThemeTween extends Tween<AeroThemeData> {
  _AeroThemeTween({super.begin});

  @override
  AeroThemeData lerp(double t) => AeroThemeData.lerp(begin!, end!, t);
}

class _AnimatedAeroThemeState extends AnimatedWidgetBaseState<_AnimatedAeroTheme> {
  _AeroThemeTween? _theme;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _theme = visitor(_theme, widget.data,
            (dynamic v) => _AeroThemeTween(begin: v as AeroThemeData))!
        as _AeroThemeTween;
  }

  @override
  Widget build(BuildContext context) {
    final data = _theme!.evaluate(animation);
    // The scope also sets the base text and icon style, so plain Text and
    // Icon widgets inside it match the theme.
    return _AeroThemeScope(
      data: data,
      child: DefaultTextStyle(
        style: data.typography.textStyle(color: data.colors.foreground),
        child: IconTheme.merge(
          data: IconThemeData(color: data.colors.foreground, size: 20),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Whether motion should be reduced here: the theme's override, else the
/// system's "reduce motion" / "remove animations" setting.
bool aeroReduceMotion(BuildContext context) {
  final theme = AeroTheme.maybeOf(context);
  return theme?.reduceMotion ?? MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
