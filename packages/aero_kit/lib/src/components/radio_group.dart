// AeroRadioGroup: one choice out of a short list.
//
// Installed by `aero add radio-group`. Yours to edit.

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// One choice in an [AeroRadioGroup].
class AeroRadioOption<T> {
  const AeroRadioOption({
    required this.value,
    required this.label,
    this.description,
    this.trailing,
    this.enabled = true,
  });

  final T value;
  final String label;

  /// A quieter line under the label, read as the hint.
  final String? description;

  /// Shown at the end of the row: a price, a badge. Not read by screen
  /// readers; put anything that matters in [label] or [description].
  final Widget? trailing;
  final bool enabled;
}

/// How the options are drawn.
enum AeroRadioVariant {
  /// Plain rows with a radio dot: settings, forms.
  list,

  /// Bordered tiles; the selected tile gets an accent ring. For choices with
  /// weight: fare classes, plans, delivery speeds.
  card,
}

/// Exactly one choice out of a short list, every option visible.
///
/// The whole row is the target. The dot scales in on a quick spring. The
/// group is a single tab stop: arrow keys move the selection (skipping
/// disabled options and wrapping around), Home and End jump to the ends.
///
/// ```dart
/// AeroRadioGroup<String>(
///   value: fare,
///   onChanged: (v) => setState(() => fare = v),
///   semanticLabel: 'Fare class',
///   options: const [
///     AeroRadioOption(value: 'economy', label: 'Economy'),
///     AeroRadioOption(value: 'business', label: 'Business'),
///   ],
/// )
/// ```
class AeroRadioGroup<T> extends StatefulWidget {
  const AeroRadioGroup({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.variant = AeroRadioVariant.list,
    this.haptic = AeroHaptic.selection,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.className,
    this.style,
  });

  final List<AeroRadioOption<T>> options;

  /// The selected value; `null` selects nothing.
  final T? value;

  /// `null` disables the whole group.
  final ValueChanged<T>? onChanged;
  final AeroRadioVariant variant;
  final AeroHaptic haptic;

  /// What the choice is about, e.g. `Fare class`.
  final String? semanticLabel;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Utility classes for the group container (`gap-3`).
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroRadioGroup<T>> createState() => _AeroRadioGroupState<T>();
}

class _MoveIntent extends Intent {
  const _MoveIntent(this.delta);
  final int delta;
}

class _EdgeIntent extends Intent {
  const _EdgeIntent(this.last);
  final bool last;
}

class _AeroRadioGroupState<T> extends State<AeroRadioGroup<T>> {
  bool _focused = false;

  bool get _enabled => widget.onChanged != null;
  int get _selected => widget.options.indexWhere((o) => o.value == widget.value);

  /// The row keyboard focus is drawn on: the selection, else the first enabled row.
  int get _cursor {
    final s = _selected;
    if (s >= 0) return s;
    return widget.options.indexWhere((o) => o.enabled);
  }

  void _select(int i) {
    if (!_enabled || i < 0 || i >= widget.options.length) return;
    final o = widget.options[i];
    if (!o.enabled || o.value == widget.value) return;
    aeroHaptic(context, widget.haptic);
    widget.onChanged!(o.value);
  }

  void _move(int delta) {
    final n = widget.options.length;
    var i = _cursor;
    if (i < 0) return;
    for (var step = 0; step < n; step++) {
      i = (i + delta) % n;
      if (i < 0) i += n;
      if (widget.options[i].enabled) return _select(i);
    }
  }

  void _edge(bool last) {
    final order = [for (var i = 0; i < widget.options.length; i++) i];
    for (final i in last ? order.reversed : order) {
      if (widget.options[i].enabled) return _select(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.variant == AeroRadioVariant.card;
    final s = resolveAeroStyle(
      context,
      base: AeroStyle(gap: card ? 8 : 0, crossAxisAlignment: CrossAxisAlignment.stretch),
      className: widget.className,
      style: widget.style,
    );
    final cursor = _cursor;
    final rows = [
      for (var i = 0; i < widget.options.length; i++)
        _RadioRow(
          option: widget.options[i],
          selected: i == _selected,
          enabled: _enabled && widget.options[i].enabled,
          focused: _focused && i == cursor,
          card: card,
          onTap: () => _select(i),
        ),
    ];

    Widget group = buildAeroBox(context, s, children: rows);
    group = Semantics(
      container: true,
      role: SemanticsRole.radioGroup,
      label: widget.semanticLabel,
      explicitChildNodes: true,
      child: group,
    );

    final rtl = Directionality.of(context) == TextDirection.rtl;
    return FocusableActionDetector(
      enabled: _enabled,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      shortcuts: <ShortcutActivator, Intent>{
        const SingleActivator(LogicalKeyboardKey.arrowDown): const _MoveIntent(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): const _MoveIntent(-1),
        SingleActivator(LogicalKeyboardKey.arrowRight): _MoveIntent(rtl ? -1 : 1),
        SingleActivator(LogicalKeyboardKey.arrowLeft): _MoveIntent(rtl ? 1 : -1),
        const SingleActivator(LogicalKeyboardKey.home): const _EdgeIntent(false),
        const SingleActivator(LogicalKeyboardKey.end): const _EdgeIntent(true),
        const SingleActivator(LogicalKeyboardKey.space): const ActivateIntent(),
        const SingleActivator(LogicalKeyboardKey.enter): const ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        _MoveIntent: CallbackAction<_MoveIntent>(onInvoke: (i) {
          _move(i.delta);
          return null;
        }),
        _EdgeIntent: CallbackAction<_EdgeIntent>(onInvoke: (i) {
          _edge(i.last);
          return null;
        }),
        // Space selects the focused row when nothing is selected yet.
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          _select(_cursor);
          return null;
        }),
      },
      child: group,
    );
  }
}

class _RadioRow extends StatefulWidget {
  const _RadioRow({
    required this.option,
    required this.selected,
    required this.enabled,
    required this.focused,
    required this.card,
    required this.onTap,
  });

  final AeroRadioOption<Object?> option;
  final bool selected;
  final bool enabled;
  final bool focused;
  final bool card;
  final VoidCallback onTap;

  @override
  State<_RadioRow> createState() => _RadioRowState();
}

class _RadioRowState extends State<_RadioRow> with TickerProviderStateMixin {
  late final AnimationController _dot = AnimationController.unbounded(vsync: this, value: widget.selected ? 1 : 0);
  late final AnimationController _press = AnimationController.unbounded(vsync: this, value: 0);

  @override
  void didUpdateWidget(_RadioRow old) {
    super.didUpdateWidget(old);
    if (old.selected == widget.selected) return;
    if (aeroReduceMotion(context)) {
      _dot.value = widget.selected ? 1 : 0;
    } else {
      _dot.springTo(widget.selected ? 1 : 0, AeroTheme.of(context).motion.snappy, velocity: _dot.velocity);
    }
  }

  @override
  void dispose() {
    _dot.dispose();
    _press.dispose();
    super.dispose();
  }

  void _setPressed(bool pressed) {
    if (!mounted) return;
    if (aeroReduceMotion(context)) {
      _press.value = 0;
      return;
    }
    final m = AeroTheme.of(context).motion;
    _press.springTo(pressed ? 1 : 0, pressed ? m.snappy : m.bouncy, velocity: _press.velocity);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final o = widget.option;
    final reduce = aeroReduceMotion(context);

    final dot = AnimatedBuilder(
      animation: _dot,
      builder: (context, _) {
        final t = _dot.value;
        return SizedBox.square(
          dimension: 22,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.surface,
              border: Border.all(color: Color.lerp(c.border, c.accent, t.clamp(0.0, 1.0))!, width: 1.5 + 0.5 * t.clamp(0.0, 1.0)),
            ),
            child: Center(
              child: Transform.scale(
                scale: t.clamp(0.0, 1.3),
                child: DecoratedBox(
                  decoration: BoxDecoration(shape: BoxShape.circle, color: c.accent),
                  child: const SizedBox.square(dimension: 10),
                ),
              ),
            ),
          ),
        );
      },
    );

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        Text(
          o.label,
          style: theme.typography.textStyle(color: c.foreground).copyWith(
                fontWeight: widget.card ? theme.typography.strongWeight : null,
              ),
        ),
        if (o.description != null)
          Text(o.description!, style: theme.typography.textStyle(color: c.muted, size: AeroTextSize.sm)),
      ],
    );

    Widget content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Padding(padding: const EdgeInsets.only(top: 1), child: dot),
        Expanded(child: text),
        if (o.trailing != null)
          DefaultTextStyle.merge(
            style: TextStyle(color: c.foreground, fontWeight: theme.typography.strongWeight),
            child: o.trailing!,
          ),
      ],
    );

    final radius = BorderRadius.circular(widget.card ? theme.radii.xl : theme.radii.md);
    final duration = reduce ? Duration.zero : theme.motion.normal;
    if (widget.card) {
      content = AnimatedContainer(
        duration: duration,
        curve: theme.motion.standard,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: widget.selected ? Color.lerp(c.surface, c.accent, 0.06) : c.surface,
          borderRadius: radius,
          border: Border.all(color: widget.selected ? c.accent : c.border, width: widget.selected ? 2 : 1),
        ),
        // Equal outer size selected or not: the thicker ring eats padding.
        child: Padding(padding: EdgeInsets.all(widget.selected ? 0 : 1), child: content),
      );
    } else {
      content = Padding(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4), child: content);
    }

    content = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: widget.focused
            ? Border.all(color: c.accent, width: 2, strokeAlign: BorderSide.strokeAlignOutside)
            : null,
      ),
      child: ConstrainedBox(constraints: BoxConstraints(minHeight: theme.minTouchTarget), child: content),
    );

    content = AnimatedBuilder(
      animation: _press,
      builder: (context, child) => Transform.scale(
        scale: 1 - (widget.card ? 0.02 : 0.01) * _press.value,
        child: child,
      ),
      child: content,
    );

    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: widget.selected,
      enabled: widget.enabled,
      label: o.label,
      hint: o.description,
      onTap: widget.enabled ? widget.onTap : null,
      child: ExcludeSemantics(
        child: MouseRegion(
          cursor: widget.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: widget.enabled ? (_) => _setPressed(true) : null,
            onTapUp: widget.enabled ? (_) => _setPressed(false) : null,
            onTapCancel: widget.enabled ? () => _setPressed(false) : null,
            onTap: widget.enabled ? widget.onTap : null,
            child: Opacity(opacity: widget.enabled ? 1 : 0.45, child: content),
          ),
        ),
      ),
    );
  }
}
