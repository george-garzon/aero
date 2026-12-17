// AeroScrollEdge.
//
// Installed by `aero add scroll-edge`. Yours to edit.

import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// How an [AeroScrollEdge] softens an edge.
enum AeroScrollEdgeEffect {
  /// The content fades out toward the edge.
  fade,

  /// The content blurs toward the edge, under a light wash of the page
  /// color. Follows the theme's glass quality: one band at `reduced`, the
  /// wash only at `solid` and under high contrast.
  blur,
}

/// A side of an [AeroScrollEdge]. `start` and `end` aren't used: these are
/// physical sides, matched to the scroll view's direction.
enum AeroScrollEdgeSide { top, bottom, left, right }

/// Softens the edges of a scroll view, but only the edges that have content
/// scrolled past them.
///
/// ```dart
/// AeroScrollEdge(
///   child: ListView(children: rows),
/// )
/// ```
///
/// At the top of a list only the bottom edge fades; scroll down and the top
/// edge fades in, reaching full strength once [extent] pixels have scrolled
/// past it. The strength follows the scroll position directly, so there is
/// nothing to animate under reduced motion. It reads the metrics of the
/// outermost scroll view inside it, vertical or horizontal, reversed or
/// right-to-left.
///
/// The effect is visual only: it ignores touches and adds nothing for
/// screen readers.
class AeroScrollEdge extends StatefulWidget {
  const AeroScrollEdge({
    super.key,
    required this.child,
    this.effect = AeroScrollEdgeEffect.fade,
    this.sides = const {AeroScrollEdgeSide.top, AeroScrollEdgeSide.bottom, AeroScrollEdgeSide.left, AeroScrollEdgeSide.right},
    this.extent = 32,
    this.color,
    this.notificationPredicate = defaultPredicate,
  }) : assert(extent > 0);

  final Widget child;
  final AeroScrollEdgeEffect effect;

  /// Which sides may soften. Only sides along the scroll direction ever do.
  final Set<AeroScrollEdgeSide> sides;

  /// How deep the fade or blur reaches into the content.
  final double extent;

  /// The wash over a blurred edge. Defaults to the page background.
  final AeroColor? color;

  /// Which scroll notifications to follow. Defaults to the outermost.
  final bool Function(ScrollNotification) notificationPredicate;

  static bool defaultPredicate(ScrollNotification n) => n.depth == 0;

  @override
  State<AeroScrollEdge> createState() => _AeroScrollEdgeState();
}

/// Strength (0 to 1) at the leading and trailing physical sides.
@immutable
class _Edges {
  const _Edges(this.direction, this.leading, this.trailing);

  final AxisDirection? direction;

  /// The side the scroll offset starts from: top for a normal list.
  final double leading;
  final double trailing;

  @override
  bool operator ==(Object other) =>
      other is _Edges && other.direction == direction && other.leading == leading && other.trailing == trailing;

  @override
  int get hashCode => Object.hash(direction, leading, trailing);
}

class _AeroScrollEdgeState extends State<AeroScrollEdge> {
  final ValueNotifier<_Edges> _edges = ValueNotifier(const _Edges(null, 0, 0));

  @override
  void dispose() {
    _edges.dispose();
    super.dispose();
  }

  void _read(ScrollMetrics m) {
    if (!m.hasContentDimensions || !m.hasPixels) return;
    final before = ((m.pixels - m.minScrollExtent) / widget.extent).clamp(0.0, 1.0);
    final after = ((m.maxScrollExtent - m.pixels) / widget.extent).clamp(0.0, 1.0);
    _edges.value = _Edges(m.axisDirection, before, after);
  }

  bool _onScroll(ScrollNotification n) {
    if (widget.notificationPredicate(n)) _read(n.metrics);
    return false;
  }

  bool _onMetrics(ScrollMetricsNotification n) {
    if (n.depth == 0) _read(n.metrics);
    return false;
  }

  /// Physical (start side, end side) along the axis for a scroll direction,
  /// where "start" is top or left. Returns the strengths in that order.
  static (AeroScrollEdgeSide, AeroScrollEdgeSide, double, double) _physical(_Edges e) {
    return switch (e.direction!) {
      AxisDirection.down => (AeroScrollEdgeSide.top, AeroScrollEdgeSide.bottom, e.leading, e.trailing),
      AxisDirection.up => (AeroScrollEdgeSide.top, AeroScrollEdgeSide.bottom, e.trailing, e.leading),
      AxisDirection.right => (AeroScrollEdgeSide.left, AeroScrollEdgeSide.right, e.leading, e.trailing),
      AxisDirection.left => (AeroScrollEdgeSide.left, AeroScrollEdgeSide.right, e.trailing, e.leading),
    };
  }

  @override
  Widget build(BuildContext context) {
    final child = NotificationListener<ScrollMetricsNotification>(
      onNotification: _onMetrics,
      child: NotificationListener<ScrollNotification>(onNotification: _onScroll, child: widget.child),
    );
    return ValueListenableBuilder<_Edges>(
      valueListenable: _edges,
      child: child,
      builder: (context, e, child) {
        // The tree keeps the same shape whatever the strengths, so the
        // scroll view inside never loses its state.
        var (start, end, vertical) = (0.0, 0.0, true);
        if (e.direction != null) {
          final (startSide, endSide, rawStart, rawEnd) = _physical(e);
          start = widget.sides.contains(startSide) ? rawStart : 0.0;
          end = widget.sides.contains(endSide) ? rawEnd : 0.0;
          vertical = axisDirectionToAxis(e.direction!) == Axis.vertical;
        }
        return switch (widget.effect) {
          AeroScrollEdgeEffect.fade => _fade(context, child!, vertical, start, end),
          AeroScrollEdgeEffect.blur => _blur(context, child!, vertical, start, end),
        };
      },
    );
  }

  Widget _fade(BuildContext context, Widget child, bool vertical, double start, double end) {
    final c = AeroTheme.of(context).colors;
    // An alpha mask: only the opacity of these colors matters.
    final opaque = c.foreground.withValues(alpha: 1);
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) {
        final len = vertical ? rect.height : rect.width;
        final f = len <= 0 ? 0.0 : (widget.extent / len).clamp(0.0, 0.5);
        return LinearGradient(
          begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
          end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
          colors: [
            opaque.withValues(alpha: 1 - start),
            opaque,
            opaque,
            opaque.withValues(alpha: 1 - end),
          ],
          stops: [0, f, 1 - f, 1],
        ).createShader(rect);
      },
      child: child,
    );
  }

  Widget _blur(BuildContext context, Widget child, bool vertical, double start, double end) {
    final theme = AeroTheme.of(context);
    final quality = aeroGlassQuality(context);
    final wash = (widget.color ?? AeroColor.background).resolve(theme.colors);
    final bands = switch (quality) {
      AeroGlassQuality.full => const [10.0, 5.0, 2.0],
      AeroGlassQuality.reduced => const [6.0],
      AeroGlassQuality.solid => const <double>[],
    };

    List<Widget> edge(double strength, bool atStart) {
      if (strength <= 0) return const [];
      final n = bands.length;
      final band = widget.extent / (n == 0 ? 1 : n);
      Positioned place(double offset, double size, Widget w) {
        if (vertical) {
          return Positioned(left: 0, right: 0, top: atStart ? offset : null, bottom: atStart ? null : offset, height: size, child: w);
        }
        return Positioned(top: 0, bottom: 0, left: atStart ? offset : null, right: atStart ? null : offset, width: size, child: w);
      }

      // Bands get thinner and stronger toward the edge: band 0 is outermost.
      return [
        for (var i = 0; i < n; i++)
          place(
            0,
            widget.extent - i * band,
            ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: bands[i] * strength, sigmaY: bands[i] * strength),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        place(
          0,
          widget.extent,
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: vertical
                    ? (atStart ? Alignment.topCenter : Alignment.bottomCenter)
                    : (atStart ? Alignment.centerLeft : Alignment.centerRight),
                end: vertical
                    ? (atStart ? Alignment.bottomCenter : Alignment.topCenter)
                    : (atStart ? Alignment.centerRight : Alignment.centerLeft),
                colors: [
                  wash.withValues(alpha: wash.a * (n == 0 ? 0.85 : 0.55) * strength),
                  wash.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    final overlays = [...edge(start, true), ...edge(end, false)];
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(child: ExcludeSemantics(child: Stack(children: overlays))),
        ),
      ],
    );
  }
}
