// AeroIconTile.
//
// Installed by `aero add icon-tile`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// The hue of an [AeroIconTile].
///
/// Hues tell kinds of things apart (weight, meals, sleep). They carry no
/// status by themselves; the text beside the tile does.
enum AeroIconTileHue {
  /// The theme's accent.
  accent,

  /// The theme's success color.
  green,

  /// The theme's destructive color.
  red,

  /// The theme's warning color.
  amber,

  /// Derived: the accent turned to teal.
  teal,

  /// Derived: the accent turned to violet.
  violet,

  /// Derived: the accent turned to yellow, kept clear of [amber].
  yellow,

  /// The muted color on the subtle fill.
  neutral,
}

/// Tile sizes: [sm] 28, [md] 34 and [lg] 40 logical pixels, with 16, 20 and
/// 24 px icons.
enum AeroIconTileSize {
  sm(28, 16, AeroRadius.sm),
  md(34, 20, AeroRadius.md),
  lg(40, 24, AeroRadius.lg);

  const AeroIconTileSize(this.extent, this.iconSize, this.radius);

  final double extent;
  final double iconSize;
  final AeroRadius radius;
}

/// A rounded square with a pale tint and a stronger icon of the same hue, for
/// the start of list rows and the corner of cards.
///
/// ```dart
/// AeroListTile(
///   leading: AeroIconTile(icon: Icon(Icons.bedtime_outlined), hue: AeroIconTileHue.violet),
///   title: 'Sleep',
///   subtitle: 'How last night went',
///   chevron: true,
///   onPressed: logSleep,
/// )
/// ```
///
/// Accent, green, red, amber and neutral come from theme roles. Teal, violet
/// and yellow have no role, so they take the accent's HSL saturation (kept
/// between 0.6 and 0.9) and turn its hue; they follow the theme without raw
/// colors. The icon is then darkened (light themes) or lightened (dark
/// themes) until it holds 3:1 against its tile. See [colorsFor].
///
/// The tile is decoration: screen readers skip it unless you pass a
/// [semanticLabel]. It is not interactive; put it in a row or a button.
class AeroIconTile extends StatelessWidget {
  const AeroIconTile({
    super.key,
    required this.icon,
    this.hue = AeroIconTileHue.accent,
    this.color,
    this.size = AeroIconTileSize.md,
    this.semanticLabel,
    this.className,
    this.style,
  });

  /// Usually an `Icon`; it takes its size and color from the tile.
  final Widget icon;
  final AeroIconTileHue hue;

  /// A color of your own instead of [hue]. The tint and a readable icon color
  /// are derived from it, in light and dark.
  final Color? color;
  final AeroIconTileSize size;

  /// Read by screen readers. Leave it out when text beside the tile already
  /// says the same.
  final String? semanticLabel;

  /// Utility classes over the defaults (`rounded-full bg-subtle`).
  final String? className;
  final AeroStyle? style;

  /// The opaque tile and icon colors for a [hue], or for [color] when given.
  static ({Color tile, Color icon}) colorsFor(AeroThemeData theme, AeroIconTileHue hue, {Color? color}) {
    final c = theme.colors;
    if (color == null && hue == AeroIconTileHue.neutral) {
      final tile = Color.alphaBlend(c.subtle, c.surface);
      return (tile: tile, icon: _readable(HSLColor.fromColor(c.muted), tile, theme.isDark));
    }
    final base = HSLColor.fromColor(
      (color ??
              switch (hue) {
                AeroIconTileHue.green => c.success,
                AeroIconTileHue.red => c.destructive,
                AeroIconTileHue.amber => c.warning,
                _ => c.accent,
              })
          .withValues(alpha: 1),
    );
    HSLColor turned(double degrees) =>
        base.withHue(degrees).withSaturation(base.saturation.clamp(0.6, 0.9)).withLightness(theme.isDark ? 0.66 : 0.42);
    final ink = color != null
        ? base
        : switch (hue) {
            AeroIconTileHue.teal => turned(186),
            AeroIconTileHue.violet => turned(252).withLightness(theme.isDark ? 0.74 : 0.6),
            // Some themes use a yellow warning: stay a step away from it.
            AeroIconTileHue.yellow => turned((HSLColor.fromColor(c.warning).hue + 14).clamp(48.0, 60.0)),
            _ => base,
          };
    // At one HSL lightness blue and violet look darker than green and yellow,
    // so lift the tint until every hue reaches the same minimum luminance.
    var tint = ink
        .withSaturation(math.min(ink.saturation, theme.isDark ? 0.45 : 0.9))
        .withLightness(theme.isDark ? 0.2 : 0.91);
    while (tint.toColor().computeLuminance() < (theme.isDark ? 0.03 : 0.78)) {
      tint = tint.withLightness(math.min(1, tint.lightness + 0.005));
    }
    final tile = tint.toColor();
    return (tile: tile, icon: _readable(ink, tile, theme.isDark));
  }

  /// Moves [ink]'s lightness away from [tile] until it holds 3:1.
  static Color _readable(HSLColor ink, Color tile, bool dark) {
    var hsl = ink;
    // A little over 3 leaves room for rounding to 8-bit channels.
    while (AeroThemeData.contrastRatio(hsl.toColor(), tile) < 3.1 && hsl.lightness != (dark ? 1 : 0)) {
      hsl = hsl.withLightness((hsl.lightness + (dark ? 0.02 : -0.02)).clamp(0.0, 1.0));
    }
    return hsl.toColor();
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final colors = colorsFor(theme, hue, color: color);
    final s = resolveAeroStyle(
      context,
      base: AeroStyle(
        width: size.extent,
        height: size.extent,
        radius: AeroCorner.token(size.radius),
        background: AeroColor.value(colors.tile),
        foreground: AeroColor.value(colors.icon),
      ),
      className: className,
      style: style,
    );
    final tile = buildAeroBox(
      context,
      s,
      child: Center(
        child: IconTheme.merge(
          data: IconThemeData(color: s.foreground?.resolve(theme.colors), size: size.iconSize),
          child: icon,
        ),
      ),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: tile);
    return Semantics(label: semanticLabel, image: true, excludeSemantics: true, child: tile);
  }
}
