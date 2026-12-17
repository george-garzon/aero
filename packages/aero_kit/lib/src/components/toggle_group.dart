// AeroToggleGroup: a row of icon or text toggles, single or multiple choice.
//
// Installed by `aero add toggle-group`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// One toggle in an [AeroToggleGroup]. Give it a [label], an [icon] or both;
/// an icon-only toggle needs a [semanticLabel].
@immutable
class AeroToggleItem<T> {
  const AeroToggleItem({required this.value, this.label, this.icon, this.semanticLabel, this.enabled = true})
    : assert(label != null || icon != null, 'Give the toggle a label or an icon.');

  final T value;
  final String? label;
  final IconData? icon;

  /// What screen readers call the toggle. Defaults to [label].
  final String? semanticLabel;

  /// A disabled toggle is dimmed, skipped by the arrow keys and ignores taps.
  final bool enabled;
}

/// How an [AeroToggleGroup] draws its track and selection.
enum AeroToggleGroupVariant {
  /// A hairline track; selected toggles fill with the accent.
  outline,

  /// A tinted track; selected toggles sit on a raised surface pill.
  filled,

  /// A frosted-glass track with accent pills, for groups over photos and maps.
  glass,
}

/// Track height, text size and icon size. The hit area never drops below the
/// theme's touch target.
enum AeroToggleGroupSize {
  sm(32, AeroTextSize.sm, 16),
  md(40, AeroTextSize.sm, 18),
  lg(48, AeroTextSize.base, 20);

  const AeroToggleGroupSize(this.height, this.text, this.icon);

  /// Visible track height at 1× text.
  final double height;
  final AeroTextSize text;
  final double icon;
}

class _MoveIntent extends Intent {
  const _MoveIntent(this.delta);
  final int delta;
}

class _EdgeIntent extends Intent {
  const _EdgeIntent(this.last);
  final bool last;
}

/// A row of toggles: one choice (view mode, alignment) or several (text
/// styles, filters).
///
/// ```dart
/// AeroToggleGroup<String>(
///   value: {view},
///   onChanged: (v) => setState(() => view = v.first),
///   semanticLabel: 'View',
///   items: const [
///     AeroToggleItem(value: 'list', label: 'List'),
///     AeroToggleItem(value: 'grid', label: 'Grid'),
///     AeroToggleItem(value: 'map', label: 'Map'),
///   ],
/// )
/// ```
///
/// With [multiple] false one pill slides between toggles on a spring. It
/// stretches a little with its speed, keeps its momentum when the choice
/// changes mid-flight, and a horizontal drag across the group scrubs the
/// choice. With [multiple] true each chosen toggle fills in on its own
/// spring, and chosen neighbours melt into one continuous pill.
///
/// The group is a single tab stop. In single mode the arrow keys move the
/// choice, Home and End jump to the ends. In multiple mode they move a focus
/// ring and Space or Enter toggles the ringed toggle. Every toggle is
/// announced as a button with its on/off state. Under reduced motion the
/// pill and fills jump and nothing shrinks when pressed.
class AeroToggleGroup<T> extends StatefulWidget {
  const AeroToggleGroup({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.multiple = false,
    this.allowEmpty,
    this.variant = AeroToggleGroupVariant.filled,
    this.size = AeroToggleGroupSize.md,
    this.expand = false,
    this.haptic = AeroHaptic.none,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.className,
    this.style,
  }) : assert(items.length > 0, 'AeroToggleGroup needs at least one item.');

  final List<AeroToggleItem<T>> items;

  /// The chosen values. In single mode, at most one.
  final Set<T> value;

  /// Called with the new set of chosen values. `null` disables the group.
  final ValueChanged<Set<T>>? onChanged;

  /// Allow several toggles on at once.
  final bool multiple;

  /// Whether the last chosen toggle can be turned off. Defaults to [multiple]:
  /// a multiple group can go empty, a single one keeps its choice.
  final bool? allowEmpty;
  final AeroToggleGroupVariant variant;
  final AeroToggleGroupSize size;

  /// Fill the available width with equal toggles. Otherwise each toggle is
  /// as wide as its content (equal widths again if they would not fit).
  final bool expand;

  /// Played on every change. Off by default.
  final AeroHaptic haptic;

  /// Names the group for screen readers, e.g. `Text style`.
  final String? semanticLabel;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Utility classes for the track: `bg-*`, `border`, `rounded-*`, `m-*`.
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroToggleGroup<T>> createState() => _AeroToggleGroupState<T>();
}

class _AeroToggleGroupState<T> extends State<AeroToggleGroup<T>> with TickerProviderStateMixin {
  // Single mode: where the pill is (a fractional index) and how visible it is.
  late final AnimationController _pos = AnimationController.unbounded(
    vsync: this,
    value: math.max(0, _first).toDouble(),
  );
  late final AnimationController _show = AnimationController.unbounded(vsync: this, value: _first >= 0 ? 1 : 0);
  // Multiple mode: how filled each toggle is.
  late List<AnimationController> _fills = _makeFills();
  late final AnimationController _press = AnimationController.unbounded(vsync: this, value: 0);

  int? _pressed;
  late int _cursor = _first >= 0 ? _first : _nextEnabled(-1, 1) ?? 0;
  bool _focused = false;
  bool _scrubbing = false;

  // The last layout, for hit testing.
  List<double> _offsets = const [];
  List<double> _widths = const [];
  double _innerW = 0;

  bool get _enabled => widget.onChanged != null;
  bool get _allowEmpty => widget.allowEmpty ?? widget.multiple;
  bool _on(int i) => widget.value.contains(widget.items[i].value);

  int get _first {
    for (var i = 0; i < widget.items.length; i++) {
      if (_on(i)) return i;
    }
    return -1;
  }

  List<AnimationController> _makeFills() => [
    for (var i = 0; i < widget.items.length; i++) AnimationController.unbounded(vsync: this, value: _on(i) ? 1 : 0),
  ];

  @override
  void didUpdateWidget(AeroToggleGroup<T> old) {
    super.didUpdateWidget(old);
    if (old.items.length != widget.items.length) {
      for (final f in _fills) {
        f.dispose();
      }
      _fills = _makeFills();
      _cursor = _cursor.clamp(0, widget.items.length - 1);
    }
    final first = _first;
    if (first >= 0) {
      if (!widget.multiple || _cursor < 0) _cursor = first;
      if (_show.value < 0.05) {
        // Appearing from nothing: grow in place rather than slide.
        _pos.value = first.toDouble();
        _spring(_show, 1);
      } else if (_pos.value != first.toDouble()) {
        _spring(_pos, first.toDouble(), smooth: true);
      }
    } else {
      _spring(_show, 0);
    }
    for (var i = 0; i < _fills.length; i++) {
      final target = _on(i) ? 1.0 : 0.0;
      if (_fills[i].value != target) _spring(_fills[i], target);
    }
    if (!_enabled && _pressed != null) _setPressed(null);
  }

  @override
  void dispose() {
    _pos.dispose();
    _show.dispose();
    _press.dispose();
    for (final f in _fills) {
      f.dispose();
    }
    super.dispose();
  }

  void _spring(AnimationController c, double target, {bool smooth = false}) {
    if (aeroReduceMotion(context)) {
      c.value = target;
      return;
    }
    final m = AeroTheme.of(context).motion;
    c.springTo(target, smooth ? m.smooth : m.snappy, velocity: c.velocity);
  }

  void _setPressed(int? i) {
    _pressed = i ?? _pressed;
    if (aeroReduceMotion(context)) {
      _press.value = 0;
      if (i == null) _pressed = null;
      return;
    }
    final m = AeroTheme.of(context).motion;
    _press.springTo(i == null ? 0 : 1, i == null ? m.bouncy : m.snappy, velocity: _press.velocity);
  }

  void _toggle(int i) {
    if (!_enabled || i < 0 || i >= widget.items.length || !widget.items[i].enabled) return;
    final v = widget.items[i].value;
    final on = widget.value.contains(v);
    final Set<T> next;
    if (widget.multiple) {
      next = {...widget.value};
      on ? next.remove(v) : next.add(v);
      if (next.isEmpty && !_allowEmpty) return;
    } else if (on) {
      if (!_allowEmpty) return;
      next = <T>{};
    } else {
      next = {v};
    }
    setState(() => _cursor = i);
    aeroHaptic(context, widget.haptic);
    widget.onChanged!(next);
  }

  /// Chooses [i] in single mode without ever turning it off (keys, scrubbing).
  void _choose(int i) {
    if (widget.multiple) {
      setState(() => _cursor = i);
    } else if (!_on(i)) {
      _toggle(i);
    } else {
      setState(() => _cursor = i);
    }
  }

  int? _nextEnabled(int from, int step) {
    for (var i = from + step; i >= 0 && i < widget.items.length; i += step) {
      if (widget.items[i].enabled) return i;
    }
    return null;
  }

  void _move(int delta) {
    final next = _nextEnabled(_cursor, delta);
    if (next != null) _choose(next);
  }

  int _indexAt(double localX, double inset, bool rtl) {
    final x = rtl ? _innerW - (localX - inset) : localX - inset;
    for (var i = 0; i < _widths.length; i++) {
      if (x < _offsets[i] + _widths[i]) return i;
    }
    return _widths.length - 1;
  }

  double _textWidth(String text, TextStyle style, TextScaler scaler) {
    final p = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final w = p.width;
    p.dispose();
    return w;
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final scaler = MediaQuery.textScalerOf(context);
    final variant = widget.variant;
    final n = widget.items.length;
    const inset = 3.0;

    final s = resolveAeroStyle(
      context,
      base: switch (variant) {
        AeroToggleGroupVariant.outline => const AeroStyle(
          borderWidth: 1,
          borderColor: AeroColor.border,
          radius: AeroCorner.token(AeroRadius.lg),
        ),
        AeroToggleGroupVariant.filled => const AeroStyle(
          background: AeroColor.subtle,
          radius: AeroCorner.token(AeroRadius.lg),
        ),
        AeroToggleGroupVariant.glass => const AeroStyle(
          glass: AeroGlassMaterial.regular,
          radius: AeroCorner.token(AeroRadius.full),
        ),
      },
      className: widget.className,
      style: widget.style,
    );
    final trackRadius = math.min(s.radius?.resolve(theme.radii) ?? theme.radii.lg, 9999.0);
    final pillRadius = math.max(0.0, trackRadius - inset);

    final (pillColor, activeFg, idleFg, pillShadow) = switch (variant) {
      AeroToggleGroupVariant.outline => (c.accent, c.onAccent, c.foreground, const <BoxShadow>[]),
      AeroToggleGroupVariant.filled => (
        theme.isDark ? c.elevated : c.surface,
        c.foreground,
        c.foreground,
        theme.shadow(AeroElevation.sm),
      ),
      AeroToggleGroupVariant.glass => (c.accent, c.onAccent, c.foreground, const <BoxShadow>[]),
    };

    final textStyle = theme.typography
        .textStyle(size: widget.size.text)
        .copyWith(fontWeight: theme.typography.strongWeight);
    final textScale = scaler.scale(1).clamp(1.0, 1.6);
    final visH = math.max(
      widget.size.height,
      widget.size.height * 0.6 + textStyle.fontSize! * textStyle.height! * textScale,
    );
    final hitH = math.max(theme.minTouchTarget, visH);
    final padX = widget.size.height * 0.35;
    final iconSize = widget.size.icon * math.min(textScale, 1.3);

    return LayoutBuilder(
      builder: (context, constraints) {
        final natural = [
          for (final it in widget.items)
            math.max(
              visH,
              (it.label == null ? 0.0 : _textWidth(it.label!, textStyle, scaler)) +
                  (it.icon == null ? 0.0 : iconSize) +
                  (it.label != null && it.icon != null ? 6 : 0) +
                  padX * 2,
            ),
        ];
        final avail = constraints.hasBoundedWidth ? constraints.maxWidth - 2 * inset : double.infinity;
        final sum = natural.fold(0.0, (a, b) => a + b);
        final widths = (widget.expand && avail.isFinite) || sum > avail ? List.filled(n, avail / n) : natural;
        final offsets = <double>[];
        var run = 0.0;
        for (final w in widths) {
          offsets.add(run);
          run += w;
        }
        _widths = widths;
        _offsets = offsets;
        _innerW = run;
        final totalW = run + 2 * inset;

        // Slot i in track coordinates, laid out start to end.
        Rect slot(int i) {
          final left = rtl ? inset + run - offsets[i] - widths[i] : inset + offsets[i];
          return Rect.fromLTWH(left, inset, widths[i], visH - 2 * inset);
        }

        final slots = [for (var i = 0; i < n; i++) slot(i)];

        final track = AnimatedBuilder(
          animation: Listenable.merge([_pos, _show, _press, ..._fills]),
          builder: (context, _) {
            final pos = _pos.value.clamp(-0.2, n - 1 + 0.2);
            final show = _show.value.clamp(0.0, 1.0);
            final fills = [for (final f in _fills) f.value.clamp(0.0, 1.0)];
            final reduce = aeroReduceMotion(context);

            final items = <Widget>[
              for (var i = 0; i < n; i++)
                Positioned.fromRect(
                  rect: slots[i],
                  child: _ToggleFace(
                    item: widget.items[i],
                    emphasis: widget.multiple ? fills[i] : show * (1 - (pos - i).abs()).clamp(0.0, 1.0),
                    activeFg: activeFg,
                    idleFg: idleFg,
                    style: textStyle,
                    iconSize: iconSize,
                    padX: padX,
                    scale: reduce || _pressed != i ? 1 : 1 - 0.08 * _press.value,
                    enabled: _enabled && widget.items[i].enabled,
                    on: _on(i),
                    onTap: () => _toggle(i),
                  ),
                ),
            ];

            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _PillPainter(
                      slots: slots,
                      multiple: widget.multiple,
                      pos: pos,
                      show: show,
                      // The pill stretches with its speed, like a drop, then settles.
                      stretch: reduce ? 0 : math.min(0.22, _pos.velocity.abs() * 0.035),
                      fills: fills,
                      radius: pillRadius,
                      color: pillColor,
                      shadows: pillShadow,
                      rtl: rtl,
                    ),
                  ),
                ),
                if (_focused && _enabled && _cursor >= 0 && _cursor < n)
                  Positioned.fromRect(
                    rect: slots[_cursor].inflate(1),
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(pillRadius + 1),
                          border: Border.all(color: c.accent, width: 2),
                        ),
                      ),
                    ),
                  ),
                ...items,
              ],
            );
          },
        );

        Widget surface;
        final radius = BorderRadius.circular(trackRadius);
        if (s.glass != null) {
          surface = AeroGlass(
            material: s.glass!,
            borderRadius: radius,
            tint: s.background == null || s.background == AeroColor.transparent ? null : s.background,
            shadow: s.elevation != null && s.elevation != AeroElevation.none,
            child: track,
          );
        } else {
          surface = DecoratedBox(
            decoration: BoxDecoration(
              color: s.background?.resolve(c),
              borderRadius: radius,
              border: (s.borderWidth ?? 0) > 0
                  ? Border.all(color: (s.borderColor ?? AeroColor.border).resolve(c), width: s.borderWidth!)
                  : null,
              boxShadow: s.elevation == null ? null : theme.shadow(s.elevation!),
            ),
            child: track,
          );
        }
        surface = SizedBox(width: totalW, height: visH, child: surface);

        final scrub = _enabled && !widget.multiple;
        Widget control = GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapDown: _enabled
              ? (d) {
                  final i = _indexAt(d.localPosition.dx, inset, rtl);
                  if (widget.items[i].enabled) _setPressed(i);
                }
              : null,
          onTapCancel: () => _setPressed(null),
          onTapUp: _enabled
              ? (d) {
                  _setPressed(null);
                  _toggle(_indexAt(d.localPosition.dx, inset, rtl));
                }
              : null,
          onHorizontalDragStart: scrub
              ? (d) {
                  _scrubbing = true;
                  _setPressed(null);
                }
              : null,
          onHorizontalDragUpdate: scrub
              ? (d) {
                  if (!_scrubbing) return;
                  final i = _indexAt(d.localPosition.dx, inset, rtl);
                  if (widget.items[i].enabled) _choose(i);
                }
              : null,
          onHorizontalDragEnd: scrub ? (_) => _scrubbing = false : null,
          onHorizontalDragCancel: scrub ? () => _scrubbing = false : null,
          child: MouseRegion(
            cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
            child: SizedBox(
              width: totalW,
              height: hitH,
              child: Center(child: surface),
            ),
          ),
        );
        if (!_enabled) control = Opacity(opacity: 0.45, child: control);

        control = Semantics(container: true, label: widget.semanticLabel, explicitChildNodes: true, child: control);

        control = FocusableActionDetector(
          enabled: _enabled,
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          onShowFocusHighlight: (v) => setState(() => _focused = v),
          shortcuts: <ShortcutActivator, Intent>{
            SingleActivator(LogicalKeyboardKey.arrowRight): _MoveIntent(rtl ? -1 : 1),
            SingleActivator(LogicalKeyboardKey.arrowLeft): _MoveIntent(rtl ? 1 : -1),
            const SingleActivator(LogicalKeyboardKey.arrowDown): const _MoveIntent(1),
            const SingleActivator(LogicalKeyboardKey.arrowUp): const _MoveIntent(-1),
            const SingleActivator(LogicalKeyboardKey.home): const _EdgeIntent(false),
            const SingleActivator(LogicalKeyboardKey.end): const _EdgeIntent(true),
            const SingleActivator(LogicalKeyboardKey.space): const ActivateIntent(),
            const SingleActivator(LogicalKeyboardKey.enter): const ActivateIntent(),
          },
          actions: <Type, Action<Intent>>{
            _MoveIntent: CallbackAction<_MoveIntent>(
              onInvoke: (i) {
                _move(i.delta);
                return null;
              },
            ),
            _EdgeIntent: CallbackAction<_EdgeIntent>(
              onInvoke: (i) {
                final edge = i.last ? _nextEnabled(n, -1) : _nextEnabled(-1, 1);
                if (edge != null) _choose(edge);
                return null;
              },
            ),
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                _toggle(_cursor);
                return null;
              },
            ),
          },
          child: control,
        );

        final margin = s.margin?.resolve();
        if (margin != null) control = Padding(padding: margin, child: control);
        return control;
      },
    );
  }
}

class _ToggleFace extends StatelessWidget {
  const _ToggleFace({
    required this.item,
    required this.emphasis,
    required this.activeFg,
    required this.idleFg,
    required this.style,
    required this.iconSize,
    required this.padX,
    required this.scale,
    required this.enabled,
    required this.on,
    required this.onTap,
  });

  final AeroToggleItem<Object?> item;

  /// 1 under the selection, 0 away from it.
  final double emphasis;
  final Color activeFg;
  final Color idleFg;
  final TextStyle style;
  final double iconSize;
  final double padX;
  final double scale;
  final bool enabled;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = Color.lerp(idleFg, activeFg, emphasis)!;
    Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        if (item.icon != null) Icon(item.icon, size: iconSize, color: fg),
        if (item.label != null)
          Flexible(
            child: Text(
              item.label!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: style.copyWith(color: fg),
            ),
          ),
      ],
    );
    content = Padding(
      padding: EdgeInsets.symmetric(horizontal: math.min(padX, 8)),
      child: content,
    );
    content = Transform.scale(
      scale: scale,
      child: Center(child: content),
    );
    if (!enabled) content = Opacity(opacity: 0.4, child: content);

    return Semantics(
      container: true,
      button: true,
      toggled: on,
      enabled: enabled,
      label: item.semanticLabel ?? item.label,
      onTap: enabled ? onTap : null,
      child: ExcludeSemantics(child: content),
    );
  }
}

class _PillPainter extends CustomPainter {
  _PillPainter({
    required this.slots,
    required this.multiple,
    required this.pos,
    required this.show,
    required this.stretch,
    required this.fills,
    required this.radius,
    required this.color,
    required this.shadows,
    required this.rtl,
  });

  final List<Rect> slots;
  final bool multiple;
  final double pos;
  final double show;
  final double stretch;
  final List<double> fills;
  final double radius;
  final Color color;
  final List<BoxShadow> shadows;
  final bool rtl;

  void _pill(Canvas canvas, Rect r, double left, double right, double opacity) {
    if (opacity <= 0.001 || r.width <= 0 || r.height <= 0) return;
    final cap = math.min(radius, r.height / 2);
    final rr = RRect.fromRectAndCorners(
      r,
      topLeft: Radius.circular(cap * left),
      bottomLeft: Radius.circular(cap * left),
      topRight: Radius.circular(cap * right),
      bottomRight: Radius.circular(cap * right),
    );
    for (final s in shadows) {
      final p = s.toPaint();
      p.color = p.color.withValues(alpha: p.color.a * opacity);
      canvas.drawRRect(rr.shift(s.offset).inflate(s.spreadRadius), p);
    }
    canvas.drawRRect(rr, Paint()..color = color.withValues(alpha: color.a * opacity));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (slots.isEmpty) return;
    if (!multiple) {
      if (show <= 0.001) return;
      final a = pos.floor().clamp(0, slots.length - 1);
      final b = pos.ceil().clamp(0, slots.length - 1);
      final t = (pos - pos.floor()).clamp(0.0, 1.0);
      var r = Rect.lerp(slots[a], slots[b], t)!;
      // Past the ends (a spring overshoot), slide by the end slot's width.
      if (pos < 0) r = r.shift(Offset(pos * slots.first.width * (rtl ? -1 : 1), 0));
      if (pos > slots.length - 1) r = r.shift(Offset((pos - slots.length + 1) * slots.last.width * (rtl ? -1 : 1), 0));
      final w = r.width * (1 + stretch);
      final h = r.height * (1 - stretch * 0.35);
      final grow = 0.86 + 0.14 * show;
      r = Rect.fromCenter(center: r.center, width: w * grow, height: h * grow);
      _pill(canvas, r, 1, 1, show);
      return;
    }

    // Multiple: each chosen toggle fills in; chosen neighbours join up.
    for (var i = 0; i < slots.length; i++) {
      final f = fills[i];
      if (f <= 0.001) continue;
      final r0 = slots[i].deflate((1 - f) * 4);
      var joinL = 0.0;
      var joinR = 0.0;
      for (final j in [i - 1, i + 1]) {
        if (j < 0 || j >= slots.length) continue;
        final join = math.min(f, fills[j]);
        if (slots[j].center.dx < slots[i].center.dx) {
          joinL = join;
        } else {
          joinR = join;
        }
      }
      // Apart, pills keep a small gap; joined, they meet on the shared edge.
      final r = Rect.fromLTRB(r0.left + 2 * (1 - joinL), r0.top, r0.right - 2 * (1 - joinR), r0.bottom);
      _pill(canvas, r, 1 - joinL, 1 - joinR, f);
    }
  }

  @override
  bool shouldRepaint(_PillPainter old) => true;
}
