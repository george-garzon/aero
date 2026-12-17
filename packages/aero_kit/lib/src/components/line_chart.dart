// AeroLineChart: one or more lines over a row of categories or dates, with
// dots, dashed series, a tooltip and a legend.
//
// Installed by `aero add line-chart`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'chart_core.dart';

/// Which points of an [AeroLineChart] get a dot.
enum AeroChartDots {
  /// No dots; the active point still gets a cursor line.
  none,

  /// A dot on every point.
  all,

  /// A dot only on the point the tooltip shows.
  active,
}

/// A line chart: one or more series over a row of categories or dates.
///
/// The lines draw in from left to right, then morph when [data] changes;
/// under reduced motion both happen at once. Touch, drag sideways or hover
/// to show the tooltip; once focused, the arrow keys move between points and
/// Escape hides it.
///
/// ```dart
/// AeroLineChart<Visits>(
///   data: visits,
///   x: (v) => v.month,
///   dots: AeroChartDots.all,
///   series: [
///     AeroChartSeries(label: 'Desktop', value: (v) => v.desktop),
///     AeroChartSeries(label: 'Goal', value: (v) => v.goal, dashed: true),
///   ],
/// )
/// ```
class AeroLineChart<T> extends StatefulWidget {
  const AeroLineChart({
    super.key,
    required this.data,
    required this.x,
    required this.series,
    this.curve = AeroChartCurve.natural,
    this.strokeWidth = 2,
    this.dots = AeroChartDots.active,
    this.dotRadius = 4,
    this.xAxis = const AeroChartXAxis(),
    this.yAxis = const AeroChartYAxis(visible: false),
    this.grid = true,
    this.tooltip = const AeroChartTooltip(),
    this.legend,
    this.height,
    this.aspectRatio = 16 / 9,
    this.padding = const EdgeInsets.fromLTRB(12, 8, 12, 0),
    this.haptic = AeroHaptic.selection,
    this.semanticLabel,
    this.focusNode,
    this.className,
    this.style,
  }) : assert(series.length > 0, 'AeroLineChart needs at least one series.');

  /// The rows, in order along the horizontal axis.
  final List<T> data;

  /// The label of a row: its category or date.
  final String Function(T row) x;

  /// Drawn in order: later series sit on top. Set
  /// [AeroChartSeries.dashed] to dash a line, e.g. a target or forecast.
  final List<AeroChartSeries<T>> series;
  final AeroChartCurve curve;
  final double strokeWidth;
  final AeroChartDots dots;
  final double dotRadius;
  final AeroChartXAxis xAxis;
  final AeroChartYAxis yAxis;

  /// Horizontal lines at the vertical axis' ticks.
  final bool grid;

  /// `null` turns the tooltip off.
  final AeroChartTooltip? tooltip;

  /// `null` hides the legend.
  final AeroChartLegend? legend;

  /// Fixed height of the chart, legend excluded. Otherwise the width divided
  /// by [aspectRatio].
  final double? height;
  final double aspectRatio;

  /// Space around the plot, outside the axes.
  final EdgeInsets padding;

  /// Played when a finger moves to another point.
  final AeroHaptic haptic;

  /// Names the chart for screen readers. Defaults to "Line chart".
  final String? semanticLabel;
  final FocusNode? focusNode;

  /// Utility classes for the chart's container: padding, background,
  /// radius… Component defaults < [className] < [style].
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroLineChart<T>> createState() => _AeroLineChartState<T>();
}

class _AeroLineChartState<T> extends State<AeroLineChart<T>> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController.unbounded(vsync: this, value: 0);
  late _LineModel _model = _LineModel.from(widget);

  /// Where each point starts from while morphing. `null` while revealing.
  List<List<Offset>>? _from;
  bool _started = false;

  int? _active;
  Offset? _anchor;
  Rect _plot = Rect.zero;

  int get _n => _model.labels.length;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _run();
  }

  @override
  void didUpdateWidget(AeroLineChart<T> old) {
    super.didUpdateWidget(old);
    final next = _LineModel.from(widget);
    if (next.sameValues(_model)) {
      _model = next;
      return;
    }
    final shown = _shown();
    _from = [
      for (var s = 0; s < next.points.length; s++)
        [
          for (var i = 0; i < next.points[s].length; i++)
            if (s < shown.length && shown[s].isNotEmpty)
              shown[s][(i * shown[s].length / next.points[s].length).floor().clamp(0, shown[s].length - 1)]
            else
              Offset(next.points[s][i].dx, next.zero),
        ],
    ];
    _model = next;
    if (_active != null) _active = _n == 0 ? null : math.min(_active!, _n - 1);
    _t.value = 0;
    _run();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  void _run() {
    if (aeroReduceMotion(context)) {
      _t.value = 1;
      return;
    }
    _t.springTo(1, AeroTheme.of(context).motion.smooth, velocity: _t.velocity);
  }

  List<List<Offset>> _shown() {
    final to = _model.points;
    final from = _from;
    if (from == null) return to;
    return [
      for (var s = 0; s < to.length; s++)
        [for (var i = 0; i < to[s].length; i++) Offset.lerp(from[s][i], to[s][i], _t.value)!],
    ];
  }

  int? _indexAt(Offset local) {
    if (_n == 0) return null;
    if (_n == 1 || _plot.width <= 0) return 0;
    return ((local.dx - _plot.left) / _plot.width * (_n - 1)).round().clamp(0, _n - 1);
  }

  void _activate(int? index, Offset? anchor) {
    if (index == _active && anchor == _anchor) return;
    setState(() {
      _active = index;
      _anchor = anchor;
    });
  }

  String _value(num v) => (widget.tooltip?.valueFormat ?? aeroChartFormatNumber)(v);

  String _describe(int i) {
    final values = [
      for (var s = 0; s < widget.series.length; s++) '${widget.series[s].label} ${_value(_model.raw[s][i])}',
    ].join(', ');
    return '${_model.labels[i]}. $values';
  }

  String get _summary {
    if (_n == 0) return 'No data';
    final names = widget.series.map((s) => s.label).join(', ');
    return _n == 1
        ? '1 point, ${_model.labels.first}. $names'
        : '$_n points, ${_model.labels.first} to ${_model.labels.last}. $names';
  }

  String _tickText(double v) => (widget.yAxis.format ?? aeroChartFormatNumber)(v);

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final scaler = MediaQuery.textScalerOf(context);
    final labelStyle = theme.typography.textStyle(size: AeroTextSize.xs, color: c.muted);
    final colors = aeroChartSeriesColors(widget.series, c);

    final chart = LayoutBuilder(builder: (context, constraints) {
      final w = constraints.hasBoundedWidth ? constraints.maxWidth : 320.0;
      final h = widget.height ?? w / widget.aspectRatio;
      final lineH = aeroChartMeasureText('0', labelStyle, scaler).height;
      final yLabels = [for (final t in _model.ticks) _tickText(t)];
      final yAxisW = widget.yAxis.visible
          ? yLabels.fold<double>(0, (m, l) => math.max(m, aeroChartMeasureText(l, labelStyle, scaler).width)) +
              widget.yAxis.tickMargin
          : 0.0;
      final xAxisH = widget.xAxis.visible ? widget.xAxis.tickMargin + lineH : 0.0;
      final top = math.max(widget.padding.top, widget.yAxis.visible ? lineH / 2 : 0.0);
      final plot = Rect.fromLTRB(
        widget.padding.left + yAxisW,
        top,
        math.max(widget.padding.left + yAxisW + 1, w - widget.padding.right),
        math.max(top + 1, h - widget.padding.bottom - xAxisH),
      );
      _plot = plot;

      Offset px(Offset n) => Offset(plot.left + n.dx * plot.width, plot.bottom - n.dy * plot.height);
      double tickY(double v) => plot.bottom - (v - _model.min) / (_model.max - _model.min) * plot.height;

      return SizedBox(
        width: w,
        height: h,
        child: AnimatedBuilder(
          animation: _t,
          builder: (context, _) {
            final lines = [for (final s in _shown()) s.map(px).toList()];
            final active = _active != null && _active! < _n ? _active : null;
            Offset? anchor;
            if (active != null) {
              anchor = _anchor ??
                  Offset(lines.first[active].dx, lines.fold<double>(plot.bottom, (m, s) => math.min(m, s[active].dy)));
            }
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _LineChartPainter(
                      plot: plot,
                      lines: lines,
                      colors: colors,
                      dashed: [for (final s in widget.series) s.dashed],
                      curve: widget.curve,
                      strokeWidth: widget.strokeWidth,
                      dots: widget.dots,
                      dotRadius: widget.dotRadius,
                      dotFill: c.background,
                      cursorColor: c.border,
                      reveal: _from == null ? _t.value.clamp(0.0, 1.0) : 1,
                      gridYs: widget.grid ? [for (final t in _model.ticks) tickY(t)] : const [],
                      gridColor: c.border.withValues(alpha: c.border.a * 0.5),
                      yLabels: widget.yAxis.visible
                          ? [for (var i = 0; i < _model.ticks.length; i++) (tickY(_model.ticks[i]), yLabels[i])]
                          : const [],
                      yTickMargin: widget.yAxis.tickMargin,
                      xLabels: widget.xAxis.visible
                          ? [
                              for (var i = 0; i < _n; i++)
                                (
                                  plot.left + (_n == 1 ? 0.5 : i / (_n - 1)) * plot.width,
                                  widget.xAxis.format?.call(_model.labels[i]) ?? _model.labels[i],
                                ),
                            ]
                          : const [],
                      xTickMargin: widget.xAxis.tickMargin,
                      xMinTickGap: widget.xAxis.minTickGap,
                      labelStyle: labelStyle,
                      textScaler: scaler,
                      active: active,
                    ),
                  ),
                ),
                if (active != null && widget.tooltip != null)
                  AeroChartTooltipOverlay(
                    anchor: anchor!,
                    child: AeroChartTooltipCard(
                      config: widget.tooltip!,
                      label: widget.tooltip!.labelFormat?.call(_model.labels[active]) ?? _model.labels[active],
                      rows: [
                        for (var s = 0; s < widget.series.length; s++)
                          AeroChartTooltipRow(
                            color: colors[s],
                            label: widget.series[s].label,
                            value: _value(_model.raw[s][active]),
                            icon: widget.series[s].icon,
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      );
    });

    final box = AeroChartScrubber(
      count: _n,
      active: _active,
      onActiveChanged: _activate,
      indexAt: _indexAt,
      semanticLabel: widget.semanticLabel ?? 'Line chart',
      summary: _summary,
      describe: _describe,
      haptic: widget.haptic,
      focusNode: widget.focusNode,
      child: chart,
    );

    final legend = widget.legend;
    final withLegend = aeroChartWithLegend(box, legend, [
      for (var s = 0; s < widget.series.length; s++)
        AeroChartLegendItem(
          color: colors[s],
          label: widget.series[s].label,
          icon: legend == null || legend.hideIcon ? null : widget.series[s].icon,
        ),
    ]);
    return aeroChartBox(context, className: widget.className, style: widget.style, child: withLegend);
  }
}

// ── Model ─────────────────────────────────────────────────────────────────

class _LineModel {
  _LineModel._(this.labels, this.raw, this.points, this.ticks);

  static _LineModel from<T>(AeroLineChart<T> w) {
    final n = w.data.length;
    final labels = [for (final row in w.data) w.x(row)];
    final raw = [
      for (final s in w.series) [for (final row in w.data) aeroChartFinite(s.value(row))],
    ];
    var lo = 0.0;
    var hi = 0.0;
    for (final s in raw) {
      for (final v in s) {
        lo = math.min(lo, v);
        hi = math.max(hi, v);
      }
    }
    final ticks = aeroChartNiceTicks(lo, hi, w.yAxis.tickCount);
    final min = ticks.first;
    final span = ticks.last - min;
    return _LineModel._(
      labels,
      raw,
      [
        for (final s in raw)
          [
            for (var i = 0; i < n; i++)
              Offset(n == 1 ? 0.5 : i / (n - 1), span == 0 ? 0 : (s[i] - min) / span),
          ],
      ],
      ticks,
    );
  }

  final List<String> labels;
  final List<List<double>> raw;

  /// Points normalised to 0–1 on both axes, per series then per row.
  final List<List<Offset>> points;
  final List<double> ticks;

  double get min => ticks.first;
  double get max => ticks.last == ticks.first ? ticks.first + 1 : ticks.last;

  /// Where zero sits, normalised.
  double get zero => (0 - min) / (max - min);

  bool sameValues(_LineModel o) {
    if (o.raw.length != raw.length || o.labels.length != labels.length) return false;
    if (o.ticks.length != ticks.length) return false;
    for (var i = 0; i < ticks.length; i++) {
      if (o.ticks[i] != ticks[i]) return false;
    }
    for (var s = 0; s < raw.length; s++) {
      for (var i = 0; i < raw[s].length; i++) {
        if (o.raw[s][i] != raw[s][i]) return false;
      }
    }
    return true;
  }
}

// ── Painting ──────────────────────────────────────────────────────────────

class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.plot,
    required this.lines,
    required this.colors,
    required this.dashed,
    required this.curve,
    required this.strokeWidth,
    required this.dots,
    required this.dotRadius,
    required this.dotFill,
    required this.cursorColor,
    required this.reveal,
    required this.gridYs,
    required this.gridColor,
    required this.yLabels,
    required this.yTickMargin,
    required this.xLabels,
    required this.xTickMargin,
    required this.xMinTickGap,
    required this.labelStyle,
    required this.textScaler,
    required this.active,
  });

  final Rect plot;
  final List<List<Offset>> lines;
  final List<Color> colors;
  final List<bool> dashed;
  final AeroChartCurve curve;
  final double strokeWidth;
  final AeroChartDots dots;
  final double dotRadius;
  final Color dotFill;
  final Color cursorColor;

  /// How much of the plot, from the left, is drawn: 0–1.
  final double reveal;
  final List<double> gridYs;
  final Color gridColor;
  final List<(double, String)> yLabels;
  final double yTickMargin;
  final List<(double, String)> xLabels;
  final double xTickMargin;
  final double xMinTickGap;
  final TextStyle labelStyle;
  final TextScaler textScaler;
  final int? active;

  @override
  void paint(Canvas canvas, Size size) {
    aeroChartPaintGrid(canvas, plot, gridYs, gridColor);

    if (active case final i? when lines.isNotEmpty && i < lines.first.length) {
      final x = lines.first[i].dx;
      canvas.drawLine(
        Offset(x, plot.top),
        Offset(x, plot.bottom),
        Paint()
          ..color = cursorColor
          ..strokeWidth = 1,
      );
    }

    final revealX = plot.left + plot.width * reveal;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(-size.width, -size.height, revealX + strokeWidth + dotRadius, size.height * 2));
    for (var s = 0; s < lines.length; s++) {
      final pts = lines[s];
      if (pts.length < 2) continue;
      var path = Path();
      aeroChartAddCurve(path, pts, curve, start: true);
      if (dashed[s]) path = aeroChartDashPath(path, dash: strokeWidth * 3, gap: strokeWidth * 2.5);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = colors[s]
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.restore();

    for (var s = 0; s < lines.length; s++) {
      for (var i = 0; i < lines[s].length; i++) {
        final p = lines[s][i];
        final isActive = i == active;
        // A lone point has no line, so it always gets a dot.
        final lone = lines[s].length == 1;
        if (!isActive && ((dots != AeroChartDots.all && !lone) || p.dx > revealX + 0.5)) continue;
        final r = isActive ? dotRadius + 1 : dotRadius;
        canvas.drawCircle(p, r, Paint()..color = colors[s]);
        canvas.drawCircle(p, math.max(0, r - strokeWidth), Paint()..color = isActive ? colors[s] : dotFill);
        if (isActive) {
          canvas.drawCircle(
            p,
            r + 1,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = dotFill,
          );
        }
      }
    }

    aeroChartPaintYLabels(canvas, yLabels, right: plot.left - yTickMargin, style: labelStyle, scaler: textScaler);
    aeroChartPaintXLabels(
      canvas,
      size,
      xLabels,
      top: plot.bottom + xTickMargin,
      minGap: xMinTickGap,
      style: labelStyle,
      scaler: textScaler,
    );
  }

  @override
  bool shouldRepaint(_LineChartPainter old) => true;
}
