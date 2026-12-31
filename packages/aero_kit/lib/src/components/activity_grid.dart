// AeroActivityGrid.
//
// Installed by `aero add activity-grid`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// A heatmap of days: one square per day, one column per week. The bolder the
/// square, the higher that day's value.
///
/// ```dart
/// AeroActivityGrid(
///   start: DateTime(2026, 9, 9),
///   end: DateTime(2026, 12, 9),
///   value: (day) => goalsMet[day],
///   selected: selected,
///   onDaySelected: (day) => setState(() => selected = day),
///   semanticLabel: 'Reading',
/// )
/// ```
///
/// Tap a day or drag sideways to scrub through them; a ring springs from
/// square to square. The squares are smaller than a fingertip, so the whole
/// grid is one touch surface that picks the nearest day. With the grid
/// focused, the arrow keys move by a day (up and down) or a week (left and
/// right), Home and End jump to the ends. Screen readers get a summary and
/// step through the days with the increase and decrease actions.
///
/// Squares size themselves so every week fits the width, up to [maxCell].
/// Their colors come from the theme's chart palette, always ordered so the
/// strongest day stands out most from the surface.
///
/// The colors grow in once, week by week, when first built. Under reduced
/// motion they are simply there, and the ring moves without a spring.
class AeroActivityGrid extends StatefulWidget {
  const AeroActivityGrid({
    super.key,
    required this.start,
    required this.end,
    required this.value,
    this.today,
    this.levels = 3,
    this.firstWeekday = DateTime.sunday,
    this.selected,
    this.onDaySelected,
    this.gap = 4,
    this.maxCell = 24,
    this.dayLabel,
    this.semanticLabel,
    this.haptic = AeroHaptic.selection,
    this.focusNode,
    this.autofocus = false,
    this.className,
    this.style,
  })  : assert(levels > 0, 'levels must be positive.'),
        assert(firstWeekday >= DateTime.monday && firstWeekday <= DateTime.sunday,
            'firstWeekday must be DateTime.monday to DateTime.sunday.'),
        assert(gap >= 0, 'gap must not be negative.'),
        assert(maxCell > 0, 'maxCell must be positive.');

  /// The first and last day shown, both included. The time of day is ignored.
  final DateTime start;
  final DateTime end;

  /// How much happened on [day], from 0 to 1. `null` and 0 are empty. Called
  /// with a local date without a time, `DateTime(year, month, day)`, and never
  /// for days after [today].
  final double? Function(DateTime day) value;

  /// Days after this one are drawn empty. Defaults to the device's date.
  final DateTime? today;

  /// How many strengths a value is sorted into.
  final int levels;

  /// The weekday of the top row, e.g. [DateTime.monday].
  final int firstWeekday;

  /// The day with the ring. When `null`, the grid keeps track of the last day
  /// picked itself.
  final DateTime? selected;

  /// Called with a local date when a day is tapped, scrubbed over or reached
  /// with keys. `null` makes the grid a picture.
  final ValueChanged<DateTime>? onDaySelected;

  /// Space between squares. Shrinks when a long range leaves tiny squares.
  final double gap;

  /// The largest a square may get.
  final double maxCell;

  /// How a day is read aloud. Defaults to [describeDay].
  final String Function(DateTime day, double? value)? dayLabel;

  /// Names the grid ("Reading"). The count of active days follows it.
  final String? semanticLabel;

  /// Played on each day while picking.
  final AeroHaptic haptic;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Utility classes for the box around the grid: `m-*`, `p-*`, `bg-*`.
  /// Component defaults < [className] < [style].
  final String? className;
  final AeroStyle? style;

  static const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', //
    'September', 'October', 'November', 'December',
  ];

  /// The default spoken day: `Tuesday, December 15, 67%`.
  static String describeDay(DateTime day, double? value) {
    final v = value == null || value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    final amount = v == 0 ? 'no activity' : '${(v * 100).round()}%';
    return '${_weekdays[day.weekday - 1]}, ${_months[day.month - 1]} ${day.day}, $amount';
  }

  @override
  State<AeroActivityGrid> createState() => _AeroActivityGridState();
}

/// Whole days between two dates, counted in UTC so clock changes don't matter.
int _daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

class _MoveIntent extends Intent {
  const _MoveIntent(this.key);
  final LogicalKeyboardKey key;
}

/// A sideways drag that claims the pointer after half the usual slop, so
/// scrubbing works in a scrolling page and vertical swipes still scroll it.
class _ScrubRecognizer extends HorizontalDragGestureRecognizer {
  _ScrubRecognizer({super.debugOwner});

  @override
  bool hasSufficientGlobalDistanceToAccept(PointerDeviceKind pointerDeviceKind, double? deviceTouchSlop) =>
      globalDistanceMoved.abs() > computeHitSlop(pointerDeviceKind, gestureSettings) / 2;
}

class _AeroActivityGridState extends State<AeroActivityGrid> with TickerProviderStateMixin {
  late final AnimationController _reveal = AnimationController(vsync: this);

  // Where the ring is, in columns and rows, and how visible it is.
  late final AnimationController _col = AnimationController.unbounded(vsync: this);
  late final AnimationController _row = AnimationController.unbounded(vsync: this);
  late final AnimationController _ring = AnimationController.unbounded(vsync: this);
  late final Listenable _repaint = Listenable.merge([_reveal, _col, _row, _ring]);

  int? _cursor;
  int? _scrubbed;
  bool _focused = false;
  bool _started = false;
  _Geometry? _geometry;

  int get _count => math.max(0, _daysBetween(widget.start, widget.end) + 1);

  /// Empty rows above the first day.
  int get _lead => (widget.start.weekday - widget.firstWeekday) % 7;

  bool get _interactive => widget.onDaySelected != null && _count > 0;

  DateTime _dayAt(int i) => DateTime(widget.start.year, widget.start.month, widget.start.day + i);

  int? _indexOf(DateTime? day) {
    if (day == null) return null;
    final i = _daysBetween(widget.start, day);
    return i < 0 || i >= _count ? null : i;
  }

  int get _todayIndex => _daysBetween(widget.start, widget.today ?? DateTime.now());

  double? _valueAt(int i) => i > _todayIndex ? null : widget.value(_dayAt(i));

  int _levelOf(double? v) {
    if (v == null || !(v > 0)) return 0;
    // The epsilon keeps 1/3, 2/3… on their own step despite rounding.
    return (math.min(v, 1) * widget.levels - 1e-9).ceil().clamp(1, widget.levels);
  }

  @override
  void initState() {
    super.initState();
    _cursor = _indexOf(widget.selected);
    _placeRing();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = aeroReduceMotion(context);
    if (!_started) {
      _started = true;
      _reveal.duration = AeroTheme.of(context).motion.slow * 2;
      if (!reduce) _reveal.forward();
    }
    if (reduce) {
      _reveal.value = 1;
      _placeRing();
    }
  }

  @override
  void didUpdateWidget(AeroActivityGrid old) {
    super.didUpdateWidget(old);
    final moved = _daysBetween(old.start, widget.start) != 0 ||
        _daysBetween(old.end, widget.end) != 0 ||
        old.firstWeekday != widget.firstWeekday;
    if (widget.selected != null || old.selected != null) {
      _cursor = _indexOf(widget.selected);
    } else if (moved && _cursor != null) {
      // Keep the ring on the same date when the range slides under it.
      final day = DateTime(old.start.year, old.start.month, old.start.day + _cursor!);
      _cursor = _indexOf(day);
    }
    if (moved) {
      _placeRing();
    } else {
      _moveRing();
    }
  }

  @override
  void dispose() {
    _reveal.dispose();
    _col.dispose();
    _row.dispose();
    _ring.dispose();
    super.dispose();
  }

  // ── Selection ──

  void _placeRing() {
    final i = _cursor;
    if (i != null) {
      _col.value = ((i + _lead) ~/ 7).toDouble();
      _row.value = ((i + _lead) % 7).toDouble();
    }
    _ring.value = i == null ? 0 : 1;
  }

  void _moveRing() {
    if (aeroReduceMotion(context)) return _placeRing();
    final motion = AeroTheme.of(context).motion;
    final i = _cursor;
    if (i != null) {
      final col = ((i + _lead) ~/ 7).toDouble();
      final row = ((i + _lead) % 7).toDouble();
      if (_ring.value < 0.05) {
        // Nothing to travel from: appear in place.
        _col.value = col;
        _row.value = row;
      } else {
        _col.springTo(col, motion.snappy, velocity: _col.velocity);
        _row.springTo(row, motion.snappy, velocity: _row.velocity);
      }
    }
    _ring.springTo(i == null ? 0 : 1, motion.snappy, velocity: _ring.velocity);
  }

  void _select(int i) {
    if (!_interactive) return;
    if (i != _cursor) {
      aeroHaptic(context, widget.haptic);
      setState(() => _cursor = i);
      _moveRing();
    }
    widget.onDaySelected!(_dayAt(i));
  }

  void _scrub(Offset p) {
    final i = _geometry!.nearest(p);
    if (i == _scrubbed) return;
    _scrubbed = i;
    _select(i);
  }

  /// [days] from the cursor; the first move lands on today.
  int _step(int days) {
    final from = _cursor;
    return (from == null ? _todayIndex : from + days).clamp(0, _count - 1);
  }

  void _onKey(LogicalKeyboardKey key) {
    if (!_interactive) return;
    // Left and right follow what is seen, so they swap in right-to-left.
    final week = Directionality.of(context) == TextDirection.rtl ? -7 : 7;
    final target = switch (key) {
      LogicalKeyboardKey.arrowUp => _step(-1),
      LogicalKeyboardKey.arrowDown => _step(1),
      LogicalKeyboardKey.arrowLeft => _step(-week),
      LogicalKeyboardKey.arrowRight => _step(week),
      LogicalKeyboardKey.home => 0,
      LogicalKeyboardKey.end => _count - 1,
      _ => _step(0),
    };
    // At either end an arrow has nowhere to go; Enter always reports the day.
    if (target == _cursor && key != LogicalKeyboardKey.enter) return;
    _select(target);
  }

  // ── Build ──

  /// Colors by level, empty first.
  List<Color> _ramp(AeroColors c) {
    // Palettes may run light to dark on a dark page. Turn them round there, so
    // the top level always has the most contrast.
    final flip = AeroThemeData.contrastRatio(c.chart1, c.surface) > AeroThemeData.contrastRatio(c.chart5, c.surface);
    final (weak, mid, strong) = flip ? (c.chart5, c.chart3, c.chart1) : (c.chart2, c.chart3, c.chart5);
    Color at(double t) => t <= 0.5 ? Color.lerp(weak, mid, t * 2)! : Color.lerp(mid, strong, t * 2 - 1)!;
    final n = widget.levels;
    return [c.subtle, for (var i = 0; i < n; i++) at(n == 1 ? 1 : i / (n - 1))];
  }

  String _describe(int i) {
    final day = _dayAt(i);
    return (widget.dayLabel ?? AeroActivityGrid.describeDay)(day, _valueAt(i));
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final n = _count;
    final levels = [for (var i = 0; i < n; i++) _levelOf(_valueAt(i))];
    final colors = _ramp(theme.colors);

    Widget grid = LayoutBuilder(builder: (context, constraints) {
      final g = _geometry = _Geometry(
        count: n,
        lead: _lead,
        available: constraints.maxWidth,
        maxGap: widget.gap,
        maxCell: widget.maxCell,
        minSide: _interactive ? theme.minTouchTarget : 0,
        rtl: Directionality.of(context) == TextDirection.rtl,
      );
      Widget body = CustomPaint(
        size: g.size,
        painter: _GridPainter(
          geometry: g,
          levels: levels,
          colors: colors,
          ringColor: theme.colors.foreground,
          focusColor: _focused && _interactive ? theme.colors.accent : null,
          curve: theme.motion.standard,
          reveal: _reveal,
          col: _col,
          row: _row,
          ring: _ring,
          repaint: _repaint,
        ),
      );
      if (_interactive) {
        body = RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          gestures: <Type, GestureRecognizerFactory>{
            _ScrubRecognizer: GestureRecognizerFactoryWithHandlers<_ScrubRecognizer>(
              () => _ScrubRecognizer(debugOwner: this),
              (r) => r
                ..dragStartBehavior = DragStartBehavior.down
                ..onStart = ((d) {
                  _scrubbed = null;
                  _scrub(d.localPosition);
                })
                ..onUpdate = ((d) => _scrub(d.localPosition)),
            ),
            TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
              () => TapGestureRecognizer(debugOwner: this),
              (r) => r..onTapUp = ((d) => _select(_geometry!.nearest(d.localPosition))),
            ),
          },
          child: body,
        );
      }
      // Keeps the squares at the start when the parent forces a wider box.
      return Align(
        alignment: AlignmentDirectional.topStart,
        widthFactor: 1,
        heightFactor: 1,
        child: body,
      );
    });

    if (_interactive) {
      grid = FocusableActionDetector(
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.arrowUp): _MoveIntent(LogicalKeyboardKey.arrowUp),
          SingleActivator(LogicalKeyboardKey.arrowDown): _MoveIntent(LogicalKeyboardKey.arrowDown),
          SingleActivator(LogicalKeyboardKey.arrowLeft): _MoveIntent(LogicalKeyboardKey.arrowLeft),
          SingleActivator(LogicalKeyboardKey.arrowRight): _MoveIntent(LogicalKeyboardKey.arrowRight),
          SingleActivator(LogicalKeyboardKey.home): _MoveIntent(LogicalKeyboardKey.home),
          SingleActivator(LogicalKeyboardKey.end): _MoveIntent(LogicalKeyboardKey.end),
          SingleActivator(LogicalKeyboardKey.enter): _MoveIntent(LogicalKeyboardKey.enter),
          SingleActivator(LogicalKeyboardKey.space): _MoveIntent(LogicalKeyboardKey.enter),
        },
        actions: <Type, Action<Intent>>{
          _MoveIntent: CallbackAction<_MoveIntent>(onInvoke: (m) {
            _onKey(m.key);
            return null;
          }),
        },
        child: grid,
      );
    }

    final active = levels.where((l) => l > 0).length;
    final i = _cursor;
    final canGoOn = _interactive && (i == null || i < n - 1);
    final canGoBack = _interactive && (i == null || i > 0);
    grid = Semantics(
      container: true,
      image: !_interactive,
      slider: _interactive ? true : null,
      label: '${widget.semanticLabel ?? 'Activity'}, $active of $n days active',
      value: i != null ? _describe(i) : (_interactive ? 'No day selected' : null),
      increasedValue: canGoOn ? _describe(_step(1)) : null,
      decreasedValue: canGoBack ? _describe(_step(-1)) : null,
      onIncrease: canGoOn ? () => _select(_step(1)) : null,
      onDecrease: canGoBack ? () => _select(_step(-1)) : null,
      onTap: _interactive ? () => _select(_step(0)) : null,
      child: grid,
    );

    final s = resolveAeroStyle(context, className: widget.className, style: widget.style);
    return identical(s, AeroStyle.empty) ? grid : buildAeroBox(context, s, child: grid);
  }
}

/// Where every day sits, for painting and hit testing alike.
@immutable
class _Geometry {
  factory _Geometry({
    required int count,
    required int lead,
    required double available,
    required double maxGap,
    required double maxCell,
    required double minSide,
    required bool rtl,
  }) {
    if (count == 0) return _Geometry._(0, 0, 0, 0, 0, Size.zero, Offset.zero, rtl);
    final cols = (lead + count + 6) ~/ 7;
    // A gap never takes more than a third of the pitch, so a whole year on a
    // phone still shows squares.
    final gap = available.isFinite ? math.min(maxGap, available / cols / 3) : maxGap;
    final cell = available.isFinite
        ? ((available - gap * (cols - 1)) / cols).clamp(0.0, maxCell).toDouble()
        : maxCell;
    final w = cols * cell + (cols - 1) * gap;
    final h = 7 * cell + 6 * gap;
    final size = Size(math.max(w, math.min(minSide, available)), math.max(h, minSide));
    final origin = Offset(rtl ? size.width - w : 0, (size.height - h) / 2);
    return _Geometry._(count, lead, cols, cell, gap, size, origin, rtl);
  }

  const _Geometry._(this.count, this.lead, this.cols, this.cell, this.gap, this.size, this.origin, this.rtl);

  final int count;
  final int lead;
  final int cols;
  final double cell;
  final double gap;

  /// The touch surface: the squares, grown to the minimum touch target.
  final Size size;
  final Offset origin;
  final bool rtl;

  double get pitch => cell + gap;

  /// The square at a column and row, which may lie between two days.
  Rect rect(double col, double row) =>
      (origin + Offset((rtl ? cols - 1 - col : col) * pitch, row * pitch)) & Size.square(cell);

  Rect day(int i) => rect(((i + lead) ~/ 7).toDouble(), ((i + lead) % 7).toDouble());

  int nearest(Offset p) {
    var best = 0;
    var distance = double.infinity;
    for (var i = 0; i < count; i++) {
      final d = (day(i).center - p).distanceSquared;
      if (d < distance) {
        distance = d;
        best = i;
      }
    }
    return best;
  }

  @override
  bool operator ==(Object other) =>
      other is _Geometry &&
      other.count == count &&
      other.lead == lead &&
      other.cell == cell &&
      other.gap == gap &&
      other.size == size &&
      other.rtl == rtl;

  @override
  int get hashCode => Object.hash(count, lead, cell, gap, size, rtl);
}

class _GridPainter extends CustomPainter {
  _GridPainter({
    required this.geometry,
    required this.levels,
    required this.colors,
    required this.ringColor,
    required this.focusColor,
    required this.curve,
    required this.reveal,
    required this.col,
    required this.row,
    required this.ring,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final _Geometry geometry;
  final List<int> levels;
  final List<Color> colors;
  final Color ringColor;

  /// `null` when the grid isn't focused.
  final Color? focusColor;
  final Curve curve;
  final Animation<double> reveal;
  final Animation<double> col;
  final Animation<double> row;
  final Animation<double> ring;

  /// The share of the entrance spent starting columns; the rest is each
  /// column's own growth.
  static const double _stagger = 0.55;

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometry;
    if (g.count == 0) return;
    final paint = Paint();

    void square(Rect r, Color color) =>
        canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.width / 4)), paint..color = color);

    for (var i = 0; i < g.count; i++) {
      final r = g.day(i);
      final delay = g.cols == 1 ? 0.0 : ((i + g.lead) ~/ 7) / (g.cols - 1) * _stagger;
      final t = curve.transform(((reveal.value - delay) / (1 - _stagger)).clamp(0.0, 1.0));
      if (levels[i] == 0 || t < 1) square(r, colors[0]);
      if (levels[i] == 0 || t == 0) continue;
      final color = colors[levels[i]];
      square(r.deflate(r.width * 0.25 * (1 - t)), color.withValues(alpha: color.a * t));
    }

    final v = ring.value.clamp(0.0, 1.0);
    if (v > 0.01) {
      // Sits in the gap, clear of the square it marks.
      final out = math.max(2.0, g.gap / 2) + (1 - v) * 4;
      final r = g.rect(col.value, row.value).inflate(out);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(g.cell / 4 + out)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = ringColor.withValues(alpha: ringColor.a * v),
      );
    }

    if (focusColor != null) {
      final r = (Offset.zero & size).inflate(6);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(g.cell / 4 + 6)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = focusColor!,
      );
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.geometry != geometry ||
      !listEquals(old.levels, levels) ||
      !listEquals(old.colors, colors) ||
      old.ringColor != ringColor ||
      old.focusColor != focusColor ||
      old.curve != curve;
}
