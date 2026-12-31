// AeroSwitch.
//
// Installed by `aero add switch`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// Track and knob dimensions. The hit area never drops below the touch target.
enum AeroSwitchSize {
  /// 40 × 24, for dense rows.
  sm(40, 24, 20),

  /// 52 × 32, the default.
  md(52, 32, 28);

  const AeroSwitchSize(this.trackWidth, this.trackHeight, this.knobSize);
  final double trackWidth;
  final double trackHeight;
  final double knobSize;
}

/// An on/off toggle for a setting that takes effect immediately.
///
/// Tap it, or drag the knob. While held, the knob swells into a small glass
/// lens over the track; at rest it is a plain solid knob, so idle switches
/// cost nothing extra to draw.
///
/// ```dart
/// AeroSwitch(
///   value: notify,
///   onChanged: (v) => setState(() => notify = v),
///   semanticLabel: 'Gate change alerts',
/// )
/// AeroSwitch(
///   value: wifi,
///   onChanged: (v) => setState(() => wifi = v),
///   label: 'Wi-Fi calling',
///   description: 'Uses Wi-Fi when the signal is weak.',
/// )
/// ```
///
/// With a [label], the whole row toggles it: the text at the start, the
/// switch at the end, read as one toggle. While [loading], a spinner turns
/// in the knob and the switch ignores input.
class AeroSwitch extends StatefulWidget {
  const AeroSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    this.haptic = AeroHaptic.selection,
    this.activeColor = AeroColor.accent,
    this.focusNode,
    this.autofocus = false,
    this.label,
    this.description,
    this.size = AeroSwitchSize.md,
    this.loading = false,
    this.className,
    this.style,
  });

  final bool value;

  /// `null` disables the switch.
  final ValueChanged<bool>? onChanged;

  /// What the switch controls. Required unless a visible label next to it is
  /// merged into the same semantics node.
  final String? semanticLabel;
  final AeroHaptic haptic;

  /// Track color when on.
  final AeroColor activeColor;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Makes the whole row the target; read as the switch's label.
  final String? label;

  /// A muted line under the [label]; read as the hint.
  final String? description;

  /// `md` (52 × 32) or `sm` (40 × 24).
  final AeroSwitchSize size;

  /// Shows a spinner in the knob and ignores input until the change lands.
  final bool loading;

  /// Utility classes for the row's container (`px-4 py-2 bg-surface`).
  final String? className;

  /// A typed style for the row's container, applied after [className].
  final AeroStyle? style;

  static const double trackWidth = 52;
  static const double trackHeight = 32;
  static const double knobSize = 28;

  @override
  State<AeroSwitch> createState() => _AeroSwitchState();
}

class _AeroSwitchState extends State<AeroSwitch> with TickerProviderStateMixin {
  late final AnimationController _pos = AnimationController.unbounded(
    vsync: this,
    value: widget.value ? 1 : 0,
  );
  late final AnimationController _hold = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );
  bool _dragging = false;

  // Gesture callbacks can fire while the tree is being torn down.
  bool _active = true;

  bool get _enabled => widget.onChanged != null && !widget.loading;
  AeroSwitchSize get _size => widget.size;
  double get _travel => _size.trackWidth - _size.knobSize - 4;

  @override
  void didUpdateWidget(AeroSwitch old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && !_dragging) _settle(widget.value);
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
    _pos.dispose();
    _hold.dispose();
    super.dispose();
  }

  void _settle(bool on) {
    if (!_active) return;
    if (aeroReduceMotion(context)) {
      _pos.value = on ? 1 : 0;
      return;
    }
    _pos.springTo(
      on ? 1 : 0,
      AeroTheme.of(context).motion.snappy,
      velocity: _pos.velocity,
    );
  }

  void _setHeld(bool held) {
    if (!_active) return;
    if (aeroReduceMotion(context)) {
      _hold.value = 0;
      return;
    }
    final motion = AeroTheme.of(context).motion;
    _hold.springTo(
      held ? 1 : 0,
      held ? motion.snappy : motion.bouncy,
      velocity: _hold.velocity,
    );
  }

  void _commit(bool on) {
    _settle(on);
    if (on == widget.value || !_enabled) return;
    aeroHaptic(context, widget.haptic);
    widget.onChanged!(on);
  }

  bool get _rtl => Directionality.of(context) == TextDirection.rtl;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final w = math.max(_size.trackWidth, theme.minTouchTarget);
    final h = math.max(_size.trackHeight, theme.minTouchTarget);

    final track = GestureDetector(
      excludeFromSemantics: true,
      onHorizontalDragStart: _enabled
          ? (_) {
              _dragging = true;
              _pos.stop();
              _setHeld(true);
            }
          : null,
      onHorizontalDragUpdate: _enabled
          ? (d) => _pos.value =
                (_pos.value + (_rtl ? -d.delta.dx : d.delta.dx) / _travel)
                    .clamp(-0.1, 1.1)
          : null,
      onHorizontalDragEnd: _enabled
          ? (d) {
              _dragging = false;
              _setHeld(false);
              final v = (_rtl ? -1 : 1) * d.velocity.pixelsPerSecond.dx;
              _commit(v.abs() > 300 ? v > 0 : _pos.value > 0.5);
            }
          : null,
      onHorizontalDragCancel: () {
        _dragging = false;
        _setHeld(false);
        _settle(widget.value);
      },
      child: SizedBox(
        width: w,
        height: h,
        child: Center(
          child: Opacity(
            // Loading is busy, not disabled: it keeps full strength.
            opacity: widget.onChanged != null ? 1 : 0.45,
            child: AnimatedBuilder(
              animation: Listenable.merge([_pos, _hold]),
              builder: (context, _) => _paint(theme, c),
            ),
          ),
        ),
      ),
    );

    Widget content = track;
    if (widget.label != null) {
      content = ConstrainedBox(
        constraints: BoxConstraints(minHeight: theme.minTouchTarget),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 2,
                    children: [
                      Text(widget.label!, style: theme.typography.textStyle(color: c.foreground)),
                      if (widget.description != null)
                        Text(widget.description!, style: theme.typography.textStyle(color: c.muted, size: AeroTextSize.sm)),
                    ],
                  ),
                ),
              ),
            ),
            track,
          ],
        ),
      );
      if (widget.onChanged == null) {
        content = Opacity(opacity: 0.6, child: content);
      }
    }
    if (widget.className != null || widget.style != null) {
      final inner = content;
      content = Builder(builder: (context) {
        final s = resolveAeroStyle(context, className: widget.className, style: widget.style);
        return buildAeroBox(context, s, child: inner);
      });
    }

    return AeroPressable(
      onPressed: _enabled ? () => _commit(!widget.value) : null,
      isButton: false,
      toggled: widget.value,
      semanticLabel: widget.semanticLabel ?? widget.label,
      semanticHint: [?widget.description, if (widget.loading) 'Loading'].join('\n').nullIfEmpty,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      scale: 1,
      focusRadius: BorderRadius.circular(widget.label == null ? _size.trackHeight / 2 : theme.radii.md),
      child: Listener(
        onPointerDown: _enabled ? (_) => _setHeld(true) : null,
        onPointerUp: (_) {
          if (!_dragging) _setHeld(false);
        },
        onPointerCancel: (_) {
          if (!_dragging) _setHeld(false);
        },
        child: content,
      ),
    );
  }

  Widget _paint(AeroThemeData theme, AeroColors c) {
    final t = _pos.value.clamp(0.0, 1.0);
    final held = _hold.value.clamp(0.0, 1.2);
    final on = widget.activeColor.resolve(c);
    final off = c.subtle;
    final track = Color.lerp(off, on, t)!;
    // The knob stretches toward its direction of travel while held.
    final k = _size.knobSize;
    final knobW = k + 6 * held;
    final x = 2 + _pos.value.clamp(-0.1, 1.1) * (_travel - 6 * held);
    final knobColor = theme.isDark ? c.foreground : c.surface;
    final lens = held > 0.02;

    final knob = SizedBox(
      width: knobW,
      height: k,
      child: Transform.scale(
        scale: 1 + 0.32 * held,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (lens)
              AeroGlass(
                material: AeroGlassMaterial.clear,
                borderRadius: BorderRadius.circular(k),
                shadow: false,
              ),
            Opacity(
              opacity: (1 - 0.8 * held).clamp(0.0, 1.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: knobColor,
                  borderRadius: BorderRadius.circular(k),
                  boxShadow: theme.shadow(AeroElevation.sm),
                ),
              ),
            ),
            if (widget.loading)
              Center(
                child: AeroSpinner(
                  size: k * 0.55,
                  strokeWidth: k < 24 ? 1.5 : 2,
                  color: Color.lerp(c.muted, on, t),
                  semanticsLabel: null,
                ),
              ),
          ],
        ),
      ),
    );

    return SizedBox(
      width: _size.trackWidth,
      height: _size.trackHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: track,
                borderRadius: BorderRadius.circular(_size.trackHeight / 2),
                border: Border.all(
                  color: c.border.withValues(alpha: c.border.a * (1 - t)),
                  width: 1,
                ),
              ),
            ),
          ),
          PositionedDirectional(start: x, top: 2, child: knob),
        ],
      ),
    );
  }
}

extension on String {
  String? get nullIfEmpty => isEmpty ? null : this;
}
