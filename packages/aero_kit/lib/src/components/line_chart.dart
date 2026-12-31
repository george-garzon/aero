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
    this.referenceLines = const [],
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

  /// Lines across the plot at fixed values, such as a goal.
  final List<AeroChartReferenceLine> referenceLines;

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
            // Points past a series' old end start there, so the line grows on.
            if (s < shown.length && _model.counts[s] > 0)
              shown[s][(i * shown[s].length / next.points[s].length).floor().clamp(0, _model.counts[s] - 1)]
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
      for (var s = 0; s < widget.series.length; s++) '${widget.series[s].label} ${i < _model.counts[s] ? _value(_model.raw[s][i]) : 'no data'}',
    ].join(', ');
    return '${_model.labels[i]}. $values';
  }

  String get _summary {
    if (_n == 0) return 'No data';
    final names = widget.series.map((s) => s.label).join(', ');
    final references = aeroChartReferenceSummary(widget.referenceLines, _value);
    return _n == 1
        ? '1 point, ${_model.labels.first}. $names$references'
        : '$_n points, ${_model.labels.first} to ${_model.labels.last}. $names$references';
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
      final trailing = widget.yAxis.side == AeroChartAxisSide.trailing;
      final left = widget.padding.left + (trailing ? 0 : yAxisW);
      final plot = Rect.fromLTRB(
        left,
        top,
        math.max(left + 1, w - widget.padding.right - (trailing ? yAxisW : 0)),
        math.max(top + 1, h - widget.padding.bottom - xAxisH),
      );
      _plot = plot;

      Offset px(Offset n) => Offset(plot.left + n.dx * plot.width, plot.bottom - n.dy * plot.height);
      double tickY(double v) => plot.bottom - (v - _model.min) / (_model.max - _model.min) * plot.height;
      double rowX(int i) => plot.left + (_n == 1 ? 0.5 : i / (_n - 1)) * plot.width;
      final ticks = [for (var i = 0; i < _n; i += widget.xAxis.tickInterval) i];
      final references = AeroChartReferenceMark.resolve(
        widget.referenceLines,
        colors: c,
        min: _model.min,
        max: _model.max,
        position: tickY,
      );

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
                      lines: [for (var s = 0; s < lines.length; s++) lines[s].sublist(0, _model.counts[s])],
                      cursorX: active == null ? null : lines.first[active].dx,
                      colors: colors,
                      dashed: [for (final s in widget.series) s.dashed],
                      curve: widget.curve,
                      strokeWidths: [for (final s in widget.series) s.strokeWidth ?? widget.strokeWidth],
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
                      ySide: widget.yAxis.side,
                      xLabels: widget.xAxis.visible
                          ? [
                              for (final i in ticks)
                                (rowX(i), widget.xAxis.format?.call(_model.labels[i]) ?? _model.labels[i]),
                            ]
                          : const [],
                      xTickMargin: widget.xAxis.tickMargin,
                      xMinTickGap: widget.xAxis.minTickGap,
                      xLabelAlign: widget.xAxis.labelAlign,
                      gridXs: widget.xAxis.grid ? [for (final i in ticks) rowX(i)] : const [],
                      references: references,
                      endDots: [for (final s in widget.series) s.endDot],
                      labelStyle: labelStyle,
                      textScaler: scaler,
                      active: active,
                    ),
                  ),
                ),
                if (active != null && widget.tooltip != null && _model.counts.any((n) => active < n))
                  AeroChartTooltipOverlay(
                    anchor: anchor!,
                    child: AeroChartTooltipCard(
                      config: widget.tooltip!,
                      label: widget.tooltip!.labelFormat?.call(_model.labels[active]) ?? _model.labels[active],
                      rows: [
                        for (var s = 0; s < widget.series.length; s++)
                          if (active < _model.counts[s])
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
  _LineModel._(this.labels, this.raw, this.counts, this.points, this.ticks);

  static _LineModel from<T>(AeroLineChart<T> w) {
    final n = w.data.length;
    final labels = [for (final row in w.data) w.x(row)];
    final raw = [
      for (final s in w.series) [for (final row in w.data) aeroChartFinite(s.value(row))],
    ];
    final counts = [
      for (final s in w.series)
        aeroChartDrawnCount([for (final row in w.data) s.value(row)], endAtNull: s.endAtNull || s.endDot),
    ];
    var lo = 0.0;
    var hi = 0.0;
    for (final s in raw) {
      for (final v in s) {
        lo = math.min(lo, v);
        hi = math.max(hi, v);
      }
    }
    for (final v in aeroChartReferenceValues(w.referenceLines)) {
      lo = math.min(lo, v);
      hi = math.max(hi, v);
    }
    final ticks = aeroChartNiceTicks(lo, hi, w.yAxis.tickCount);
    final min = ticks.first;
    final span = ticks.last - min;
    return _LineModel._(
      labels,
      raw,
      counts,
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

  /// How many points of each series are drawn; the rest are after its end.
  final List<int> counts;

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
      if (o.counts[s] != counts[s]) return false;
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
    required this.cursorX,
    required this.colors,
    required this.dashed,
    required this.curve,
    required this.strokeWidths,
    required this.dots,
    required this.dotRadius,
    required this.dotFill,
    required this.cursorColor,
    required this.reveal,
    required this.gridYs,
    required this.gridColor,
    required this.yLabels,
    required this.yTickMargin,
    required this.ySide,
    required this.xLabels,
    required this.xTickMargin,
    required this.xMinTickGap,
    required this.xLabelAlign,
    required this.gridXs,
    required this.references,
    required this.endDots,
    required this.labelStyle,
    required this.textScaler,
    required this.active,
  });

  final Rect plot;
  final List<List<Offset>> lines;

  /// The vertical cursor through the active row, in pixels.
  final double? cursorX;
  final List<Color> colors;
  final List<bool> dashed;
  final AeroChartCurve curve;
  final List<double> strokeWidths;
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
  final AeroChartAxisSide ySide;
  final List<(double, String)> xLabels;
  final double xTickMargin;
  final double xMinTickGap;
  final AeroChartLabelAlign xLabelAlign;

  /// Vertical grid positions, in pixels.
  final List<double> gridXs;
  final List<AeroChartReferenceMark> references;
  final List<bool> endDots;
  final TextStyle labelStyle;
  final TextScaler textScaler;
  final int? active;

  @override
  void paint(Canvas canvas, Size size) {
    aeroChartPaintGrid(canvas, plot, gridYs, gridColor);
    aeroChartPaintVerticalGrid(canvas, plot, gridXs, gridColor);
    aeroChartPaintReferenceLines(canvas, plot, references);

    if (cursorX case final x?) {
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
    canvas.clipRect(Rect.fromLTRB(-size.width, -size.height, revealX + strokeWidths.fold<double>(0, math.max) + dotRadius, size.height * 2));
    for (var s = 0; s < lines.length; s++) {
      final pts = lines[s];
      if (pts.length < 2) continue;
      final strokeWidth = strokeWidths[s];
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
        final end = endDots[s] && i == lines[s].length - 1;
        if (!isActive && ((dots != AeroChartDots.all && !lone && !end) || p.dx > revealX + 0.5)) continue;
        final r = isActive ? dotRadius + 1 : dotRadius;
        canvas.drawCircle(p, r, Paint()..color = colors[s]);
        final solid = isActive || end;
        canvas.drawCircle(p, math.max(0, r - strokeWidths[s]), Paint()..color = solid ? colors[s] : dotFill);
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

    aeroChartPaintReferenceLabels(canvas, plot, references, style: labelStyle, scaler: textScaler);
    final trailing = ySide == AeroChartAxisSide.trailing;
    aeroChartPaintYLabels(
      canvas,
      yLabels,
      right: trailing ? null : plot.left - yTickMargin,
      left: trailing ? plot.right + yTickMargin : null,
      style: labelStyle,
      scaler: textScaler,
    );
    aeroChartPaintXLabels(
      canvas,
      size,
      xLabels,
      top: plot.bottom + xTickMargin,
      minGap: xMinTickGap,
      style: labelStyle,
      scaler: textScaler,
      align: xLabelAlign,
    );
  }

  @override
  bool shouldRepaint(_LineChartPainter old) => true;
}
