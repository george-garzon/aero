// AeroBarChart: grouped, stacked and horizontal bar charts with negative
// values, a tooltip, a legend and tap to select.
//
// Installed by `aero add bar-chart`. Yours to edit.

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'chart_core.dart';

/// A bar chart: one band per row, one bar per series in each band (side by
/// side, or stacked).
///
/// Touch, drag sideways or hover to highlight a band and show the tooltip;
/// tap a band to select it. Once focused, the arrow keys move between bands,
/// Enter or Space selects and Escape hides the tooltip. Bars grow from the
/// baseline one band after another, then morph when [data] changes; under
/// reduced motion they appear and change at once.
///
/// [xAxis] is always the category axis and [yAxis] the value axis, whichever
/// way the bars point.
///
/// ```dart
/// AeroBarChart<Sales>(
///   data: sales,
///   x: (s) => s.month,
///   series: [
///     AeroChartSeries(label: 'Online', value: (s) => s.online),
///     AeroChartSeries(label: 'In store', value: (s) => s.store),
///   ],
/// )
/// ```
class AeroBarChart<T> extends StatefulWidget {
  const AeroBarChart({
    super.key,
    required this.data,
    required this.x,
    required this.series,
    this.direction = Axis.vertical,
    this.stack = AeroChartStack.none,
    this.radius = 6,
    this.barGap = 4,
    this.groupGap = 0.2,
    this.xAxis = const AeroChartXAxis(),
    this.yAxis = const AeroChartYAxis(visible: false),
    this.grid = true,
    this.referenceLines = const [],
    this.tooltip = const AeroChartTooltip(),
    this.legend,
    this.selected,
    this.onSelect,
    this.height,
    this.aspectRatio = 16 / 9,
    this.padding = const EdgeInsets.fromLTRB(12, 4, 12, 0),
    this.haptic = AeroHaptic.selection,
    this.semanticLabel,
    this.focusNode,
    this.className,
    this.style,
  })  : assert(series.length > 0, 'AeroBarChart needs at least one series.'),
        assert(groupGap >= 0 && groupGap < 1, 'groupGap is a share of each band: 0 to under 1.');

  /// The rows, one band each, in order along the category axis.
  final List<T> data;

  /// The label of a row: its category or date.
  final String Function(T row) x;

  /// Side by side in each band, or bottom to top when stacked.
  final List<AeroChartSeries<T>> series;

  /// Which way the bars grow: [Axis.vertical] for columns rising from the
  /// bottom, [Axis.horizontal] for bars running from the left.
  final Axis direction;
  final AeroChartStack stack;

  /// Corner radius of each bar's outer end. In a stack only the outermost
  /// segment is rounded.
  final double radius;

  /// Space between the bars of one band, in logical pixels.
  final double barGap;

  /// The share of each band left empty around its bars, 0 to under 1.
  final double groupGap;

  /// The category axis.
  final AeroChartXAxis xAxis;

  /// The value axis. Hidden by default; its ticks still place the grid.
  final AeroChartYAxis yAxis;

  /// Lines across the plot at the value axis' ticks.
  final bool grid;

  /// Lines across the plot at fixed values, such as a goal.
  final List<AeroChartReferenceLine> referenceLines;

  /// `null` turns the tooltip off.
  final AeroChartTooltip? tooltip;

  /// `null` hides the legend.
  final AeroChartLegend? legend;

  /// The selected band: it stays at full strength while the others fade.
  final int? selected;

  /// Called with the tapped band, or `null` when the selected band is tapped
  /// again. `null` turns selection off.
  final ValueChanged<int?>? onSelect;

  /// Fixed height of the chart, legend excluded. Otherwise the width divided
  /// by [aspectRatio].
  final double? height;
  final double aspectRatio;

  /// Space around the plot, outside the axes.
  final EdgeInsets padding;

  /// Played when a finger moves to another band.
  final AeroHaptic haptic;

  /// Names the chart for screen readers. Defaults to "Bar chart".
  final String? semanticLabel;
  final FocusNode? focusNode;

  /// Utility classes for the chart's container: padding, background,
  /// radius… Component defaults < [className] < [style].
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroBarChart<T>> createState() => _AeroBarChartState<T>();
}

/// One bar on screen: its start and end along the value axis, normalised to
/// the domain (0 is the low end).
typedef _Span = (double, double);

class _AeroBarChartState<T> extends State<AeroBarChart<T>> with TickerProviderStateMixin {
  late final AnimationController _t = AnimationController.unbounded(vsync: this, value: 0);
  late final AnimationController _sel = AnimationController.unbounded(vsync: this, value: 1);
  late _BarModel _model = _BarModel.from(widget);

  /// Where each bar starts from while morphing. `null` while growing in.
  List<List<_Span>>? _from;
  bool _started = false;

  /// Each band's strength when the selection last changed, so a change
  /// mid-fade carries on from what is on screen. `null` before any change.
  List<double>? _strengthFrom;

  int? _active;
  Offset? _anchor;
  Rect _plot = Rect.zero;

  int get _n => _model.labels.length;
  bool get _vertical => widget.direction == Axis.vertical;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _run(_t);
  }

  @override
  void didUpdateWidget(AeroBarChart<T> old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) {
      _strengthFrom = [for (var i = 0; i < _n; i++) _strength(i, old.selected)];
      _sel.value = 0;
      _run(_sel, snappy: true);
    }
    final next = _BarModel.from(widget);
    if (next.sameValues(_model)) {
      _model = next;
      return;
    }
    final shown = _shown();
    _from = [
      for (var s = 0; s < next.spans.length; s++)
        [
          for (var i = 0; i < next.spans[s].length; i++)
            if (s < shown.length && shown[s].isNotEmpty)
              shown[s][(i * shown[s].length / next.spans[s].length).floor().clamp(0, shown[s].length - 1)]
            else
              (next.zero, next.zero),
        ],
    ];
    _model = next;
    if (_active != null) _active = _n == 0 ? null : math.min(_active!, _n - 1);
    _t.value = 0;
    _run(_t);
  }

  @override
  void dispose() {
    _t.dispose();
    _sel.dispose();
    super.dispose();
  }

  void _run(AnimationController c, {bool snappy = false}) {
    if (aeroReduceMotion(context)) {
      c.value = 1;
      return;
    }
    final motion = AeroTheme.of(context).motion;
    c.springTo(1, snappy ? motion.snappy : motion.smooth, velocity: c.velocity);
  }

  /// The normalised spans on screen now.
  List<List<_Span>> _shown() {
    final to = _model.spans;
    final t = _t.value;
    final from = _from;
    final z = _model.zero;
    return [
      for (var s = 0; s < to.length; s++)
        [
          for (var i = 0; i < to[s].length; i++)
            if (from == null)
              _lerp((z, z), to[s][i], aeroChartStagger(t, i, to[s].length))
            else
              _lerp(from[s][i], to[s][i], t),
        ],
    ];
  }

  static _Span _lerp(_Span a, _Span b, double t) => (lerpDouble(a.$1, b.$1, t)!, lerpDouble(a.$2, b.$2, t)!);

  int? _indexAt(Offset local) {
    if (_n == 0) return null;
    final f = _vertical ? (local.dx - _plot.left) / _plot.width : (local.dy - _plot.top) / _plot.height;
    if (!f.isFinite) return 0;
    return (f * _n).floor().clamp(0, _n - 1);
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
    final references = aeroChartReferenceSummary(widget.referenceLines, _value);
    return _n == 1
        ? '1 bar, ${_model.labels.first}. $names$references'
        : '$_n bars, ${_model.labels.first} to ${_model.labels.last}. $names$references';
  }

  String _tickText(double v) => (widget.yAxis.format ?? aeroChartFormatNumber)(v);

  /// How strongly band [i] is drawn for a selection.
  static double _emphasis(int i, int? selected) => selected == null || selected == i ? 1 : 0.35;

  /// The strength band [i] is drawn at now, fading towards [target]'s
  /// emphasis.
  double _strength(int i, int? target) {
    final from = _strengthFrom;
    final start = from != null && i < from.length ? from[i] : _emphasis(i, target);
    return lerpDouble(start, _emphasis(i, target), _sel.value.clamp(0.0, 1.0))!;
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final scaler = MediaQuery.textScalerOf(context);
    final labelStyle = theme.typography.textStyle(size: AeroTextSize.xs, color: c.muted);
    final colors = aeroChartSeriesColors(widget.series, c);
    final vertical = _vertical;

    final chart = LayoutBuilder(builder: (context, constraints) {
      final w = constraints.hasBoundedWidth ? constraints.maxWidth : 320.0;
      final h = widget.height ?? w / widget.aspectRatio;
      final lineH = aeroChartMeasureText('0', labelStyle, scaler).height;
      final tickLabels = [for (final t in _model.ticks) _tickText(t)];
      final catLabels = [for (final l in _model.labels) widget.xAxis.format?.call(l) ?? l];
      double widest(List<String> labels) =>
          labels.fold<double>(0, (m, l) => math.max(m, aeroChartMeasureText(l, labelStyle, scaler).width));

      // With a trailing axis, the value labels of columns move to the right.
      final trailing = vertical && widget.yAxis.side == AeroChartAxisSide.trailing;

      // The left gutter holds the value labels for columns and the category
      // labels for horizontal bars; the bottom gutter holds the other axis.
      final double leftW;
      final double rightW;
      final double bottomH;
      if (vertical) {
        final axisW = widget.yAxis.visible ? widest(tickLabels) + widget.yAxis.tickMargin : 0.0;
        leftW = trailing ? 0 : axisW;
        rightW = trailing ? axisW : 0;
        bottomH = widget.xAxis.visible ? widget.xAxis.tickMargin + lineH : 0;
      } else {
        leftW = widget.xAxis.visible ? math.min(widest(catLabels), w * 0.4) + widget.xAxis.tickMargin : 0;
        rightW = 0;
        bottomH = widget.yAxis.visible ? widget.yAxis.tickMargin + lineH : 0;
      }
      final top = math.max(widget.padding.top, vertical && widget.yAxis.visible ? lineH / 2 : 0.0);
      // Horizontal bars leave room on the right for the last value label.
      final rightPad = !vertical && widget.yAxis.visible
          ? math.max(widget.padding.right, aeroChartMeasureText(tickLabels.last, labelStyle, scaler).width / 2)
          : widget.padding.right;
      final plot = Rect.fromLTRB(
        widget.padding.left + leftW,
        top,
        math.max(widget.padding.left + leftW + 1, w - rightPad - rightW),
        math.max(top + 1, h - widget.padding.bottom - bottomH),
      );
      _plot = plot;

      final valueLen = vertical ? plot.height : plot.width;
      double valuePx(double norm) => vertical ? plot.bottom - norm * valueLen : plot.left + norm * valueLen;
      double tickPx(double v) => valuePx((v - _model.min) / (_model.max - _model.min));
      final bandLen = (vertical ? plot.width : plot.height) / math.max(1, _n);
      double bandStart(int i) => (vertical ? plot.left : plot.top) + i * bandLen;
      Rect band(int i) => vertical
          ? Rect.fromLTWH(bandStart(i), plot.top, bandLen, plot.height)
          : Rect.fromLTWH(plot.left, bandStart(i), plot.width, bandLen);

      final references = AeroChartReferenceMark.resolve(
        widget.referenceLines,
        colors: c,
        min: _model.min,
        max: _model.max,
        position: tickPx,
      );
      Color barColor(int s, int i) =>
          widget.series[s].colorBy?.call(_model.raw[s][i])?.resolve(c) ?? colors[s];

      final m = widget.series.length;
      final stacked = widget.stack != AeroChartStack.none;
      final inner = bandLen * (1 - widget.groupGap);
      final gap = stacked || m == 1 ? 0.0 : math.min(widget.barGap, inner * 0.25 / (m - 1));
      final thickness = stacked ? inner : math.max(1.0, (inner - gap * (m - 1)) / m);

      return SizedBox(
        width: w,
        height: h,
        child: AnimatedBuilder(
          animation: Listenable.merge([_t, _sel]),
          builder: (context, _) {
            final spans = _shown();
            final bars = <_Bar>[];
            for (var s = 0; s < spans.length; s++) {
              for (var i = 0; i < spans[s].length; i++) {
                final (a, b) = spans[s][i];
                final lo = math.min(valuePx(a), valuePx(b));
                final hi = math.max(valuePx(a), valuePx(b));
                final across = bandStart(i) + (bandLen - inner) / 2 + (stacked ? 0 : s * (thickness + gap));
                final rect = vertical
                    ? Rect.fromLTRB(across, lo, across + thickness, hi)
                    : Rect.fromLTRB(lo, across, hi, across + thickness);
                final positive = _model.raw[s][i] >= 0;
                final r = _model.outer[s][i]
                    ? Radius.circular(
                        math.max(0, math.min(widget.radius, math.min(thickness / 2, (hi - lo)))),
                      )
                    : Radius.zero;
                final rrect = switch ((vertical, positive)) {
                  (true, true) => RRect.fromRectAndCorners(rect, topLeft: r, topRight: r),
                  (true, false) => RRect.fromRectAndCorners(rect, bottomLeft: r, bottomRight: r),
                  (false, true) => RRect.fromRectAndCorners(rect, topRight: r, bottomRight: r),
                  (false, false) => RRect.fromRectAndCorners(rect, topLeft: r, bottomLeft: r),
                };
                final strength = _strength(i, widget.selected);
                final color = barColor(s, i);
                bars.add(_Bar(rrect, color.withValues(alpha: color.a * strength)));
              }
            }

            final active = _active != null && _active! < _n ? _active : null;
            Offset? anchor;
            if (active != null) {
              final b = band(active);
              final inBand = [
                for (var s = 0; s < spans.length; s++)
                  if (active < spans[s].length) ...[valuePx(spans[s][active].$1), valuePx(spans[s][active].$2)],
              ];
              anchor = _anchor ??
                  (vertical
                      ? Offset(b.center.dx, inBand.fold<double>(plot.bottom, math.min))
                      : Offset(inBand.fold<double>(plot.left, math.max), b.center.dy));
            }

            final ticksPx = [for (final t in _model.ticks) tickPx(t)];
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _BarChartPainter(
                      vertical: vertical,
                      plot: plot,
                      bars: bars,
                      highlight: active == null ? null : band(active),
                      highlightColor: c.subtle,
                      grid: widget.grid ? ticksPx : const [],
                      gridColor: c.border.withValues(alpha: c.border.a * 0.5),
                      baseline: _model.min < 0 ? valuePx(_model.zero) : null,
                      baselineColor: c.border,
                      valueLabels: widget.yAxis.visible
                          ? [for (var i = 0; i < ticksPx.length; i++) (ticksPx[i], tickLabels[i])]
                          : const [],
                      valueTickMargin: widget.yAxis.tickMargin,
                      valueLabelsTrailing: trailing,
                      references: references,
                      referenceBackdrop: c.surface.withValues(alpha: c.surface.a * 0.85),
                      categoryLabels: widget.xAxis.visible
                          ? [
                              for (var i = 0; i < _n; i += widget.xAxis.tickInterval)
                                (bandStart(i) + bandLen / 2, catLabels[i]),
                            ]
                          : const [],
                      categoryTickMargin: widget.xAxis.tickMargin,
                      minTickGap: widget.xAxis.minTickGap,
                      labelStyle: labelStyle,
                      textScaler: scaler,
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
                            color: barColor(s, active),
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
      semanticLabel: widget.semanticLabel ?? 'Bar chart',
      summary: _summary,
      describe: _describe,
      selected: widget.selected,
      onSelect: widget.onSelect,
      gesture: vertical ? AeroChartScrubGesture.horizontalDrag : AeroChartScrubGesture.longPress,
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

class _BarModel {
  _BarModel._(this.labels, this.raw, this.spans, this.outer, this.ticks, this.stack);

  static _BarModel from<T>(AeroBarChart<T> w) {
    final n = w.data.length;
    final labels = [for (final row in w.data) w.x(row)];
    final raw = [
      for (final s in w.series) [for (final row in w.data) aeroChartFinite(s.value(row))],
    ];
    final m = raw.length;

    // Value-space spans: positives stack up from zero, negatives down.
    final spans = [for (var s = 0; s < m; s++) List<(double, double)>.filled(n, (0, 0))];
    final outer = [for (var s = 0; s < m; s++) List<bool>.filled(n, true)];
    for (var i = 0; i < n; i++) {
      if (w.stack == AeroChartStack.none) {
        for (var s = 0; s < m; s++) {
          spans[s][i] = (0, raw[s][i]);
        }
        continue;
      }
      var total = 0.0;
      for (var s = 0; s < m; s++) {
        total += raw[s][i].abs();
      }
      var pos = 0.0;
      var neg = 0.0;
      int? lastPos;
      int? lastNeg;
      for (var s = 0; s < m; s++) {
        var v = raw[s][i];
        if (w.stack == AeroChartStack.expand) v = total == 0 ? 0 : v / total;
        if (v >= 0) {
          spans[s][i] = (pos, pos + v);
          pos += v;
          if (v > 0) lastPos = s;
        } else {
          spans[s][i] = (neg, neg + v);
          neg += v;
          lastNeg = s;
        }
      }
      for (var s = 0; s < m; s++) {
        outer[s][i] = s == lastPos || s == lastNeg;
      }
    }

    var lo = 0.0;
    var hi = 0.0;
    for (final s in spans) {
      for (final (a, b) in s) {
        lo = math.min(lo, math.min(a, b));
        hi = math.max(hi, math.max(a, b));
      }
    }
    for (final v in aeroChartReferenceValues(w.referenceLines)) {
      lo = math.min(lo, v);
      hi = math.max(hi, v);
    }
    final List<double> ticks;
    if (w.stack == AeroChartStack.expand && lo >= 0) {
      final count = math.max(2, w.yAxis.tickCount);
      ticks = [for (var i = 0; i < count; i++) i / (count - 1)];
    } else {
      ticks = aeroChartNiceTicks(lo, hi, w.yAxis.tickCount);
    }
    final min = ticks.first;
    final span = ticks.last == ticks.first ? 1.0 : ticks.last - min;
    double norm(double v) => (v - min) / span;
    return _BarModel._(
      labels,
      raw,
      [
        for (final s in spans) [for (final (a, b) in s) (norm(a), norm(b))],
      ],
      outer,
      ticks,
      w.stack,
    );
  }

  final List<String> labels;

  /// The values as given, per series then per row.
  final List<List<double>> raw;

  /// Normalised start and end of every bar, per series then per row.
  final List<List<(double, double)>> spans;

  /// Whether a bar's outer end is rounded: the last segment of a stack in
  /// its direction, or every bar when not stacked.
  final List<List<bool>> outer;
  final List<double> ticks;
  final AeroChartStack stack;

  double get min => ticks.first;
  double get max => ticks.last == ticks.first ? ticks.first + 1 : ticks.last;

  /// Where zero sits, normalised.
  double get zero => (0 - min) / (max - min);

  bool sameValues(_BarModel o) {
    if (o.stack != stack || o.raw.length != raw.length || o.labels.length != labels.length) return false;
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

class _Bar {
  const _Bar(this.rrect, this.color);
  final RRect rrect;
  final Color color;
}

class _BarChartPainter extends CustomPainter {
  _BarChartPainter({
    required this.vertical,
    required this.plot,
    required this.bars,
    required this.highlight,
    required this.highlightColor,
    required this.grid,
    required this.gridColor,
    required this.baseline,
    required this.baselineColor,
    required this.valueLabels,
    required this.valueTickMargin,
    required this.valueLabelsTrailing,
    required this.references,
    required this.referenceBackdrop,
    required this.categoryLabels,
    required this.categoryTickMargin,
    required this.minTickGap,
    required this.labelStyle,
    required this.textScaler,
  });

  final bool vertical;
  final Rect plot;
  final List<_Bar> bars;
  final Rect? highlight;
  final Color highlightColor;

  /// Grid positions along the value axis, in pixels.
  final List<double> grid;
  final Color gridColor;

  /// The zero line, when the domain reaches below zero.
  final double? baseline;
  final Color baselineColor;
  final List<(double, String)> valueLabels;
  final double valueTickMargin;

  /// Columns only: the value labels sit to the right of the plot.
  final bool valueLabelsTrailing;
  final List<AeroChartReferenceMark> references;

  /// Behind the reference labels, which can sit over a bar.
  final Color referenceBackdrop;
  final List<(double, String)> categoryLabels;
  final double categoryTickMargin;
  final double minTickGap;
  final TextStyle labelStyle;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    if (vertical) {
      aeroChartPaintGrid(canvas, plot, grid, gridColor);
    } else {
      final p = Paint()
        ..color = gridColor
        ..strokeWidth = 1;
      for (final x in grid) {
        canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), p);
      }
    }

    if (highlight case final h?) {
      canvas.drawRRect(RRect.fromRectAndRadius(h, const Radius.circular(6)), Paint()..color = highlightColor);
    }

    for (final bar in bars) {
      canvas.drawRRect(bar.rrect, Paint()..color = bar.color);
    }

    if (baseline case final b?) {
      final p = Paint()
        ..color = baselineColor
        ..strokeWidth = 1;
      vertical
          ? canvas.drawLine(Offset(plot.left, b), Offset(plot.right, b), p)
          : canvas.drawLine(Offset(b, plot.top), Offset(b, plot.bottom), p);
    }

    aeroChartPaintReferenceLines(canvas, plot, references, vertical: vertical);
    aeroChartPaintReferenceLabels(
      canvas,
      plot,
      references,
      style: labelStyle,
      scaler: textScaler,
      vertical: vertical,
      backdrop: referenceBackdrop,
    );

    if (vertical) {
      aeroChartPaintYLabels(
        canvas,
        valueLabels,
        right: valueLabelsTrailing ? null : plot.left - valueTickMargin,
        left: valueLabelsTrailing ? plot.right + valueTickMargin : null,
        style: labelStyle,
        scaler: textScaler,
      );
      aeroChartPaintXLabels(canvas, size, categoryLabels,
          top: plot.bottom + categoryTickMargin, minGap: minTickGap, style: labelStyle, scaler: textScaler);
    } else {
      aeroChartPaintXLabels(canvas, size, valueLabels,
          top: plot.bottom + valueTickMargin, minGap: minTickGap, style: labelStyle, scaler: textScaler);
      // Category labels down the left, skipping any that would overlap the
      // one above.
      var nextTop = -double.infinity;
      for (final (y, text) in categoryLabels) {
        final p = aeroChartTextPainter(text, labelStyle, textScaler);
        final top = y - p.height / 2;
        final lineH = p.height;
        if (top >= nextTop) {
          final maxW = plot.left - categoryTickMargin;
          if (p.width > maxW) {
            p.dispose();
            final clipped = TextPainter(
              text: TextSpan(text: text, style: labelStyle),
              textDirection: TextDirection.ltr,
              textScaler: textScaler,
              maxLines: 1,
              ellipsis: '…',
            )..layout(maxWidth: math.max(0, maxW));
            clipped.paint(canvas, Offset(plot.left - categoryTickMargin - clipped.width, top));
            clipped.dispose();
          } else {
            p.paint(canvas, Offset(plot.left - categoryTickMargin - p.width, top));
            p.dispose();
          }
          nextTop = top + lineH + 2;
        } else {
          p.dispose();
        }
      }
    }
  }

  @override
  bool shouldRepaint(_BarChartPainter old) => true;
}
