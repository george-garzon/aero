// AeroTooltip: a short label for a control, on long-press, hover or focus.
//
// Installed by `aero add tooltip` (also installs `popover`). Yours to edit.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'popover.dart';

/// Shows [message] in a small label next to [child].
///
/// ```dart
/// AeroTooltip(
///   message: 'Add to trip',
///   child: AeroIconButton(
///     icon: const Icon(Icons.add_rounded),
///     semanticLabel: 'Add',
///     onPressed: add,
///   ),
/// )
/// ```
///
/// It appears after a long-press on touch screens (and hides
/// [touchDuration] after the finger lifts), after hovering for [hoverDelay]
/// with a mouse, and while [child] has keyboard focus. Escape, a tap
/// anywhere, or the pointer leaving hide it. It sits above [child] by
/// default, flips below when there is no room, and stays inside the safe
/// area, using the same placement as `showAeroPopover`.
///
/// Screen readers read [message] as [child]'s tooltip; the floating label
/// itself is hidden from them and never takes taps. It springs out of the
/// control; under reduced motion it only fades.
class AeroTooltip extends StatefulWidget {
  const AeroTooltip({
    super.key,
    required this.message,
    required this.child,
    this.placement = AeroPlacement.above,
    this.hoverDelay = const Duration(milliseconds: 500),
    this.touchDuration = const Duration(milliseconds: 1500),
    this.glass = false,
    this.haptic = AeroHaptic.none,
    this.enabled = true,
    this.maxWidth = 240,
    this.gap = 6,
    this.className,
    this.style,
  });

  final String message;
  final Widget child;

  /// Preferred side; flips when it does not fit.
  final AeroPlacement placement;

  /// How long a mouse must rest on [child] before the tooltip shows.
  final Duration hoverDelay;

  /// How long it stays after a long-press ends.
  final Duration touchDuration;

  /// Draw it on thin glass instead of the default inverted solid label.
  final bool glass;

  /// Played when a long-press shows it. Off by default.
  final AeroHaptic haptic;

  /// `false` never shows the label (the semantics tooltip stays).
  final bool enabled;
  final double maxWidth;

  /// Space between [child] and the label.
  final double gap;

  /// Utility classes over the defaults (`bg-foreground text-background
  /// text-sm font-medium rounded-md px-2.5 py-1.5`, or `glass-thin` with
  /// [glass]).
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroTooltip> createState() => _AeroTooltipState();
}

class _AeroTooltipState extends State<AeroTooltip> with SingleTickerProviderStateMixin {
  final OverlayPortalController _portal = OverlayPortalController(debugLabel: 'AeroTooltip');
  late final AnimationController _anim;
  Timer? _timer;
  bool _visible = false;
  bool _hovering = false;
  bool _focused = false;
  bool _routed = false;
  bool _keyHandler = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController.unbounded(vsync: this, value: 0);
  }

  @override
  void didUpdateWidget(AeroTooltip old) {
    super.didUpdateWidget(old);
    if (!widget.enabled && _visible) _hide();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _removeGlobalHandlers();
    _anim.dispose();
    super.dispose();
  }

  // ── Showing and hiding ──────────────────────────────────────────────────

  void _show() {
    _timer?.cancel();
    if (!widget.enabled || !mounted) return;
    if (!_visible) {
      _visible = true;
      _portal.show();
      _addGlobalHandlers();
    }
    _animateTo(1);
  }

  void _hide() {
    _timer?.cancel();
    if (!_visible) return;
    _visible = false;
    _removeGlobalHandlers();
    if (!mounted) return;
    _animateTo(0).then((_) {
      if (!_visible && mounted && _portal.isShowing) _portal.hide();
    });
  }

  // Read in build: hiding can run while the tooltip is being unmounted.
  AeroMotion _motion = const AeroMotion();
  bool _reduce = false;

  TickerFuture _animateTo(double target) {
    final motion = _motion;
    if (_reduce) {
      return _anim.animateTo(target, duration: motion.fast, curve: Curves.linear);
    }
    return _anim.springTo(target, motion.snappy, velocity: _anim.velocity);
  }

  void _showAfter(Duration delay) {
    _timer?.cancel();
    if (_visible) return _show();
    _timer = Timer(delay, _show);
  }

  void _hideAfter(Duration delay) {
    _timer?.cancel();
    _timer = Timer(delay, _hide);
  }

  // A tap anywhere and Escape dismiss it while it shows.
  void _addGlobalHandlers() {
    if (!_routed) {
      GestureBinding.instance.pointerRouter.addGlobalRoute(_onGlobalPointer);
      _routed = true;
    }
    if (!_keyHandler) {
      HardwareKeyboard.instance.addHandler(_onKey);
      _keyHandler = true;
    }
  }

  void _removeGlobalHandlers() {
    if (_routed) {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_onGlobalPointer);
      _routed = false;
    }
    if (_keyHandler) {
      HardwareKeyboard.instance.removeHandler(_onKey);
      _keyHandler = false;
    }
  }

  void _onGlobalPointer(PointerEvent event) {
    if (event is PointerDownEvent) _hide();
  }

  bool _onKey(KeyEvent event) {
    if (_visible && event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
      _hide();
      return true;
    }
    return false;
  }

  // ── Triggers ────────────────────────────────────────────────────────────

  void _onLongPress() {
    aeroHaptic(context, widget.haptic);
    _show();
  }

  void _onLongPressEnd() => _hideAfter(widget.touchDuration);

  void _onEnter(PointerEnterEvent e) {
    if (e.kind != PointerDeviceKind.mouse) return;
    _hovering = true;
    _showAfter(widget.hoverDelay);
  }

  void _onExit(PointerExitEvent e) {
    if (!_hovering) return;
    _hovering = false;
    if (!_focused) _hideAfter(const Duration(milliseconds: 100));
  }

  void _onFocusChange(bool focused) {
    _focused = focused;
    if (focused && FocusManager.instance.highlightMode == FocusHighlightMode.traditional) {
      _show();
    } else if (!focused && !_hovering) {
      _hide();
    }
  }

  // ── Build ───────────────────────────────────────────────────────────────

  Widget _buildLabel(BuildContext overlayContext) {
    final overlay = Overlay.of(overlayContext).context.findRenderObject();
    final anchor = aeroAnchorRect(context, ancestor: overlay);
    final label = _AeroTooltipLabel(
      message: widget.message,
      glass: widget.glass,
      maxWidth: widget.maxWidth,
      className: widget.className,
      style: widget.style,
    );
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _anim,
          child: label,
          builder: (context, child) {
            final v = _anim.value;
            final reduce = aeroReduceMotion(context);
            return AeroAnchoredLayout(
              anchor: anchor,
              placement: widget.placement,
              gap: widget.gap,
              margin: 8,
              scale: reduce ? 1 : 0.82 + 0.18 * v,
              slide: reduce ? 0 : 6 * (1 - v).clamp(0.0, 1.0),
              child: Opacity(opacity: v.clamp(0.0, 1.0), child: child),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _motion = AeroTheme.of(context).motion;
    _reduce = aeroReduceMotion(context);
    Widget child = Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: _onFocusChange,
      child: widget.child,
    );
    child = MouseRegion(onEnter: _onEnter, onExit: _onExit, child: child);
    child = GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      onLongPress: widget.enabled ? _onLongPress : null,
      onLongPressEnd: widget.enabled ? (_) => _onLongPressEnd() : null,
      child: child,
    );
    // Merged so the tooltip lands on the control's own node.
    return MergeSemantics(
      child: Semantics(
        tooltip: widget.message,
        child: OverlayPortal(controller: _portal, overlayChildBuilder: _buildLabel, child: child),
      ),
    );
  }
}

class _AeroTooltipLabel extends StatelessWidget {
  const _AeroTooltipLabel({
    required this.message,
    required this.glass,
    required this.maxWidth,
    this.className,
    this.style,
  });

  final String message;
  final bool glass;
  final double maxWidth;
  final String? className;
  final AeroStyle? style;

  @override
  Widget build(BuildContext context) {
    final s = resolveAeroStyle(
      context,
      base:
          AeroStyle(
            radius: const AeroCorner.token(AeroRadius.md),
            padding: const AeroInsets.symmetric(horizontal: 10, vertical: 6),
            textSize: AeroTextSize.sm,
            fontWeight: FontWeight.w500,
          ).merge(
            glass
                ? const AeroStyle(glass: AeroGlassMaterial.thin, foreground: AeroColor.foreground)
                : const AeroStyle(
                    background: AeroColor.foreground,
                    foreground: AeroColor.background,
                    elevation: AeroElevation.md,
                  ),
          ),
      className: className,
      style: style,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: math.max(0, maxWidth)),
      child: buildAeroBox(context, s, child: Text(message, textAlign: TextAlign.center)),
    );
  }
}
