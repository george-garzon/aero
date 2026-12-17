// Aero motion and interaction primitives.
//
// Every animation here is interruptible (springs keep their velocity when
// retargeted) and respects reduced motion.
//
// Part of the Aero core. Copied into your project by `aero init`; yours to edit.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'style.dart';
import 'theme.dart';

/// Haptic feedback a component may play when activated. Off unless asked for.
enum AeroHaptic { none, selection, light, medium, heavy }

/// Plays [haptic] on iOS and Android when the theme allows haptics.
void aeroHaptic(BuildContext context, AeroHaptic haptic) {
  if (haptic == AeroHaptic.none || kIsWeb) return;
  final theme = AeroTheme.of(context);
  if (!theme.hapticsEnabled) return;
  if (theme.platform != TargetPlatform.iOS && theme.platform != TargetPlatform.android) return;
  switch (haptic) {
    case AeroHaptic.selection:
      HapticFeedback.selectionClick();
    case AeroHaptic.light:
      HapticFeedback.lightImpact();
    case AeroHaptic.medium:
      HapticFeedback.mediumImpact();
    case AeroHaptic.heavy:
      HapticFeedback.heavyImpact();
    case AeroHaptic.none:
      break;
  }
}

/// Moves this controller to [target] on [spring], starting from its current
/// value and [velocity], so a running animation is retargeted, not restarted.
extension AeroSpringController on AnimationController {
  TickerFuture springTo(double target, SpringDescription spring, {double velocity = 0}) {
    return animateWith(SpringSimulation(spring, value, target, velocity,
        tolerance: const Tolerance(distance: 0.0005, velocity: 0.01)));
  }
}

// ── Interaction state ─────────────────────────────────────────────────────

/// The interaction states of the nearest [AeroPressable]. `AeroBox` and
/// `AeroText` read it, so `pressed:bg-subtle` works on anything inside one.
class AeroInteraction extends InheritedWidget {
  const AeroInteraction({super.key, required this.states, required super.child});

  final Set<AeroState> states;

  static Set<AeroState> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AeroInteraction>()?.states ?? const {};

  @override
  bool updateShouldNotify(AeroInteraction old) => !setEquals(old.states, states);
}

// ── Pressable ─────────────────────────────────────────────────────────────

/// Makes anything pressable: spring press feedback, hover and keyboard focus,
/// Enter/Space activation, a visible focus ring, semantics and opt-in haptics.
///
/// The child is scaled while held. Reduced motion keeps every behaviour but
/// the scale.
class AeroPressable extends StatefulWidget {
  const AeroPressable({
    super.key,
    required this.child,
    this.onPressed,
    this.onLongPress,
    this.scale,
    this.haptic = AeroHaptic.none,
    this.semanticLabel,
    this.semanticHint,
    this.isButton = true,
    this.selected,
    this.toggled,
    this.checked,
    this.focusNode,
    this.autofocus = false,
    this.focusRadius,
    this.showFocusRing = true,
    this.cursor = SystemMouseCursors.click,
  });

  final Widget child;

  /// `null` disables the pressable: no feedback, no semantics actions.
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;

  /// Scale while held. Defaults to the theme's `motion.pressScale`; pass 1 to turn it off.
  final double? scale;
  final AeroHaptic haptic;
  final String? semanticLabel;
  final String? semanticHint;

  /// Announce as a button. Set false when the parent provides the role.
  final bool isButton;

  /// Announces and exposes `selected:` styles.
  final bool? selected;

  /// On/off state for switches; announced as a toggle.
  final bool? toggled;

  /// Checked state for checkboxes and radio-like choices.
  final bool? checked;
  final FocusNode? focusNode;
  final bool autofocus;

  /// The corner radius of the focus ring. Defaults to the theme's `md` radius.
  final BorderRadius? focusRadius;
  final bool showFocusRing;
  final MouseCursor cursor;

  bool get enabled => onPressed != null || onLongPress != null;

  @override
  State<AeroPressable> createState() => _AeroPressableState();
}

class _AeroPressableState extends State<AeroPressable> with SingleTickerProviderStateMixin {
  late final AnimationController _scale = AnimationController.unbounded(vsync: this, value: 1);
  bool _pressed = false;
  bool _hovered = false;
  bool _focused = false;

  @override
  void didUpdateWidget(AeroPressable old) {
    super.didUpdateWidget(old);
    if (!widget.enabled && _pressed) _setPressed(false);
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  void _setPressed(bool pressed) {
    if (_pressed == pressed) return;
    setState(() => _pressed = pressed);
    final theme = AeroTheme.of(context);
    final target = pressed ? (widget.scale ?? theme.motion.pressScale) : 1.0;
    if (aeroReduceMotion(context)) {
      _scale.value = 1;
      return;
    }
    _scale.springTo(target, pressed ? theme.motion.snappy : theme.motion.bouncy,
        velocity: _scale.velocity);
  }

  void _activate() {
    if (widget.onPressed == null) return;
    aeroHaptic(context, widget.haptic);
    widget.onPressed!();
  }

  void _activateFromKeyboard() {
    if (widget.onPressed == null) return;
    // A brief press so keyboard users see the same feedback.
    _setPressed(true);
    Timer(const Duration(milliseconds: 90), () {
      if (mounted) _setPressed(false);
    });
    _activate();
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final enabled = widget.enabled;
    final states = <AeroState>{
      if (_pressed) AeroState.pressed,
      if (_hovered && enabled) AeroState.hovered,
      if (_focused && enabled) AeroState.focused,
      if (!enabled) AeroState.disabled,
      if (widget.selected == true) AeroState.selected,
    };

    Widget child = AeroInteraction(states: states, child: widget.child);

    if (widget.showFocusRing) {
      final radius = widget.focusRadius ?? BorderRadius.circular(theme.radii.md);
      child = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: _focused && enabled
              ? Border.all(color: theme.colors.accent, width: 2, strokeAlign: BorderSide.strokeAlignOutside)
              : null,
        ),
        child: child,
      );
    }

    child = AnimatedBuilder(
      animation: _scale,
      builder: (context, child) => Transform.scale(scale: _scale.value, child: child),
      child: child,
    );

    child = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _setPressed(true) : null,
      onTapUp: enabled ? (_) => _setPressed(false) : null,
      onTapCancel: enabled ? () => _setPressed(false) : null,
      onTap: widget.onPressed == null ? null : _activate,
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              _setPressed(false);
              aeroHaptic(context, widget.haptic == AeroHaptic.none ? AeroHaptic.none : AeroHaptic.medium);
              widget.onLongPress!();
            },
      excludeFromSemantics: true,
      child: child,
    );

    child = FocusableActionDetector(
      enabled: enabled,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      mouseCursor: enabled ? widget.cursor : SystemMouseCursors.basic,
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          _activateFromKeyboard();
          return null;
        }),
      },
      child: child,
    );

    return Semantics(
      container: true,
      button: widget.isButton,
      enabled: enabled,
      selected: widget.selected,
      toggled: widget.toggled,
      checked: widget.checked,
      label: widget.semanticLabel,
      hint: widget.semanticHint,
      onTap: widget.onPressed == null ? null : _activate,
      onLongPress: widget.onLongPress,
      child: child,
    );
  }
}

// ── Enter animation ───────────────────────────────────────────────────────

/// Plays a fade / slide / scale entrance once, when first built.
///
/// Under reduced motion it fades only, quickly.
class AeroAnimateIn extends StatefulWidget {
  const AeroAnimateIn({
    super.key,
    required this.child,
    this.fade = true,
    this.slide = 0,
    this.scale = 1,
    this.delay = Duration.zero,
    this.duration,
    this.curve,
  });

  final Widget child;
  final bool fade;

  /// Start this many logical pixels lower (negative: higher).
  final double slide;

  /// Start at this scale.
  final double scale;
  final Duration delay;

  /// Defaults to the theme's `motion.slow`.
  final Duration? duration;
  final Curve? curve;

  @override
  State<AeroAnimateIn> createState() => _AeroAnimateInState();
}

class _AeroAnimateInState extends State<AeroAnimateIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  Timer? _timer;
  bool _reduce = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final motion = AeroTheme.of(context).motion;
    _reduce = aeroReduceMotion(context);
    _c.duration = _reduce ? motion.fast : (widget.duration ?? motion.slow);
    if (_reduce && !widget.fade) {
      _c.value = 1;
      return;
    }
    if (widget.delay == Duration.zero || _reduce) {
      _c.forward();
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = widget.curve ?? AeroTheme.of(context).motion.standard;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = curve.transform(_c.value);
        Widget out = child!;
        if (!_reduce) {
          if (widget.scale != 1) {
            out = Transform.scale(scale: widget.scale + (1 - widget.scale) * t, child: out);
          }
          if (widget.slide != 0) {
            out = Transform.translate(offset: Offset(0, widget.slide * (1 - t)), child: out);
          }
        }
        if (widget.fade || _reduce) out = Opacity(opacity: t.clamp(0.0, 1.0), child: out);
        return out;
      },
    );
  }
}

// ── Animated number ───────────────────────────────────────────────────────

/// A number that counts to its new value. Retargets from wherever it is, so
/// rapid changes never jump. Screen readers hear only the final value.
class AeroAnimatedNumber extends StatefulWidget {
  const AeroAnimatedNumber({
    super.key,
    required this.value,
    this.format,
    this.fractionDigits = 0,
    this.style,
    this.duration,
    this.semanticsLabel,
  });

  final num value;

  /// Turns the in-between value into text. Defaults to [groupDigits].
  final String Function(num value)? format;
  final int fractionDigits;
  final TextStyle? style;

  /// Defaults to the theme's `motion.slow` doubled.
  final Duration? duration;

  /// What screen readers hear; defaults to the formatted final value.
  final String? semanticsLabel;

  /// `12482.5` → `12,482.5`.
  static String groupDigits(num v, [int fractionDigits = 0]) {
    final s = v.abs().toStringAsFixed(fractionDigits);
    final parts = s.split('.');
    final whole = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    return '${v < 0 ? '-' : ''}$whole${parts.length > 1 ? '.${parts[1]}' : ''}';
  }

  @override
  State<AeroAnimatedNumber> createState() => _AeroAnimatedNumberState();
}

class _AeroAnimatedNumberState extends State<AeroAnimatedNumber> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  late double _from = widget.value.toDouble();
  late double _to = widget.value.toDouble();

  double get _current => _from + (_to - _from) * Curves.easeOutCubic.transform(_c.value);

  @override
  void initState() {
    super.initState();
    _c.value = 1;
  }

  @override
  void didUpdateWidget(AeroAnimatedNumber old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value) return;
    if (aeroReduceMotion(context)) {
      _from = _to = widget.value.toDouble();
      _c.value = 1;
      return;
    }
    _from = _current;
    _to = widget.value.toDouble();
    final motion = AeroTheme.of(context).motion;
    _c.duration = widget.duration ?? motion.slow * 2;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String _text(num v) =>
      widget.format?.call(v) ?? AeroAnimatedNumber.groupDigits(v, widget.fractionDigits);

  @override
  Widget build(BuildContext context) {
    final style = (widget.style ?? const TextStyle())
        .merge(const TextStyle(fontFeatures: [FontFeature.tabularFigures()]));
    return Semantics(
      label: widget.semanticsLabel ?? _text(widget.value),
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Text(_text(_c.isAnimating ? _current : _to), style: style),
      ),
    );
  }
}

// ── Fluent helpers ────────────────────────────────────────────────────────

/// `card.pressable(onPressed: …).animateIn(slide: 12)`.
extension AeroMotionWidget on Widget {
  Widget pressable({
    Key? key,
    VoidCallback? onPressed,
    VoidCallback? onLongPress,
    double? scale,
    AeroHaptic haptic = AeroHaptic.none,
    String? semanticLabel,
    BorderRadius? focusRadius,
  }) =>
      AeroPressable(
        key: key,
        onPressed: onPressed,
        onLongPress: onLongPress,
        scale: scale,
        haptic: haptic,
        semanticLabel: semanticLabel,
        focusRadius: focusRadius,
        child: this,
      );

  Widget animateIn({
    Key? key,
    bool fade = true,
    double slide = 0,
    double scale = 1,
    Duration delay = Duration.zero,
    Duration? duration,
  }) =>
      AeroAnimateIn(
        key: key,
        fade: fade,
        slide: slide,
        scale: scale,
        delay: delay,
        duration: duration,
        child: this,
      );
}
