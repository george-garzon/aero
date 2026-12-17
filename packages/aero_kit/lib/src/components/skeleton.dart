// AeroSkeleton.
//
// Installed by `aero add skeleton`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';

/// How a skeleton shows that it is loading.
enum AeroSkeletonAnimation {
  /// A soft highlight sweeps across, start to end.
  shimmer,

  /// The whole shape breathes, dimming and brightening.
  pulse,
}

enum _Preset { listTile, card }

/// A placeholder shaped like content that is still loading.
///
/// ```dart
/// Semantics(
///   label: 'Loading trips',
///   child: Column(children: [
///     AeroSkeleton.circle(size: 44),
///     AeroSkeleton(width: 180, height: 14),
///     AeroSkeletonText(lines: 2),
///   ]),
/// )
/// AeroSkeleton.listTile()
/// AeroSkeleton.card(animation: AeroSkeletonAnimation.pulse)
/// ```
///
/// Skeletons are hidden from screen readers: label the region that is
/// loading instead. Every skeleton animates in step, and each repaints in its
/// own layer without rebuilding. Under reduced motion they hold still.
///
/// Set [onGlass] for skeletons drawn on an `AeroGlass` surface: they use
/// translucent foreground tints instead of the opaque `subtle` fill.
class AeroSkeleton extends StatefulWidget {
  const AeroSkeleton({
    super.key,
    this.width,
    this.height = 16,
    this.radius,
    this.onGlass = false,
    this.animation = AeroSkeletonAnimation.shimmer,
    this.className,
    this.style,
  }) : _circle = false,
       _preset = null,
       _lines = 0,
       _media = false;

  const AeroSkeleton.circle({
    super.key,
    required double size,
    this.onGlass = false,
    this.animation = AeroSkeletonAnimation.shimmer,
    this.className,
    this.style,
  }) : width = size,
       height = size,
       radius = null,
       _circle = true,
       _preset = null,
       _lines = 0,
       _media = false;

  /// A list row: a 44 avatar circle (unless [avatar] is false) and [lines]
  /// short lines of text, the first one bolder.
  const AeroSkeleton.listTile({
    super.key,
    bool avatar = true,
    this._lines = 2,
    this.onGlass = false,
    this.animation = AeroSkeletonAnimation.shimmer,
    this.className,
    this.style,
  }) : width = null,
       height = 0,
       radius = null,
       _circle = avatar,
       _preset = _Preset.listTile,
       _media = false;

  /// A card's content: a 16:9 media block (unless [media] is false), a title
  /// line and [lines] lines of body text. Put it inside an `AeroCard`.
  const AeroSkeleton.card({
    super.key,
    this._media = true,
    this._lines = 2,
    this.onGlass = false,
    this.animation = AeroSkeletonAnimation.shimmer,
    this.className,
    this.style,
  }) : width = null,
       height = 0,
       radius = null,
       _circle = false,
       _preset = _Preset.card;

  /// `null` fills the available width.
  final double? width;
  final double height;

  /// Defaults to the theme's `md` radius.
  final double? radius;

  /// Translucent tints for glass surfaces.
  final bool onGlass;

  /// `shimmer` (default) or `pulse`.
  final AeroSkeletonAnimation animation;

  /// Utilities over the defaults. On a single shape: `w-*`, `h-*`,
  /// `rounded-*`, `bg-*` (the base fill) and `m-*`. On a preset they style
  /// a box around it (`p-4 bg-surface rounded-2xl`).
  final String? className;

  /// A typed style applied after [className].
  final AeroStyle? style;

  final bool _circle;
  final _Preset? _preset;
  final int _lines;
  final bool _media;

  /// One shimmer pass, or one pulse, shared by every skeleton.
  static const Duration period = Duration(milliseconds: 1600);

  @override
  State<AeroSkeleton> createState() => _AeroSkeletonState();
}

final Stopwatch _clock = Stopwatch()..start();

class _AeroSkeletonState extends State<AeroSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _tick = AnimationController(vsync: this, duration: AeroSkeleton.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Presets are made of plain skeletons that tick themselves.
    if (aeroReduceMotion(context) || widget._preset != null) {
      _tick.stop();
    } else if (!_tick.isAnimating) {
      _tick.repeat();
    }
  }

  @override
  void dispose() {
    _tick.dispose();
    super.dispose();
  }

  Widget _bone({double? width, required double height, double? radius, bool circle = false}) => circle
      ? AeroSkeleton.circle(size: height, onGlass: widget.onGlass, animation: widget.animation)
      : AeroSkeleton(width: width, height: height, radius: radius, onGlass: widget.onGlass, animation: widget.animation);

  Widget _preset(_Preset preset) {
    final text = AeroSkeletonText(lines: widget._lines, onGlass: widget.onGlass, animation: widget.animation);
    return switch (preset) {
      _Preset.listTile => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            if (widget._circle) _bone(height: 44, circle: true),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.hasBoundedWidth ? constraints.maxWidth : 240.0;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: [
                      for (var i = 0; i < widget._lines; i++) _bone(width: w * (i == 0 ? 0.55 : 0.85), height: i == 0 ? 14 : 12, radius: 6),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      _Preset.card => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          if (widget._media)
            AspectRatio(
              aspectRatio: 16 / 9,
              child: LayoutBuilder(
                builder: (context, c) => _bone(height: c.maxHeight, radius: AeroTheme.of(context).radii.lg),
              ),
            ),
          LayoutBuilder(
            builder: (context, c) {
              final w = c.hasBoundedWidth ? c.maxWidth : 240.0;
              return Align(
                alignment: AlignmentDirectional.centerStart,
                child: _bone(width: w * 0.6, height: 18, radius: 9),
              );
            },
          ),
          if (widget._lines > 0) text,
        ],
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final styled = widget.className != null || widget.style != null;
    final s = styled ? resolveAeroStyle(context, className: widget.className, style: widget.style) : AeroStyle.empty;
    final preset = widget._preset;
    if (preset != null) {
      final body = _preset(preset);
      return ExcludeSemantics(child: styled ? buildAeroBox(context, s, child: body) : body);
    }

    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final height = s.height ?? widget.height;
    final width = s.width ?? widget.width;
    final radius = widget._circle ? height / 2 : (s.radius?.resolve(theme.radii) ?? widget.radius ?? theme.radii.md);
    Color base;
    final Color highlight;
    if (widget.onGlass) {
      base = c.foreground.withValues(alpha: theme.isDark ? 0.12 : 0.09);
      highlight = theme.isDark ? c.foreground.withValues(alpha: 0.1) : c.surface.withValues(alpha: 0.55);
    } else {
      base = c.subtle;
      highlight = theme.isDark ? c.foreground.withValues(alpha: 0.07) : c.surface.withValues(alpha: 0.75);
    }
    if (s.background != null) base = s.background!.resolve(c);
    Widget bone = RepaintBoundary(
      child: SizedBox(
        width: width ?? double.infinity,
        height: height,
        child: CustomPaint(
          painter: _SkeletonPainter(
            repaint: _tick,
            animate: !aeroReduceMotion(context),
            pulse: widget.animation == AeroSkeletonAnimation.pulse,
            rtl: Directionality.of(context) == TextDirection.rtl,
            base: base,
            highlight: highlight,
            radius: radius,
          ),
        ),
      ),
    );
    final margin = s.margin?.resolve();
    if (margin != null) bone = Padding(padding: margin, child: bone);
    return ExcludeSemantics(child: bone);
  }
}

class _SkeletonPainter extends CustomPainter {
  _SkeletonPainter({
    required Listenable repaint,
    required this.animate,
    required this.pulse,
    required this.rtl,
    required this.base,
    required this.highlight,
    required this.radius,
  }) : super(repaint: repaint);

  final bool animate;
  final bool pulse;
  final bool rtl;
  final Color base;
  final Color highlight;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final ms = AeroSkeleton.period.inMilliseconds;
    final phase = (_clock.elapsedMilliseconds % ms) / ms;
    if (pulse) {
      // Breathes between full and 55 % strength, starting full.
      final k = animate ? 0.55 + 0.45 * (0.5 + 0.5 * math.cos(phase * 2 * math.pi)) : 1.0;
      canvas.drawRRect(rrect, Paint()..color = base.withValues(alpha: base.a * k));
      return;
    }
    canvas.drawRRect(rrect, Paint()..color = base);
    if (!animate) return;
    // The band travels from off the start edge to off the end edge.
    final band = size.width * 0.6 + 40;
    final travel = -band + (size.width + band * 2) * phase;
    final x = rtl ? size.width - travel - band : travel;
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [highlight.withValues(alpha: 0), highlight, highlight.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(x, 0, band, size.height)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SkeletonPainter old) =>
      old.animate != animate ||
      old.pulse != pulse ||
      old.rtl != rtl ||
      old.base != base ||
      old.highlight != highlight ||
      old.radius != radius;
}

/// Lines of placeholder text; the last line is shorter, as in a paragraph.
class AeroSkeletonText extends StatelessWidget {
  const AeroSkeletonText({
    super.key,
    this.lines = 3,
    this.lineHeight = 12,
    this.gap = 8,
    this.lastLineFactor = 0.6,
    this.onGlass = false,
    this.animation = AeroSkeletonAnimation.shimmer,
    this.className,
    this.style,
  });

  final int lines;
  final double lineHeight;
  final double gap;

  /// Width of the last line as a fraction of the full width.
  final double lastLineFactor;

  /// As on [AeroSkeleton].
  final bool onGlass;

  /// As on [AeroSkeleton].
  final AeroSkeletonAnimation animation;

  /// Utilities for a box around the lines (`p-4`, `w-48`).
  final String? className;

  /// A typed style applied after [className].
  final AeroStyle? style;

  @override
  Widget build(BuildContext context) {
    if (className != null || style != null) {
      return buildAeroBox(
        context,
        resolveAeroStyle(context, className: className, style: style),
        child: AeroSkeletonText(
          lines: lines,
          lineHeight: lineHeight,
          gap: gap,
          lastLineFactor: lastLineFactor,
          onGlass: onGlass,
          animation: animation,
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.hasBoundedWidth ? constraints.maxWidth : 240.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: gap,
          children: [
            for (var i = 0; i < lines; i++)
              AeroSkeleton(
                width: i == lines - 1 && lines > 1 ? w * lastLineFactor : w,
                height: lineHeight,
                radius: lineHeight / 2,
                onGlass: onGlass,
                animation: animation,
              ),
          ],
        );
      },
    );
  }
}
