// AeroWeekStrip.
//
// Installed by `aero add week_strip`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// One week of days to pick from: weekday initials, day numbers, the chosen
/// day in a filled circle and a dot under every day that has entries.
///
/// ```dart
/// AeroWeekStrip(
///   value: day,
///   onChanged: (d) => setState(() => day = d),
///   lastDate: DateTime.now(), // a journal has no tomorrow
///   hasEntry: (d) => entries.containsKey(d),
/// )
/// ```
///
/// Swipe to look at other weeks; that does not change [value]. The circle
/// springs to the new day when [value] changes, and the strip pages to it
/// from wherever it is, so a swipe or a tap can interrupt either movement.
/// Days before [firstDate] or after [lastDate] are dimmed and can't be picked.
///
/// Every day is a button that reads its full date, "Tuesday, December 15,
/// 2026, today, has entries". The strip is one keyboard stop: Left and Right
/// move by a day (following the text direction), Page Up and Page Down by a
/// week, Home and End to the ends of the week. Under reduced motion the
/// circle and the pages jump.
///
/// Only the calendar day of each [DateTime] counts. The days passed to
/// [onChanged] and [hasEntry] are midnights, in UTC when [value] is.
class AeroWeekStrip extends StatefulWidget {
  const AeroWeekStrip({
    super.key,
    required this.value,
    required this.onChanged,
    this.today,
    this.hasEntry,
    this.firstDate,
    this.lastDate,
    this.firstWeekday = DateTime.sunday,
    this.weekdayLabels = const ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
    this.dayLabel,
    this.onWeekChanged,
    this.haptic = AeroHaptic.selection,
    this.focusNode,
    this.semanticLabel,
    this.className,
    this.style,
  }) : assert(firstWeekday >= DateTime.monday && firstWeekday <= DateTime.sunday);

  /// The chosen day.
  final DateTime value;

  /// Called with the day to choose. `null` makes the strip display only;
  /// swiping between weeks still works.
  final ValueChanged<DateTime>? onChanged;

  /// The day marked as today. Defaults to the current date.
  final DateTime? today;

  /// Whether to draw a dot under a day. Asked only for days in range.
  final bool Function(DateTime day)? hasEntry;

  /// The first and last day that can be picked, both included. `null` means
  /// no limit.
  final DateTime? firstDate;
  final DateTime? lastDate;

  /// The day weeks start on, as in [DateTime.monday] to [DateTime.sunday].
  final int firstWeekday;

  /// Seven short names, Monday first whatever [firstWeekday] is.
  final List<String> weekdayLabels;

  /// What screen readers hear for a day. The default is English; when you
  /// replace it, also say whether the day is today or has entries.
  final String Function(DateTime day)? dayLabel;

  /// Called with the first day of the week the user swiped to, for a month
  /// title that follows along.
  final ValueChanged<DateTime>? onWeekChanged;

  /// Played when the user picks another day.
  final AeroHaptic haptic;
  final FocusNode? focusNode;

  /// Names the strip for screen readers: "Journal day".
  final String? semanticLabel;

  /// Utility classes over the strip's container.
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroWeekStrip> createState() => _AeroWeekStripState();
}

// Days are counted as whole numbers since 1970-01-01 in UTC, where every day
// has 24 hours, so daylight saving can't skip or repeat one.
int _dayNumber(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

const _weekdayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

class _AeroWeekStripState extends State<AeroWeekStrip> with TickerProviderStateMixin {
  /// The day the circle is on, as a fractional day number.
  late final AnimationController _circle = AnimationController.unbounded(vsync: this, value: _selected.toDouble());

  /// The week in view, as a fractional week number.
  late final AnimationController _page = AnimationController.unbounded(vsync: this, value: _week.toDouble());

  /// The week in view, or the one the strip is moving to.
  late int _week = _weekOf(_selected);

  bool _dragging = false;
  bool _focused = false;

  int get _selected => _dayNumber(widget.value);
  int? get _first => widget.firstDate == null ? null : _dayNumber(widget.firstDate!);
  int? get _last => widget.lastDate == null ? null : _dayNumber(widget.lastDate!);

  // Day 0 was a Thursday.
  int get _offset => (DateTime.thursday - widget.firstWeekday) % 7;
  int _weekOf(int day) => ((day + _offset) / 7).floor();
  int _startOf(int week) => week * 7 - _offset;

  // The week holding `value` can always be reached, even if it is out of range.
  int? get _minWeek => _first == null ? null : math.min(_weekOf(_first!), _weekOf(_selected));
  int? get _maxWeek => _last == null ? null : math.max(_weekOf(_last!), _weekOf(_selected));

  int _clampWeek(int week) => math.min(_maxWeek ?? week, math.max(_minWeek ?? week, week));

  bool _inRange(int day) => (_first == null || day >= _first!) && (_last == null || day <= _last!);

  DateTime _dateOf(int day) {
    final d = DateTime.fromMillisecondsSinceEpoch(day * Duration.millisecondsPerDay, isUtc: true);
    return widget.value.isUtc ? d : DateTime(d.year, d.month, d.day);
  }

  @override
  void didUpdateWidget(AeroWeekStrip old) {
    super.didUpdateWidget(old);
    if (old.firstWeekday != widget.firstWeekday) {
      // Weeks are cut differently now: there is nothing to animate from.
      _circle.value = _selected.toDouble();
      _week = _weekOf(_selected);
      _page.value = _week.toDouble();
      return;
    }
    final before = _dayNumber(old.value);
    if (before != _selected) {
      if (aeroReduceMotion(context) || (_circle.value - _selected).abs() > 7) {
        // Far away: arrive with the week instead of crossing the strip.
        _circle.value = _selected.toDouble();
      } else {
        _circle.springTo(_selected.toDouble(), AeroTheme.of(context).motion.smooth, velocity: _circle.velocity);
      }
      _dragging = false;
      _goTo(_weekOf(_selected));
    } else if (!_dragging && _clampWeek(_week) != _week) {
      _goTo(_clampWeek(_week));
    }
  }

  @override
  void dispose() {
    _circle.dispose();
    _page.dispose();
    super.dispose();
  }

  /// Springs to [week]. [velocity] is in weeks per second.
  void _goTo(int week, {double? velocity}) {
    _week = week;
    final target = week.toDouble();
    if (aeroReduceMotion(context)) {
      _page.value = target;
      return;
    }
    if (_page.value == target) return;
    final v = velocity ?? _page.velocity;
    // Never run through more than one week on the way.
    if ((_page.value - target).abs() > 1) _page.value = target - (target - _page.value).sign;
    _page.springTo(target, AeroTheme.of(context).motion.smooth, velocity: v);
  }

  /// The user looks at another week without picking a day.
  void _browse(int week, {double? velocity}) {
    final target = _clampWeek(week);
    final changed = target != _week;
    setState(() => _goTo(target, velocity: velocity));
    if (changed) widget.onWeekChanged?.call(_dateOf(_startOf(target)));
  }

  void _select(int day) {
    if (widget.onChanged == null || !_inRange(day)) return;
    if (day == _selected) {
      _browse(_weekOf(day));
      return;
    }
    aeroHaptic(context, widget.haptic);
    widget.onChanged!(_dateOf(day));
  }

  /// Moves the selection from the keyboard, stopping at the first and last day.
  void _moveTo(int day) {
    var target = day;
    if (_first != null) target = math.max(_first!, target);
    if (_last != null) target = math.min(_last!, target);
    // From a day outside the range, only move toward it.
    if ((target - _selected).sign != (day - _selected).sign) target = _selected;
    _select(target);
  }

  void _dragUpdate(double delta) {
    if (!_dragging) return;
    final min = _minWeek, max = _maxWeek;
    final page = _page.value;
    final beyond = (max != null && page >= max && delta > 0) || (min != null && page <= min && delta < 0);
    _page.value = page + (beyond ? delta * 0.3 : delta);
  }

  void _dragEnd(double velocity) {
    if (!_dragging) return;
    _dragging = false;
    final page = _page.value;
    final target = velocity > 0.8
        ? page.ceil()
        : velocity < -0.8
            ? page.floor()
            : page.round();
    _browse(target, velocity: velocity);
  }

  String _label(int day, bool today, bool entry) {
    final date = _dateOf(day);
    if (widget.dayLabel != null) return widget.dayLabel!(date);
    return '${_weekdayNames[date.weekday - 1]}, ${_monthNames[date.month - 1]} ${date.day}, ${date.year}'
        '${today ? ', today' : ''}${entry ? ', has entries' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    assert(widget.weekdayLabels.length == 7, 'weekdayLabels needs seven names, Monday first');
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final enabled = widget.onChanged != null;
    // Seven columns have only so much room: text grows up to 1.6×.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6);
    final type = theme.typography;
    final initialStyle = type.textStyle(size: AeroTextSize.xs).copyWith(fontWeight: FontWeight.w500);
    final numberStyle = type.textStyle().copyWith(
      fontWeight: type.strongWeight,
      height: 1.2,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final initialH = scaler.scale(initialStyle.fontSize!) * initialStyle.height!;
    final circle = math.max(32.0, scaler.scale(numberStyle.fontSize!) * 2);
    // The lower gap leaves room for the focus ring.
    const gap = 3.0, dotGap = 4.0, dot = 4.0;
    final content = initialH + gap + circle + dotGap + dot;
    final height = math.max(theme.minTouchTarget, content);
    final circleTop = (height - content) / 2 + initialH + gap;
    final today = _dayNumber(widget.today ?? DateTime.now());

    Widget strip = LayoutBuilder(builder: (context, constraints) {
      final width = constraints.hasBoundedWidth ? constraints.maxWidth : 7 * 48.0;
      final column = width / 7;
      final d = math.min(circle, column);

      Widget week(int week) {
        final start = _startOf(week);
        return ExcludeSemantics(
          // While two weeks are in view, only the one arriving is read.
          excluding: week != _week,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var day = start; day < start + 7; day++)
                Expanded(child: () {
                  final inRange = _inRange(day);
                  final entry = inRange && (widget.hasEntry?.call(_dateOf(day)) ?? false);
                  final date = _dateOf(day);
                  return AeroPressable(
                    onPressed: enabled && inRange ? () => _select(day) : null,
                    selected: day == _selected,
                    showFocusRing: false,
                    semanticLabel: _label(day, day == today, entry),
                    child: ExcludeSemantics(
                      child: _Day(
                        initial: widget.weekdayLabels[date.weekday - 1],
                        number: '${date.day}',
                        initialStyle: initialStyle,
                        numberStyle: numberStyle,
                        scaler: scaler,
                        initialHeight: initialH,
                        circle: circle,
                        gap: gap,
                        dotGap: dotGap,
                        dot: dot,
                        // How close the circle is: 1 under this day, 0 a day away.
                        emphasis: (1 - (_circle.value - day).abs()).clamp(0.0, 1.0),
                        today: day == today,
                        entry: entry,
                        dimmed: !inRange,
                      ),
                    ),
                  );
                }()),
            ],
          ),
        );
      }

      // Pixels to weeks: dragging toward the start brings the next week.
      double weeks(double dx) => width == 0 ? 0 : (rtl ? dx : -dx) / width;

      final pages = SizedBox(
        width: width,
        height: height,
        child: AnimatedBuilder(
          animation: Listenable.merge([_page, _circle]),
          builder: (context, _) {
            var page = _page.value;
            // A spring ends within its tolerance, not exactly on the week.
            if ((page - page.round()).abs() < 0.001) page = page.roundToDouble();
            final circleX = (_circle.value - _startOf(0) - page * 7 + 0.5) * column - d / 2;
            return Stack(
              children: [
                PositionedDirectional(
                  start: circleX,
                  top: circleTop + (circle - d) / 2,
                  width: d,
                  height: d,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _inRange(_selected) ? c.accent : c.muted.withValues(alpha: 0.45),
                    ),
                  ),
                ),
                for (final w in {page.floor(), page.ceil()})
                  PositionedDirectional(
                    key: ValueKey(w),
                    start: (w - page) * width,
                    top: 0,
                    width: width,
                    height: height,
                    child: week(w),
                  ),
                if (_focused)
                  PositionedDirectional(
                    start: circleX - 3.5,
                    top: circleTop + (circle - d) / 2 - 3.5,
                    width: d + 7,
                    height: d + 7,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: c.accent, width: 2),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onHorizontalDragStart: (_) {
          _dragging = true;
          _page.stop();
        },
        onHorizontalDragUpdate: (d) => _dragUpdate(weeks(d.delta.dx)),
        onHorizontalDragEnd: (d) => _dragEnd(weeks(d.velocity.pixelsPerSecond.dx)),
        onHorizontalDragCancel: () => _dragEnd(0),
        child: pages,
      );
    });

    // Days are pressables, but the strip is the only keyboard stop.
    strip = ExcludeFocus(child: strip);

    final day = _selected;
    strip = FocusableActionDetector(
      enabled: enabled,
      focusNode: widget.focusNode,
      onShowFocusHighlight: (f) {
        setState(() => _focused = f);
        // The ring sits on the chosen day: bring it into view.
        if (f) _browse(_weekOf(_selected));
      },
      shortcuts: <ShortcutActivator, Intent>{
        const SingleActivator(LogicalKeyboardKey.arrowRight): _DayIntent(day + (rtl ? -1 : 1)),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): _DayIntent(day + (rtl ? 1 : -1)),
        const SingleActivator(LogicalKeyboardKey.pageDown): _DayIntent(day + 7),
        const SingleActivator(LogicalKeyboardKey.pageUp): _DayIntent(day - 7),
        const SingleActivator(LogicalKeyboardKey.home): _DayIntent(_startOf(_weekOf(day))),
        const SingleActivator(LogicalKeyboardKey.end): _DayIntent(_startOf(_weekOf(day)) + 6),
      },
      actions: <Type, Action<Intent>>{
        _DayIntent: CallbackAction<_DayIntent>(onInvoke: (i) {
          _moveTo(i.day);
          return null;
        }),
        // Enter or Space returns to the chosen day after looking around.
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          _browse(_weekOf(_selected));
          return null;
        }),
      },
      child: strip,
    );

    final next = _clampWeek(_week + 1) != _week ? () => _browse(_week + 1) : null;
    final previous = _clampWeek(_week - 1) != _week ? () => _browse(_week - 1) : null;
    return buildAeroBox(
      context,
      resolveAeroStyle(context, className: widget.className, style: widget.style),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: widget.semanticLabel,
        onScrollLeft: rtl ? previous : next,
        onScrollRight: rtl ? next : previous,
        child: strip,
      ),
    );
  }
}

class _DayIntent extends Intent {
  const _DayIntent(this.day);
  final int day;
}

/// One column: initial, number, dot. The circle is drawn behind it.
class _Day extends StatelessWidget {
  const _Day({
    required this.initial,
    required this.number,
    required this.initialStyle,
    required this.numberStyle,
    required this.scaler,
    required this.initialHeight,
    required this.circle,
    required this.gap,
    required this.dotGap,
    required this.dot,
    required this.emphasis,
    required this.today,
    required this.entry,
    required this.dimmed,
  });

  final String initial;
  final String number;
  final TextStyle initialStyle;
  final TextStyle numberStyle;
  final TextScaler scaler;
  final double initialHeight;
  final double circle;
  final double gap;
  final double dotGap;
  final double dot;
  final double emphasis;
  final bool today;
  final bool entry;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final c = AeroTheme.of(context).colors;
    final faint = c.muted.withValues(alpha: 0.5);
    final hovered = AeroInteraction.of(context).contains(AeroState.hovered);
    final initialColor = dimmed ? faint : Color.lerp(c.muted, c.accent, emphasis)!;
    final numberColor = dimmed
        ? Color.lerp(faint, c.surface, emphasis)!
        : Color.lerp(today ? c.accent : c.foreground, c.onAccent, emphasis)!;

    Widget text(String s, TextStyle style) => FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(s, style: style, textScaler: scaler, maxLines: 1),
        );

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(height: initialHeight, child: text(initial, initialStyle.copyWith(color: initialColor))),
        SizedBox(height: gap),
        Container(
          width: circle,
          height: circle,
          alignment: Alignment.center,
          decoration: hovered && emphasis == 0 ? BoxDecoration(shape: BoxShape.circle, color: c.subtle) : null,
          child: text(
            number,
            numberStyle.copyWith(color: numberColor, fontWeight: dimmed ? FontWeight.w500 : null),
          ),
        ),
        SizedBox(height: dotGap),
        SizedBox.square(
          dimension: dot,
          child: entry ? DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: c.accent)) : null,
        ),
      ],
    );
  }
}
