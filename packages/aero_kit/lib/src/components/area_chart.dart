// AeroAreaChart: area charts with curves, stacking, gradient fills, a
// tooltip and a legend.
//
// Installed by `aero add area-chart`. Yours to edit.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'chart_core.dart';

export 'chart_core.dart'
    show
        AeroChartCurve,
        AeroChartStack,
        AeroChartFill,
        AeroChartIndicator,
        AeroChartLegendPosition,
        AeroChartSeries,
        AeroChartAxisSide,
        AeroChartLabelAlign,
        AeroChartReferenceLine,
        AeroChartXAxis,
        AeroChartYAxis,
        AeroChartTooltip,
        AeroChartLegend;

/// An area chart: one or more series over a row of categories or dates.
///
/// Touch or drag across it (or hover with a mouse) to show the tooltip;
/// once focused, the arrow keys move between points and Escape hides it.
/// Changing [data] morphs the areas from the old shape to the new one.
///
/// ```dart
/// AeroAreaChart<Visits>(
///   data: visits,
///   x: (v) => v.month,
///   xAxis: AeroChartXAxis(format: (m) => m.substring(0, 3)),
///   series: [AeroChartSeries(label: 'Desktop', value: (v) => v.desktop)],
/// )
/// ```
class AeroAreaChart<T> extends StatefulWidget {
  const AeroAreaChart({
    super.key,
    required this.data,
    required this.x,
    required this.series,
    this.curve = AeroChartCurve.natural,
    this.stack = AeroChartStack.none,
    this.fill = AeroChartFill.solid,
    this.fillOpacity = 0.4,
    this.strokeWidth = 1,
    this.xAxis = const AeroChartXAxis(),
    this.yAxis = const AeroChartYAxis(visible: false),
    this.grid = true,
    this.referenceLines = const [],
    this.tooltip = const AeroChartTooltip(),
    this.legend,
    this.height,
    this.aspectRatio = 16 / 9,
    this.padding = const EdgeInsets.fromLTRB(12, 4, 12, 0),
    this.haptic = AeroHaptic.selection,
    this.semanticLabel,
    this.focusNode,
    this.className,
    this.style,
  }) : assert(series.length > 0, 'AeroAreaChart needs at least one series.');

  /// The rows, in order along the horizontal axis.
  final List<T> data;

  /// The label of a row: its category or date. Shown on the axis and as the
  /// tooltip's title.
  final String Function(T row) x;

  /// Drawn in order: the first series is at the bottom of a stack.
  final List<AeroChartSeries<T>> series;
  final AeroChartCurve curve;
  final AeroChartStack stack;
  final AeroChartFill fill;

  /// Opacity of the fill. With a gradient it scales both ends.
  final double fillOpacity;
  final double strokeWidth;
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

  /// Played when scrubbing with a finger moves to another point.
  final AeroHaptic haptic;

  /// Names the chart for screen readers. Defaults to "Area chart".
  final String? semanticLabel;
  final FocusNode? focusNode;

  /// Utility classes for the chart's container: padding, background,
  /// radius… Component defaults < [className] < [style].
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroAreaChart<T>> createState() => _AeroAreaChartState<T>();
}

class _AeroAreaChartState<T> extends State<AeroAreaChart<T>> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController.unbounded(vsync: this, value: 0);
  late _ChartModel _model = _ChartModel.from(widget);

  /// Where each point starts from while morphing, already matched to the new
  /// rows. `null` while revealing for the first time.
  List<List<Offset>>? _fromTops;
  List<List<Offset>>? _fromBases;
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
  void didUpdateWidget(AeroAreaChart<T> old) {
    super.didUpdateWidget(old);
    final next = _ChartModel.from(widget);
    if (next.sameValues(_model)) {
      _model = next;
      return;
    }
    // Start from what is on screen now, so a change mid-flight carries on
    // from where the shape is instead of jumping.
    final tops = _shown(_model, _fromTops, (m) => m.tops);
    final bases = _shown(_model, _fromBases, (m) => m.bases);
    _fromTops = _match(tops, _model.counts, next.tops);
    _fromBases = _match(bases, _model.counts, next.bases);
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

  /// The normalised points on screen for [model] at the current progress.
  List<List<Offset>> _shown(_ChartModel model, List<List<Offset>>? from, List<List<Offset>> Function(_ChartModel) pick) {
    final to = pick(model);
    if (from == null) return to;
    final t = _t.value;
    return [
      for (var s = 0; s < to.length; s++)
        [for (var i = 0; i < to[s].length; i++) Offset.lerp(from[s][i], to[s][i], t)!],
    ];
  }

  /// Gives every new point a starting point among the old ones, by position
  /// along the row. Points past a series' old end ([counts]) start there, so
  /// the line grows on from it. New series grow up from the baseline.
  static List<List<Offset>> _match(List<List<Offset>> prev, List<int> counts, List<List<Offset>> next) {
    return [
      for (var s = 0; s < next.length; s++)
        [
          for (var i = 0; i < next[s].length; i++)
            if (s < prev.length && counts[s] > 0)
              prev[s][(i * prev[s].length / next[s].length).floor().clamp(0, counts[s] - 1)]
            else
              Offset(next[s][i].dx, 0),
        ],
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
            final tops = [for (final s in _shown(_model, _fromTops, (m) => m.tops)) s.map(px).toList()];
            final bases = [for (final s in _shown(_model, _fromBases, (m) => m.bases)) s.map(px).toList()];
            final active = _active != null && _active! < _n ? _active : null;
            Offset? anchor;
            if (active != null) {
              anchor = _anchor ??
                  Offset(tops.first[active].dx, tops.fold<double>(plot.bottom, (m, s) => math.min(m, s[active].dy)));
            }
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _AreaChartPainter(
                      plot: plot,
                      tops: [for (var s = 0; s < tops.length; s++) tops[s].sublist(0, _model.counts[s])],
                      bases: [for (var s = 0; s < bases.length; s++) bases[s].sublist(0, _model.counts[s])],
                      colors: colors,
                      opacities: [for (final s in widget.series) s.fillOpacity ?? widget.fillOpacity],
                      filled: [for (final s in widget.series) s.filled],
                      dashed: [for (final s in widget.series) s.dashed],
                      fill: widget.fill,
                      curve: widget.curve,
                      strokeWidths: [for (final s in widget.series) s.strokeWidth ?? widget.strokeWidth],
                      reveal: _fromTops == null ? _t.value.clamp(0.0, 1.0) : 1,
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
      semanticLabel: widget.semanticLabel ?? 'Area chart',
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

  String _tickText(double v) {
    if (widget.yAxis.format case final f?) return f(v);
    return aeroChartFormatNumber(v);
  }
}

// ── Model ─────────────────────────────────────────────────────────────────

/// The chart's data in plot-independent form: points normalised to 0–1 on
/// both axes, with 0 at the bottom of the domain.
class _ChartModel {
  _ChartModel._(this.labels, this.raw, this.counts, this.tops, this.bases, this.ticks, this.stack);

  static _ChartModel from<T>(AeroAreaChart<T> w) {
    final n = w.data.length;
    final labels = [for (final row in w.data) w.x(row)];
    double read(AeroChartSeries<T> s, T row) {
      final v = s.value(row)?.toDouble() ?? 0;
      return v.isFinite ? v : 0;
    }

    final raw = [
      for (final s in w.series) [for (final row in w.data) read(s, row)],
    ];
    final counts = [
      for (final s in w.series)
        aeroChartDrawnCount([for (final row in w.data) s.value(row)], endAtNull: s.endAtNull || s.endDot),
    ];
    final tops = <List<double>>[];
    final bases = <List<double>>[];
    for (var s = 0; s < raw.length; s++) {
      final base = <double>[];
      final top = <double>[];
      for (var i = 0; i < n; i++) {
        var b = 0.0;
        var v = raw[s][i];
        if (w.stack != AeroChartStack.none && s > 0) b = tops[s - 1][i];
        if (w.stack == AeroChartStack.expand) {
          var total = 0.0;
          for (var k = 0; k < raw.length; k++) {
            total += raw[k][i];
          }
          v = total == 0 ? 0 : v / total;
        }
        base.add(b);
        top.add(b + v);
      }
      bases.add(base);
      tops.add(top);
    }

    final List<double> ticks;
    if (w.stack == AeroChartStack.expand) {
      final count = math.max(2, w.yAxis.tickCount);
      ticks = [for (var i = 0; i < count; i++) i / (count - 1)];
    } else {
      var lo = 0.0;
      var hi = 0.0;
      for (final s in [...tops, ...bases]) {
        for (final v in s) {
          lo = math.min(lo, v);
          hi = math.max(hi, v);
        }
      }
      for (final v in aeroChartReferenceValues(w.referenceLines)) {
        lo = math.min(lo, v);
        hi = math.max(hi, v);
      }
      ticks = aeroChartNiceTicks(lo, hi, w.yAxis.tickCount);
    }
    final min = ticks.first;
    final span = ticks.last - min;
    List<Offset> norm(List<double> values) => [
          for (var i = 0; i < values.length; i++)
            Offset(n == 1 ? 0.5 : i / (n - 1), span == 0 ? 0 : (values[i] - min) / span),
        ];
    return _ChartModel._(labels, raw, counts, tops.map(norm).toList(), bases.map(norm).toList(), ticks, w.stack);
  }

  final List<String> labels;

  /// The values as given, per series then per row.
  final List<List<double>> raw;

  /// How many points of each series are drawn; the rest are after its end.
  final List<int> counts;
  final List<List<Offset>> tops;
  final List<List<Offset>> bases;

  /// The vertical axis ticks. The first and last are the domain.
  final List<double> ticks;
  final AeroChartStack stack;

  double get min => ticks.first;
  double get max => ticks.last == ticks.first ? ticks.first + 1 : ticks.last;

  bool sameValues(_ChartModel o) {
    if (o.stack != stack || o.raw.length != raw.length || o.labels.length != labels.length) return false;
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

class _AreaChartPainter extends CustomPainter {
  _AreaChartPainter({
    required this.plot,
    required this.tops,
    required this.bases,
    required this.colors,
    required this.opacities,
    required this.filled,
    required this.dashed,
    required this.fill,
    required this.curve,
    required this.strokeWidths,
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
  final List<List<Offset>> tops;
  final List<List<Offset>> bases;
  final List<Color> colors;
  final List<double> opacities;
  final List<bool> filled;
  final List<bool> dashed;
  final AeroChartFill fill;
  final AeroChartCurve curve;
  final List<double> strokeWidths;

  /// How much of the plot, from the left, the areas are revealed: 0–1.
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

    final revealX = plot.left + plot.width * reveal;
    final widest = strokeWidths.fold<double>(0, math.max);
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(-size.width, -size.height, revealX + widest, size.height * 2));
    for (var s = 0; s < tops.length; s++) {
      final top = tops[s];
      if (top.length < 2) continue;
      final color = colors[s];
      if (filled[s]) {
        final area = Path();
        aeroChartAddCurve(area, top, curve, start: true);
        aeroChartAddCurve(area, bases[s].reversed.toList(), curve, start: false);
        area.close();
        final paint = Paint()..isAntiAlias = true;
        if (fill == AeroChartFill.gradient) {
          final b = area.getBounds();
          paint.shader = ui.Gradient.linear(
            b.topCenter,
            b.bottomCenter,
            [color.withValues(alpha: color.a * 0.8 * opacities[s]), color.withValues(alpha: color.a * 0.1 * opacities[s])],
            const [0.05, 0.95],
          );
        } else {
          paint.color = color.withValues(alpha: color.a * opacities[s]);
        }
        canvas.drawPath(area, paint);
      }
      final strokeWidth = strokeWidths[s];
      var line = Path();
      aeroChartAddCurve(line, top, curve, start: true);
      if (dashed[s]) line = aeroChartDashPath(line, dash: strokeWidth * 3, gap: strokeWidth * 2.5);
      canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = color
          ..strokeWidth = strokeWidth
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.restore();

    for (var s = 0; s < tops.length; s++) {
      if (!endDots[s] || tops[s].isEmpty || tops[s].last.dx > revealX + 0.5) continue;
      canvas.drawCircle(tops[s].last, math.max(4, strokeWidths[s] * 1.75), Paint()..color = colors[s]);
    }

    if (active case final i?) {
      for (var s = 0; s < tops.length; s++) {
        if (i < tops[s].length) canvas.drawCircle(tops[s][i], 4, Paint()..color = colors[s]);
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
  bool shouldRepaint(_AreaChartPainter old) => true;
}
