// AeroPieChart: pie and donut charts with a sweep-in, slices that pop out
// when selected, an animated centre total, a tooltip and a legend.
//
// Installed by `aero add pie-chart`. Yours to edit.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'chart_core.dart';

/// A pie chart, or a donut when [innerRadius] is above zero: one slice per
/// row, sized by its share of the total.
///
/// The slices sweep in clockwise from twelve o'clock when first shown, then
/// morph when [data] changes. Touch, drag or hover over a slice to lift it a
/// little and show the tooltip; tap it to select it, and it pops out on a
/// spring while the others fade. Every pop retargets from where the slice
/// is, so quick taps never jump. Once focused, the arrow keys move around
/// the ring (wrapping at the ends), Enter or Space selects and Escape clears.
/// Under reduced motion nothing sweeps, springs or counts: every change
/// shows at once.
///
/// A donut can show a number in its hole: the total, or the value of the
/// slice being touched or selected, counting between them
/// ([AeroAnimatedNumber]).
///
/// Negative and missing values count as zero. Colors come from the theme's
/// chart palette in row order (`chart1`…`chart5`, then around again) unless
/// [color] picks one.
///
/// ```dart
/// AeroPieChart<Browser>(
///   data: browsers,
///   label: (b) => b.name,
///   value: (b) => b.visitors,
///   innerRadius: 0.6,
///   showTotal: true,
///   centerLabel: 'Visitors',
/// )
/// ```
class AeroPieChart<T> extends StatefulWidget {
  const AeroPieChart({
    super.key,
    required this.data,
    required this.label,
    required this.value,
    this.color,
    this.icon,
    this.innerRadius = 0,
    this.size = 200,
    this.gap = 2,
    this.popOut = 10,
    this.showTotal = false,
    this.centerLabel,
    this.center,
    this.valueFormat,
    this.tooltip = const AeroChartTooltip(),
    this.legend,
    this.selected,
    this.onSelect,
    this.gesture = AeroChartScrubGesture.pan,
    this.haptic = AeroHaptic.selection,
    this.semanticLabel,
    this.focusNode,
    this.className,
    this.style,
  })  : assert(innerRadius >= 0 && innerRadius < 1, 'innerRadius is a share of the radius: 0 to under 1.'),
        assert(size > 0),
        assert(gap >= 0 && popOut >= 0);

  /// The rows, one slice each, clockwise from twelve o'clock.
  final List<T> data;

  /// The name of a row's slice: the tooltip title, the legend and the
  /// semantics.
  final String Function(T row) label;

  /// The size of a row's slice. `null`, negative and non-finite values count
  /// as zero.
  final num? Function(T row) value;

  /// A row's color. Defaults to `chart(index)` of the theme palette.
  final AeroColor? Function(T row)? color;

  /// Shown instead of the color swatch in the tooltip and the legend.
  final IconData? Function(T row)? icon;

  /// The hole, as a share of the radius: 0 for a pie, about 0.6 for a donut.
  final double innerRadius;

  /// The diameter of the chart at rest, in logical pixels. Shrinks to fit a
  /// narrower width.
  final double size;

  /// Space between slices, in logical pixels.
  final double gap;

  /// How far the selected slice moves out from the centre. Room for it is
  /// kept around the chart.
  final double popOut;

  /// Donut only: shows the total in the hole, or the value of the slice
  /// being touched or selected.
  final bool showTotal;

  /// Donut only: the caption under the number while no slice is touched or
  /// selected, e.g. "Visitors". Shown alone when [showTotal] is false.
  final String? centerLabel;

  /// Donut only: your own widget for the hole. Replaces [showTotal] and
  /// [centerLabel].
  final Widget? center;

  /// Formats values in the centre, the tooltip and the semantics. Defaults
  /// to thousands separators: `1,284`.
  final String Function(num value)? valueFormat;

  /// `null` turns the tooltip off. Its title is the slice's name; its row
  /// shows the share and the value.
  final AeroChartTooltip? tooltip;

  /// `null` hides the legend.
  final AeroChartLegend? legend;

  /// The selected slice: popped out while the others fade.
  final int? selected;

  /// Called with the tapped slice, or `null` when the selected slice is
  /// tapped again. `null` turns selection off.
  final ValueChanged<int?>? onSelect;

  /// How a finger scrubs between slices. Taps, hover and keys always work.
  final AeroChartScrubGesture gesture;

  /// Played when a finger moves to another slice.
  final AeroHaptic haptic;

  /// Names the chart for screen readers. Defaults to "Pie chart" or "Donut
  /// chart".
  final String? semanticLabel;
  final FocusNode? focusNode;

  /// Utility classes for the chart's container: padding, background,
  /// radius… Component defaults < [className] < [style].
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroPieChart<T>> createState() => _AeroPieChartState<T>();
}

/// A slice's start and end as fractions of the full turn.
typedef _Arc = (double, double);

class _AeroPieChartState<T> extends State<AeroPieChart<T>> with TickerProviderStateMixin {
  /// The sweep-in and data morph: 0 → 1.
  late final AnimationController _t = AnimationController.unbounded(vsync: this, value: 0);

  /// 1 while a slice is selected: fades the others.
  late final AnimationController _dim =
      AnimationController.unbounded(vsync: this, value: widget.selected == null ? 0 : 1);

  /// One per slice: 0 at rest, 1 popped out.
  final List<AnimationController> _pops = [];

  late _PieModel _model = _PieModel.from(widget);

  /// Where each slice starts from while morphing. `null` while sweeping in.
  List<_Arc>? _from;
  bool _started = false;

  int? _active;
  Offset? _anchor;

  // The geometry of the last layout, for hit testing.
  Offset _center = Offset.zero;
  double _radius = 0;

  int get _n => _model.labels.length;

  int? get _selected => widget.selected != null && widget.selected! >= 0 && widget.selected! < _n ? widget.selected : null;

  @override
  void initState() {
    super.initState();
    _syncPops();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    for (var i = 0; i < _pops.length; i++) {
      _pops[i].value = _target(i);
    }
    _spring(_t, 1, smooth: true);
  }

  @override
  void didUpdateWidget(AeroPieChart<T> old) {
    super.didUpdateWidget(old);
    final next = _PieModel.from(widget);
    if (!next.sameValues(_model)) {
      final shown = _shown();
      _from = [
        for (var i = 0; i < next.arcs.length; i++) i < shown.length ? shown[i] : (1.0, 1.0),
      ];
      _model = next;
      _t.value = 0;
      _spring(_t, 1, smooth: true);
    } else {
      _model = next;
    }
    if (_active != null && _active! >= _n) _active = null;
    _syncPops();
    _retarget();
  }

  @override
  void dispose() {
    _t.dispose();
    _dim.dispose();
    for (final c in _pops) {
      c.dispose();
    }
    super.dispose();
  }

  /// Keeps one pop controller per slice.
  void _syncPops() {
    while (_pops.length > _n) {
      _pops.removeLast().dispose();
    }
    while (_pops.length < _n) {
      _pops.add(AnimationController.unbounded(vsync: this, value: 0));
    }
  }

  double _target(int i) => i == _selected ? 1 : (i == _active ? 0.35 : 0);

  void _spring(AnimationController c, double target, {bool smooth = false}) {
    if (aeroReduceMotion(context)) {
      c.value = target;
      return;
    }
    if (c.value == target && !c.isAnimating) return;
    final motion = AeroTheme.of(context).motion;
    c.springTo(target, smooth ? motion.smooth : motion.bouncy, velocity: c.velocity);
  }

  /// Springs every slice (and the fade) towards the current active and
  /// selected slices, from wherever each one is.
  void _retarget() {
    for (var i = 0; i < _pops.length; i++) {
      _spring(_pops[i], _target(i));
    }
    _spring(_dim, _selected == null ? 0 : 1);
  }

  /// The arcs on screen now.
  List<_Arc> _shown() {
    final to = _model.arcs;
    final from = _from;
    final t = _t.value;
    if (from == null) {
      // Sweeping in: the whole ring grows clockwise.
      final r = t.clamp(0.0, 1.0);
      return [for (final (a, b) in to) (a * r, b * r)];
    }
    return [
      for (var i = 0; i < to.length; i++)
        (ui.lerpDouble(from[i].$1, to[i].$1, t)!, ui.lerpDouble(from[i].$2, to[i].$2, t)!),
    ];
  }

  int? _indexAt(Offset local) {
    if (_n == 0 || _model.total <= 0) return null;
    final v = local - _center;
    final d = v.distance;
    final hole = _radius * widget.innerRadius;
    if (d > _radius + widget.popOut + 8 || (hole > 0 && d < hole - 8)) return null;
    var turn = (math.atan2(v.dy, v.dx) + math.pi / 2) / (2 * math.pi);
    if (turn < 0) turn += 1;
    for (var i = 0; i < _n; i++) {
      final (a, b) = _model.arcs[i];
      if (b > a && turn >= a && turn < b) return i;
    }
    return null;
  }

  void _activate(int? index, Offset? anchor) {
    if (index == _active && anchor == _anchor) return;
    setState(() {
      _active = index;
      _anchor = anchor;
    });
    _retarget();
  }

  String _value(num v) => (widget.valueFormat ?? aeroChartFormatNumber)(v);

  /// A share of the total as a percentage: `38%`, `4.5%`.
  String _share(int i) {
    final pct = _model.total <= 0 ? 0.0 : _model.values[i] / _model.total * 100;
    final rounded = pct >= 10 || pct == pct.roundToDouble() ? pct.round().toString() : pct.toStringAsFixed(1);
    return '$rounded%';
  }

  String _describe(int i) => '${_model.labels[i]}, ${_value(_model.values[i])}, ${_share(i)}';

  String get _summary {
    if (_n == 0) return 'No data';
    final slices = [for (var i = 0; i < _n; i++) '${_model.labels[i]} ${_share(i)}'].join(', ');
    return '${_n == 1 ? '1 slice' : '$_n slices'}, total ${_value(_model.total)}. $slices';
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final colors = [
      for (var i = 0; i < _n; i++) widget.color?.call(widget.data[i])?.resolve(c) ?? c.chart(i),
    ];
    final icons = [for (final row in widget.data) widget.icon?.call(row)];

    final chart = LayoutBuilder(builder: (context, constraints) {
      final pop = widget.popOut;
      final w = constraints.hasBoundedWidth ? constraints.maxWidth : widget.size + pop * 2;
      final diameter = math.max(0.0, math.min(widget.size, w - pop * 2));
      final h = diameter + pop * 2;
      final center = Offset(w / 2, h / 2);
      final radius = diameter / 2;
      _center = center;
      _radius = radius;
      final hole = radius * widget.innerRadius;

      return SizedBox(
        width: w,
        height: h,
        child: AnimatedBuilder(
          animation: Listenable.merge([_t, _dim, ..._pops]),
          builder: (context, _) {
            final arcs = _shown();
            final dim = _dim.value.clamp(0.0, 1.0);
            final pops = [for (var i = 0; i < _n; i++) i < _pops.length ? _pops[i].value : 0.0];
            final slices = <_Slice>[
              for (var i = 0; i < _n; i++)
                _Slice(
                  start: arcs[i].$1,
                  end: arcs[i].$2,
                  pop: pops[i],
                  color: colors[i].withValues(
                    alpha: colors[i].a * (1 - dim * 0.6 * (1 - pops[i].clamp(0.0, 1.0))),
                  ),
                ),
            ];
            // The first sweep also grows the ring a little, on the spring.
            final grow = _from == null ? 0.9 + 0.1 * _t.value : 1.0;

            final active = _active != null && _active! < _n ? _active : null;
            Offset? anchor;
            if (active != null) {
              final (a, b) = _model.arcs[active];
              final mid = (a + b) / 2 * 2 * math.pi - math.pi / 2;
              anchor = _anchor ?? center + Offset(math.cos(mid), math.sin(mid)) * (radius + pop * pops[active]);
            }

            final focus = active ?? _selected;
            Widget? middle;
            if (hole > 0) {
              middle = widget.center ?? _centerText(theme, focus);
            }

            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _PiePainter(
                      center: center,
                      radius: radius * grow,
                      hole: hole * grow,
                      gap: widget.gap,
                      popOut: pop,
                      slices: slices,
                      track: c.subtle,
                    ),
                  ),
                ),
                if (middle != null)
                  Positioned(
                    left: center.dx - hole * 0.78,
                    top: center.dy - hole * 0.78,
                    width: hole * 1.56,
                    height: hole * 1.56,
                    child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: middle)),
                  ),
                if (active != null && widget.tooltip != null)
                  AeroChartTooltipOverlay(
                    anchor: anchor!,
                    child: AeroChartTooltipCard(
                      config: widget.tooltip!,
                      label: widget.tooltip!.labelFormat?.call(_model.labels[active]) ?? _model.labels[active],
                      rows: [
                        AeroChartTooltipRow(
                          color: colors[active],
                          label: _share(active),
                          value: (widget.tooltip!.valueFormat ?? _value)(_model.values[active]),
                          icon: icons[active],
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
      semanticLabel: widget.semanticLabel ?? (widget.innerRadius > 0 ? 'Donut chart' : 'Pie chart'),
      summary: _summary,
      describe: _describe,
      selected: _selected,
      onSelect: widget.onSelect,
      gesture: widget.gesture,
      wrap: true,
      haptic: widget.haptic,
      focusNode: widget.focusNode,
      child: chart,
    );

    final legend = widget.legend;
    final withLegend = aeroChartWithLegend(box, legend, [
      for (var i = 0; i < _n; i++)
        AeroChartLegendItem(
          color: colors[i],
          label: _model.labels[i],
          icon: legend == null || legend.hideIcon ? null : icons[i],
        ),
    ]);
    return aeroChartBox(context, className: widget.className, style: widget.style, child: withLegend);
  }

  /// The number and caption in a donut's hole, or `null` when there is
  /// nothing to show.
  Widget? _centerText(AeroThemeData theme, int? focus) {
    final caption = focus != null ? _model.labels[focus] : widget.centerLabel;
    if (!widget.showTotal && caption == null) return null;
    final typo = theme.typography;
    final c = theme.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showTotal)
          AeroAnimatedNumber(
            value: focus != null ? _model.values[focus] : _model.total,
            format: _value,
            style: typo.textStyle(size: AeroTextSize.xl2, color: c.foreground).copyWith(
                  fontFamily: typo.displayFamily ?? typo.fontFamily,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
          ),
        if (caption != null)
          Text(
            caption,
            maxLines: 1,
            style: typo.textStyle(size: AeroTextSize.xs, color: c.muted),
          ),
      ],
    );
  }
}

// ── Model ─────────────────────────────────────────────────────────────────

class _PieModel {
  _PieModel._(this.labels, this.values, this.arcs, this.total);

  static _PieModel from<T>(AeroPieChart<T> w) {
    final labels = [for (final row in w.data) w.label(row)];
    final values = [for (final row in w.data) math.max(0.0, aeroChartFinite(w.value(row)))];
    final total = values.fold<double>(0, (s, v) => s + v);
    final arcs = <_Arc>[];
    var at = 0.0;
    for (final v in values) {
      final next = total <= 0 ? 0.0 : at + v / total;
      arcs.add((at, next));
      at = next;
    }
    return _PieModel._(labels, values, arcs, total);
  }

  final List<String> labels;

  /// The values as drawn: negatives and missing values are zero.
  final List<double> values;

  /// Each slice's start and end as fractions of the turn.
  final List<_Arc> arcs;
  final double total;

  bool sameValues(_PieModel o) {
    if (o.values.length != values.length) return false;
    for (var i = 0; i < values.length; i++) {
      if (o.values[i] != values[i]) return false;
    }
    return true;
  }
}

// ── Painting ──────────────────────────────────────────────────────────────

class _Slice {
  const _Slice({required this.start, required this.end, required this.pop, required this.color});

  /// Fractions of the turn, clockwise from twelve o'clock.
  final double start;
  final double end;

  /// 0 at rest, 1 popped out by the chart's `popOut`.
  final double pop;
  final Color color;
}

class _PiePainter extends CustomPainter {
  _PiePainter({
    required this.center,
    required this.radius,
    required this.hole,
    required this.gap,
    required this.popOut,
    required this.slices,
    required this.track,
  });

  final Offset center;
  final double radius;
  final double hole;
  final double gap;
  final double popOut;
  final List<_Slice> slices;

  /// The ring under the slices, seen while they sweep in or when every value
  /// is zero.
  final Color track;

  static const _top = -math.pi / 2;

  @override
  void paint(Canvas canvas, Size size) {
    if (radius <= 0) return;
    final visible = slices.where((s) => s.end - s.start > 1e-6).length;
    final g = visible > 1 ? gap : 0.0;

    // The track fills the part of the turn no slice covers yet.
    final covered = slices.fold<double>(0, (m, s) => math.max(m, s.end)).clamp(0.0, 1.0);
    if (covered < 1 - 1e-6) {
      final path = _slicePath(center, _top + covered * 2 * math.pi, (1 - covered) * 2 * math.pi, covered > 0 ? g : 0);
      canvas.drawPath(path, Paint()..color = track);
    }

    for (final s in slices) {
      final turn = s.end - s.start;
      if (turn <= 1e-6) continue;
      final a0 = _top + s.start * 2 * math.pi;
      final sweep = turn * 2 * math.pi;
      final mid = a0 + sweep / 2;
      final c = center + Offset(math.cos(mid), math.sin(mid)) * (popOut * s.pop);
      canvas.drawPath(_slicePath(c, a0, sweep, g), Paint()..color = s.color);
    }
  }

  /// A slice centred on [c] from angle [a0] through [sweep], with [g] pixels
  /// of gap shared between its two edges.
  Path _slicePath(Offset c, double a0, double sweep, double g) {
    if (sweep >= 2 * math.pi - 1e-6) {
      // The whole ring.
      final ring = Path()
        ..fillType = PathFillType.evenOdd
        ..addOval(Rect.fromCircle(center: c, radius: radius));
      if (hole > 0) ring.addOval(Rect.fromCircle(center: c, radius: hole));
      return ring;
    }
    final mid = a0 + sweep / 2;
    final outerPad = math.min(g / radius, sweep * 0.9);
    final path = Path()..arcTo(Rect.fromCircle(center: c, radius: radius), a0 + outerPad / 2, sweep - outerPad, true);
    if (hole > 0) {
      final innerPad = g / hole;
      if (innerPad < sweep) {
        path.arcTo(Rect.fromCircle(center: c, radius: hole), a0 + sweep - innerPad / 2, -(sweep - innerPad), false);
      } else {
        // Too thin for the gap at the hole: the edges meet outside it.
        final d = math.min(radius, (g / 2) / math.sin(math.min(sweep / 2, math.pi / 2)));
        path.lineTo(c.dx + math.cos(mid) * d, c.dy + math.sin(mid) * d);
      }
    } else {
      // Keep the gap's edges parallel: the tip moves out from the centre.
      final d = sweep >= math.pi || g == 0 ? 0.0 : math.min(radius * 0.5, (g / 2) / math.sin(sweep / 2));
      path.lineTo(c.dx + math.cos(mid) * d, c.dy + math.sin(mid) * d);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_PiePainter old) => true;
}
