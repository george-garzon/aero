// Aero glass: a translucent material that blurs and tints what is behind it.
//
// This is Aero's own approximation built from Flutter's BackdropFilter. It is
// not Apple's Liquid Glass and it does not refract light.
//
// Part of the Aero core. Copied into your project by `aero init`; yours to edit.

import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'motion.dart';
import 'style.dart';
import 'theme.dart';
import 'tokens.dart';

/// The glass quality to render with here: the theme's setting, dropped to
/// [AeroGlassQuality.solid] when the system asks for higher contrast.
AeroGlassQuality aeroGlassQuality(BuildContext context) {
  if (MediaQuery.maybeHighContrastOf(context) ?? false) return AeroGlassQuality.solid;
  return AeroTheme.of(context).glassQuality;
}

/// Lets the glass surfaces below it share one backdrop capture instead of
/// each sampling the screen on its own, which is cheaper on phones.
///
/// Wrap surfaces that sit side by side and do not overlap, such as a bottom
/// navigation bar and a floating button. Do not put it around a surface that
/// must blur another glass surface: grouped surfaces all see the backdrop as
/// it was before the first of them painted.
class AeroGlassGroup extends StatelessWidget {
  const AeroGlassGroup({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => BackdropGroup(child: child);
}

/// A surface of frosted glass: blurs, brightens and tints whatever is behind
/// it, with a light rim and a shadow that does not muddy the glass.
///
/// ```dart
/// AeroGlass(
///   borderRadius: BorderRadius.circular(24),
///   padding: const EdgeInsets.all(16),
///   child: const AeroText('Gate B12 · Boarding 18:40'),
/// )
/// ```
///
/// Text on glass uses the theme's foreground, or the matching `on` color for
/// a [tint] of `accent` or `destructive`. Inside an `AeroPressable`, the rim
/// and sheen brighten while pressed.
///
/// Cost: one backdrop blur per surface. Keep glass to bars, floating controls
/// and overlays, not every card in a long list. See [AeroGlassGroup] and
/// [AeroThemeData.glassQuality] for ways to make it cheaper.
class AeroGlass extends StatelessWidget {
  const AeroGlass({
    super.key,
    this.child,
    this.material = AeroGlassMaterial.regular,
    this.borderRadius = BorderRadius.zero,
    this.tint,
    this.padding,
    this.shadow = true,
    this.quality,
  });

  final Widget? child;
  final AeroGlassMaterial material;

  /// The shape. Use a large radius (999) for capsules and circles.
  final BorderRadius borderRadius;

  /// Colors the glass. `null` uses the theme's surface color.
  final AeroColor? tint;
  final EdgeInsetsGeometry? padding;

  /// A soft shadow around, not under, the glass.
  final bool shadow;

  /// Overrides the theme's quality for this surface.
  final AeroGlassQuality? quality;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final colors = theme.colors;
    final q = quality ?? aeroGlassQuality(context);
    final pressed = AeroInteraction.of(context).contains(AeroState.pressed);
    final dark = theme.isDark;

    final base = (tint ?? AeroColor.surface).resolve(colors);
    final tinted = tint != null && tint != AeroColor.surface;
    final alpha = switch (q) {
      AeroGlassQuality.solid => 1.0,
      _ when tinted => 0.78,
      AeroGlassQuality.reduced => (dark ? material.darkTint : material.lightTint) + 0.12,
      AeroGlassQuality.full => dark ? material.darkTint : material.lightTint,
    };
    final fill = base.withValues(alpha: (base.a * alpha).clamp(0.0, 1.0));
    final foreground = !tinted
        ? colors.foreground
        : switch (tint!.role) {
            AeroColorRole.accent => colors.onAccent,
            AeroColorRole.destructive => colors.onDestructive,
            _ => AeroThemeData.onColor(base.withValues(alpha: 1)),
          };

    // Sheen: light falling on the top half. Stronger while pressed.
    final sheen = (dark ? 0.07 : 0.22) + (pressed ? 0.1 : 0);

    Widget body = DefaultTextStyle.merge(
      style: TextStyle(color: foreground),
      child: IconTheme.merge(
        data: IconThemeData(color: foreground),
        child: Padding(padding: padding ?? EdgeInsets.zero, child: child ?? const SizedBox.shrink()),
      ),
    );

    body = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        gradient: q == AeroGlassQuality.solid
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.55],
                colors: [
                  Color.alphaBlend(const Color(0xFFFFFFFF).withValues(alpha: sheen), fill),
                  fill,
                ],
              ),
      ),
      child: body,
    );

    // Kept in the tree at every quality, so switching quality never rebuilds
    // the child's state; `enabled: false` skips the backdrop read entirely.
    final filter = _filterFor(material, q);
    final grouped = BackdropGroup.of(context) != null;
    body = grouped
        ? BackdropFilter.grouped(filter: filter, enabled: q != AeroGlassQuality.solid, child: body)
        : BackdropFilter(filter: filter, enabled: q != AeroGlassQuality.solid, child: body);

    body = ClipRRect(borderRadius: borderRadius, child: body);

    return CustomPaint(
      painter: shadow ? _GlassShadowPainter(borderRadius, theme.shadow(AeroElevation.lg), Directionality.of(context)) : null,
      foregroundPainter: _GlassRimPainter(
        borderRadius,
        Directionality.of(context),
        dark: dark,
        pressed: pressed,
        tinted: tinted,
      ),
      child: body,
    );
  }

  static final Map<(AeroGlassMaterial, AeroGlassQuality), ui.ImageFilter> _filters = {};

  /// Filters are cached so an unchanged surface never marks its layer dirty.
  static ui.ImageFilter _filterFor(AeroGlassMaterial m, AeroGlassQuality q) {
    return _filters.putIfAbsent((m, q), () {
      if (q == AeroGlassQuality.reduced) {
        final s = m.blur * 0.6;
        return ui.ImageFilter.blur(sigmaX: s, sigmaY: s, tileMode: TileMode.mirror);
      }
      return ui.ImageFilter.compose(
        outer: ui.ColorFilter.matrix(_saturation(1.6)),
        inner: ui.ImageFilter.blur(sigmaX: m.blur, sigmaY: m.blur, tileMode: TileMode.mirror),
      );
    });
  }

  static List<double> _saturation(double s) {
    const r = 0.2126, g = 0.7152, b = 0.0722;
    final i = 1 - s;
    return [
      r * i + s, g * i, b * i, 0, 0,
      r * i, g * i + s, b * i, 0, 0,
      r * i, g * i, b * i + s, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }
}

/// Paints the shadow only outside the shape, so it never shows through.
class _GlassShadowPainter extends CustomPainter {
  _GlassShadowPainter(this.radius, this.shadows, this.direction);

  final BorderRadius radius;
  final List<BoxShadow> shadows;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = radius.resolve(direction).toRRect(Offset.zero & size);
    // Inverse clip: everything except the shape.
    canvas.save();
    canvas.clipPath(Path()
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(80))
      ..addRRect(rrect));
    for (final s in shadows) {
      canvas.drawRRect(rrect.shift(s.offset).inflate(s.spreadRadius), s.toPaint());
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlassShadowPainter old) =>
      old.radius != radius || old.direction != direction || !listEquals(old.shadows, shadows);
}

/// A hairline rim lit from the top left, fading along the edge.
class _GlassRimPainter extends CustomPainter {
  _GlassRimPainter(this.radius, this.direction, {required this.dark, required this.pressed, required this.tinted});

  final BorderRadius radius;
  final TextDirection direction;
  final bool dark;
  final bool pressed;
  final bool tinted;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = radius.resolve(direction).toRRect(rect).deflate(0.5);
    const white = Color(0xFFFFFFFF);
    final hi = dark ? 0.32 : 0.9;
    final lo = dark ? 0.06 : 0.28;
    final boost = pressed ? 0.15 : 0;
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0, 0.45, 1],
        colors: [
          white.withValues(alpha: (hi + boost).clamp(0, 1)),
          white.withValues(alpha: lo),
          white.withValues(alpha: ((hi + lo) / 2 + boost).clamp(0, 1)),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, rim);
    // Light glass on a light page needs an outer edge to read as a surface.
    if (!dark && !tinted) {
      canvas.drawRRect(
        rrect.inflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5
          ..color = const Color(0x1A000000),
      );
    }
  }

  @override
  bool shouldRepaint(_GlassRimPainter old) =>
      old.radius != radius || old.dark != dark || old.pressed != pressed || old.tinted != tinted || old.direction != direction;
}
