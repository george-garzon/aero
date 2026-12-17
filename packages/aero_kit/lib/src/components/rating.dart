// AeroRating: a star rating you tap or drag.
//
// Installed by `aero add rating`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/style.dart';
import '../core/theme.dart';

/// A row of stars showing or collecting a rating.
///
/// ```dart
/// AeroRating(
///   value: stars,
///   allowHalf: true,
///   onChanged: (v) => setState(() => stars = v),
///   semanticLabel: 'Hotel rating',
/// )
/// AeroRating(value: 4.3) // read-only: fills 4.3 stars exactly
/// ```
///
/// Tap a star, or drag across the row; each change plays a selection haptic
/// and the star that was reached pops on the theme's bouncy spring (no pop
/// under reduced motion). Screen readers get a slider with increase and
/// decrease actions; arrow keys, Home and End work when focused. With
/// [onChanged] null the rating is read-only and shows [value] to any
/// fraction.
class AeroRating extends StatefulWidget {
  const AeroRating({
    super.key,
    required this.value,
    this.onChanged,
    this.max = 5,
    this.allowHalf = false,
    this.size = 28,
    this.spacing = 4,
    this.color = AeroColor.warning,
    this.semanticLabel = 'Rating',
    this.haptic = AeroHaptic.selection,
    this.focusNode,
    this.autofocus = false,
  }) : assert(max > 0);

  /// From 0 to [max].
  final double value;

  /// `null` makes the rating read-only.
  final ValueChanged<double>? onChanged;

  /// How many stars.
  final int max;

  /// Pick in half stars.
  final bool allowHalf;

  /// The star size in logical pixels. The touch area is at least the
  /// theme's `minTouchTarget` tall.
  final double size;
  final double spacing;

  /// The filled star color.
  final AeroColor color;

  /// What screen readers call the slider.
  final String semanticLabel;

  /// Played for every change while tapping or dragging.
  final AeroHaptic haptic;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  State<AeroRating> createState() => _AeroRatingState();
}

class _AeroRatingState extends State<AeroRating> with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController.unbounded(vsync: this);
  int _popIndex = -1;
  bool _focused = false;

  bool get _enabled => widget.onChanged != null;
  double get _step => widget.allowHalf ? 0.5 : 1;

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  String _describe(double v) {
    final n = v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
    return '$n of ${widget.max} stars';
  }

  void _set(double v) {
    if (!_enabled) return;
    final next = v.clamp(_step, widget.max.toDouble());
    if (next == widget.value) return;
    aeroHaptic(context, widget.haptic);
    _popIndex = next.ceil() - 1;
    if (!aeroReduceMotion(context)) {
      // A kick from rest: the star swells, overshoots back and settles.
      _pop.value = 0;
      _pop.springTo(0, AeroTheme.of(context).motion.bouncy, velocity: 9);
    }
    widget.onChanged!(next);
  }

  double _valueAt(double dx, double width) {
    final slot = width / widget.max;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final x = (rtl ? width - dx : dx).clamp(0.0, width - 0.01);
    final index = (x / slot).floor();
    final within = (x - index * slot) / slot;
    if (widget.allowHalf && within < 0.5) return index + 0.5;
    return index + 1.0;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (!_enabled || (e is! KeyDownEvent && e is! KeyRepeatEvent)) return KeyEventResult.ignored;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final k = e.logicalKey;
    double? next;
    if (k == LogicalKeyboardKey.arrowUp || k == (rtl ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight)) {
      next = widget.value + _step;
    } else if (k == LogicalKeyboardKey.arrowDown ||
        k == (rtl ? LogicalKeyboardKey.arrowRight : LogicalKeyboardKey.arrowLeft)) {
      next = widget.value - _step;
    } else if (k == LogicalKeyboardKey.home) {
      next = _step;
    } else if (k == LogicalKeyboardKey.end) {
      next = widget.max.toDouble();
    }
    if (next == null) return KeyEventResult.ignored;
    _set(next);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final fill = widget.color.resolve(c);
    final empty = c.border;
    final slot = widget.size + widget.spacing;
    final width = slot * widget.max;
    final height = math.max(widget.size, theme.minTouchTarget);
    final shown = _enabled ? (widget.value / _step).round() * _step : widget.value.clamp(0.0, widget.max.toDouble());

    Widget stars = AnimatedBuilder(
      animation: _pop,
      builder: (context, _) => CustomPaint(
        size: Size(width, height),
        painter: _StarsPainter(
          count: widget.max,
          value: shown,
          starSize: widget.size,
          slot: slot,
          fill: fill,
          empty: empty,
          popIndex: _popIndex,
          pop: _pop.value,
          rtl: Directionality.of(context) == TextDirection.rtl,
        ),
      ),
    );

    if (_enabled) {
      stars = GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        // A drag counts from where the finger landed, not where it crossed the slop.
        dragStartBehavior: DragStartBehavior.down,
        onTapDown: (d) => _set(_valueAt(d.localPosition.dx, width)),
        onHorizontalDragStart: (d) => _set(_valueAt(d.localPosition.dx, width)),
        onHorizontalDragUpdate: (d) => _set(_valueAt(d.localPosition.dx, width)),
        child: stars,
      );
      stars = Focus(
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        onKeyEvent: _onKey,
        onFocusChange: (f) => setState(() => _focused = f),
        child: MouseRegion(cursor: SystemMouseCursors.click, child: stars),
      );
      stars = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(theme.radii.md),
          border: _focused ? Border.all(color: c.accent, width: 2, strokeAlign: BorderSide.strokeAlignOutside) : null,
        ),
        child: stars,
      );
    }

    final canUp = _enabled && widget.value < widget.max;
    final canDown = _enabled && widget.value > _step;
    return Semantics(
      container: true,
      slider: true,
      readOnly: !_enabled,
      enabled: _enabled,
      label: widget.semanticLabel,
      value: _describe(shown),
      increasedValue: canUp ? _describe(math.min(widget.max.toDouble(), shown + _step)) : null,
      decreasedValue: canDown ? _describe(math.max(_step, shown - _step)) : null,
      onIncrease: canUp ? () => _set(shown + _step) : null,
      onDecrease: canDown ? () => _set(shown - _step) : null,
      child: ExcludeSemantics(child: stars),
    );
  }
}

class _StarsPainter extends CustomPainter {
  _StarsPainter({
    required this.count,
    required this.value,
    required this.starSize,
    required this.slot,
    required this.fill,
    required this.empty,
    required this.popIndex,
    required this.pop,
    required this.rtl,
  });

  final int count;
  final double value;
  final double starSize;
  final double slot;
  final Color fill;
  final Color empty;
  final int popIndex;
  final double pop;
  final bool rtl;

  static Path star(double size) {
    final path = Path();
    final c = Offset(size / 2, size / 2 + size * 0.04);
    final outer = size * 0.5;
    final inner = outer * 0.45;
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outer : inner;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = c + Offset(math.cos(a) * r, math.sin(a) * r);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final shape = star(starSize);
    final top = (size.height - starSize) / 2;
    final emptyPaint = Paint()..color = empty;
    final fillPaint = Paint()..color = fill;
    final edge = Paint()
      ..color = fill.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeJoin = StrokeJoin.round;
    for (var i = 0; i < count; i++) {
      final slotIndex = rtl ? count - 1 - i : i;
      final left = slotIndex * slot + (slot - starSize) / 2;
      final amount = (value - i).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(left, top);
      if (i == popIndex && pop != 0) {
        final s = (1 + pop).clamp(0.7, 1.6);
        canvas.translate(starSize / 2, starSize / 2);
        canvas.scale(s);
        canvas.translate(-starSize / 2, -starSize / 2);
      }
      canvas.drawPath(shape, emptyPaint);
      if (amount > 0) {
        canvas.save();
        final w = starSize * amount;
        canvas.clipRect(rtl ? Rect.fromLTWH(starSize - w, 0, w, starSize) : Rect.fromLTWH(0, 0, w, starSize));
        canvas.drawPath(shape, fillPaint);
        canvas.restore();
        if (amount < 1) canvas.drawPath(shape, edge);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_StarsPainter old) =>
      old.value != value ||
      old.pop != pop ||
      old.popIndex != popIndex ||
      old.fill != fill ||
      old.empty != empty ||
      old.count != count ||
      old.starSize != starSize ||
      old.slot != slot ||
      old.rtl != rtl;
}
