// AeroSparkline.
//
// Installed by `aero add sparkline`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';

/// How a sparkline draws its values.
enum AeroSparklineType {
  /// A stroked line.
  line,

  /// A line with a soft fill fading to the baseline.
  area,

  /// One bar per value, from zero.
  bar,
}

/// A word-sized chart: the shape of a trend, without axes or labels.
///
/// ```dart
/// AeroSparkline(
///   values: const [1204, 1260, 1232, 1310, 1402, 1388, 1580],
///   type: AeroSparklineType.area,
///   color: AeroColor.success,
///   showLast: true,
///   semanticLabel: 'Fares to Kyoto',
/// )
/// ```
///
/// It fills the available width (96 px when unbounded) at [height]. It
/// reveals once, left to right (bars rise), when first built; values that
/// change later redraw without replaying it. Under reduced motion it draws
/// in place with no motion.
///
/// Screen readers hear a summary instead of a picture: "Trend, 12 points,
/// from 1,204 to 1,580, up 31%". [semanticLabel] replaces "Trend".
class AeroSparkline extends StatefulWidget {
  const AeroSparkline({
    super.key,
    required this.values,
    this.type = AeroSparklineType.line,
    this.color,
    this.height = 32,
    this.width,
    this.strokeWidth = 2,
    this.showLast = false,
    this.semanticLabel,
    this.className,
    this.style,
  });

  final List<num> values;
  final AeroSparklineType type;

  /// Defaults to [AeroColor.accent].
  final AeroColor? color;
  final double height;

  /// Defaults to the available width, or 96 when unbounded.
  final double? width;
  final double strokeWidth;

  /// Marks the last value with a dot (line and area only).
  final bool showLast;

  /// Names the series ("Fares to Kyoto"). The trend summary follows it.
  final String? semanticLabel;

  /// Utility classes for the container: padding, background, radius…
  /// Component defaults < [className] < [style].
  final String? className;
  final AeroStyle? style;

  /// The spoken summary of [values]: count, first, last and the change.
  static String describe(List<num> values, {String label = 'Trend'}) {
    if (values.isEmpty) return '$label, no data';
    if (values.length == 1) return '$label, 1 point, ${formatValue(values.single)}';
    final first = values.first;
    final last = values.last;
    final from = '$label, ${values.length} points, from ${formatValue(first)} to ${formatValue(last)}';
    if (first == last) return '$from, flat';
    if (first == 0) return '$from, ${last > first ? 'up' : 'down'}';
    final pct = ((last - first) / first.abs() * 100).abs();
    final p = pct >= 10 || pct == pct.roundToDouble() ? pct.round().toString() : pct.toStringAsFixed(1);
    return '$from, ${last > first ? 'up' : 'down'} $p%';
  }

  /// Groups digits and keeps up to two decimals: `1204` → `1,204`, `3.5` → `3.5`.
  static String formatValue(num v) {
    if (v == v.roundToDouble()) return AeroAnimatedNumber.groupDigits(v);
    var s = AeroAnimatedNumber.groupDigits(v, 2);
    while (s.endsWith('0')) {
      s = s.substring(0, s.length - 1);
    }
    return s.endsWith('.') ? s.substring(0, s.length - 1) : s;
  }

  @override
  State<AeroSparkline> createState() => _AeroSparklineState();
}

class _AeroSparklineState extends State<AeroSparkline> with SingleTickerProviderStateMixin {
  late final AnimationController _reveal = AnimationController(vsync: this);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (aeroReduceMotion(context)) {
      _reveal.value = 1;
      return;
    }
    _reveal.duration = AeroTheme.of(context).motion.slow * 2;
    _reveal.forward();
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final color = (widget.color ?? AeroColor.accent).resolve(theme.colors);
    final curve = theme.motion.standard;
    final chart = Semantics(
      container: true,
      image: true,
      label: AeroSparkline.describe(widget.values, label: widget.semanticLabel ?? 'Trend'),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = widget.width ?? (constraints.hasBoundedWidth ? constraints.maxWidth : 96.0);
          return SizedBox(
            width: w,
            height: widget.height,
            child: AnimatedBuilder(
              animation: _reveal,
              builder: (context, _) => CustomPaint(
                painter: _SparklinePainter(
                  values: widget.values,
                  type: widget.type,
                  color: color,
                  halo: theme.colors.background,
                  stroke: widget.strokeWidth,
                  showLast: widget.showLast,
                  t: curve.transform(_reveal.value),
                ),
              ),
            ),
          );
        },
      ),
    );
    if ((widget.className == null || widget.className!.isEmpty) && widget.style == null) return chart;
    return buildAeroBox(context, resolveAeroStyle(context, className: widget.className, style: widget.style), child: chart);
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({
    required this.values,
    required this.type,
    required this.color,
    required this.halo,
    required this.stroke,
    required this.showLast,
    required this.t,
  });

  final List<num> values;
  final AeroSparklineType type;
  final Color color;
  final Color halo;
  final double stroke;
  final bool showLast;
  final double t;

  static const double _dot = 3;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.isEmpty) return;
    if (type == AeroSparklineType.bar) {
      _paintBars(canvas, size);
    } else {
      _paintLine(canvas, size);
    }
  }

  void _paintBars(Canvas canvas, Size size) {
    // Fold as doubles: `values` may be a List<int> at runtime, where
    // `reduce(math.min)` throws.
    final lo = values.fold<double>(0, (m, v) => math.min(m, v.toDouble()));
    final hi = values.fold<double>(0, (m, v) => math.max(m, v.toDouble()));
    final span = hi - lo == 0 ? 1.0 : hi - lo;
    final n = values.length;
    final slot = size.width / n;
    final gap = math.min(slot * 0.3, 3.0);
    final barW = math.max(1.0, slot - gap);
    final zeroY = size.height - (0 - lo) / span * size.height;
    final paint = Paint()..color = color;
    final r = Radius.circular(math.min(barW / 2, 2));
    for (var i = 0; i < n; i++) {
      // Bars rise in a quick stagger, start to end.
      final local = ((t * (1 + n * 0.08) - i * 0.08)).clamp(0.0, 1.0);
      if (local == 0) continue;
      final v = values[i].toDouble();
      final y = size.height - (v - lo) / span * size.height;
      final top = zeroY + (y - zeroY) * local;
      final x = i * slot + gap / 2;
      final rect = Rect.fromLTRB(
        x,
        math.min(top, zeroY),
        x + barW,
        math.max(math.max(top, zeroY), math.min(top, zeroY) + 1),
      );
      canvas.drawRRect(RRect.fromRectAndRadius(rect, r), paint);
    }
  }

  void _paintLine(Canvas canvas, Size size) {
    final pad = math.max(stroke / 2, showLast ? _dot + 1.5 : 0) + 0.5;
    final lo = values.fold<double>(double.infinity, (m, v) => math.min(m, v.toDouble()));
    final hi = values.fold<double>(double.negativeInfinity, (m, v) => math.max(m, v.toDouble()));
    final n = values.length;
    final w = size.width - pad * 2;
    final h = size.height - pad * 2;
    Offset at(int i) {
      final x = n == 1 ? size.width / 2 : pad + w * i / (n - 1);
      final y = hi == lo ? size.height / 2 : pad + h * (1 - (values[i] - lo) / (hi - lo));
      return Offset(x, y);
    }

    final points = [for (var i = 0; i < n; i++) at(i)];
    final last = points.last;
    if (n > 1) {
      final line = Path()..moveTo(points.first.dx, points.first.dy);
      for (final p in points.skip(1)) {
        line.lineTo(p.dx, p.dy);
      }
      canvas.save();
      // Reveal start to end: time reads left to right in a sparkline.
      canvas.clipRect(Rect.fromLTWH(0, 0, size.width * t, size.height));
      if (type == AeroSparklineType.area) {
        final fill = Path.from(line)
          ..lineTo(points.last.dx, size.height)
          ..lineTo(points.first.dx, size.height)
          ..close();
        canvas.drawPath(
          fill,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color.withValues(alpha: color.a * 0.28),
                color.withValues(alpha: 0),
              ],
            ).createShader(Offset.zero & size),
        );
      }
      canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = color,
      );
      canvas.restore();
    }
    if (showLast || n == 1) {
      // The dot lands once the line reaches it.
      final s = n == 1 ? t : ((t - 0.85) / 0.15).clamp(0.0, 1.0);
      if (s > 0) {
        canvas.drawCircle(last, (_dot + 1.5) * s, Paint()..color = halo);
        canvas.drawCircle(last, _dot * s, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.t != t ||
      old.color != color ||
      old.halo != halo ||
      old.type != type ||
      old.stroke != stroke ||
      old.showLast != showLast ||
      !_same(old.values, values);

  static bool _same(List<num> a, List<num> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
