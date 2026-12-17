// AeroProgress, AeroProgressRing, AeroSegmentedProgress and AeroMeter.
//
// Installed by `aero add progress`. Yours to edit.

import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// Thickness of bars and the diameter of rings.
enum AeroProgressSize {
  sm(4, 32, 3),
  md(6, 48, 4),
  lg(10, 72, 6);

  const AeroProgressSize(this.thickness, this.ringDiameter, this.ringStroke);

  /// Height of a linear bar or segment.
  final double thickness;

  /// Default diameter of an [AeroProgressRing].
  final double ringDiameter;

  /// Default stroke of an [AeroProgressRing].
  final double ringStroke;
}

/// What screen readers hear for a fraction: rounded down to 10% steps, so a
/// running upload is not re-announced on every frame.
String aeroProgressSemanticValue(double fraction) => '${((fraction.clamp(0.0, 1.0) * 100) ~/ 10) * 10}%';

/// Semantics for a determinate or indeterminate progress indicator. Uses the
/// SDK's progress-bar role (and loading-spinner role when indeterminate).
Widget _progressSemantics({required String? label, required double? value, required Widget child}) {
  if (value == null) {
    return Semantics(
      container: true,
      role: SemanticsRole.loadingSpinner,
      label: label ?? 'Loading',
      child: ExcludeSemantics(child: child),
    );
  }
  return Semantics(
    container: true,
    role: SemanticsRole.progressBar,
    label: label,
    value: aeroProgressSemanticValue(value),
    minValue: '0',
    maxValue: '100',
    child: ExcludeSemantics(child: child),
  );
}

/// Shared motion: springs a fraction to its target (keeping velocity when
/// retargeted) and runs a looping phase for indeterminate states.
mixin _ProgressMotion<W extends StatefulWidget> on State<W>, TickerProviderStateMixin<W> {
  late final AnimationController progress = AnimationController.unbounded(vsync: this);
  late final AnimationController loop = AnimationController(vsync: this);
  bool _placed = false;

  /// The fraction the widget currently asks for; `null` is indeterminate.
  double? get target;

  /// How long one indeterminate cycle takes at full motion.
  Duration get cycle => const Duration(milliseconds: 1400);

  bool get reduce => aeroReduceMotion(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_placed) {
      _placed = true;
      progress.value = target ?? 0;
    }
    _syncLoop();
  }

  void retarget(double? old) {
    _syncLoop();
    final t = target;
    if (t == null || t == old) return;
    if (reduce) {
      progress.value = t;
      return;
    }
    if (old == null) progress.value = 0;
    progress.springTo(t, AeroTheme.of(context).motion.smooth, velocity: progress.velocity);
  }

  void _syncLoop() {
    if (target == null) {
      // Reduced motion: a slow opacity pulse instead of a moving sweep.
      final d = reduce ? const Duration(milliseconds: 2400) : cycle;
      if (loop.duration != d || !loop.isAnimating) {
        loop.duration = d;
        loop.repeat();
      }
    } else if (loop.isAnimating) {
      loop.stop();
    }
  }

  /// 0.35–0.85 opacity breathing, for indeterminate under reduced motion.
  double get pulse => 0.6 + 0.25 * math.sin(loop.value * 2 * math.pi);

  @override
  void dispose() {
    progress.dispose();
    loop.dispose();
    super.dispose();
  }
}

AeroStyle _barBase(AeroProgressSize size, AeroColor color) => AeroStyle(
  height: size.thickness,
  background: AeroColor.subtle,
  foreground: color,
  radius: const AeroCorner.token(AeroRadius.full),
);

/// A linear progress bar. `value: null` is indeterminate.
///
/// ```dart
/// AeroProgress(value: uploaded / total, semanticLabel: 'Uploading photos')
/// AeroProgress(value: null) // still working, no estimate
/// ```
///
/// New values spring into place from wherever the bar is; under reduced
/// motion they jump. Indeterminate bars sweep a segment across the track;
/// under reduced motion the whole track pulses slowly instead.
///
/// Style: `bg-*` colors the track, `text-*` the fill, `h-*` the thickness,
/// `rounded-*` the ends.
class AeroProgress extends StatefulWidget {
  const AeroProgress({
    super.key,
    this.value,
    this.size = AeroProgressSize.md,
    this.color = AeroColor.accent,
    this.semanticLabel,
    this.className,
    this.style,
  });

  /// 0–1, or `null` for indeterminate.
  final double? value;
  final AeroProgressSize size;

  /// The fill color.
  final AeroColor color;

  /// What is progressing ("Uploading photos"). Screen readers also hear the
  /// value in 10% steps.
  final String? semanticLabel;
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroProgress> createState() => _AeroProgressState();
}

class _AeroProgressState extends State<AeroProgress> with TickerProviderStateMixin, _ProgressMotion {
  @override
  double? get target => widget.value?.clamp(0.0, 1.0);

  @override
  void didUpdateWidget(AeroProgress old) {
    super.didUpdateWidget(old);
    retarget(old.value?.clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final s = resolveAeroStyle(
      context,
      base: _barBase(widget.size, widget.color),
      className: widget.className,
      style: widget.style,
    );
    final height = s.height ?? widget.size.thickness;
    final radius = s.radius?.resolve(theme.radii) ?? height / 2;
    final track = (s.background ?? AeroColor.subtle).resolve(theme.colors);
    final fill = (s.foreground ?? widget.color).resolve(theme.colors);
    final indeterminate = widget.value == null;

    Widget bar = AnimatedBuilder(
      animation: Listenable.merge([progress, loop]),
      builder: (context, _) {
        double start = 0, end = progress.value.clamp(0.0, 1.0), opacity = 1;
        if (indeterminate) {
          if (reduce) {
            end = 1;
            opacity = pulse;
          } else {
            // A segment that accelerates across and stretches mid-flight.
            final t = Curves.easeInOutCubic.transform(loop.value);
            final len = 0.25 + 0.2 * math.sin(loop.value * math.pi);
            start = -len + (1 + len) * t;
            end = start + len;
          }
        }
        return CustomPaint(
          painter: _BarPainter(
            track: track,
            fill: fill.withValues(alpha: fill.a * opacity),
            radius: radius,
            start: start,
            end: end,
            textDirection: Directionality.of(context),
          ),
        );
      },
    );
    bar = SizedBox(width: s.width ?? double.infinity, height: height, child: bar);
    final margin = s.margin?.resolve();
    if (margin != null) bar = Padding(padding: margin, child: bar);
    return _progressSemantics(label: widget.semanticLabel, value: target, child: bar);
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.track,
    required this.fill,
    required this.radius,
    required this.start,
    required this.end,
    required this.textDirection,
    this.ticks = const [],
    this.tickColor,
  });

  final Color track;
  final Color fill;
  final double radius;

  /// Fractions of the width; clipped to 0–1.
  final double start;
  final double end;
  final TextDirection textDirection;
  final List<double> ticks;
  final Color? tickColor;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    canvas.save();
    canvas.clipRRect(shape);
    canvas.drawRect(Offset.zero & size, Paint()..color = track);
    final a = start.clamp(0.0, 1.0) * size.width;
    final b = end.clamp(0.0, 1.0) * size.width;
    if (b > a) {
      final rtl = textDirection == TextDirection.rtl;
      final rect = rtl
          ? Rect.fromLTRB(size.width - b, 0, size.width - a, size.height)
          : Rect.fromLTRB(a, 0, b, size.height);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)), Paint()..color = fill);
    }
    if (tickColor != null) {
      final p = Paint()..color = tickColor!;
      for (final t in ticks) {
        final x = (textDirection == TextDirection.rtl ? 1 - t : t) * size.width;
        canvas.drawRect(Rect.fromLTWH(x - 1, 0, 2, size.height), p);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.track != track ||
      old.fill != fill ||
      old.radius != radius ||
      old.start != start ||
      old.end != end ||
      old.textDirection != textDirection ||
      old.tickColor != tickColor ||
      old.ticks.length != ticks.length;
}

/// A circular progress ring, with an optional [child] in the middle (a
/// percentage, an icon). `value: null` is indeterminate.
///
/// ```dart
/// AeroProgressRing(
///   value: 0.4,
///   size: AeroProgressSize.lg,
///   child: AeroText('40%', className: 'text-sm font-semibold tabular-nums'),
/// )
/// ```
///
/// Determinate rings spring to each new value. Indeterminate rings turn with
/// an arc that grows and shrinks; under reduced motion the whole ring pulses
/// slowly instead. The child scales down to fit inside the ring at large
/// text sizes.
///
/// Style: `bg-*` colors the track, `text-*` the arc, `size-*` the diameter.
class AeroProgressRing extends StatefulWidget {
  const AeroProgressRing({
    super.key,
    this.value,
    this.size = AeroProgressSize.md,
    this.strokeWidth,
    this.color = AeroColor.accent,
    this.child,
    this.semanticLabel,
    this.className,
    this.style,
  });

  /// 0–1, or `null` for indeterminate.
  final double? value;
  final AeroProgressSize size;

  /// Defaults to the size's ring stroke.
  final double? strokeWidth;
  final AeroColor color;

  /// Shown in the middle. Not read by screen readers: they hear the value.
  final Widget? child;
  final String? semanticLabel;
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroProgressRing> createState() => _AeroProgressRingState();
}

class _AeroProgressRingState extends State<AeroProgressRing> with TickerProviderStateMixin, _ProgressMotion {
  @override
  double? get target => widget.value?.clamp(0.0, 1.0);

  @override
  Duration get cycle => const Duration(milliseconds: 1600);

  @override
  void didUpdateWidget(AeroProgressRing old) {
    super.didUpdateWidget(old);
    retarget(old.value?.clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final s = resolveAeroStyle(
      context,
      base: AeroStyle(background: AeroColor.subtle, foreground: widget.color),
      className: widget.className,
      style: widget.style,
    );
    final diameter = s.width ?? s.height ?? widget.size.ringDiameter;
    final stroke = widget.strokeWidth ?? widget.size.ringStroke;
    final track = (s.background ?? AeroColor.subtle).resolve(theme.colors);
    final arc = (s.foreground ?? widget.color).resolve(theme.colors);
    final indeterminate = widget.value == null;

    Widget ring = AnimatedBuilder(
      animation: Listenable.merge([progress, loop]),
      builder: (context, child) {
        double startTurn = 0, sweep = progress.value.clamp(0.0, 1.0), opacity = 1;
        if (indeterminate) {
          if (reduce) {
            sweep = 1;
            opacity = pulse;
          } else {
            // Turns steadily while the arc breathes between 10% and 70%.
            startTurn = loop.value * 1.5;
            sweep = 0.1 + 0.6 * (0.5 - 0.5 * math.cos(loop.value * 2 * math.pi));
          }
        }
        return CustomPaint(
          painter: _RingPainter(
            track: track,
            arc: arc.withValues(alpha: arc.a * opacity),
            stroke: stroke,
            startTurn: startTurn,
            sweep: sweep,
          ),
          child: child,
        );
      },
      child: widget.child == null
          ? null
          : Padding(
              padding: EdgeInsets.all(stroke + 4),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: DefaultTextStyle.merge(
                    style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
                    child: widget.child!,
                  ),
                ),
              ),
            ),
    );
    ring = SizedBox.square(dimension: diameter, child: ring);
    final margin = s.margin?.resolve();
    if (margin != null) ring = Padding(padding: margin, child: ring);
    return _progressSemantics(label: widget.semanticLabel, value: target, child: ring);
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.track,
    required this.arc,
    required this.stroke,
    required this.startTurn,
    required this.sweep,
  });

  final Color track;
  final Color arc;
  final double stroke;
  final double startTurn;
  final double sweep;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawArc(
      r,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    if (sweep <= 0) return;
    canvas.drawArc(
      r,
      -math.pi / 2 + startTurn * math.pi * 2,
      sweep * math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = sweep >= 1 ? StrokeCap.butt : StrokeCap.round
        ..color = arc,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.track != track || old.arc != arc || old.stroke != stroke || old.startTurn != startTurn || old.sweep != sweep;
}

/// Progress through a fixed number of steps: "step 2 of 5".
///
/// ```dart
/// AeroSegmentedProgress(count: 5, value: 2, semanticLabel: 'Checkout')
/// ```
///
/// [value] is the number of completed segments. Segments fill one after
/// another as the value springs forward; under reduced motion they jump.
/// Screen readers hear "Step 2 of 5".
class AeroSegmentedProgress extends StatefulWidget {
  const AeroSegmentedProgress({
    super.key,
    required this.count,
    required this.value,
    this.size = AeroProgressSize.md,
    this.color = AeroColor.accent,
    this.gap = 4,
    this.semanticLabel,
    this.stepLabel,
    this.className,
    this.style,
  }) : assert(count > 0);

  final int count;

  /// Completed segments, 0–[count].
  final int value;
  final AeroProgressSize size;
  final AeroColor color;

  /// Space between segments, in logical pixels.
  final double gap;
  final String? semanticLabel;

  /// What screen readers hear as the value. Defaults to "Step 2 of 5".
  final String Function(int value, int count)? stepLabel;
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroSegmentedProgress> createState() => _AeroSegmentedProgressState();
}

class _AeroSegmentedProgressState extends State<AeroSegmentedProgress> with TickerProviderStateMixin, _ProgressMotion {
  @override
  double? get target => widget.value.clamp(0, widget.count).toDouble();

  @override
  void didUpdateWidget(AeroSegmentedProgress old) {
    super.didUpdateWidget(old);
    retarget(old.value.clamp(0, old.count).toDouble());
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final s = resolveAeroStyle(
      context,
      base: _barBase(widget.size, widget.color),
      className: widget.className,
      style: widget.style,
    );
    final height = s.height ?? widget.size.thickness;
    final radius = s.radius?.resolve(theme.radii) ?? height / 2;
    final track = (s.background ?? AeroColor.subtle).resolve(theme.colors);
    final fill = (s.foreground ?? widget.color).resolve(theme.colors);
    final dir = Directionality.of(context);

    Widget bar = AnimatedBuilder(
      animation: progress,
      builder: (context, _) => Row(
        spacing: widget.gap,
        children: [
          for (var i = 0; i < widget.count; i++)
            Expanded(
              child: CustomPaint(
                size: Size.fromHeight(height),
                painter: _BarPainter(
                  track: track,
                  fill: fill,
                  radius: radius,
                  start: 0,
                  end: (progress.value - i).clamp(0.0, 1.0),
                  textDirection: dir,
                ),
              ),
            ),
        ],
      ),
    );
    bar = SizedBox(width: s.width ?? double.infinity, height: height, child: bar);
    final margin = s.margin?.resolve();
    if (margin != null) bar = Padding(padding: margin, child: bar);
    final v = widget.value.clamp(0, widget.count);
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      value: widget.stepLabel?.call(v, widget.count) ?? 'Step $v of ${widget.count}',
      child: ExcludeSemantics(child: bar),
    );
  }
}

/// A color band on an [AeroMeter]: from [from] (in the meter's units)
/// upward, the bar takes [color].
@immutable
class AeroMeterThreshold {
  const AeroMeterThreshold(this.from, this.color);

  final double from;
  final AeroColor color;
}

/// A gauge of a measured amount within a known range: storage used, battery,
/// a budget. Not for task progress; use [AeroProgress] for that.
///
/// ```dart
/// AeroMeter(
///   value: 7.4,
///   max: 10,
///   semanticLabel: 'Storage used',
///   valueLabel: '7.4 of 10 GB',
/// )
/// ```
///
/// The bar is [color] (success by default) below the first threshold and
/// takes each threshold's color above it. Without [thresholds], warning
/// starts at 70% of the range and destructive at 90%. Colors blend over
/// the last 3% before a threshold while the value springs.
class AeroMeter extends StatefulWidget {
  const AeroMeter({
    super.key,
    required this.value,
    this.min = 0,
    this.max = 1,
    this.thresholds,
    this.color = AeroColor.success,
    this.size = AeroProgressSize.md,
    this.showTicks = true,
    this.semanticLabel,
    this.valueLabel,
    this.className,
    this.style,
  }) : assert(max > min);

  final double value;
  final double min;
  final double max;

  /// Bands, lowest first. `null` uses warning at 70% and destructive at 90%.
  final List<AeroMeterThreshold>? thresholds;

  /// Color below the first threshold.
  final AeroColor color;
  final AeroProgressSize size;

  /// Marks each threshold on the track.
  final bool showTicks;
  final String? semanticLabel;

  /// What screen readers hear as the value. Defaults to a whole percentage.
  final String? valueLabel;
  final String? className;
  final AeroStyle? style;

  List<AeroMeterThreshold> get resolvedThresholds =>
      thresholds ??
      [
        AeroMeterThreshold(min + (max - min) * 0.7, AeroColor.warning),
        AeroMeterThreshold(min + (max - min) * 0.9, AeroColor.destructive),
      ];

  /// The band color for [v] (in the meter's units), without blending.
  AeroColor colorFor(double v) {
    var c = color;
    for (final t in resolvedThresholds) {
      if (v >= t.from) c = t.color;
    }
    return c;
  }

  @override
  State<AeroMeter> createState() => _AeroMeterState();
}

class _AeroMeterState extends State<AeroMeter> with TickerProviderStateMixin, _ProgressMotion {
  double _fraction(AeroMeter w) => ((w.value - w.min) / (w.max - w.min)).clamp(0.0, 1.0);

  @override
  double? get target => _fraction(widget);

  @override
  void didUpdateWidget(AeroMeter old) {
    super.didUpdateWidget(old);
    retarget(_fraction(old));
  }

  Color _blended(AeroColors colors, double f) {
    final w = widget;
    final v = w.min + f * (w.max - w.min);
    final ts = w.resolvedThresholds;
    final blend = (w.max - w.min) * 0.03;
    for (var i = 0; i < ts.length; i++) {
      final t = ts[i];
      if (v < t.from && v > t.from - blend) {
        final below = i == 0 ? w.color : ts[i - 1].color;
        return Color.lerp(below.resolve(colors), t.color.resolve(colors), 1 - (t.from - v) / blend)!;
      }
    }
    return w.colorFor(v).resolve(colors);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final s = resolveAeroStyle(
      context,
      base: _barBase(widget.size, widget.color),
      className: widget.className,
      style: widget.style,
    );
    final height = s.height ?? widget.size.thickness;
    final radius = s.radius?.resolve(theme.radii) ?? height / 2;
    final track = (s.background ?? AeroColor.subtle).resolve(theme.colors);
    final range = widget.max - widget.min;
    final ticks = widget.showTicks
        ? [
            for (final t in widget.resolvedThresholds)
              if (t.from > widget.min && t.from < widget.max) (t.from - widget.min) / range,
          ]
        : const <double>[];

    Widget bar = AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        final f = progress.value.clamp(0.0, 1.0);
        return CustomPaint(
          painter: _BarPainter(
            track: track,
            fill: _blended(theme.colors, f),
            radius: radius,
            start: 0,
            end: f,
            textDirection: Directionality.of(context),
            ticks: ticks,
            tickColor: theme.colors.background.withValues(alpha: 0.9),
          ),
        );
      },
    );
    bar = SizedBox(width: s.width ?? double.infinity, height: height, child: bar);
    final margin = s.margin?.resolve();
    if (margin != null) bar = Padding(padding: margin, child: bar);
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      value: widget.valueLabel ?? '${(_fraction(widget) * 100).round()}%',
      child: ExcludeSemantics(child: bar),
    );
  }
}
