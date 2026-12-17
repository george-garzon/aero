// Aero chart core: the configuration types, layout helpers, tooltip, legend
// and scrub interaction shared by the area, bar, line and pie charts.
//
// Installed by `aero add chart-core` (and by every chart). Yours to edit.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

// ── Configuration ─────────────────────────────────────────────────────────

/// How the line between two points is drawn.
enum AeroChartCurve {
  /// A natural cubic spline through every point.
  natural,

  /// Straight segments.
  linear,

  /// Horizontal steps that change halfway between points.
  step,
}

/// How several series share the value axis.
enum AeroChartStack {
  /// Every series starts at zero and overlaps (or sits beside) the others.
  none,

  /// Each series sits on top of the ones before it.
  stacked,

  /// Stacked, then scaled so every column fills the height: shares of a whole.
  expand,
}

/// How the area under a series is filled.
enum AeroChartFill {
  /// One flat tint at the series' fill opacity.
  solid,

  /// The series color fading from strong at the top to faint at the bottom.
  gradient,
}

/// The swatch beside each row of the tooltip.
enum AeroChartIndicator { dot, line, dashed }

enum AeroChartLegendPosition { top, bottom }

/// One series of a chart: what to read from each row and how to show it.
class AeroChartSeries<T> {
  const AeroChartSeries({
    required this.label,
    required this.value,
    this.color,
    this.icon,
    this.fillOpacity,
    this.dashed = false,
  });

  /// The name in the tooltip, the legend and the semantics.
  final String label;

  /// The value of this series in [row]. `null` counts as zero.
  final num? Function(T row) value;

  /// Defaults to the theme's chart palette in series order: `chart1`,
  /// `chart2`…
  final AeroColor? color;

  /// Shown instead of the color swatch in the tooltip and the legend.
  final IconData? icon;

  /// Overrides the area chart's `fillOpacity` for this series.
  final double? fillOpacity;

  /// Line chart only: draws this series' line dashed.
  final bool dashed;
}

/// The category axis: one label per row.
class AeroChartXAxis {
  const AeroChartXAxis({
    this.visible = true,
    this.format,
    this.tickMargin = 8,
    this.minTickGap = 5,
  });

  final bool visible;

  /// Turns a row's label into tick text, e.g. `(m) => m.substring(0, 3)`.
  final String Function(String label)? format;

  /// Space between the plot and the labels.
  final double tickMargin;

  /// The smallest gap between two labels. Labels that would come closer are
  /// skipped, keeping the last one.
  final double minTickGap;
}

/// The value axis. Its ticks place the grid even while it is hidden.
class AeroChartYAxis {
  const AeroChartYAxis({
    this.visible = true,
    this.tickCount = 5,
    this.format,
    this.tickMargin = 8,
  });

  final bool visible;

  /// How many ticks to aim for. The domain is rounded out to tidy steps.
  final int tickCount;
  final String Function(num value)? format;
  final double tickMargin;
}

/// The card that follows a touch, the pointer or the keyboard.
class AeroChartTooltip {
  const AeroChartTooltip({
    this.indicator = AeroChartIndicator.dot,
    this.hideLabel = false,
    this.hideIndicator = false,
    this.labelFormat,
    this.valueFormat,
  });

  final AeroChartIndicator indicator;

  /// Hides the row's label (the month, the date) above the values.
  final bool hideLabel;
  final bool hideIndicator;
  final String Function(String label)? labelFormat;

  /// Defaults to the value with thousands separators: `1,284`.
  final String Function(num value)? valueFormat;
}

/// A row of series names with their colors or icons.
class AeroChartLegend {
  const AeroChartLegend({this.position = AeroChartLegendPosition.bottom, this.hideIcon = false});

  final AeroChartLegendPosition position;

  /// Show swatches even for series that have an icon.
  final bool hideIcon;
}

// ── Numbers and text ──────────────────────────────────────────────────────

/// Evenly spaced, round tick values covering [lo]–[hi], about [count] of them.
/// The first and last tick are the domain.
List<double> aeroChartNiceTicks(double lo, double hi, int count) {
  count = math.max(2, count);
  if (hi <= lo) hi = lo + 1;
  final step = _niceStep((hi - lo) / (count - 1));
  final start = (lo / step).floor() * step;
  final ticks = <double>[];
  for (var k = 0; k < 100; k++) {
    final t = double.parse((start + k * step).toStringAsPrecision(12));
    ticks.add(t);
    if (t >= hi - 1e-9 && ticks.length >= count) break;
  }
  return ticks;
}

double _niceStep(double rough) {
  if (rough <= 0 || !rough.isFinite) return 1;
  final digits = (math.log(rough) / math.ln10).floor() + 1;
  final unit = math.pow(10, digits).toDouble();
  final scale = digits != 1 ? 0.05 : 0.1;
  final ratio = ((rough / unit) / scale - 1e-9).ceil() * scale;
  return double.parse((ratio * unit).toStringAsPrecision(12));
}

/// [v] with thousands separators and at most two decimals: `12,840`,
/// `3,200.5`, `-42`.
String aeroChartFormatNumber(num v) {
  final negative = v < 0;
  final a = v.abs();
  var text = a == a.roundToDouble() ? a.round().toString() : a.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  final dot = text.indexOf('.');
  final whole = dot < 0 ? text : text.substring(0, dot);
  final grouped = whole.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  text = dot < 0 ? grouped : grouped + text.substring(dot);
  return negative && text != '0' ? '-$text' : text;
}

/// Reads [v] as a finite double; `null`, NaN and infinities count as zero.
double aeroChartFinite(num? v) {
  final d = v?.toDouble() ?? 0;
  return d.isFinite ? d : 0;
}

/// The laid-out size of one line of [text].
Size aeroChartMeasureText(String text, TextStyle style, TextScaler scaler) {
  final p = aeroChartTextPainter(text, style, scaler);
  final size = p.size;
  p.dispose();
  return size;
}

/// A laid-out, single-line painter for [text]. Dispose it after painting.
TextPainter aeroChartTextPainter(String text, TextStyle style, TextScaler scaler) => TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();

/// The palette color of every series: its own [AeroChartSeries.color], else
/// `chart(n)`.
List<Color> aeroChartSeriesColors(List<AeroChartSeries<Object?>> series, AeroColors c) => [
      for (var s = 0; s < series.length; s++) series[s].color?.resolve(c) ?? c.chart(s),
    ];

// ── Axis painting ─────────────────────────────────────────────────────────

/// Paints horizontal grid lines across [plot] at each of [ys].
void aeroChartPaintGrid(Canvas canvas, Rect plot, List<double> ys, Color color) {
  final grid = Paint()
    ..color = color
    ..strokeWidth = 1;
  for (final y in ys) {
    canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
  }
}

/// Paints value labels right-aligned to [right], centered on their `y`.
void aeroChartPaintYLabels(
  Canvas canvas,
  List<(double, String)> labels, {
  required double right,
  required TextStyle style,
  required TextScaler scaler,
}) {
  for (final (y, text) in labels) {
    final p = aeroChartTextPainter(text, style, scaler);
    p.paint(canvas, Offset(right - p.width, y - p.height / 2));
    p.dispose();
  }
}

/// Paints labels centered on their `x`, with their tops at [top]. Keeps the
/// last label, then walks back keeping every label that leaves at least
/// [minGap] to the one after it.
void aeroChartPaintXLabels(
  Canvas canvas,
  Size size,
  List<(double, String)> labels, {
  required double top,
  required double minGap,
  required TextStyle style,
  required TextScaler scaler,
}) {
  var nextStart = double.infinity;
  for (var i = labels.length - 1; i >= 0; i--) {
    final (x, text) = labels[i];
    final p = aeroChartTextPainter(text, style, scaler);
    var left = x - p.width / 2;
    if (i == labels.length - 1) left = math.min(left, size.width - p.width);
    if (left >= 0 && left + p.width + minGap <= nextStart) {
      p.paint(canvas, Offset(left, top));
      nextStart = left;
    }
    p.dispose();
  }
}

// ── Curves ────────────────────────────────────────────────────────────────

/// Adds a curve through [p] to [path], moving to the first point when
/// [start] is true and drawing a line to it otherwise.
void aeroChartAddCurve(Path path, List<Offset> p, AeroChartCurve curve, {required bool start}) {
  if (p.isEmpty) return;
  start ? path.moveTo(p.first.dx, p.first.dy) : path.lineTo(p.first.dx, p.first.dy);
  if (p.length == 1) return;
  switch (curve) {
    case AeroChartCurve.linear:
      for (var i = 1; i < p.length; i++) {
        path.lineTo(p[i].dx, p[i].dy);
      }
    case AeroChartCurve.step:
      for (var i = 1; i < p.length; i++) {
        final mid = (p[i - 1].dx + p[i].dx) / 2;
        path
          ..lineTo(mid, p[i - 1].dy)
          ..lineTo(mid, p[i].dy)
          ..lineTo(p[i].dx, p[i].dy);
      }
    case AeroChartCurve.natural:
      if (p.length == 2) {
        path.lineTo(p[1].dx, p[1].dy);
        return;
      }
      final (ax, bx) = _naturalControls([for (final o in p) o.dx]);
      final (ay, by) = _naturalControls([for (final o in p) o.dy]);
      for (var i = 0; i < p.length - 1; i++) {
        path.cubicTo(ax[i], ay[i], bx[i], by[i], p[i + 1].dx, p[i + 1].dy);
      }
  }
}

/// Control points of a natural cubic spline through [x], one pair per
/// segment, solved with the Thomas algorithm.
(List<double>, List<double>) _naturalControls(List<double> x) {
  final n = x.length - 1;
  final a = List<double>.filled(n, 0);
  final b = List<double>.filled(n, 0);
  final r = List<double>.filled(n, 0);
  a[0] = 0;
  b[0] = 2;
  r[0] = x[0] + 2 * x[1];
  for (var i = 1; i < n - 1; i++) {
    a[i] = 1;
    b[i] = 4;
    r[i] = 4 * x[i] + 2 * x[i + 1];
  }
  a[n - 1] = 2;
  b[n - 1] = 7;
  r[n - 1] = 8 * x[n - 1] + x[n];
  for (var i = 1; i < n; i++) {
    final m = a[i] / b[i - 1];
    b[i] -= m;
    r[i] -= m * r[i - 1];
  }
  a[n - 1] = r[n - 1] / b[n - 1];
  for (var i = n - 2; i >= 0; i--) {
    a[i] = (r[i] - a[i + 1]) / b[i];
  }
  b[n - 1] = (x[n] + a[n - 1]) / 2;
  for (var i = 0; i < n - 1; i++) {
    b[i] = 2 * x[i + 1] - a[i + 1];
  }
  return (a, b);
}

/// [source] cut into dashes of [dash] with gaps of [gap], following its
/// curves.
Path aeroChartDashPath(Path source, {double dash = 6, double gap = 4}) {
  final out = Path();
  for (final metric in source.computeMetrics()) {
    var d = 0.0;
    while (d < metric.length) {
      out.addPath(metric.extractPath(d, math.min(d + dash, metric.length)), Offset.zero);
      d += dash + gap;
    }
  }
  return out;
}

// ── Motion ────────────────────────────────────────────────────────────────

/// Progress of item [index] of [count] in a staggered entrance driven by one
/// 0–1 [t]: each item starts a little after the one before it and every item
/// reaches 1 by the time [t] does. Values of [t] above 1 (a spring's
/// overshoot) pass through for every item, so the stagger keeps the
/// spring's feel.
double aeroChartStagger(double t, int index, int count, {double spread = 0.4}) {
  if (count <= 1 || t >= 1) return t;
  final start = index * spread / (count - 1);
  return ((t - start) / (1 - spread)).clamp(0.0, 1.0);
}

// ── Tooltip ───────────────────────────────────────────────────────────────

/// Puts the tooltip 10 px below and after the anchor, flipping to the other
/// side when it would leave the chart.
class AeroChartTooltipLayout extends SingleChildLayoutDelegate {
  AeroChartTooltipLayout(this.anchor);

  final Offset anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    const gap = 10.0;
    var x = anchor.dx + gap;
    if (x + childSize.width > size.width) x = anchor.dx - gap - childSize.width;
    var y = anchor.dy + gap;
    if (y + childSize.height > size.height) y = anchor.dy - gap - childSize.height;
    return Offset(
      x.clamp(0.0, math.max(0.0, size.width - childSize.width)),
      y.clamp(0.0, math.max(0.0, size.height - childSize.height)),
    );
  }

  @override
  bool shouldRelayout(AeroChartTooltipLayout old) => old.anchor != anchor;
}

/// One row of an [AeroChartTooltipCard].
class AeroChartTooltipRow {
  const AeroChartTooltipRow({required this.color, required this.label, required this.value, this.icon});

  final Color color;
  final String label;

  /// Already formatted.
  final String value;
  final IconData? icon;
}

/// The tooltip card: a title and one row per series.
class AeroChartTooltipCard extends StatelessWidget {
  const AeroChartTooltipCard({super.key, required this.config, required this.label, required this.rows});

  final AeroChartTooltip config;
  final String label;
  final List<AeroChartTooltipRow> rows;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final base = theme.typography.textStyle(size: AeroTextSize.xs, color: c.foreground);
    final labelText = Text(label, style: base.copyWith(fontWeight: FontWeight.w500));
    // A single series with a line or dashed indicator tucks the label in
    // beside the bar.
    final nested = rows.length == 1 && config.indicator != AeroChartIndicator.dot;
    final dot = config.indicator == AeroChartIndicator.dot;

    Widget row(AeroChartTooltipRow r) {
      final nameText = Text(r.label, style: base.copyWith(color: c.muted, height: 1));
      final valueText = Text(
        r.value,
        style: base.copyWith(
          height: 1,
          fontWeight: FontWeight.w500,
          fontFeatures: const [ui.FontFeature.tabularFigures()],
        ),
      );
      Widget? indicator;
      if (r.icon != null) {
        indicator = Icon(r.icon, size: 10, color: c.muted);
      } else if (!config.hideIndicator) {
        indicator = switch (config.indicator) {
          AeroChartIndicator.dot => AeroChartSwatch(color: r.color, width: 10, height: 10),
          AeroChartIndicator.line => AeroChartSwatch(color: r.color, width: 4),
          AeroChartIndicator.dashed => CustomPaint(size: const Size(3, 0), painter: AeroChartDashPainter(r.color)),
        };
      }
      final values = nested
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [if (!config.hideLabel) labelText, nameText],
                ),
                valueText,
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              children: [nameText, valueText],
            );
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: dot || r.icon != null ? CrossAxisAlignment.center : CrossAxisAlignment.stretch,
          spacing: 8,
          children: [?indicator, Expanded(child: values)],
        ),
      );
    }

    return Container(
      constraints: const BoxConstraints(minWidth: 128),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: BorderRadius.circular(theme.radii.md),
        border: Border.all(color: c.border.withValues(alpha: c.border.a * 0.5)),
        boxShadow: theme.shadow(AeroElevation.lg),
      ),
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            if (!nested && !config.hideLabel) labelText,
            for (final r in rows) row(r),
          ],
        ),
      ),
    );
  }
}

/// A tooltip card positioned at [anchor] inside a chart's stack, ignoring
/// pointers.
class AeroChartTooltipOverlay extends StatelessWidget {
  const AeroChartTooltipOverlay({super.key, required this.anchor, required this.child});

  final Offset anchor;
  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned.fill(
        child: IgnorePointer(
          child: CustomSingleChildLayout(delegate: AeroChartTooltipLayout(anchor), child: child),
        ),
      );
}

/// A small rounded color block: legend and tooltip swatches.
class AeroChartSwatch extends StatelessWidget {
  const AeroChartSwatch({super.key, required this.color, required this.width, this.height});

  final Color color;
  final double width;
  final double? height;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
      );
}

/// A vertical dashed bar as wide as its canvas: the dashed tooltip indicator.
class AeroChartDashPainter extends CustomPainter {
  AeroChartDashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.width;
    final x = size.width / 2;
    for (var y = 0.0; y < size.height; y += 6) {
      canvas.drawLine(Offset(x, y), Offset(x, math.min(y + 3, size.height)), paint);
    }
  }

  @override
  bool shouldRepaint(AeroChartDashPainter old) => old.color != color;
}

// ── Legend ────────────────────────────────────────────────────────────────

/// One entry of an [AeroChartLegendRow].
class AeroChartLegendItem {
  const AeroChartLegendItem({required this.color, required this.label, this.icon});

  final Color color;
  final String label;
  final IconData? icon;
}

/// A centered, wrapping row of swatches (or icons) and names.
class AeroChartLegendRow extends StatelessWidget {
  const AeroChartLegendRow({super.key, required this.items});

  final List<AeroChartLegendItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final style = theme.typography.textStyle(size: AeroTextSize.xs, color: c.foreground);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      runSpacing: 4,
      children: [
        for (final item in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              if (item.icon != null)
                Icon(item.icon, size: 12, color: c.muted)
              else
                AeroChartSwatch(color: item.color, width: 8, height: 8),
              Text(item.label, style: style),
            ],
          ),
      ],
    );
  }
}

/// Puts [legend] above or below [chart], or returns [chart] alone when
/// [legend] is null. The legend is hidden from screen readers: the chart's
/// own semantics already name every series.
Widget aeroChartWithLegend(Widget chart, AeroChartLegend? legend, List<AeroChartLegendItem> items) {
  if (legend == null) return chart;
  final bottom = legend.position == AeroChartLegendPosition.bottom;
  final legendBox = ExcludeSemantics(
    child: Padding(
      padding: bottom ? const EdgeInsets.only(top: 12) : const EdgeInsets.only(bottom: 12),
      child: AeroChartLegendRow(items: items),
    ),
  );
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: bottom ? [chart, legendBox] : [legendBox, chart],
  );
}

/// Wraps a chart in its container style: component defaults < [className]
/// < [style], like every Aero component. Returns [child] untouched when both
/// are empty.
Widget aeroChartBox(BuildContext context, {String? className, AeroStyle? style, required Widget child}) {
  if ((className == null || className.isEmpty) && style == null) return child;
  final s = resolveAeroStyle(context, className: className, style: style);
  return buildAeroBox(context, s, child: child);
}

// ── Interaction ───────────────────────────────────────────────────────────

/// How a finger scrubs an [AeroChartScrubber]. Taps, hover and the keyboard
/// work with every option.
enum AeroChartScrubGesture {
  /// Drag sideways. Vertical drags still scroll the page.
  horizontalDrag,

  /// Drag in any direction. A clearly vertical drag in a scroll view still
  /// scrolls the page, because the scroll view claims it first.
  pan,

  /// Press and hold, then drag. Leaves every drag to the page.
  longPress,

  /// No drag scrubbing.
  none,
}

class _StepIntent extends Intent {
  const _StepIntent(this.delta);
  final int delta;
}

class _EdgeIntent extends Intent {
  const _EdgeIntent(this.last);
  final bool last;
}

class _DismissIntent extends Intent {
  const _DismissIntent();
}

class _SelectIntent extends Intent {
  const _SelectIntent();
}

/// The interaction layer every Aero chart shares: touch and pointer
/// scrubbing, tap to select, keyboard navigation, the focus ring and the
/// chart's semantics.
///
/// The chart owns the active index; this widget reports changes through
/// [onActiveChanged] and asks [indexAt] which item is under a point.
///
/// - Touch, drag (see [gesture]) or hover to activate an item. A finger that
///   moves to another item plays [haptic].
/// - Tap an item to call [onSelect]; tapping the selected item again passes
///   `null`.
/// - Once focused: arrow keys step (wrapping when [wrap] is true), Home and
///   End jump to the ends, Enter and Space select, Escape clears.
/// - Screen readers get one node labelled [semanticLabel], valued [summary]
///   or the active item's description, with increase and decrease actions.
class AeroChartScrubber extends StatefulWidget {
  const AeroChartScrubber({
    super.key,
    required this.count,
    required this.active,
    required this.onActiveChanged,
    required this.indexAt,
    required this.semanticLabel,
    required this.summary,
    required this.describe,
    required this.child,
    this.selected,
    this.onSelect,
    this.gesture = AeroChartScrubGesture.horizontalDrag,
    this.wrap = false,
    this.haptic = AeroHaptic.selection,
    this.focusNode,
  });

  /// How many items there are to step through.
  final int count;

  /// The item currently shown, or `null`.
  final int? active;

  /// Called with the new active item and, for pointers, where it is: the
  /// chart can anchor its tooltip there. Keyboard and semantics changes pass
  /// a `null` anchor.
  final void Function(int? index, Offset? anchor) onActiveChanged;

  /// The item at [local], in this widget's coordinates, or `null`.
  final int? Function(Offset local) indexAt;

  final String semanticLabel;

  /// The semantics value while nothing is active.
  final String summary;

  /// The semantics value for item `index`.
  final String Function(int index) describe;

  /// The selected item, announced as part of the value. Optional.
  final int? selected;

  /// Called when an item is tapped or chosen with Enter or Space. `null`
  /// disables selection.
  final ValueChanged<int?>? onSelect;
  final AeroChartScrubGesture gesture;

  /// Arrow keys wrap around at the ends, e.g. around a pie.
  final bool wrap;
  final AeroHaptic haptic;
  final FocusNode? focusNode;
  final Widget child;

  @override
  State<AeroChartScrubber> createState() => _AeroChartScrubberState();
}

class _AeroChartScrubberState extends State<AeroChartScrubber> {
  bool _focused = false;
  PointerDeviceKind? _dragKind;

  int get _n => widget.count;
  int? get _active => widget.active != null && widget.active! < _n ? widget.active : null;

  void _activate(int? index, {Offset? anchor, bool haptic = false}) {
    if (haptic && index != null && index != _active) aeroHaptic(context, widget.haptic);
    widget.onActiveChanged(index, anchor);
  }

  void _pointer(Offset local, PointerDeviceKind? kind) {
    _activate(widget.indexAt(local), anchor: local, haptic: kind == PointerDeviceKind.touch);
  }

  int _stepFrom(int? from, int delta) {
    if (from == null) return delta > 0 ? 0 : _n - 1;
    final next = from + delta;
    if (widget.wrap) return next % _n;
    return next.clamp(0, _n - 1);
  }

  void _step(int delta) {
    if (_n == 0) return;
    _activate(_stepFrom(_active, delta));
  }

  void _select(int? index) {
    final onSelect = widget.onSelect;
    if (onSelect == null || index == null) return;
    onSelect(index == widget.selected ? null : index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final horizontal = widget.gesture == AeroChartScrubGesture.horizontalDrag;
    final pan = widget.gesture == AeroChartScrubGesture.pan;
    final long = widget.gesture == AeroChartScrubGesture.longPress;

    Widget box = MouseRegion(
      onHover: (e) => _pointer(e.localPosition, e.kind),
      onExit: (_) => _activate(null),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapDown: (d) => _pointer(d.localPosition, d.kind),
        onTapUp: widget.onSelect == null ? null : (d) => _select(widget.indexAt(d.localPosition)),
        onHorizontalDragStart: horizontal
            ? (d) {
                _dragKind = d.kind;
                _pointer(d.localPosition, d.kind);
              }
            : null,
        onHorizontalDragUpdate: horizontal ? (d) => _pointer(d.localPosition, _dragKind) : null,
        onPanStart: pan
            ? (d) {
                _dragKind = d.kind;
                _pointer(d.localPosition, d.kind);
              }
            : null,
        onPanUpdate: pan ? (d) => _pointer(d.localPosition, _dragKind) : null,
        onLongPressStart: long ? (d) => _pointer(d.localPosition, PointerDeviceKind.touch) : null,
        onLongPressMoveUpdate: long ? (d) => _pointer(d.localPosition, PointerDeviceKind.touch) : null,
        child: widget.child,
      ),
    );

    box = TapRegion(onTapOutside: (_) => _activate(null), child: box);

    box = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(theme.radii.md),
        border: _focused ? Border.all(color: c.accent, width: 2) : null,
      ),
      child: box,
    );

    final active = _active;
    String describe(int i) => i == widget.selected ? '${widget.describe(i)}. Selected' : widget.describe(i);
    box = Semantics(
      container: true,
      label: widget.semanticLabel,
      value: active == null ? widget.summary : describe(active),
      increasedValue: _n == 0 ? null : describe(_stepFrom(active, 1)),
      decreasedValue: _n == 0 ? null : describe(_stepFrom(active, -1)),
      onIncrease: _n == 0 ? null : () => _step(1),
      onDecrease: _n == 0 ? null : () => _step(-1),
      onTap: widget.onSelect == null || active == null ? null : () => _select(active),
      child: ExcludeSemantics(child: box),
    );

    return FocusableActionDetector(
      focusNode: widget.focusNode,
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      onFocusChange: (v) {
        if (!v) _activate(null);
      },
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.arrowRight): _StepIntent(1),
        SingleActivator(LogicalKeyboardKey.arrowDown): _StepIntent(1),
        SingleActivator(LogicalKeyboardKey.arrowLeft): _StepIntent(-1),
        SingleActivator(LogicalKeyboardKey.arrowUp): _StepIntent(-1),
        SingleActivator(LogicalKeyboardKey.home): _EdgeIntent(false),
        SingleActivator(LogicalKeyboardKey.end): _EdgeIntent(true),
        SingleActivator(LogicalKeyboardKey.escape): _DismissIntent(),
        SingleActivator(LogicalKeyboardKey.enter): _SelectIntent(),
        SingleActivator(LogicalKeyboardKey.space): _SelectIntent(),
      },
      actions: <Type, Action<Intent>>{
        _StepIntent: CallbackAction<_StepIntent>(onInvoke: (i) {
          _step(i.delta);
          return null;
        }),
        _EdgeIntent: CallbackAction<_EdgeIntent>(onInvoke: (i) {
          if (_n > 0) _activate(i.last ? _n - 1 : 0);
          return null;
        }),
        _DismissIntent: CallbackAction<_DismissIntent>(onInvoke: (_) {
          _activate(null);
          return null;
        }),
        _SelectIntent: CallbackAction<_SelectIntent>(onInvoke: (_) {
          _select(_active);
          return null;
        }),
      },
      child: box,
    );
  }
}
