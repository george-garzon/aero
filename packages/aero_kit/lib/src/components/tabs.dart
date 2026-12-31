// AeroTabs: a segmented control with a sliding, draggable thumb, or an
// underlined tab row.
//
// Installed by `aero add tabs`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'badge.dart';

/// One segment of [AeroTabs].
class AeroTab<T> {
  const AeroTab({
    required this.value,
    required this.label,
    this.icon,
    this.semanticLabel,
    this.badge,
    this.enabled = true,
  });

  final T value;
  final String label;
  final IconData? icon;
  final String? semanticLabel;

  /// A small count after the label (`AeroBadge.count`, "99+" past 99), read
  /// after the label. `null` or 0 shows nothing.
  final int? badge;

  /// A disabled tab is dimmed, skipped by the arrow keys and ignores taps.
  final bool enabled;
}

/// How [AeroTabs] draws the selection.
enum AeroTabsVariant {
  /// A raised thumb on a tinted track, like iOS's segmented control.
  segmented,

  /// Labels over a hairline with an accent underline that springs between
  /// tabs and stretches with its speed. For page-level tabs.
  underline,
}

enum AeroTabsSize {
  sm(32, AeroTextSize.xs),
  md(36, AeroTextSize.sm),
  lg(44, AeroTextSize.base);

  const AeroTabsSize(this.height, this.text);
  final double height;
  final AeroTextSize text;
}

/// A segmented control for switching between a few views.
///
/// The thumb follows the selection on a spring, can be dragged between
/// segments, and keeps its momentum when the selection changes mid-flight.
/// It is a single tab stop: arrow keys, Home and End move the selection,
/// skipping disabled tabs.
///
/// [AeroTabsVariant.underline] draws an underline instead of a thumb. With
/// [scrollable], tabs keep their natural width in a horizontal scroller that
/// brings the selected tab into view whenever it changes.
///
/// ```dart
/// AeroTabs<String>(
///   value: view,
///   onChanged: (v) => setState(() => view = v),
///   tabs: const [
///     AeroTab(value: 'week', label: 'Week'),
///     AeroTab(value: 'month', label: 'Month'),
///     AeroTab(value: 'year', label: 'Year'),
///   ],
/// )
/// ```
class AeroTabs<T> extends StatefulWidget {
  const AeroTabs({
    super.key,
    required this.tabs,
    required this.value,
    required this.onChanged,
    this.size = AeroTabsSize.md,
    this.expand = true,
    this.haptic = AeroHaptic.selection,
    this.semanticLabel,
    this.focusNode,
    this.glass = false,
    this.variant = AeroTabsVariant.segmented,
    this.scrollable = false,
    this.className,
    this.style,
  }) : assert(tabs.length >= 2, 'AeroTabs needs at least two tabs.');

  final List<AeroTab<T>> tabs;
  final T value;

  /// `null` disables the control.
  final ValueChanged<T>? onChanged;
  final AeroTabsSize size;

  /// Fill the available width with equal segments. Otherwise every segment
  /// is as wide as the widest label.
  final bool expand;
  final AeroHaptic haptic;
  final String? semanticLabel;
  final FocusNode? focusNode;

  /// A frosted-glass track, for tabs over photos and maps. While dragged,
  /// the thumb swells into a clear glass lens; at rest it is solid. A
  /// `glass`, `glass-thin` or `glass-thick` utility in [className] does the
  /// same and picks the track's material.
  final bool glass;

  final AeroTabsVariant variant;

  /// Lay tabs out at their natural width in a horizontal scroller, for many
  /// tabs or long labels. [expand] is ignored, and the thumb is not
  /// draggable (a horizontal drag scrolls instead).
  final bool scrollable;

  /// Utility classes for the track: `bg-*`, `rounded-*`, `border`, `m-*`.
  /// Segmented defaults to `bg-subtle rounded-lg`; underline has no fill.
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroTabs<T>> createState() => _AeroTabsState<T>();
}

class _NextTabIntent extends Intent {
  const _NextTabIntent(this.delta);
  final int delta;
}

class _EdgeTabIntent extends Intent {
  const _EdgeTabIntent(this.last);
  final bool last;
}

class _AeroTabsState<T> extends State<AeroTabs<T>> with TickerProviderStateMixin {
  late final AnimationController _pos = AnimationController.unbounded(vsync: this, value: _index.toDouble());
  late final AnimationController _squeeze = AnimationController(vsync: this, value: 0, duration: const Duration(milliseconds: 160));
  ScrollController? _scroll;
  bool _focused = false;
  int? _pressed;
  bool _dragging = false;
  double _dragStart = 0;
  double _dragOrigin = 0;

  // The last layout, for hit testing and scrolling into view.
  List<double> _offsets = const [];
  List<double> _widths = const [];

  int get _index => math.max(0, widget.tabs.indexWhere((t) => t.value == widget.value));
  bool get _enabled => widget.onChanged != null;
  bool get _underline => widget.variant == AeroTabsVariant.underline;

  /// Space between the track edge and the first segment.
  double get _inset => _underline ? 0 : 3;

  @override
  void initState() {
    super.initState();
    if (widget.scrollable) {
      _scroll = ScrollController();
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(_index, animate: false));
    }
  }

  @override
  void didUpdateWidget(AeroTabs<T> old) {
    super.didUpdateWidget(old);
    if (widget.scrollable && _scroll == null) _scroll = ScrollController();
    if (old.value != widget.value || old.tabs.length != widget.tabs.length) {
      _animateTo(_index);
      if (widget.scrollable) WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(_index));
    }
  }

  @override
  void dispose() {
    _pos.dispose();
    _squeeze.dispose();
    _scroll?.dispose();
    super.dispose();
  }

  void _animateTo(int index) {
    if (aeroReduceMotion(context)) {
      _pos.value = index.toDouble();
      return;
    }
    _pos.springTo(index.toDouble(), AeroTheme.of(context).motion.smooth, velocity: _pos.velocity);
  }

  /// Scrolls so tab [i] sits in the middle of the viewport, where possible.
  void _reveal(int i, {bool animate = true}) {
    final c = _scroll;
    if (!mounted || c == null || !c.hasClients || i >= _offsets.length) return;
    final p = c.position;
    final target = (_inset + _offsets[i] + _widths[i] / 2 - p.viewportDimension / 2).clamp(p.minScrollExtent, p.maxScrollExtent);
    if ((target - p.pixels).abs() < 0.5) return;
    if (!animate || aeroReduceMotion(context)) {
      c.jumpTo(target);
    } else {
      c.animateTo(target, duration: AeroTheme.of(context).motion.normal, curve: AeroTheme.of(context).motion.standard);
    }
  }

  void _select(int index) {
    if (!_enabled) return;
    final i = index.clamp(0, widget.tabs.length - 1);
    if (!widget.tabs[i].enabled) {
      _animateTo(_index);
      return;
    }
    if (widget.tabs[i].value == widget.value) {
      _animateTo(i);
      return;
    }
    aeroHaptic(context, widget.haptic);
    widget.onChanged!(widget.tabs[i].value);
  }

  /// The next enabled tab from [from] in [step] direction, or `null`.
  int? _enabledFrom(int from, int step) {
    for (var i = from; i >= 0 && i < widget.tabs.length; i += step) {
      if (widget.tabs[i].enabled) return i;
    }
    return null;
  }

  void _move(int delta) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final d = rtl ? -delta : delta;
    final next = _enabledFrom(_index + d, d);
    if (next != null) _select(next);
  }

  /// The enabled tab nearest to the fractional position [pos].
  int _nearestEnabled(double pos) {
    var best = _index;
    var bestD = double.infinity;
    for (var i = 0; i < widget.tabs.length; i++) {
      final d = (i - pos).abs();
      if (widget.tabs[i].enabled && d < bestD) {
        best = i;
        bestD = d;
      }
    }
    return best;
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

  /// The natural width of a tab's content: icon, label and badge.
  double _contentWidth(AeroTab<T> t, TextStyle style, TextScaler scaler) {
    var w = _textWidth(t.label, style.copyWith(fontWeight: FontWeight.w600), scaler) + (t.icon != null ? 22 : 0);
    final b = t.badge ?? 0;
    if (b > 0) {
      final digits = _textWidth(b > 99 ? '99+' : '$b', const TextStyle(fontSize: 10, fontWeight: FontWeight.w700), scaler.clamp(maxScaleFactor: 1.3));
      w += 6 + math.max(16, digits + 8);
    }
    return w;
  }

  List<double> _segmentWidths(BoxConstraints c, TextStyle style) {
    final n = widget.tabs.length;
    final scaler = MediaQuery.textScalerOf(context);
    if (widget.scrollable) {
      return [for (final t in widget.tabs) _contentWidth(t, style, scaler) + (_underline ? 28 : 32)];
    }
    if (widget.expand && c.hasBoundedWidth) return List.filled(n, (c.maxWidth - 2 * _inset) / n);
    var widest = 0.0;
    for (final t in widget.tabs) {
      widest = math.max(widest, _contentWidth(t, style, scaler));
    }
    return List.filled(n, widest + 32);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final textBase = theme.typography.textStyle(size: widget.size.text).copyWith(fontWeight: FontWeight.w500);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final n = widget.tabs.length;
    final underline = _underline;
    final inset = _inset;
    final s = resolveAeroStyle(
      context,
      base: underline || widget.glass
          ? const AeroStyle(radius: AeroCorner.token(AeroRadius.lg))
          : const AeroStyle(background: AeroColor.subtle, radius: AeroCorner.token(AeroRadius.lg)),
      className: widget.className,
      style: widget.style,
    );
    final radius = s.radius?.resolve(theme.radii) ?? theme.radii.lg;
    // The `glass` flag, or a `glass*` utility in className / style.glass.
    final glass = widget.glass || s.glass != null;

    return LayoutBuilder(builder: (context, constraints) {
      final widths = _segmentWidths(constraints, textBase);
      final offsets = <double>[];
      var run = 0.0;
      for (final w in widths) {
        offsets.add(run);
        run += w;
      }
      _widths = widths;
      _offsets = offsets;
      final innerW = run;
      final totalW = innerW + 2 * inset;
      final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
      final h = underline
          ? math.max(theme.minTouchTarget, (widget.size.height + 8) * scale)
          : math.max(widget.size.height, widget.size.height * scale);

      // Start edge and width of the selection at fractional position [p].
      double startOf(double p) {
        if (p <= 0) return p * widths.first;
        if (p >= n - 1) return offsets[n - 1] + (p - (n - 1)) * widths.last;
        final i = p.floor();
        final t = p - i;
        return offsets[i] + (offsets[i + 1] - offsets[i]) * t;
      }

      double widthOf(double p) {
        if (p <= 0) return widths.first;
        if (p >= n - 1) return widths.last;
        final i = p.floor();
        return widths[i] + (widths[i + 1] - widths[i]) * (p - i);
      }

      // Left edge, in the track, of a selection starting at [start] with [w].
      double leftOf(double start, double w) => rtl ? innerW - start - w : start;

      int indexAt(double localX) {
        final x = rtl ? innerW - (localX - inset) : localX - inset;
        for (var i = 0; i < n; i++) {
          if (x < offsets[i] + widths[i]) return i;
        }
        return n - 1;
      }

      final draggable = _enabled && !widget.scrollable;

      final track = AnimatedBuilder(
        animation: Listenable.merge([_pos, _squeeze]),
        builder: (context, _) {
          final pos = _pos.value.clamp(-0.15, n - 1 + 0.15);
          final w = widthOf(pos);
          final left = leftOf(startOf(pos), w);
          final segments = Positioned.fill(
            left: inset,
            right: inset,
            child: Row(
              textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
              children: [
                for (var i = 0; i < n; i++)
                  SizedBox(
                    width: widths[i],
                    child: _Segment(
                      tab: widget.tabs[i],
                      selected: i == _index,
                      // How close the selection is: 1 under it, 0 a segment away.
                      emphasis: (1 - (pos - i).abs()).clamp(0.0, 1.0),
                      pressed: _pressed == i && i != _index,
                      enabled: _enabled && widget.tabs[i].enabled,
                      style: textBase,
                      onTap: () => _select(i),
                      onGlass: glass,
                    ),
                  ),
              ],
            ),
          );

          if (underline) {
            // The bar stretches with its speed, like a drop, then settles.
            final stretch = math.min(0.45, _pos.velocity.abs() * 0.06);
            final barW = math.max(12.0, w - 24) * (1 + stretch);
            final barLeft = left + (w - barW) / 2;
            return Stack(
              children: [
                Positioned(
                  left: barLeft,
                  bottom: 0,
                  width: barW,
                  height: 3,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.accent,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                    ),
                  ),
                ),
                if (_focused)
                  Positioned(
                    left: left + 2,
                    top: 4,
                    bottom: 6,
                    width: w - 4,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: c.accent, width: 2),
                        borderRadius: BorderRadius.circular(theme.radii.md),
                      ),
                    ),
                  ),
                segments,
              ],
            );
          }

          return Stack(
            children: [
              // The thumb. Excluded from semantics: the tabs carry the state.
              Positioned(
                left: inset + left,
                top: 3,
                width: w,
                height: h - 6,
                child: Transform.scale(
                  // Solid thumbs squeeze while dragged; glass thumbs swell.
                  scale: glass ? 1 + 0.12 * _squeeze.value : 1 - 0.04 * _squeeze.value,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // The lens exists only mid-drag, so idle tabs read no backdrop.
                      if (glass && _squeeze.value > 0.02)
                        AeroGlass(
                          material: AeroGlassMaterial.clear,
                          borderRadius: BorderRadius.circular(radius - 3),
                          shadow: false,
                        ),
                      Opacity(
                        opacity: glass ? 1 - 0.8 * _squeeze.value : 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: theme.isDark ? c.elevated : c.surface,
                            borderRadius: BorderRadius.circular(math.max(0, radius - 3)),
                            boxShadow: theme.shadow(AeroElevation.sm),
                            border: _focused
                                ? Border.all(color: c.accent, width: 2)
                                : theme.isDark
                                    ? Border.all(color: c.border, width: 0.5)
                                    : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              segments,
            ],
          );
        },
      );

      final hasBorder = (s.borderWidth ?? 0) > 0;
      Widget control = Container(
        width: totalW,
        height: h,
        decoration: underline
            ? BoxDecoration(
                color: s.background?.resolve(c),
                border: Border(bottom: BorderSide(color: (s.borderColor ?? AeroColor.border).resolve(c), width: hasBorder ? s.borderWidth! : 0.5)),
              )
            : glass
                ? null
                : BoxDecoration(
                    color: s.background?.resolve(c),
                    borderRadius: BorderRadius.circular(radius),
                    border: hasBorder ? Border.all(color: (s.borderColor ?? AeroColor.border).resolve(c), width: s.borderWidth!) : null,
                  ),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapDown: _enabled ? (d) => setState(() => _pressed = indexAt(d.localPosition.dx)) : null,
          onTapCancel: () => setState(() => _pressed = null),
          onTapUp: _enabled
              ? (d) {
                  setState(() => _pressed = null);
                  _select(indexAt(d.localPosition.dx));
                }
              : null,
          // Drag the thumb, as on iOS: only a drag that starts on it moves it.
          onHorizontalDragStart: draggable
              ? (d) {
                  if (indexAt(d.localPosition.dx) != _index) return;
                  _dragging = true;
                  _dragStart = d.localPosition.dx;
                  _dragOrigin = _pos.value;
                  _pos.stop();
                  if (!aeroReduceMotion(context)) _squeeze.forward();
                }
              : null,
          onHorizontalDragUpdate: draggable
              ? (d) {
                  if (!_dragging) return;
                  final dx = (d.localPosition.dx - _dragStart) / widths[_index];
                  _pos.value = (_dragOrigin + (rtl ? -dx : dx)).clamp(0.0, n - 1.0);
                }
              : null,
          onHorizontalDragEnd: draggable
              ? (d) {
                  if (!_dragging) return;
                  _dragging = false;
                  _squeeze.reverse();
                  _select(_nearestEnabled(_pos.value));
                }
              : null,
          onHorizontalDragCancel: draggable
              ? () {
                  if (!_dragging) return;
                  _dragging = false;
                  _squeeze.reverse();
                  _animateTo(_index);
                }
              : null,
          child: track,
        ),
      );

      if (glass && !underline) {
        control = AeroGlass(material: s.glass ?? AeroGlassMaterial.regular, borderRadius: BorderRadius.circular(radius), child: control);
      }

      // The tab bar node sits inside the focus detector and the scroller:
      // its direct children must all be tabs.
      control = Semantics(
        container: true,
        role: SemanticsRole.tabBar,
        label: widget.semanticLabel,
        explicitChildNodes: true,
        child: control,
      );

      if (widget.scrollable) {
        control = SingleChildScrollView(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          child: control,
        );
      }

      control = FocusableActionDetector(
        enabled: _enabled,
        focusNode: widget.focusNode,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.arrowRight): _NextTabIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowLeft): _NextTabIntent(-1),
          SingleActivator(LogicalKeyboardKey.home): _EdgeTabIntent(false),
          SingleActivator(LogicalKeyboardKey.end): _EdgeTabIntent(true),
        },
        actions: <Type, Action<Intent>>{
          _NextTabIntent: CallbackAction<_NextTabIntent>(onInvoke: (i) {
            _move(i.delta);
            return null;
          }),
          _EdgeTabIntent: CallbackAction<_EdgeTabIntent>(onInvoke: (i) {
            final edge = i.last ? _enabledFrom(n - 1, -1) : _enabledFrom(0, 1);
            if (edge != null) _select(edge);
            return null;
          }),
        },
        child: control,
      );

      Widget result = ConstrainedBox(
        constraints: BoxConstraints(minHeight: theme.minTouchTarget),
        child: widget.scrollable ? control : Center(widthFactor: 1, heightFactor: 1, child: control),
      );
      final margin = s.margin?.resolve();
      if (margin != null) result = Padding(padding: margin, child: result);
      return result;
    });
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.tab,
    required this.selected,
    required this.emphasis,
    required this.pressed,
    required this.enabled,
    required this.style,
    required this.onTap,
    this.onGlass = false,
  });

  final AeroTab<Object?> tab;
  final bool selected;
  final double emphasis;
  final bool pressed;
  final bool enabled;
  final TextStyle style;
  final VoidCallback onTap;

  /// Over glass the backdrop is unknown: muted grey can vanish, so idle
  /// labels use a faded foreground instead.
  final bool onGlass;

  @override
  Widget build(BuildContext context) {
    final c = AeroTheme.of(context).colors;
    final idle = onGlass ? c.foreground.withValues(alpha: 0.78) : c.muted;
    final color = Color.lerp(idle, c.foreground, emphasis)!;
    return Semantics(
      container: true,
      role: SemanticsRole.tab,
      selected: selected,
      enabled: enabled,
      label: (tab.badge ?? 0) > 0 ? '${tab.semanticLabel ?? tab.label}, ${tab.badge! > 99 ? '99+' : tab.badge}' : tab.semanticLabel ?? tab.label,
      onTap: enabled ? onTap : null,
      child: ExcludeSemantics(
        child: AnimatedOpacity(
          opacity: pressed ? 0.55 : (enabled ? 1 : 0.45),
          duration: const Duration(milliseconds: 120),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (tab.icon != null) Icon(tab.icon, size: (style.fontSize ?? 14) + 2, color: color),
                Flexible(
                  child: Text(
                    tab.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style.copyWith(color: color, fontWeight: selected ? FontWeight.w600 : FontWeight.w500),
                  ),
                ),
                if ((tab.badge ?? 0) > 0)
                  AeroBadge.count(
                    tab.badge!,
                    size: AeroBadgeSize.sm,
                    variant: selected ? AeroBadgeVariant.accent : AeroBadgeVariant.neutral,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
