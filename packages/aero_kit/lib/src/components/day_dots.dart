// AeroDayDots.
//
// Installed by `aero add day-dots`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';

/// A row of small dots, one per day: done days are filled with a check, the
/// day's initial sits beneath, and today's initial is in the accent color.
///
/// ```dart
/// AeroDayDots(
///   done: const [false, true, true, false, true, false, false],
///   today: 4,
/// )
/// ```
///
/// Works for any number of days: pass as many [labels] as [done] values. The
/// days share the width evenly, so give it a bounded width; dots shrink below
/// [dotSize] when their share is narrower.
///
/// Display-only by default, and read as one sentence: "3 of 7 days done:
/// Monday, Tuesday, Thursday; today is Thursday". With [onToggle] each day is
/// a checkbox with its own focus stop:
///
/// ```dart
/// AeroDayDots(
///   done: week,
///   dotSize: 28,
///   onToggle: (i) => setState(() => week[i] = !week[i]),
/// )
/// ```
///
/// The row then grows so every hit area is at least the theme's
/// `minTouchTarget` high. Its width is the day's share of the row, so give
/// seven interactive days the full screen width (about 48 each), not a small
/// card.
class AeroDayDots extends StatelessWidget {
  const AeroDayDots({
    super.key,
    required this.done,
    this.labels = defaultLabels,
    this.today,
    this.dotSize = 16,
    this.onToggle,
    this.semanticLabels,
    this.semanticLabel,
    this.haptic = AeroHaptic.selection,
    this.className,
    this.style,
  }) : assert(dotSize > 0, 'dotSize must be positive');

  static const List<String> defaultLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  static const List<String> _defaultNames = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  /// Whether each day is done, in reading order.
  final List<bool> done;

  /// The initial under each dot. As many as [done].
  final List<String> labels;

  /// The index of today, whose label is in the accent color.
  final int? today;

  /// The dot's diameter. Dots shrink when a day's share of the width is less.
  final double dotSize;

  /// Called with the index of the day to flip. `null` makes the row
  /// display-only.
  final ValueChanged<int>? onToggle;

  /// Full day names for screen readers, as many as [done]. Defaults to
  /// "Sunday" to "Saturday" with the default [labels], else to [labels]; pass
  /// them whenever you change [labels], since "T" alone is ambiguous.
  final List<String>? semanticLabels;

  /// Read instead of the generated sentence. With [onToggle], names the group.
  final String? semanticLabel;

  /// Played when a day is toggled.
  final AeroHaptic haptic;

  /// Utility classes over the defaults. `gap-*` is the space between a dot and
  /// its label, `text-<color>` the color of the labels other than today's.
  final String? className;
  final AeroStyle? style;

  List<String> get _names => semanticLabels ?? (listEquals(labels, defaultLabels) ? _defaultNames : labels);

  /// The one sentence screen readers hear when the row is display-only.
  String describe() {
    final names = _names;
    final days = [for (var i = 0; i < done.length; i++) if (done[i]) names[i]];
    final b = StringBuffer('${days.length} of ${done.length} ${done.length == 1 ? 'day' : 'days'} done');
    if (days.isNotEmpty) b.write(': ${days.join(', ')}');
    if (today != null) b.write('; today is ${names[today!]}');
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    assert(labels.length == done.length, 'labels must have one entry per day (${done.length}), got ${labels.length}');
    assert(
      semanticLabels == null || semanticLabels!.length == done.length,
      'semanticLabels must have one entry per day (${done.length}), got ${semanticLabels!.length}',
    );
    assert(today == null || (today! >= 0 && today! < done.length), 'today must be an index into done');

    final theme = AeroTheme.of(context);
    final s = resolveAeroStyle(
      context,
      base: const AeroStyle(gap: 4, foreground: AeroColor.muted),
      className: className,
      style: style,
    );
    final interactive = onToggle != null;
    final names = _names;

    final labelStyle = theme.typography.textStyle(color: s.foreground!.resolve(theme.colors)).copyWith(
          fontSize: s.textSize == null ? 10 : theme.typography.metrics(s.textSize!).fontSize,
          height: s.lineHeight ?? 1.2,
          letterSpacing: 0,
          fontWeight: s.fontWeight ?? FontWeight.w600,
        );
    // Every label is laid out as wide as the widest, so when they have to
    // shrink to fit they all shrink by the same amount.
    final labelWidth = _widest(context, labelStyle);

    final row = Row(
      children: [
        for (var i = 0; i < done.length; i++)
          Expanded(
            child: _day(context, theme, i, names[i], s.gap!, labelWidth, labelStyle),
          ),
      ],
    );

    // Gap and text settings were applied above; the box takes the rest.
    final box = buildAeroBox(
      context,
      AeroStyle(
        padding: s.padding,
        margin: s.margin,
        width: s.width,
        height: s.height,
        minWidth: s.minWidth,
        minHeight: s.minHeight,
        maxWidth: s.maxWidth,
        maxHeight: s.maxHeight,
        background: s.background,
        borderColor: s.borderColor,
        borderWidth: s.borderWidth,
        radius: s.radius,
        elevation: s.elevation,
        opacity: s.opacity,
        clip: s.clip,
        animate: s.animate,
        glass: s.glass,
        flex: s.flex,
      ),
      child: Semantics(
        container: true,
        explicitChildNodes: interactive,
        label: interactive ? semanticLabel : semanticLabel ?? describe(),
        child: interactive ? row : ExcludeSemantics(child: row),
      ),
    );
    return box;
  }

  double _widest(BuildContext context, TextStyle style) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var width = 0.0;
    for (final label in labels.toSet()) {
      painter
        ..text = TextSpan(text: label, style: style)
        ..layout();
      width = math.max(width, painter.width);
    }
    painter.dispose();
    return width.ceilToDouble();
  }

  Widget _day(
    BuildContext context,
    AeroThemeData theme,
    int i,
    String name,
    double gap,
    double labelWidth,
    TextStyle labelStyle,
  ) {
    final isToday = i == today;
    final day = Padding(
      // Keeps shrunken dots from touching.
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: gap,
        children: [
          FittedBox(fit: BoxFit.scaleDown, child: _Dot(done: done[i], size: dotSize)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: labelWidth,
              child: Text(
                labels[i],
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.center,
                style: isToday ? labelStyle.copyWith(color: theme.colors.accent) : labelStyle,
              ),
            ),
          ),
        ],
      ),
    );
    if (onToggle == null) return day;
    return AeroPressable(
      onPressed: () => onToggle!(i),
      isButton: false,
      checked: done[i],
      semanticLabel: isToday ? '$name, today' : name,
      haptic: haptic,
      scale: 0.9,
      // The ring is drawn around the dot, not the taller hit area.
      showFocusRing: false,
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: theme.minTouchTarget, minWidth: double.infinity),
          child: day,
        ),
      ),
    );
  }
}

/// One dot. Completing it grows the fill from the middle on a small spring
/// and draws the check.
class _Dot extends StatefulWidget {
  const _Dot({required this.done, required this.size});

  final bool done;
  final double size;

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController.unbounded(vsync: this, value: widget.done ? 1 : 0);

  @override
  void didUpdateWidget(_Dot old) {
    super.didUpdateWidget(old);
    if (old.done == widget.done) return;
    final target = widget.done ? 1.0 : 0.0;
    if (aeroReduceMotion(context)) {
      _t.value = target;
      return;
    }
    final motion = AeroTheme.of(context).motion;
    _t.springTo(target, widget.done ? motion.bouncy : motion.snappy, velocity: _t.velocity);
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AeroTheme.of(context).colors;
    final focused = AeroInteraction.of(context).contains(AeroState.focused);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: focused ? Border.all(color: c.accent, width: 2, strokeAlign: BorderSide.strokeAlignOutside) : null,
      ),
      child: CustomPaint(
        size: Size.square(widget.size),
        // The check is the surface showing through: white on a light theme's
        // green, near-black on a dark theme's.
        painter: _DotPainter(t: _t, rest: c.border, fill: c.success, check: c.surface),
      ),
    );
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter({required this.t, required this.rest, required this.fill, required this.check}) : super(repaint: t);

  final Animation<double> t;
  final Color rest;
  final Color fill;
  final Color check;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    final center = size.center(Offset.zero);
    final r = size.width / 2;
    // The resting dot is hidden once covered, so no rim shows at the edge.
    if (v < 1) canvas.drawCircle(center, r, Paint()..color = rest);
    if (v <= 0) return;
    canvas.drawCircle(center, r * math.min(v, 1.2), Paint()..color = fill);

    // The check starts once the fill is big enough to carry it.
    final p = ((v - 0.35) / 0.65).clamp(0.0, 1.0);
    if (p <= 0) return;
    final w = size.width;
    final path = Path()
      ..moveTo(w * 0.31, w * 0.515)
      ..lineTo(w * 0.435, w * 0.64)
      ..lineTo(w * 0.69, w * 0.38);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * p),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.11
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = check,
    );
  }

  @override
  bool shouldRepaint(_DotPainter old) =>
      old.t != t || old.rest != rest || old.fill != fill || old.check != check;
}
