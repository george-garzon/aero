// AeroSlider and AeroRangeSlider.
//
// Installed by `aero add slider`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// Track thickness and thumb diameter. The hit area never drops below the
/// theme's touch target, whatever the visible size.
enum AeroSliderSize {
  sm(4, 22),
  md(6, 28),
  lg(10, 32);

  const AeroSliderSize(this.track, this.thumb);

  /// Track thickness.
  final double track;

  /// Visible thumb diameter.
  final double thumb;
}

/// Picks one value from a continuous or stepped range.
///
/// Tap the track and the thumb springs there; drag from anywhere on the
/// track and it follows the finger. Inside a vertical scroll view a mostly
/// sideways drag goes to the slider, not the list. With [divisions] the value
/// snaps to steps, the thumb clicks into each one, tick marks show on the
/// track and every step plays [haptic]; reaching either end plays a slightly
/// stronger tap.
///
/// ```dart
/// AeroSlider(
///   value: volume,
///   onChanged: (v) => setState(() => volume = v),
///   semanticLabel: 'Volume',
/// )
/// ```
///
/// With [glass] the thumb swells into a thin glass lens while it is dragged,
/// like the `AeroSwitch` knob; at rest it is a plain solid thumb.
class AeroSlider extends StatelessWidget {
  const AeroSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.showTicks = true,
    this.size = AeroSliderSize.md,
    this.glass = false,
    this.haptic = AeroHaptic.selection,
    this.activeColor = AeroColor.accent,
    this.semanticLabel,
    this.semanticFormatter,
    this.focusNode,
    this.autofocus = false,
    this.className,
    this.style,
  })  : assert(max > min, 'max must be greater than min.'),
        assert(divisions == null || divisions > 0, 'divisions must be positive.');

  final double value;

  /// Called on every change while dragging, tapping or using keys. `null`
  /// disables the slider.
  final ValueChanged<double>? onChanged;

  /// Called once when an interaction begins and ends: persist on end.
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double>? onChangeEnd;
  final double min;
  final double max;

  /// Number of steps between [min] and [max]. `null` is continuous.
  final int? divisions;

  /// Draw a dot per step when there is room (at least 6 px apart).
  final bool showTicks;
  final AeroSliderSize size;

  /// The thumb turns into a thin glass lens while dragged.
  final bool glass;

  /// Played on each step (stepped sliders only); ends play `light`.
  /// [AeroHaptic.none] silences both.
  final AeroHaptic haptic;

  /// The filled part of the track.
  final AeroColor activeColor;

  /// What the slider sets, e.g. `Volume`.
  final String? semanticLabel;

  /// How screen readers read a value. Defaults to a percentage for 0 to 1,
  /// otherwise the number.
  final String Function(double value)? semanticFormatter;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Utility classes for the box around the slider: `m-*`, `p-*`, `w-*`.
  final String? className;
  final AeroStyle? style;

  @override
  Widget build(BuildContext context) {
    final on = onChanged;
    return _SliderCore(
      className: className,
      style: style,
      values: [value],
      min: min,
      max: max,
      divisions: divisions,
      showTicks: showTicks,
      size: size,
      glass: glass,
      haptic: haptic,
      activeColor: activeColor,
      labels: [semanticLabel],
      formatter: semanticFormatter,
      focusNodes: [focusNode],
      autofocus: autofocus,
      minSeparation: 0,
      onChanged: on == null ? null : (v) => on(v[0]),
      onChangeStart: onChangeStart == null ? null : (v) => onChangeStart!(v[0]),
      onChangeEnd: onChangeEnd == null ? null : (v) => onChangeEnd!(v[0]),
    );
  }
}

/// Picks a range with two thumbs that can't cross.
///
/// Behaves like [AeroSlider]: tap the track and the nearer thumb springs
/// there; drag from anywhere and the nearer thumb follows. When both thumbs
/// sit on the same spot, the direction of the drag decides which one moves.
/// Each thumb is its own tab stop and its own adjustable node for screen
/// readers.
///
/// ```dart
/// AeroRangeSlider(
///   start: low,
///   end: high,
///   min: 0,
///   max: 1000,
///   divisions: 20,
///   onChanged: (s, e) => setState(() { low = s; high = e; }),
///   semanticLabel: 'Price',
/// )
/// ```
class AeroRangeSlider extends StatelessWidget {
  const AeroRangeSlider({
    super.key,
    required this.start,
    required this.end,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.minSeparation = 0,
    this.showTicks = true,
    this.size = AeroSliderSize.md,
    this.glass = false,
    this.haptic = AeroHaptic.selection,
    this.activeColor = AeroColor.accent,
    this.semanticLabel,
    this.startSemanticLabel = 'minimum',
    this.endSemanticLabel = 'maximum',
    this.semanticFormatter,
    this.autofocus = false,
    this.className,
    this.style,
  })  : assert(max > min, 'max must be greater than min.'),
        assert(start <= end, 'start must not be after end.'),
        assert(divisions == null || divisions > 0, 'divisions must be positive.');

  final double start;
  final double end;

  /// `null` disables the slider.
  final void Function(double start, double end)? onChanged;
  final void Function(double start, double end)? onChangeStart;
  final void Function(double start, double end)? onChangeEnd;
  final double min;
  final double max;
  final int? divisions;

  /// The smallest gap allowed between the thumbs, in value units.
  final double minSeparation;
  final bool showTicks;
  final AeroSliderSize size;
  final bool glass;
  final AeroHaptic haptic;
  final AeroColor activeColor;

  /// What the range filters, e.g. `Price`. Each thumb is read as
  /// `Price, minimum` and `Price, maximum`.
  final String? semanticLabel;
  final String startSemanticLabel;
  final String endSemanticLabel;
  final String Function(double value)? semanticFormatter;

  /// Focus the start thumb when first built.
  final bool autofocus;

  /// Utility classes for the box around the slider: `m-*`, `p-*`, `w-*`.
  final String? className;
  final AeroStyle? style;

  String _label(String part) => semanticLabel == null ? part : '$semanticLabel, $part';

  @override
  Widget build(BuildContext context) {
    final on = onChanged;
    return _SliderCore(
      className: className,
      style: style,
      values: [start, end],
      min: min,
      max: max,
      divisions: divisions,
      showTicks: showTicks,
      size: size,
      glass: glass,
      haptic: haptic,
      activeColor: activeColor,
      labels: [_label(startSemanticLabel), _label(endSemanticLabel)],
      formatter: semanticFormatter,
      focusNodes: const [null, null],
      autofocus: autofocus,
      minSeparation: minSeparation,
      onChanged: on == null ? null : (v) => on(v[0], v[1]),
      onChangeStart: onChangeStart == null ? null : (v) => onChangeStart!(v[0], v[1]),
      onChangeEnd: onChangeEnd == null ? null : (v) => onChangeEnd!(v[0], v[1]),
    );
  }
}

// ── Implementation ─────────────────────────────────────────────────────────

/// A horizontal drag that claims the pointer after half the usual slop, so a
/// slightly diagonal swipe moves the slider instead of the surrounding list.
class _SliderDragRecognizer extends HorizontalDragGestureRecognizer {
  _SliderDragRecognizer({super.debugOwner});

  @override
  bool hasSufficientGlobalDistanceToAccept(PointerDeviceKind pointerDeviceKind, double? deviceTouchSlop) {
    return globalDistanceMoved.abs() > computeHitSlop(pointerDeviceKind, gestureSettings) / 2;
  }
}

enum _Key { less, more, pageLess, pageMore, first, last }

class _KeyIntent extends Intent {
  const _KeyIntent(this.key);
  final _Key key;
}

class _SliderCore extends StatefulWidget {
  const _SliderCore({
    required this.values,
    required this.min,
    required this.max,
    required this.divisions,
    required this.showTicks,
    required this.size,
    required this.glass,
    required this.haptic,
    required this.activeColor,
    required this.labels,
    required this.formatter,
    required this.focusNodes,
    required this.autofocus,
    required this.minSeparation,
    required this.onChanged,
    required this.onChangeStart,
    required this.onChangeEnd,
    required this.className,
    required this.style,
  });

  final String? className;
  final AeroStyle? style;
  final List<double> values;
  final double min;
  final double max;
  final int? divisions;
  final bool showTicks;
  final AeroSliderSize size;
  final bool glass;
  final AeroHaptic haptic;
  final AeroColor activeColor;
  final List<String?> labels;
  final String Function(double)? formatter;
  final List<FocusNode?> focusNodes;
  final bool autofocus;
  final double minSeparation;
  final ValueChanged<List<double>>? onChanged;
  final ValueChanged<List<double>>? onChangeStart;
  final ValueChanged<List<double>>? onChangeEnd;

  @override
  State<_SliderCore> createState() => _SliderCoreState();
}

class _SliderCoreState extends State<_SliderCore> with TickerProviderStateMixin {
  // Thumb positions as fractions of the track, and how "held" each thumb is.
  late final List<AnimationController> _pos = [
    for (final v in widget.values) AnimationController.unbounded(vsync: this, value: _frac(v)),
  ];
  late final List<AnimationController> _hold = [
    for (final _ in widget.values) AnimationController.unbounded(vsync: this, value: 0),
  ];
  late final List<double> _live = List.of(widget.values);
  late final List<bool> _focused = [for (final _ in widget.values) false];

  int? _drag;
  bool _pick = false; // overlapping range thumbs: the first move decides
  double _grab = 0;
  double _width = 0;
  bool _active = true;

  int get _n => widget.values.length;
  bool get _enabled => widget.onChanged != null;
  double get _range => widget.max - widget.min;
  bool get _rtl => Directionality.of(context) == TextDirection.rtl;

  double get _step => widget.divisions != null ? _range / widget.divisions! : _range / 20;
  double get _bigStep =>
      widget.divisions != null ? _step * math.max(1, (widget.divisions! / 5).round()) : _range / 5;

  double _frac(double v) => ((v - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);

  double _snap(double v) {
    final c = v.clamp(widget.min, widget.max).toDouble();
    final d = widget.divisions;
    if (d == null) return c;
    final s = _range / d;
    return (widget.min + ((c - widget.min) / s).round() * s).clamp(widget.min, widget.max).toDouble();
  }

  double _constrain(int i, double v) {
    if (_n == 2) {
      v = i == 0 ? math.min(v, _live[1] - widget.minSeparation) : math.max(v, _live[0] + widget.minSeparation);
    }
    return v.clamp(widget.min, widget.max).toDouble();
  }

  String _fmt(double v) {
    if (widget.formatter != null) return widget.formatter!(v);
    if (widget.min == 0 && widget.max == 1) return '${(v * 100).round()}%';
    return v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);
  }

  @override
  void didUpdateWidget(_SliderCore old) {
    super.didUpdateWidget(old);
    final bounds = old.min != widget.min || old.max != widget.max;
    for (var i = 0; i < _n; i++) {
      if (_drag == i) continue;
      _live[i] = widget.values[i];
      if (bounds || old.values[i] != widget.values[i]) _settle(i);
    }
  }

  @override
  void activate() {
    super.activate();
    _active = true;
  }

  @override
  void deactivate() {
    _active = false;
    super.deactivate();
  }

  @override
  void dispose() {
    for (final c in [..._pos, ..._hold]) {
      c.dispose();
    }
    super.dispose();
  }

  void _settle(int i, {bool quick = false}) {
    if (!_active) return;
    final target = _frac(_drag == i ? _live[i] : widget.values[i]);
    if (aeroReduceMotion(context)) {
      _pos[i].value = target;
      return;
    }
    final motion = AeroTheme.of(context).motion;
    _pos[i].springTo(target, quick ? motion.snappy : motion.smooth, velocity: _pos[i].velocity);
  }

  void _setHeld(int i, bool held) {
    if (!_active) return;
    if (aeroReduceMotion(context)) {
      // No swell: the lens simply appears and disappears.
      _hold[i].value = held && widget.glass ? 1 : 0;
      return;
    }
    final motion = AeroTheme.of(context).motion;
    _hold[i].springTo(held ? 1 : 0, held ? motion.snappy : motion.bouncy, velocity: _hold[i].velocity);
  }

  /// Sets thumb [i] to [raw] (snapped and kept in order). Returns whether it changed.
  bool _change(int i, double raw) {
    if (!_enabled) return false;
    final v = _constrain(i, _snap(raw));
    if (v == _live[i]) return false;
    _live[i] = v;
    if (v <= widget.min || v >= widget.max) {
      aeroHaptic(context, widget.haptic == AeroHaptic.none ? AeroHaptic.none : AeroHaptic.light);
    } else if (widget.divisions != null) {
      aeroHaptic(context, widget.haptic);
    }
    widget.onChanged!(List.of(_live));
    return true;
  }

  // ── Geometry ──

  double get _r => widget.size.thumb / 2;
  double get _usable => math.max(1, _width - widget.size.thumb);
  double _xOf(double f) => _r + (_rtl ? 1 - f : f) * _usable;
  double _fracAt(double x) {
    final f = ((x - _r) / _usable).clamp(0.0, 1.0);
    return _rtl ? 1 - f : f;
  }

  double _valueAt(double x) => widget.min + _fracAt(x) * _range;

  /// The thumb a touch at [x] should move, or null when overlapping thumbs
  /// were touched directly and the drag direction must decide.
  int? _thumbFor(double x, {required bool allowPick}) {
    if (_n == 1) return 0;
    final x0 = _xOf(_pos[0].value.clamp(0.0, 1.0));
    final x1 = _xOf(_pos[1].value.clamp(0.0, 1.0));
    if ((x0 - x1).abs() < 0.5) {
      final hit = math.max(AeroTheme.of(context).minTouchTarget, widget.size.thumb) / 2;
      if (allowPick && (x - x0).abs() <= hit) return null;
      return _fracAt(x) > _frac(_live[0]) ? 1 : 0;
    }
    return (x - x0).abs() <= (x - x1).abs() ? 0 : 1;
  }

  // ── Gestures ──

  void _onDragStart(DragStartDetails d) {
    if (!_enabled) return;
    final x = d.localPosition.dx;
    final i = _thumbFor(x, allowPick: true);
    widget.onChangeStart?.call(List.of(_live));
    if (i == null) {
      _pick = true;
      _drag = 0;
      _grab = _xOf(_pos[0].value) - x;
      return;
    }
    _begin(i, x);
  }

  void _begin(int i, double x) {
    _drag = i;
    _pick = false;
    final thumbX = _xOf(_pos[i].value.clamp(0.0, 1.0));
    final hit = math.max(AeroTheme.of(context).minTouchTarget, widget.size.thumb) / 2;
    final onThumb = (thumbX - x).abs() <= hit;
    // On the thumb, keep the finger's offset from its center; elsewhere, jump.
    _grab = onThumb ? thumbX - x : 0;
    _pos[i].stop();
    _setHeld(i, true);
    if (!onThumb) _dragTo(x);
  }

  void _onDragUpdate(DragUpdateDetails d) {
    if (_drag == null) return;
    if (_pick) {
      final dx = _rtl ? -d.delta.dx : d.delta.dx;
      if (dx == 0) return;
      _begin(dx > 0 ? 1 : 0, d.localPosition.dx - d.delta.dx);
    }
    _dragTo(d.localPosition.dx);
  }

  void _dragTo(double x) {
    final i = _drag!;
    _change(i, _valueAt(x + _grab));
    if (widget.divisions == null) {
      // Continuous: the thumb sits under the finger, stopped by the other thumb.
      _pos[i].value = _frac(_constrain(i, _valueAt(x + _grab)));
    } else {
      // Stepped: the thumb clicks into each step on a quick spring.
      _settle(i, quick: true);
    }
  }

  void _onDragEnd() {
    final i = _drag;
    if (i == null) return;
    _drag = null;
    if (_pick) {
      _pick = false;
      widget.onChangeEnd?.call(List.of(_live));
      return;
    }
    _setHeld(i, false);
    widget.onChangeEnd?.call(List.of(_live));
    _live[i] = widget.values[i];
    _settle(i, quick: true);
  }

  void _onTapUp(TapUpDetails d) {
    if (!_enabled) return;
    final i = _thumbFor(d.localPosition.dx, allowPick: false)!;
    widget.onChangeStart?.call(List.of(_live));
    _change(i, _valueAt(d.localPosition.dx));
    widget.onChangeEnd?.call(List.of(_live));
  }

  void _onKey(int i, _Key key) {
    if (!_enabled) return;
    // Arrow keys follow the visual direction; Page and Home/End don't.
    final towardEnd = _rtl ? -1.0 : 1.0;
    final target = switch (key) {
      _Key.less => _live[i] - _step * towardEnd,
      _Key.more => _live[i] + _step * towardEnd,
      _Key.pageLess => _live[i] - _bigStep,
      _Key.pageMore => _live[i] + _bigStep,
      _Key.first => widget.min,
      _Key.last => widget.max,
    };
    _nudge(i, target);
  }

  void _nudge(int i, double target) {
    widget.onChangeStart?.call(List.of(_live));
    _change(i, target);
    widget.onChangeEnd?.call(List.of(_live));
  }

  // ── Build ──

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final thumb = widget.size.thumb;
    final h = math.max(theme.minTouchTarget, thumb + 8);
    final hit = math.max(theme.minTouchTarget, thumb);

    final slider = LayoutBuilder(builder: (context, constraints) {
      _width = constraints.hasBoundedWidth ? constraints.maxWidth : 240;
      final w = _width;

      final track = AnimatedBuilder(
        animation: Listenable.merge(_pos),
        builder: (context, _) => CustomPaint(
          size: Size(w, h),
          painter: _TrackPainter(
            xs: [for (final p in _pos) _xOf(p.value.clamp(0.0, 1.0))],
            rtl: _rtl,
            thickness: widget.size.track,
            active: widget.activeColor.resolve(theme.colors),
            inactive: theme.colors.subtle,
            tickOn: theme.colors.onAccent.withValues(alpha: 0.6),
            tickOff: theme.colors.muted.withValues(alpha: 0.45),
            ticks: widget.showTicks && widget.divisions != null && _usable / widget.divisions! >= 6
                ? [for (var k = 0; k <= widget.divisions!; k++) _r + k * _usable / widget.divisions!]
                : const [],
          ),
        ),
      );

      final thumbs = [
        for (var i = 0; i < _n; i++)
          AnimatedBuilder(
            animation: _pos[i],
            builder: (context, child) => Positioned(
              left: _xOf(_pos[i].value.clamp(0.0, 1.0)) - hit / 2,
              top: (h - hit) / 2,
              width: hit,
              height: hit,
              child: child!,
            ),
            child: _thumbNode(i, theme, hit),
          ),
      ];

      Widget body = SizedBox(
        width: w,
        height: h,
        child: Stack(clipBehavior: Clip.none, children: [Positioned.fill(child: track), ...thumbs]),
      );

      body = RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        gestures: _enabled
            ? <Type, GestureRecognizerFactory>{
                _SliderDragRecognizer: GestureRecognizerFactoryWithHandlers<_SliderDragRecognizer>(
                  () => _SliderDragRecognizer(debugOwner: this),
                  (r) => r
                    ..dragStartBehavior = DragStartBehavior.down
                    ..onStart = _onDragStart
                    ..onUpdate = _onDragUpdate
                    ..onEnd = ((_) => _onDragEnd())
                    ..onCancel = _onDragEnd,
                ),
                TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                  () => TapGestureRecognizer(debugOwner: this),
                  (r) => r..onTapUp = _onTapUp,
                ),
              }
            : const {},
        child: MouseRegion(cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic, child: body),
      );

      return Opacity(opacity: _enabled ? 1 : 0.45, child: body);
    });

    final s = resolveAeroStyle(context, className: widget.className, style: widget.style);
    return identical(s, AeroStyle.empty) ? slider : buildAeroBox(context, s, child: slider);
  }

  Widget _thumbNode(int i, AeroThemeData theme, double hit) {
    final v = widget.values[i];
    final up = _constrain(i, _snap(v + _step));
    final down = _constrain(i, _snap(v - _step));
    return Semantics(
      container: true,
      slider: true,
      enabled: _enabled,
      label: widget.labels[i],
      value: _fmt(v),
      increasedValue: _fmt(up),
      decreasedValue: _fmt(down),
      onIncrease: _enabled && up != v ? () => _nudge(i, _live[i] + _step) : null,
      onDecrease: _enabled && down != v ? () => _nudge(i, _live[i] - _step) : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        focusNode: widget.focusNodes[i],
        autofocus: widget.autofocus && i == 0,
        onShowFocusHighlight: (f) => setState(() => _focused[i] = f),
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.arrowLeft): _KeyIntent(_Key.less),
          SingleActivator(LogicalKeyboardKey.arrowRight): _KeyIntent(_Key.more),
          SingleActivator(LogicalKeyboardKey.arrowDown): _KeyIntent(_Key.pageLess),
          SingleActivator(LogicalKeyboardKey.arrowUp): _KeyIntent(_Key.pageMore),
          SingleActivator(LogicalKeyboardKey.pageDown): _KeyIntent(_Key.pageLess),
          SingleActivator(LogicalKeyboardKey.pageUp): _KeyIntent(_Key.pageMore),
          SingleActivator(LogicalKeyboardKey.home): _KeyIntent(_Key.first),
          SingleActivator(LogicalKeyboardKey.end): _KeyIntent(_Key.last),
        },
        actions: <Type, Action<Intent>>{
          _KeyIntent: CallbackAction<_KeyIntent>(onInvoke: (k) {
            _onKey(i, k.key);
            return null;
          }),
        },
        child: SizedBox.square(
          dimension: hit,
          child: Center(
            child: AnimatedBuilder(
              animation: _hold[i],
              builder: (context, _) => _thumbVisual(i, theme),
            ),
          ),
        ),
      ),
    );
  }

  Widget _thumbVisual(int i, AeroThemeData theme) {
    final c = theme.colors;
    final d = widget.size.thumb;
    final held = _hold[i].value.clamp(0.0, 1.2);
    final reduce = aeroReduceMotion(context);
    final lens = widget.glass && held > 0.02;
    final scale = reduce ? 1.0 : (widget.glass ? 1 + 0.3 * held : 1 + 0.08 * held);
    final radius = BorderRadius.circular(d);

    return Transform.scale(
      scale: scale,
      child: SizedBox(
        // The lens stretches sideways a little, like a drop of water.
        width: d + (widget.glass ? 8 * held.clamp(0.0, 1.0) : 0),
        height: d,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (lens) AeroGlass(material: AeroGlassMaterial.clear, borderRadius: radius, shadow: false),
            Opacity(
              opacity: lens ? (1 - 0.8 * held).clamp(0.0, 1.0) : 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.isDark ? c.foreground : c.surface,
                  borderRadius: radius,
                  boxShadow: theme.shadow(AeroElevation.md),
                  border: Border.all(color: c.border, width: 0.5),
                ),
              ),
            ),
            if (_focused[i] && _enabled)
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: c.accent, width: 2, strokeAlign: BorderSide.strokeAlignOutside),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TrackPainter extends CustomPainter {
  _TrackPainter({
    required this.xs,
    required this.rtl,
    required this.thickness,
    required this.active,
    required this.inactive,
    required this.tickOn,
    required this.tickOff,
    required this.ticks,
  });

  final List<double> xs;
  final bool rtl;
  final double thickness;
  final Color active;
  final Color inactive;
  final Color tickOn;
  final Color tickOff;
  final List<double> ticks;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final r = Radius.circular(thickness / 2);
    canvas.drawRRect(
      RRect.fromLTRBR(0, cy - thickness / 2, size.width, cy + thickness / 2, r),
      Paint()..color = inactive,
    );
    final (a, b) = xs.length == 2
        ? (math.min(xs[0], xs[1]), math.max(xs[0], xs[1]))
        : (rtl ? (xs[0], size.width) : (0.0, xs[0]));
    canvas.drawRRect(
      RRect.fromLTRBR(a, cy - thickness / 2, math.max(a, b), cy + thickness / 2, r),
      Paint()..color = active,
    );
    if (ticks.isEmpty) return;
    final dot = math.max(1.0, math.min(thickness - 2, 4) / 2);
    for (final x in ticks) {
      final x2 = rtl ? size.width - x : x;
      canvas.drawCircle(Offset(x2, cy), dot, Paint()..color = x2 >= a && x2 <= b ? tickOn : tickOff);
    }
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.rtl != rtl ||
      old.thickness != thickness ||
      old.active != active ||
      old.inactive != inactive ||
      old.tickOn != tickOn ||
      old.tickOff != tickOff ||
      old.ticks.length != ticks.length ||
      (ticks.isNotEmpty && old.ticks.last != ticks.last) ||
      old.xs.length != xs.length ||
      [for (var i = 0; i < xs.length; i++) old.xs[i] != xs[i]].any((d) => d);
}
