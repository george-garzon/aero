// AeroAvatar and AeroAvatarGroup.
//
// Installed by `aero add avatar`. Yours to edit.

import 'package:flutter/widgets.dart';

import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// Avatar sizes, as the side of the square in logical pixels.
enum AeroAvatarSize {
  xs(24),
  sm(32),
  md(40),
  lg(56),
  xl(72);

  const AeroAvatarSize(this.dimension);

  final double dimension;
}

/// Presence shown as a dot on the avatar's bottom-end corner.
enum AeroAvatarStatus {
  /// Success color.
  online,

  /// Warning color.
  away,

  /// Destructive color.
  busy,

  /// Muted color.
  offline,
}

/// The avatar's outline.
enum AeroAvatarShape { circle, rounded }

/// A person or place: a photo, or initials on a color picked from the name.
///
/// ```dart
/// AeroAvatar(
///   name: 'Ana Ribeiro',
///   image: const NetworkImage('https://example.com/ana.jpg'),
///   status: AeroAvatarStatus.online,
/// )
/// ```
///
/// While the image loads, and if it fails, the initials show. A loaded image
/// fades in over them; under reduced motion it appears without a fade. The
/// initials background is one of the theme's `chart1`–`chart5` roles, picked
/// by a stable hash of [name], so the same person always gets the same color.
///
/// Screen readers hear the name, then the status ("Ana Ribeiro, online").
/// Avatars are not interactive; wrap one in `AeroPressable` to make it so.
class AeroAvatar extends StatelessWidget {
  const AeroAvatar({
    super.key,
    required this.name,
    this.image,
    this.size = AeroAvatarSize.md,
    this.status,
    this.ring = false,
    this.shape = AeroAvatarShape.circle,
    this.className,
    this.style,
    this.semanticLabel,
  });

  /// Who this is. Gives the initials, the fallback color and the label.
  final String name;
  final ImageProvider? image;
  final AeroAvatarSize size;
  final AeroAvatarStatus? status;

  /// An accent ring with a small gap around the avatar: "has a new story",
  /// "is speaking", "is you".
  final bool ring;
  final AeroAvatarShape shape;

  /// Utility classes over the defaults (`rounded-full bg-chart*`).
  final String? className;
  final AeroStyle? style;

  /// Read instead of the name and status.
  final String? semanticLabel;

  /// Up to two initials: first and last word. `'ana maria ribeiro'` → `AR`.
  static String initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    String first(String w) => w.characters.first.toUpperCase();
    if (words.length == 1) return first(words.single);
    return '${first(words.first)}${first(words.last)}';
  }

  /// The chart role for [name]: a stable FNV-1a hash, not `String.hashCode`,
  /// so it is the same on every platform and run.
  static AeroColor colorFor(String name) {
    var h = 0x811c9dc5;
    for (final unit in name.trim().toLowerCase().codeUnits) {
      h ^= unit;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return const [AeroColor.chart1, AeroColor.chart2, AeroColor.chart3, AeroColor.chart4, AeroColor.chart5][h % 5];
  }

  /// Words for [status] as screen readers hear them.
  static String statusLabel(AeroAvatarStatus status) => switch (status) {
    AeroAvatarStatus.online => 'online',
    AeroAvatarStatus.away => 'away',
    AeroAvatarStatus.busy => 'busy',
    AeroAvatarStatus.offline => 'offline',
  };

  static AeroColor _statusColor(AeroAvatarStatus status) => switch (status) {
    AeroAvatarStatus.online => AeroColor.success,
    AeroAvatarStatus.away => AeroColor.warning,
    AeroAvatarStatus.busy => AeroColor.destructive,
    AeroAvatarStatus.offline => AeroColor.muted,
  };

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final d = size.dimension;
    final s = resolveAeroStyle(
      context,
      base: AeroStyle(
        width: d,
        height: d,
        radius: shape == AeroAvatarShape.circle ? const AeroCorner.token(AeroRadius.full) : AeroCorner.value(d * 0.28),
        background: colorFor(name),
        clip: true,
      ),
      className: className,
      style: style,
    );
    final bg = (s.background ?? colorFor(name)).resolve(theme.colors);
    final fg = s.foreground?.resolve(theme.colors) ?? AeroThemeData.onColor(bg.withValues(alpha: 1));
    final radius = s.radius!.resolve(theme.radii);

    final letters = Center(
      child: Text(
        initials(name),
        maxLines: 1,
        // The avatar is a fixed-size graphic; its name is in the semantics.
        textScaler: TextScaler.noScaling,
        style: theme.typography
            .textStyle(color: fg)
            .copyWith(fontSize: d * 0.38, height: 1, fontWeight: theme.typography.strongWeight, letterSpacing: 0),
      ),
    );

    Widget face = buildAeroBox(
      context,
      s,
      child: image == null
          ? letters
          : Stack(
              fit: StackFit.expand,
              children: [
                letters,
                _FadeInImage(image: image!),
              ],
            ),
    );

    if (ring) {
      face = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius + 4),
          border: Border.all(color: theme.colors.accent, width: 2),
        ),
        child: Padding(padding: const EdgeInsets.all(3), child: face),
      );
    }

    if (status != null) {
      final dot = (d * 0.28).clamp(8.0, 16.0);
      final inset = ring ? 3.0 : (shape == AeroAvatarShape.circle ? d * 0.02 : -dot * 0.2);
      face = Stack(
        clipBehavior: Clip.none,
        children: [
          face,
          PositionedDirectional(
            end: inset,
            bottom: inset,
            child: Container(
              width: dot,
              height: dot,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _statusColor(status!).resolve(theme.colors),
                // A cut-out in the page color so the dot reads on any photo.
                border: Border.all(color: theme.colors.background, width: dot < 10 ? 1.5 : 2),
              ),
            ),
          ),
        ],
      );
    }

    final label = semanticLabel ?? (status == null ? name : '$name, ${statusLabel(status!)}');
    return Semantics(container: true, image: image != null, label: label, excludeSemantics: true, child: face);
  }
}

class _FadeInImage extends StatelessWidget {
  const _FadeInImage({required this.image});

  final ImageProvider image;

  @override
  Widget build(BuildContext context) {
    final reduce = aeroReduceMotion(context);
    final motion = AeroTheme.of(context).motion;
    return Image(
      image: image,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      gaplessPlayback: true,
      // On failure the initials underneath stay visible.
      errorBuilder: (context, error, stack) => const SizedBox.shrink(),
      frameBuilder: (context, child, frame, sync) {
        if (sync) return child;
        return AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: reduce ? Duration.zero : motion.slow,
          curve: motion.standard,
          child: child,
        );
      },
    );
  }
}

/// A stack of overlapping avatars that shows at most [max], then "+N".
///
/// ```dart
/// AeroAvatarGroup(
///   max: 3,
///   children: [for (final p in crew) AeroAvatar(name: p.name, image: p.photo)],
/// )
/// ```
///
/// Each avatar gets a cut-out ring in the page color so the overlap reads.
/// The "+N" tile is read as "+N more". Give the avatars the same [size] as
/// the group.
class AeroAvatarGroup extends StatelessWidget {
  const AeroAvatarGroup({
    super.key,
    required this.children,
    this.max = 4,
    this.overlap,
    this.size = AeroAvatarSize.md,
    this.shape = AeroAvatarShape.circle,
    this.semanticLabel,
    this.className,
    this.style,
  }) : assert(max > 0);

  /// Usually [AeroAvatar]s.
  final List<Widget> children;

  /// How many avatars show before the rest collapse into "+N".
  final int max;

  /// How far each avatar slides under the next, in logical pixels.
  /// Defaults to 30% of [size].
  final double? overlap;

  /// Sizes the "+N" tile and the default [overlap].
  final AeroAvatarSize size;

  /// Shape of the cut-out rings and the "+N" tile.
  final AeroAvatarShape shape;

  /// Read before the avatars, e.g. "Travelling with".
  final String? semanticLabel;

  /// Utility classes for the group's container. Component defaults <
  /// [className] < [style].
  final String? className;
  final AeroStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final d = size.dimension;
    final shown = children.length > max ? children.take(max).toList() : children;
    final extra = children.length - shown.length;
    final cut = d <= 32 ? 1.5 : 2.0;
    final radius = shape == AeroAvatarShape.circle ? d : d * 0.28 + cut;

    Widget ringed(Widget child) => DecoratedBox(
      decoration: BoxDecoration(color: theme.colors.background, borderRadius: BorderRadius.circular(radius)),
      child: Padding(padding: EdgeInsets.all(cut), child: child),
    );

    final items = <Widget>[
      for (final c in shown) ringed(c),
      if (extra > 0)
        ringed(
          Semantics(
            container: true,
            label: '+$extra more',
            excludeSemantics: true,
            child: Container(
              width: d,
              height: d,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: theme.colors.subtle,
                borderRadius: BorderRadius.circular(shape == AeroAvatarShape.circle ? d : d * 0.28),
              ),
              child: Text(
                '+$extra',
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: theme.typography
                    .textStyle(color: theme.colors.foreground)
                    .copyWith(
                      fontSize: d * 0.34,
                      height: 1,
                      fontWeight: theme.typography.strongWeight,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          ),
        ),
    ];

    final full = d + cut * 2;
    final o = (overlap ?? d * 0.3).clamp(0.0, full - 1);
    final row = Semantics(
      container: true,
      label: semanticLabel,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < items.length; i++)
            i == items.length - 1
                ? items[i]
                : Align(alignment: AlignmentDirectional.centerStart, widthFactor: (full - o) / full, child: items[i]),
        ],
      ),
    );
    if ((className == null || className!.isEmpty) && style == null) return row;
    return buildAeroBox(context, resolveAeroStyle(context, className: className, style: style), child: row);
  }
}
