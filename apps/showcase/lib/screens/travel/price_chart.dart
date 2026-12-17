import 'dart:math' as math;

import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A fare history line chart. Drag (or use the arrow keys) to scrub a day;
/// the headline price counts to it.
class PriceChart extends StatefulWidget {
  const PriceChart({super.key, required this.prices});

  /// One fare per day, oldest first.
  final List<double> prices;

  @override
  State<PriceChart> createState() => _PriceChartState();
}

class _PriceChartState extends State<PriceChart> {
  int? _scrub;

  int get _shown => _scrub ?? widget.prices.length - 1;

  void _scrubTo(double x, double width) {
    final i = (x / width * (widget.prices.length - 1)).round().clamp(0, widget.prices.length - 1);
    if (i != _scrub) {
      aeroHaptic(context, AeroHaptic.selection);
      setState(() => _scrub = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final days = widget.prices.length;
    final daysAgo = days - 1 - _shown;
    return AeroBox(
      className: 'gap-3 items-stretch',
      children: [
        AeroBox(
          className: 'row justify-between items-end',
          children: [
            AeroBox(
              className: 'gap-0.5',
              children: [
                AeroText(daysAgo == 0 ? 'Today' : '$daysAgo days ago', className: 'text-sm text-muted'),
                AeroAnimatedNumber(
                  value: widget.prices[_shown],
                  format: (v) => '€${v.round()}',
                  duration: const Duration(milliseconds: 260),
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.8, color: theme.colors.foreground),
                ),
              ],
            ),
            const AeroText('Economy · return', className: 'text-sm text-muted pb-1'),
          ],
        ),
        FocusableActionDetector(
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.arrowLeft): _StepIntent(-1),
            SingleActivator(LogicalKeyboardKey.arrowRight): _StepIntent(1),
          },
          actions: {
            _StepIntent: CallbackAction<_StepIntent>(onInvoke: (i) {
              setState(() => _scrub = (_shown + i.delta).clamp(0, days - 1));
              return null;
            }),
          },
          child: Semantics(
            label: 'Fare history, last $days days',
            value: '€${widget.prices[_shown].round()}, ${daysAgo == 0 ? 'today' : '$daysAgo days ago'}',
            increasedValue: _shown < days - 1 ? '€${widget.prices[_shown + 1].round()}' : null,
            decreasedValue: _shown > 0 ? '€${widget.prices[_shown - 1].round()}' : null,
            onIncrease: _shown < days - 1 ? () => setState(() => _scrub = _shown + 1) : null,
            onDecrease: _shown > 0 ? () => setState(() => _scrub = _shown - 1) : null,
            child: LayoutBuilder(builder: (context, c) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (d) => _scrubTo(d.localPosition.dx, c.maxWidth),
                onHorizontalDragUpdate: (d) => _scrubTo(d.localPosition.dx, c.maxWidth),
                onHorizontalDragEnd: (_) => setState(() => _scrub = null),
                onTapDown: (d) => _scrubTo(d.localPosition.dx, c.maxWidth),
                onTapUp: (_) => setState(() => _scrub = null),
                child: SizedBox(
                  height: 132,
                  width: c.maxWidth,
                  child: CustomPaint(
                    painter: _ChartPainter(
                      prices: widget.prices,
                      selected: _scrub,
                      line: theme.colors.accent,
                      grid: theme.colors.border,
                      surface: theme.isDark ? theme.colors.elevated : theme.colors.surface,
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _StepIntent extends Intent {
  const _StepIntent(this.delta);
  final int delta;
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({required this.prices, required this.selected, required this.line, required this.grid, required this.surface});

  final List<double> prices;
  final int? selected;
  final Color line;
  final Color grid;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final lo = prices.reduce(math.min) * 0.94;
    final hi = prices.reduce(math.max) * 1.04;
    Offset at(int i) => Offset(
          i / (prices.length - 1) * size.width,
          size.height - (prices[i] - lo) / (hi - lo) * size.height,
        );

    final g = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var k = 0; k <= 3; k++) {
      final y = size.height * k / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), g);
    }

    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < prices.length; i++) {
      final p0 = at(i - 1), p1 = at(i);
      final mx = (p0.dx + p1.dx) / 2;
      path.cubicTo(mx, p0.dy, mx, p1.dy, p1.dx, p1.dy);
    }
    final area = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = line.withValues(alpha: 0.10));
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );

    final s = selected ?? prices.length - 1;
    final p = at(s);
    if (selected != null) canvas.drawLine(Offset(p.dx, 0), Offset(p.dx, size.height), Paint()..color = line.withValues(alpha: 0.35));
    canvas.drawCircle(p, 7, Paint()..color = surface);
    canvas.drawCircle(p, 5, Paint()..color = line);
  }

  @override
  bool shouldRepaint(_ChartPainter old) => old.selected != selected || old.line != line || old.prices != prices || old.surface != surface;
}
