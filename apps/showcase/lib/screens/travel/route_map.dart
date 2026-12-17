import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A stylised, fully offline map: generated coastlines, a graticule and the
/// flight's great-circle-ish arc with the plane on it. No tiles, no API key.
///
/// This is a mock for demos. Swap in a real map widget for production.
class RouteMap extends StatefulWidget {
  const RouteMap({super.key, required this.progress, this.bottomInset = 0});

  /// How far along the route the plane is, 0–1.
  final double progress;

  /// Space covered by overlays at the bottom; the route is framed above it.
  final double bottomInset;

  @override
  State<RouteMap> createState() => _RouteMapState();
}

class _RouteMapState extends State<RouteMap> with SingleTickerProviderStateMixin {
  // The dash flow along the route. Stopped under reduced motion.
  late final AnimationController _flow = AnimationController(vsync: this, duration: const Duration(seconds: 3));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (aeroReduceMotion(context)) {
      _flow.stop();
    } else if (!_flow.isAnimating) {
      _flow.repeat();
    }
  }

  @override
  void dispose() {
    _flow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    return Semantics(
      label: 'Map of the route from Lisbon to Kyoto, ${(widget.progress * 100).round()} percent of the way',
      image: true,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _flow,
          builder: (context, _) => CustomPaint(
            size: Size.infinite,
            painter: _MapPainter(
              dark: theme.isDark,
              accent: theme.colors.accent,
              ink: theme.colors.foreground,
              progress: widget.progress,
              flow: _flow.value,
              bottomInset: widget.bottomInset,
            ),
          ),
        ),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.dark,
    required this.accent,
    required this.ink,
    required this.progress,
    required this.flow,
    required this.bottomInset,
  });

  final bool dark;
  final Color accent;
  final Color ink;
  final double progress;
  final double flow;
  final double bottomInset;

  static final List<List<Offset>> _land = _makeLand();

  /// Seeded blobs: the same coastline on every run.
  static List<List<Offset>> _makeLand() {
    final rnd = math.Random(7);
    const centers = [Offset(0.12, 0.30), Offset(0.42, 0.20), Offset(0.62, 0.52), Offset(0.90, 0.30), Offset(0.30, 0.72), Offset(0.80, 0.80)];
    const radii = [0.20, 0.17, 0.13, 0.14, 0.12, 0.10];
    return [
      for (var i = 0; i < centers.length; i++)
        [
          for (var k = 0; k < 36; k++)
            () {
              final a = k / 36 * math.pi * 2;
              final r = radii[i] * (0.78 + rnd.nextDouble() * 0.36);
              return centers[i] + Offset(math.cos(a) * r * 1.3, math.sin(a) * r);
            }(),
        ],
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final water = dark ? const Color(0xFF0C1620) : const Color(0xFFE3ECF3);
    final land = dark ? const Color(0xFF17212B) : const Color(0xFFF6F4EE);
    final coast = dark ? const Color(0xFF223040) : const Color(0xFFD9DED8);
    canvas.drawRect(Offset.zero & size, Paint()..color = water);

    // Graticule.
    final grid = Paint()
      ..color = (dark ? const Color(0xFFFFFFFF) : const Color(0xFF1F3B57)).withValues(alpha: dark ? 0.05 : 0.07)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 56) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = 0.0; y < size.height; y += 56) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    // Land.
    final scale = Size(size.width, size.height);
    for (final blob in _land) {
      final pts = blob.map((p) => Offset(p.dx * scale.width, p.dy * scale.height)).toList();
      final path = Path()..moveTo((pts[0].dx + pts[1].dx) / 2, (pts[0].dy + pts[1].dy) / 2);
      for (var i = 1; i < pts.length; i++) {
        final next = pts[(i + 1) % pts.length];
        path.quadraticBezierTo(pts[i].dx, pts[i].dy, (pts[i].dx + next.dx) / 2, (pts[i].dy + next.dy) / 2);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = land);
      canvas.drawPath(path, Paint()
        ..color = coast
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2);
    }

    // The route, framed in the area above the sheet.
    final visibleH = math.max(160.0, size.height - bottomInset);
    final a = Offset(size.width * 0.16, visibleH * 0.62);
    final b = Offset(size.width * 0.84, visibleH * 0.42);
    final control = Offset((a.dx + b.dx) / 2, math.min(a.dy, b.dy) - visibleH * 0.32);
    final route = Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(control.dx, control.dy, b.dx, b.dy);
    final metric = route.computeMetrics().first;
    final flown = metric.extractPath(0, metric.length * progress);

    // Remaining: dashes that flow toward the destination.
    final dash = Paint()
      ..color = accent.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const on = 6.0, off = 7.0;
    for (var d = metric.length * progress + flow * (on + off); d < metric.length; d += on + off) {
      canvas.drawPath(metric.extractPath(d, math.min(d + on, metric.length)), dash);
    }
    canvas.drawPath(
      flown,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    _city(canvas, a, 'LIS', below: true);
    _city(canvas, b, 'KIX', below: true);

    // The plane: a rounded chevron pointing along the path.
    final t = metric.getTangentForOffset(metric.length * progress)!;
    canvas.save();
    canvas.translate(t.position.dx, t.position.dy);
    canvas.rotate(-t.angle);
    canvas.drawCircle(Offset.zero, 15, Paint()..color = accent.withValues(alpha: 0.18));
    canvas.drawCircle(Offset.zero, 11, Paint()..color = accent);
    final plane = Path()
      ..moveTo(6, 0)
      ..lineTo(-4.5, -5)
      ..lineTo(-2, 0)
      ..lineTo(-4.5, 5)
      ..close();
    canvas.drawPath(plane, Paint()..color = const Color(0xFFFFFFFF));
    canvas.restore();
  }

  void _city(Canvas canvas, Offset at, String code, {bool below = false}) {
    canvas.drawCircle(at, 7, Paint()..color = accent.withValues(alpha: 0.2));
    canvas.drawCircle(at, 4, Paint()..color = accent);
    canvas.drawCircle(at, 4, Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
    final builder = ui.ParagraphBuilder(ui.ParagraphStyle(fontSize: 12, fontWeight: FontWeight.w700))
      ..pushStyle(ui.TextStyle(color: ink.withValues(alpha: 0.8), letterSpacing: 0.6))
      ..addText(code);
    final p = builder.build()..layout(const ui.ParagraphConstraints(width: 60));
    canvas.drawParagraph(p, at + Offset(-p.longestLine / 2, below ? 10 : -26));
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.flow != flow || old.progress != progress || old.dark != dark || old.accent != accent || old.bottomInset != bottomInset;
}
