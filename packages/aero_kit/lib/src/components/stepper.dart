// AeroStepper: a number stepper, − value +.
//
// Installed by `aero add stepper`. Yours to edit.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// How an [AeroStepper] sits on the page.
enum AeroStepperVariant {
  /// A hairline capsule on the surface color.
  outline,

  /// A quiet tinted capsule, no border.
  filled,

  /// A frosted-glass capsule, for steppers over photos and maps.
  glass,
}

/// The capsule height, value text size and glyph size. The hit area of each
/// button never drops below the theme's touch target.
enum AeroStepperSize {
  sm(32, AeroTextSize.sm, 12),
  md(40, AeroTextSize.base, 14),
  lg(48, AeroTextSize.lg, 16);

  const AeroStepperSize(this.height, this.text, this.glyph);

  /// Visible capsule height at 1× text.
  final double height;
  final AeroTextSize text;

  /// Width of the − and + glyphs.
  final double glyph;
}

class _StepIntent extends Intent {
  const _StepIntent(this.steps);
  final int steps;
}

class _EdgeIntent extends Intent {
  const _EdgeIntent(this.last);
  final bool last;
}

/// A compact − value + control for small counts: passengers, nights, bags.
///
/// ```dart
/// AeroStepper(
///   value: adults,
///   min: 1,
///   max: 9,
///   onChanged: (v) => setState(() => adults = v),
///   semanticLabel: 'Adults',
/// )
/// ```
///
/// Tap − or + to step once. Hold either and it repeats after a short pause,
/// faster and faster, until you let go or it reaches a bound. Each button
/// dims and stops responding at its bound. The value rolls in from the
/// direction it moved, on a quick spring; under reduced motion it swaps in
/// place and the buttons don't shrink when pressed.
///
/// The stepper is one tab stop. Arrow keys step (up and the end-ward arrow
/// increase), Page Up and Page Down step by ten, Home and End jump to finite
/// bounds. Screen readers get a single adjustable node with increase and
/// decrease actions and hear the new value.
class AeroStepper extends StatefulWidget {
  const AeroStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = double.infinity,
    this.step = 1,
    this.fractionDigits = 0,
    this.format,
    this.variant = AeroStepperVariant.outline,
    this.size = AeroStepperSize.md,
    this.repeat = true,
    this.haptic = AeroHaptic.selection,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.className,
    this.style,
  }) : assert(step > 0, 'step must be positive.'),
       assert(max >= min, 'max must not be below min.');

  final double value;

  /// Called with the new value on every step. `null` disables the stepper.
  final ValueChanged<double>? onChanged;
  final double min;

  /// Defaults to no upper bound.
  final double max;
  final double step;

  /// Decimal places shown by the default format.
  final int fractionDigits;

  /// Turns the value into the text shown and read, e.g. `(v) => '${v.round()} nights'`.
  /// Defaults to the number with grouped thousands.
  final String Function(double value)? format;
  final AeroStepperVariant variant;
  final AeroStepperSize size;

  /// Hold a button to keep stepping.
  final bool repeat;

  /// Played on every step; reaching a bound plays `light`. [AeroHaptic.none]
  /// silences both.
  final AeroHaptic haptic;

  /// What the value counts, e.g. `Adults`.
  final String? semanticLabel;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Utility classes for the capsule: `bg-*`, `border`, `rounded-*`, `m-*`.
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroStepper> createState() => _AeroStepperState();
}

class _AeroStepperState extends State<AeroStepper> with TickerProviderStateMixin {
  /// 0 → the old value is showing, 1 → the new value has rolled in.
  late final AnimationController _roll = AnimationController.unbounded(vsync: this, value: 1);
  late final List<AnimationController> _press = [
    AnimationController.unbounded(vsync: this, value: 0),
    AnimationController.unbounded(vsync: this, value: 0),
  ];

  late double _live = widget.value;
  late String _to = _text(widget.value);
  String _from = '';
  int _dir = 1;

  Timer? _timer;
  int? _held; // -1 or 1 while a button is down
  int _repeats = 0;
  bool _focused = false;

  bool get _enabled => widget.onChanged != null;
  bool get _canDown => _enabled && _live > widget.min;
  bool get _canUp => _enabled && _live < widget.max;

  String _text(double v) => widget.format?.call(v) ?? AeroAnimatedNumber.groupDigits(v, widget.fractionDigits);

  static int _decimalsOf(double v) {
    if (!v.isFinite || v == v.roundToDouble()) return 0;
    final s = v.toString();
    final dot = s.indexOf('.');
    return dot < 0 || s.contains('e') ? 6 : math.min(10, s.length - dot - 1);
  }

  /// Removes float drift: 0.1 + 0.2 stays 0.3.
  double _clean(double v) {
    if (!v.isFinite) return v;
    final d = math.max(widget.fractionDigits, math.max(_decimalsOf(widget.step), _decimalsOf(widget.min)));
    return double.parse(v.toStringAsFixed(math.min(d, 10)));
  }

  @override
  void didUpdateWidget(AeroStepper old) {
    super.didUpdateWidget(old);
    _live = widget.value;
    final next = _text(widget.value);
    if (next != _to) {
      _from = _to;
      _to = next;
      _dir = widget.value >= old.value ? 1 : -1;
      _rollIn();
    }
    if (!_enabled) _release();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _roll.dispose();
    for (final c in _press) {
      c.dispose();
    }
    super.dispose();
  }

  void _rollIn() {
    if (aeroReduceMotion(context)) {
      _roll.value = 1;
      return;
    }
    // A new value always rolls in from the bottom of its travel; only the
    // spring carries over, so rapid steps stay quick.
    _roll.value = 0;
    _roll.springTo(1, AeroTheme.of(context).motion.snappy);
  }

  /// Moves by [steps] steps. Returns whether the value changed.
  bool _stepBy(int steps) => _setTo(_live + steps * widget.step);

  bool _setTo(double raw) {
    if (!_enabled) return false;
    final next = _clean(raw.clamp(widget.min, widget.max).toDouble());
    if (next == _live) return false;
    _live = next;
    final atBound = next <= widget.min || next >= widget.max;
    aeroHaptic(context, atBound && widget.haptic != AeroHaptic.none ? AeroHaptic.light : widget.haptic);
    widget.onChanged!(next);
    return true;
  }

  // ── Press and hold ──

  void _setPressed(int dir, bool pressed) {
    final c = _press[dir < 0 ? 0 : 1];
    if (!mounted) return;
    if (aeroReduceMotion(context)) {
      c.value = 0;
      return;
    }
    final m = AeroTheme.of(context).motion;
    c.springTo(pressed ? 1 : 0, pressed ? m.snappy : m.bouncy, velocity: c.velocity);
  }

  void _down(int dir) {
    if (!(dir < 0 ? _canDown : _canUp)) return;
    _release();
    _held = dir;
    _repeats = 0;
    _setPressed(dir, true);
    if (widget.repeat) _timer = Timer(const Duration(milliseconds: 400), _tick);
  }

  void _tick() {
    final dir = _held;
    if (!mounted || dir == null) return;
    if (!_stepBy(dir)) return _release();
    _repeats++;
    // Starts at ~150 ms between steps and speeds up to 40 ms.
    final ms = math.max(40, (170 * math.pow(0.88, _repeats)).round());
    _timer = Timer(Duration(milliseconds: ms), _tick);
  }

  void _up(int dir) {
    if (_held != dir) return;
    final repeated = _repeats > 0;
    _release();
    if (!repeated) _stepBy(dir);
  }

  void _release() {
    _timer?.cancel();
    _timer = null;
    final h = _held;
    _held = null;
    _repeats = 0;
    if (h != null) _setPressed(h, false);
  }

  // ── Build ──

  Size _measure(String text, TextStyle style, TextScaler scaler) {
    final p = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final s = p.size;
    p.dispose();
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final variant = widget.variant;
    final scaler = MediaQuery.textScalerOf(context);
    final onGlass = variant == AeroStepperVariant.glass;

    final s = resolveAeroStyle(
      context,
      base: switch (variant) {
        AeroStepperVariant.outline => const AeroStyle(
          background: AeroColor.surface,
          borderWidth: 1,
          borderColor: AeroColor.border,
          radius: AeroCorner.token(AeroRadius.full),
        ),
        AeroStepperVariant.filled => const AeroStyle(
          background: AeroColor.subtle,
          radius: AeroCorner.token(AeroRadius.full),
        ),
        AeroStepperVariant.glass => const AeroStyle(
          glass: AeroGlassMaterial.regular,
          radius: AeroCorner.token(AeroRadius.full),
        ),
      },
      className: widget.className,
      style: widget.style,
    );
    final radius = BorderRadius.circular(s.radius?.resolve(theme.radii) ?? 9999);

    final textStyle = theme.typography
        .textStyle(color: (s.foreground ?? AeroColor.foreground).resolve(c), size: widget.size.text)
        .copyWith(fontWeight: theme.typography.strongWeight, fontFeatures: const [FontFeature.tabularFigures()]);

    // Wide enough for the widest value it can show, so the control never
    // jumps as digits change.
    var valueW = 0.0;
    var textH = 0.0;
    for (final v in [widget.min, widget.max, _live]) {
      if (!v.isFinite) continue;
      final m = _measure(_text(v), textStyle, scaler);
      valueW = math.max(valueW, m.width);
      textH = math.max(textH, m.height);
    }
    final visH = math.max(widget.size.height, textH + 8);
    final hitH = math.max(theme.minTouchTarget, visH);
    final btnW = math.max(theme.minTouchTarget, visH);
    valueW = math.max(valueW + 8, visH * 0.6);

    Widget button(int dir) {
      final can = dir < 0 ? _canDown : _canUp;
      final glyph = AnimatedBuilder(
        animation: _press[dir < 0 ? 0 : 1],
        builder: (context, _) {
          final p = _press[dir < 0 ? 0 : 1].value;
          return Transform.scale(
            scale: 1 - 0.18 * p,
            child: AnimatedOpacity(
              opacity: can ? 1 : 0.32,
              duration: aeroReduceMotion(context) ? Duration.zero : theme.motion.fast,
              child: CustomPaint(
                size: Size.square(widget.size.glyph),
                painter: _GlyphPainter(
                  plus: dir > 0,
                  color: (onGlass ? c.foreground : c.accent),
                  stroke: widget.size == AeroStepperSize.lg ? 2.2 : 2,
                ),
              ),
            ),
          );
        },
      );
      return MouseRegion(
        cursor: can ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapDown: can ? (_) => _down(dir) : null,
          onTapUp: (_) => _up(dir),
          onTapCancel: _release,
          child: SizedBox(
            width: btnW,
            height: hitH,
            child: Center(child: glyph),
          ),
        ),
      );
    }

    final value = ClipRect(
      child: SizedBox(
        width: valueW,
        height: visH,
        child: AnimatedBuilder(
          animation: _roll,
          builder: (context, _) {
            final t = _roll.value;
            final travel = visH * 0.6;
            Widget label(String text, double dy, double opacity) => Transform.translate(
              offset: Offset(0, dy),
              child: Opacity(
                opacity: opacity.clamp(0.0, 1.0),
                child: Center(child: Text(text, style: textStyle, maxLines: 1, softWrap: false)),
              ),
            );
            if (t >= 1 || _from.isEmpty) return label(_to, (1 - t) * travel * _dir, 1);
            return Stack(
              fit: StackFit.expand,
              children: [label(_from, -t * travel * _dir, 1 - t * 1.6), label(_to, (1 - t) * travel * _dir, t * 1.4)],
            );
          },
        ),
      ),
    );

    final row = Row(mainAxisSize: MainAxisSize.min, children: [button(-1), value, button(1)]);

    Widget surface = s.glass != null
        ? AeroGlass(
            material: s.glass!,
            borderRadius: radius,
            tint: s.background == null || s.background == AeroColor.transparent ? null : s.background,
            shadow: s.elevation != null && s.elevation != AeroElevation.none,
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              color: s.background?.resolve(c),
              borderRadius: radius,
              border: (s.borderWidth ?? 0) > 0
                  ? Border.all(color: (s.borderColor ?? AeroColor.border).resolve(c), width: s.borderWidth!)
                  : null,
              boxShadow: s.elevation == null ? null : theme.shadow(s.elevation!),
            ),
          );
    // The focus ring follows the capsule, not the taller hit area.
    surface = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: _focused && _enabled
            ? Border.all(color: c.accent, width: 2, strokeAlign: BorderSide.strokeAlignOutside)
            : null,
      ),
      child: surface,
    );

    Widget control = Stack(
      children: [
        Positioned(left: 0, right: 0, top: (hitH - visH) / 2, height: visH, child: surface),
        row,
      ],
    );
    if (!_enabled) control = Opacity(opacity: 0.45, child: control);
    // The value and glyphs are drawn, not read: the node below says it all.
    control = ExcludeSemantics(child: control);

    final rtl = Directionality.of(context) == TextDirection.rtl;
    control = FocusableActionDetector(
      enabled: _enabled,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      onShowFocusHighlight: (f) => setState(() => _focused = f),
      shortcuts: <ShortcutActivator, Intent>{
        const SingleActivator(LogicalKeyboardKey.arrowUp): const _StepIntent(1),
        const SingleActivator(LogicalKeyboardKey.arrowDown): const _StepIntent(-1),
        SingleActivator(LogicalKeyboardKey.arrowRight): _StepIntent(rtl ? -1 : 1),
        SingleActivator(LogicalKeyboardKey.arrowLeft): _StepIntent(rtl ? 1 : -1),
        const SingleActivator(LogicalKeyboardKey.pageUp): const _StepIntent(10),
        const SingleActivator(LogicalKeyboardKey.pageDown): const _StepIntent(-10),
        const SingleActivator(LogicalKeyboardKey.home): const _EdgeIntent(false),
        const SingleActivator(LogicalKeyboardKey.end): const _EdgeIntent(true),
      },
      actions: <Type, Action<Intent>>{
        _StepIntent: CallbackAction<_StepIntent>(
          onInvoke: (i) {
            _stepBy(i.steps);
            return null;
          },
        ),
        _EdgeIntent: CallbackAction<_EdgeIntent>(
          onInvoke: (i) {
            final target = i.last ? widget.max : widget.min;
            if (target.isFinite) _setTo(target);
            return null;
          },
        ),
      },
      child: control,
    );

    final v = widget.value;
    final up = _clean(math.min(widget.max, v + widget.step));
    final down = _clean(math.max(widget.min, v - widget.step));
    control = Semantics(
      container: true,
      enabled: _enabled,
      label: widget.semanticLabel,
      value: _text(v),
      increasedValue: _canUp ? _text(up) : null,
      decreasedValue: _canDown ? _text(down) : null,
      onIncrease: _canUp ? () => _stepBy(1) : null,
      onDecrease: _canDown ? () => _stepBy(-1) : null,
      child: control,
    );

    final margin = s.margin?.resolve();
    if (margin != null) control = Padding(padding: margin, child: control);
    return control;
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter({required this.plus, required this.color, required this.stroke});

  final bool plus;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final cy = size.height / 2;
    final cx = size.width / 2;
    canvas.drawLine(Offset(0, cy), Offset(size.width, cy), paint);
    if (plus) canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), paint);
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.plus != plus || old.color != color || old.stroke != stroke;
}
