// AeroCheckbox.
//
// Installed by `aero add checkbox`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// A checkbox, alone or with a label that is part of the same tap target.
///
/// ```dart
/// AeroCheckbox(
///   value: insured,
///   onChanged: (v) => setState(() => insured = v),
///   label: 'Add travel insurance',
///   description: 'Covers cancellation and lost luggage.',
/// )
/// ```
///
/// With a [label] the whole row toggles it and screen readers hear the label
/// with the checked state. Without one, pass [semanticLabel].
///
/// With [tristate], [value] may be `null`: the box shows a dash and is
/// announced as mixed, as a "select all" over a partly selected list is.
/// Tapping a mixed checkbox calls [onChanged] with `true`.
///
/// ```dart
/// AeroCheckbox(
///   tristate: true,
///   value: picked.isEmpty ? false : picked.length == all.length ? true : null,
///   onChanged: (v) => setState(() => v ? picked.addAll(all) : picked.clear()),
///   label: 'Select all',
/// )
/// ```
class AeroCheckbox extends StatefulWidget {
  const AeroCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.description,
    this.semanticLabel,
    this.haptic = AeroHaptic.selection,
    this.focusNode,
    this.autofocus = false,
    this.tristate = false,
    this.error,
    this.className,
    this.style,
  }) : assert(tristate || value != null, 'value can only be null when tristate is true');

  /// Checked, unchecked, or (with [tristate]) `null` for mixed.
  final bool? value;

  /// `null` disables the checkbox.
  final ValueChanged<bool>? onChanged;
  final String? label;

  /// A quieter line under the label.
  final String? description;
  final String? semanticLabel;
  final AeroHaptic haptic;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Allows a `null` [value], drawn as a dash and announced as mixed.
  final bool tristate;

  /// Marks the checkbox invalid: the box's border turns destructive and, with
  /// a [label], the message shows under it and is announced. Pass `''` to
  /// mark it without a message.
  final String? error;

  /// Utility classes for the row's container (`bg-surface rounded-xl px-4`).
  final String? className;

  /// A typed style for the row's container, applied after [className].
  final AeroStyle? style;

  static const double boxSize = 22;

  @override
  State<AeroCheckbox> createState() => _AeroCheckboxState();
}

class _AeroCheckboxState extends State<AeroCheckbox> with TickerProviderStateMixin {
  late final AnimationController _t = AnimationController.unbounded(vsync: this, value: widget.value == false ? 0 : 1);

  // 0 draws a check, 1 a dash: the check's three points slide onto a line.
  late final AnimationController _mixed = AnimationController.unbounded(vsync: this, value: widget.value == null ? 1 : 0);

  // 0 at rest, 1 while a finger is on it: the box rises under a glass cap.
  late final AnimationController _hold = AnimationController.unbounded(vsync: this, value: 0);

  bool get _enabled => widget.onChanged != null;

  @override
  void didUpdateWidget(AeroCheckbox old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value) return;
    final on = widget.value == false ? 0.0 : 1.0;
    final mixed = widget.value == null ? 1.0 : 0.0;
    if (aeroReduceMotion(context)) {
      _t.value = on;
      _mixed.value = mixed;
    } else {
      final snappy = AeroTheme.of(context).motion.snappy;
      _t.springTo(on, snappy, velocity: _t.velocity);
      _mixed.springTo(mixed, snappy, velocity: _mixed.velocity);
    }
  }

  @override
  void dispose() {
    _t.dispose();
    _mixed.dispose();
    _hold.dispose();
    super.dispose();
  }

  void _setHeld(bool held) {
    if (!mounted) return;
    if (aeroReduceMotion(context)) {
      _hold.value = 0;
      return;
    }
    final motion = AeroTheme.of(context).motion;
    _hold.springTo(held ? 1 : 0, held ? motion.snappy : motion.bouncy, velocity: _hold.velocity);
  }

  void _toggle() {
    if (!_enabled) return;
    aeroHaptic(context, widget.haptic);
    // Mixed and unchecked both go to checked.
    widget.onChanged!(widget.value != true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final invalid = widget.error != null;
    final box = AnimatedBuilder(
      animation: Listenable.merge([_t, _mixed, _hold]),
      builder: (context, _) {
        final t = _t.value;
        final h = _hold.value.clamp(0.0, 1.2);
        final cap = SizedBox.square(
          dimension: AeroCheckbox.boxSize,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color.lerp(c.surface, c.accent, t.clamp(0.0, 1.0)),
              borderRadius: BorderRadius.circular(theme.radii.sm),
              border: Border.all(
                color: invalid ? c.destructive : Color.lerp(c.border, c.accent, t.clamp(0.0, 1.0))!,
                width: invalid ? 2 : 1.5,
              ),
            ),
            child: CustomPaint(painter: _CheckPainter(progress: t, mixed: _mixed.value, color: c.onAccent)),
          ),
        );
        if (h <= 0.01) return cap;
        // A glass cap: rim light and sheen over a slightly raised box. No
        // backdrop blur, so the check stays legible under the finger.
        const white = Color(0xFFFFFFFF);
        return Transform.scale(
          scale: 1 + 0.18 * h,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(theme.radii.sm),
              border: Border.all(color: white.withValues(alpha: (0.75 * h).clamp(0.0, 1.0)), width: 1),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.6],
                colors: [white.withValues(alpha: (0.45 * h).clamp(0.0, 1.0)), white.withValues(alpha: 0)],
              ),
              boxShadow: [BoxShadow(color: c.foreground.withValues(alpha: 0.18 * h), blurRadius: 8 * h, offset: Offset(0, 2 * h))],
            ),
            child: cap,
          ),
        );
      },
    );

    Widget content;
    if (widget.label == null) {
      content = SizedBox.square(dimension: math.max(AeroCheckbox.boxSize, theme.minTouchTarget), child: Center(child: box));
    } else {
      content = ConstrainedBox(
        constraints: BoxConstraints(minHeight: theme.minTouchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              // Keeps the box level with the first line at any text size.
              Padding(padding: const EdgeInsets.only(top: 1), child: box),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: [
                    Text(widget.label!, style: theme.typography.textStyle(color: c.foreground)),
                    if (widget.description != null)
                      Text(widget.description!, style: theme.typography.textStyle(color: c.muted, size: AeroTextSize.sm)),
                    if (widget.error != null && widget.error!.isNotEmpty)
                      Text(widget.error!, style: theme.typography.textStyle(color: c.destructive, size: AeroTextSize.sm)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (widget.className != null || widget.style != null) {
      final inner = content;
      content = Builder(builder: (context) {
        final s = resolveAeroStyle(context, className: widget.className, style: widget.style);
        return buildAeroBox(context, s, child: inner);
      });
    }

    final hasError = widget.error != null && widget.error!.isNotEmpty;
    final hint = [?widget.description, if (hasError) widget.error!].join('\n');
    Widget semanticsBody = Opacity(
      opacity: _enabled ? 1 : 0.45,
      child: ExcludeSemantics(
        child: Listener(
          onPointerDown: _enabled ? (_) => _setHeld(true) : null,
          onPointerUp: (_) => _setHeld(false),
          onPointerCancel: (_) => _setHeld(false),
          child: content,
        ),
      ),
    );
    // A mixed state is merged into the pressable's node from inside it. Always
    // in the tree, so changing state never rebuilds the box.
    semanticsBody = Semantics(
      mixed: widget.value == null ? true : null,
      liveRegion: hasError ? true : null,
      child: semanticsBody,
    );

    return AeroPressable(
      onPressed: _enabled ? _toggle : null,
      isButton: false,
      // Mixed is set by the inner node; a checked flag here would conflict.
      checked: widget.value,
      semanticLabel: widget.semanticLabel ?? widget.label,
      semanticHint: hint.isEmpty ? null : hint,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      scale: widget.label == null ? 0.9 : 1,
      focusRadius: BorderRadius.circular(theme.radii.sm + 2),
      child: semanticsBody,
    );
  }
}

/// Draws the check as a stroke that grows from its short arm to its tip.
/// As [mixed] goes to 1 the check's points slide onto a horizontal dash.
class _CheckPainter extends CustomPainter {
  _CheckPainter({required this.progress, required this.color, this.mixed = 0});

  final double progress;
  final double mixed;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0) return;
    final m = mixed.clamp(0.0, 1.0);
    Offset at(double cx, double cy, double dx, double dy) =>
        Offset(size.width * (cx + (dx - cx) * m), size.height * (cy + (dy - cy) * m));
    final path = Path()
      ..moveTo(at(0.26, 0.52, 0.28, 0.5).dx, at(0.26, 0.52, 0.28, 0.5).dy)
      ..lineTo(at(0.43, 0.68, 0.5, 0.5).dx, at(0.43, 0.68, 0.5, 0.5).dy)
      ..lineTo(at(0.75, 0.34, 0.72, 0.5).dx, at(0.75, 0.34, 0.72, 0.5).dy);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * p),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.progress != progress || old.mixed != mixed || old.color != color;
}
