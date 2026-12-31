// AeroNavBar.
//
// Installed by `aero add nav-bar`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'badge.dart';

/// One destination in an [AeroNavBar].
class AeroNavItem<T> {
  const AeroNavItem({
    required this.value,
    required this.icon,
    required this.label,
    this.activeIcon,
    this.badge,
    this.badgeCount,
    this.dot = false,
    this.semanticLabel,
  });

  final T value;
  final Widget icon;

  /// Shown while selected; defaults to [icon].
  final Widget? activeIcon;
  final String label;

  /// A short count or word on the icon ("3", "New"). Read after the label.
  /// Numbers render as an [AeroBadge.count].
  final String? badge;

  /// A count on the icon, drawn as `AeroBadge.count` ("99+" past 99) and
  /// read after the label. Ignored when [badge] is set; 0 shows nothing.
  final int? badgeCount;

  /// A dot on the icon for "something new", read as "new" after the label.
  /// Ignored when [badge] or a non-zero [badgeCount] is set.
  final bool dot;
  final String? semanticLabel;
}

/// An action in or beside an [AeroNavBar], such as "New trip": see
/// [AeroNavBar.centerAction] and [AeroNavBar.trailingAction]. It is a button,
/// not a destination: it never becomes the selected item.
class AeroNavAction {
  const AeroNavAction({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.haptic = AeroHaptic.light,
  });

  /// Usually an `Icon`. Drawn in the accent's `on` color in the middle of the
  /// bar, in the glass's foreground color at its trailing end.
  final Widget icon;

  /// Read by screen readers ("New trip"). Required: the button has no text.
  final String semanticLabel;

  /// `null` disables the button.
  final VoidCallback? onPressed;
  final AeroHaptic haptic;
}

/// Where the bar sits.
enum AeroNavBarStyle {
  /// A glass capsule floating above the content, inset from the edges.
  floating,

  /// A full-width glass bar fixed to the bottom edge.
  docked,
}

/// How an [AeroNavBar] marks the selected item.
enum AeroNavBarTone {
  /// An accent-tinted pill; the other items are faded.
  tinted,

  /// A grey pill behind an accent icon and label; the other items are in the
  /// foreground color. Labels are small and semibold.
  neutral,
}

/// Bottom navigation between three to five top-level destinations.
///
/// Put it in a `Stack` over your content (or in `Scaffold.bottomNavigationBar`)
/// so the page shows through the glass. It pads itself above the home
/// indicator; pad your scrolling content by [AeroNavBar.heightOf] so the last
/// item can scroll clear of the bar.
///
/// ```dart
/// AeroNavBar(
///   value: tab,
///   onChanged: (t) => setState(() => tab = t),
///   items: const [
///     AeroNavItem(value: 0, icon: Icon(Icons.explore_outlined), label: 'Explore'),
///     AeroNavItem(value: 1, icon: Icon(Icons.luggage_outlined), label: 'Trips', badge: '2'),
///     AeroNavItem(value: 2, icon: Icon(Icons.person_outline), label: 'Profile'),
///   ],
/// )
/// ```
///
/// A floating bar can also be dragged: a finger moving along it picks the
/// selection up as a crystal lens that bends the icons it passes over, and
/// lets go on the nearest one. Under reduced motion the pill just follows.
///
/// Tapping the selected item again calls [onReselect]: scroll to top there.
/// Give it [hideOnScroll] and it slides away while the user scrolls down and
/// springs back as soon as they scroll up. [centerAction] adds a raised
/// accent button between the middle items; [trailingAction] puts a quieter
/// round one at the trailing end, detached from a floating bar:
///
/// ```dart
/// AeroNavBar(
///   tone: AeroNavBarTone.neutral,
///   trailingAction: AeroNavAction(
///     icon: const Icon(Icons.add_rounded),
///     semanticLabel: 'Add entry',
///     onPressed: addEntry,
///   ),
///   // value, onChanged, items…
/// )
/// ```
class AeroNavBar<T> extends StatefulWidget {
  const AeroNavBar({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.style = AeroNavBarStyle.floating,
    this.showLabels = true,
    this.haptic = AeroHaptic.selection,
    this.semanticLabel,
    this.onReselect,
    this.hideOnScroll,
    this.centerAction,
    this.trailingAction,
    this.tone = AeroNavBarTone.tinted,
    this.className,
    this.boxStyle,
  }) : assert(items.length >= 2 && items.length <= 6, 'AeroNavBar needs two to six items.'),
       assert(
         centerAction == null || trailingAction == null,
         'Give AeroNavBar a centerAction or a trailingAction, not both.',
       );

  final List<AeroNavItem<T>> items;
  final T value;
  final ValueChanged<T>? onChanged;
  final AeroNavBarStyle style;
  final bool showLabels;
  final AeroHaptic haptic;
  final String? semanticLabel;

  /// Called with the current value when its item is tapped again. The usual
  /// response is scrolling that page back to the top.
  final ValueChanged<T>? onReselect;

  /// The page's scroll controller. While it scrolls down, the bar slides
  /// below the screen edge; scrolling up, or reaching the top, brings it back
  /// on a spring. Under reduced motion it hides and shows without sliding.
  /// It never hides while a screen reader is running.
  final ScrollController? hideOnScroll;

  /// A raised accent button in the middle of the bar. Not together with
  /// [trailingAction].
  final AeroNavAction? centerAction;

  /// A round button at the trailing end (the left in right-to-left layouts).
  /// Floating: a separate circle beside the bar, in the same glass and height.
  /// Docked: a round button inside the bar. It takes about 72 px from the
  /// items, so keep to four or five of them on a phone. Not together with
  /// [centerAction].
  final AeroNavAction? trailingAction;

  /// How the selected item is marked.
  final AeroNavBarTone tone;

  /// Utility classes over the bar's container. Floating defaults to
  /// `glass rounded-full px-1`; docked to thick glass, no shadow. `bg-*`
  /// tints the glass. The glass, tint, radius and shadow also apply to a
  /// floating [trailingAction].
  final String? className;

  /// A typed style applied after [className]. (Named `boxStyle` because
  /// [style] already picks floating or docked.)
  final AeroStyle? boxStyle;

  /// Bar height without the safe-area inset.
  static const double barHeight = 60;

  /// Between a floating bar and its detached [trailingAction].
  static const double _trailingGap = 8;

  /// How much of the bottom edge the bar covers, safe area included. Pad
  /// scrolling content by this much.
  static double heightOf(BuildContext context, {AeroNavBarStyle style = AeroNavBarStyle.floating}) {
    final safe = MediaQuery.paddingOf(context).bottom;
    return style == AeroNavBarStyle.floating ? barHeight + math.max(safe, 12) + 8 : barHeight + safe;
  }

  @override
  State<AeroNavBar<T>> createState() => _AeroNavBarState<T>();
}

class _AeroNavBarState<T> extends State<AeroNavBar<T>> with TickerProviderStateMixin {
  late final AnimationController _pos = AnimationController.unbounded(vsync: this, value: _index.toDouble());

  /// 0 shown, 1 hidden below the edge.
  late final AnimationController _hide = AnimationController.unbounded(vsync: this, value: 0);
  bool _hidden = false;

  /// 0 at rest, 1 while the selection is held as a lens.
  late final AnimationController _hold = AnimationController.unbounded(vsync: this, value: 0);
  int? _over;

  void _dragStart(double itemW, bool rtl, Offset at) {
    _over = _index;
    if (!aeroReduceMotion(context)) {
      _hold.springTo(1, AeroTheme.of(context).motion.snappy, velocity: _hold.velocity);
    }
    _dragTo(itemW, rtl, at);
  }

  void _dragTo(double itemW, bool rtl, Offset at) {
    if (_over == null) return;
    final n = widget.items.length;
    final slot = (at.dx / itemW - 0.5).clamp(0.0, n - 1.0);
    final p = rtl ? n - 1 - slot : slot;
    if (aeroReduceMotion(context)) {
      _pos.value = p;
    } else {
      // A stiff spring, not a jump, so the lens catches up with the finger.
      _pos.springTo(p, AeroTheme.of(context).motion.snappy, velocity: _pos.velocity);
    }
    if (p.round() != _over) {
      _over = p.round();
      aeroHaptic(context, widget.haptic);
    }
  }

  void _dragEnd() {
    final i = _over;
    if (i == null) return;
    _over = null;
    final motion = AeroTheme.of(context).motion;
    if (aeroReduceMotion(context)) {
      _hold.value = 0;
    } else {
      _hold.springTo(0, motion.smooth, velocity: _hold.velocity);
    }
    if (i != _index) widget.onChanged?.call(widget.items[i].value);
    // Settle on what is selected now, which the app may have refused to change.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _over != null) return;
      if (aeroReduceMotion(context)) {
        _pos.value = _index.toDouble();
      } else {
        _pos.springTo(_index.toDouble(), motion.smooth, velocity: _pos.velocity);
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  int get _index => math.max(0, widget.items.indexWhere((i) => i.value == widget.value));

  @override
  void initState() {
    super.initState();
    widget.hideOnScroll?.addListener(_onScroll);
  }

  void _onScroll() {
    final c = widget.hideOnScroll!;
    if (!c.hasClients || c.positions.length != 1) return;
    final p = c.position;
    if (p.pixels <= p.minScrollExtent + 4) {
      _setHidden(false);
    } else if (p.userScrollDirection == ScrollDirection.reverse) {
      _setHidden(true);
    } else if (p.userScrollDirection == ScrollDirection.forward) {
      _setHidden(false);
    }
  }

  void _setHidden(bool hidden) {
    if (!mounted) return;
    if (hidden && MediaQuery.accessibleNavigationOf(context)) hidden = false;
    if (hidden == _hidden) return;
    setState(() => _hidden = hidden);
    if (aeroReduceMotion(context)) {
      _hide.value = hidden ? 1 : 0;
    } else {
      _hide.springTo(hidden ? 1 : 0, AeroTheme.of(context).motion.smooth, velocity: _hide.velocity);
    }
  }

  @override
  void didUpdateWidget(AeroNavBar<T> old) {
    super.didUpdateWidget(old);
    if (old.hideOnScroll != widget.hideOnScroll) {
      old.hideOnScroll?.removeListener(_onScroll);
      widget.hideOnScroll?.addListener(_onScroll);
      if (widget.hideOnScroll == null) _setHidden(false);
    }
    if (old.value != widget.value && _over == null) {
      if (aeroReduceMotion(context)) {
        _pos.value = _index.toDouble();
      } else {
        _pos.springTo(_index.toDouble(), AeroTheme.of(context).motion.smooth, velocity: _pos.velocity);
      }
    }
  }

  @override
  void dispose() {
    widget.hideOnScroll?.removeListener(_onScroll);
    _pos.dispose();
    _hide.dispose();
    _hold.dispose();
    super.dispose();
  }

  void _select(int i) {
    if (widget.onChanged == null) return;
    final item = widget.items[i.clamp(0, widget.items.length - 1)];
    if (item.value == widget.value) {
      widget.onReselect?.call(item.value);
      return;
    }
    aeroHaptic(context, widget.haptic);
    widget.onChanged!(item.value);
  }

  /// Lays the held lens over [capsule], where it can swell past the bar's edge
  /// and read the icons under it.
  Widget _lensOver(Widget capsule, AeroStyle s, int slots, bool rtl) {
    final pad = s.padding?.resolve().resolve(Directionality.of(context)) ?? EdgeInsets.zero;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        capsule,
        Positioned.fill(
          child: IgnorePointer(
            child: LayoutBuilder(
              builder: (context, constraints) => AnimatedBuilder(
                animation: Listenable.merge([_pos, _hold]),
                builder: (context, _) {
                  final held = _hold.value;
                  if (held < 0.02) return const SizedBox.shrink();
                  final itemW = (constraints.maxWidth - pad.horizontal) / slots;
                  final p = _pos.value.clamp(0.0, slots - 1.0);
                  // Quick moves draw the lens out sideways and thin it.
                  final speed = math.min(1.0, _pos.velocity.abs() * 0.06);
                  final w = itemW + 14 * held + 10 * speed;
                  final h = constraints.maxHeight + 12 * held - 6 * speed;
                  final x = pad.left + ((rtl ? slots - 1 - p : p) + 0.5) * itemW - w / 2;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: x,
                        top: (constraints.maxHeight - h) / 2,
                        width: w,
                        height: h,
                        child: AeroGlass(material: AeroGlassMaterial.clear, borderRadius: BorderRadius.circular(h / 2)),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final floating = widget.style == AeroNavBarStyle.floating;
    final safe = MediaQuery.paddingOf(context).bottom;
    final n = widget.items.length;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final action = widget.centerAction;
    final half = n ~/ 2;
    final trailing = widget.trailingAction;
    final neutral = widget.tone == AeroNavBarTone.neutral;
    final slots = action == null ? n : n + 1;
    // Item index (fractional while moving) to slot, skipping the action's slot.
    double slotOf(double p) => action == null ? p : p + (p - (half - 1)).clamp(0.0, 1.0);

    Widget bar = LayoutBuilder(
      builder: (context, constraints) {
        final itemW = constraints.maxWidth / slots;
        final tabs = Stack(
          children: [
            // The selection pill. It stretches with its speed, like a drop.
            AnimatedBuilder(
              animation: Listenable.merge([_pos, _hold]),
              builder: (context, _) {
                final p = _pos.value.clamp(-0.2, n - 1 + 0.2);
                final stretch = math.min(0.35, _pos.velocity.abs() * 0.04);
                final w = (itemW - (neutral && floating ? 0 : 8)) * (1 + stretch);
                final slot = slotOf(p);
                // Held, the pill gives way to the lens.
                final faded = 1 - 0.7 * _hold.value.clamp(0.0, 1.0);
                var x = (rtl ? (slots - 1 - slot) : slot) * itemW + (itemW - w) / 2;
                // A full-width pill has no slack at the ends: keep it inside.
                if (neutral) x = x.clamp(0.0, math.max(0.0, constraints.maxWidth - w));
                return Positioned(
                  left: x,
                  top: neutral ? 4 : 6,
                  bottom: neutral ? 4 : 6,
                  width: w,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: neutral
                          ? c.foreground.withValues(alpha: 0.1 * faded)
                          : c.accent.withValues(alpha: (theme.isDark ? 0.22 : 0.12) * faded),
                      borderRadius: BorderRadius.circular(floating ? 999 : theme.radii.lg),
                    ),
                  ),
                );
              },
            ),
            Row(
              children: [
                for (var i = 0; i < n; i++) ...[
                  // The action's slot; the button itself sits outside the
                  // tab bar's semantics node, whose children must all be tabs.
                  if (action != null && i == half) const Spacer(),
                  Expanded(
                    child: _NavButton(
                      item: widget.items[i],
                      selected: i == _index,
                      enabled: widget.onChanged != null,
                      showLabel: widget.showLabels,
                      neutral: neutral,
                      onTap: () => _select(i),
                    ),
                  ),
                ],
              ],
            ),
          ],
        );
        // With a centre action the tabs are not one track to drag along.
        final draggable = floating && action == null && widget.onChanged != null;
        return SizedBox(
          height: AeroNavBar.barHeight,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  excludeFromSemantics: true,
                  onHorizontalDragStart: draggable ? (d) => _dragStart(itemW, rtl, d.localPosition) : null,
                  onHorizontalDragUpdate: draggable ? (d) => _dragTo(itemW, rtl, d.localPosition) : null,
                  onHorizontalDragEnd: draggable ? (_) => _dragEnd() : null,
                  onHorizontalDragCancel: draggable ? _dragEnd : null,
                  child: Semantics(
                    container: true,
                    role: SemanticsRole.tabBar,
                    label: widget.semanticLabel,
                    explicitChildNodes: true,
                    child: tabs,
                  ),
                ),
              ),
              if (action != null)
                Positioned(
                  left: (rtl ? slots - 1 - half : half) * itemW,
                  width: itemW,
                  top: 0,
                  bottom: 0,
                  child: _CenterButton(action: action),
                ),
            ],
          ),
        );
      },
    );

    // Arrow keys move between destinations, and to the trailing action, once
    // one of them has focus.
    Widget arrowKeys(Widget child) => Shortcuts(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.arrowLeft): DirectionalFocusIntent(TraversalDirection.left),
        SingleActivator(LogicalKeyboardKey.arrowRight): DirectionalFocusIntent(TraversalDirection.right),
      },
      child: FocusTraversalGroup(child: child),
    );

    // Bars keep their size: labels grow with the text setting up to 1.3×.
    bar = MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: bar);

    final Widget result;
    if (floating) {
      final s = resolveAeroStyle(
        context,
        base: const AeroStyle(
          glass: AeroGlassMaterial.regular,
          radius: AeroCorner.token(AeroRadius.full),
          padding: AeroInsets.symmetric(horizontal: 4),
        ),
        className: widget.className,
        style: widget.boxStyle,
      );
      Widget capsule = _lensOver(
        buildAeroBox(context, s, child: trailing == null ? arrowKeys(bar) : bar),
        s,
        slots,
        rtl,
      );
      if (trailing != null) {
        capsule = arrowKeys(
          // The two glass surfaces never overlap: one backdrop serves both.
          AeroGlassGroup(
            child: Row(
              spacing: AeroNavBar._trailingGap,
              children: [
                Expanded(child: capsule),
                _TrailingButton(
                  action: trailing,
                  size: AeroNavBar.barHeight,
                  surface: AeroStyle(
                    glass: s.glass,
                    background: s.background,
                    radius: s.radius,
                    elevation: s.elevation,
                  ),
                ),
              ],
            ),
          ),
        );
      }
      result = Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, math.max(safe, 12)),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: capsule),
        ),
      );
    } else {
      if (trailing != null) {
        bar = Row(
          children: [
            Expanded(child: bar),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 4, end: 12),
              child: _TrailingButton(
                action: trailing,
                size: math.max(48, theme.minTouchTarget),
                surface: AeroStyle(
                  background: AeroColor.foreground.withOpacity(theme.isDark ? 0.14 : 0.08),
                  radius: const AeroCorner.token(AeroRadius.full),
                ),
              ),
            ),
          ],
        );
      }
      final s = resolveAeroStyle(
        context,
        base: const AeroStyle(glass: AeroGlassMaterial.thick, elevation: AeroElevation.none),
        className: widget.className,
        style: widget.boxStyle,
      );
      result = buildAeroBox(
        context,
        s,
        child: Padding(
          padding: EdgeInsets.only(bottom: safe),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.border, width: 0.5)),
            ),
            child: arrowKeys(bar),
          ),
        ),
      );
    }
    if (widget.hideOnScroll == null && _hide.value == 0) return result;
    return AnimatedBuilder(
      animation: _hide,
      builder: (context, child) => IgnorePointer(
        ignoring: _hidden,
        child: ExcludeFocus(
          excluding: _hidden,
          child: FractionalTranslation(
            // Past its own height, plus room for the floating shadow.
            translation: Offset(0, _hide.value * 1.25),
            child: child,
          ),
        ),
      ),
      child: result,
    );
  }
}

class _CenterButton extends StatelessWidget {
  const _CenterButton({required this.action});
  final AeroNavAction action;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final d = math.max(48.0, theme.minTouchTarget);
    return Center(
      child: AeroPressable(
        onPressed: action.onPressed,
        haptic: action.haptic,
        semanticLabel: action.semanticLabel,
        scale: 0.9,
        focusRadius: BorderRadius.circular(999),
        child: Opacity(
          opacity: action.onPressed == null ? 0.45 : 1,
          child: Container(
            width: d,
            height: d,
            decoration: BoxDecoration(
              color: c.accent,
              shape: BoxShape.circle,
              boxShadow: theme.shadow(AeroElevation.md),
            ),
            child: Center(
              child: IconTheme.merge(
                data: IconThemeData(color: c.onAccent, size: 24),
                child: ExcludeSemantics(child: action.icon),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The round button at the trailing end, on the given [surface].
class _TrailingButton extends StatelessWidget {
  const _TrailingButton({required this.action, required this.size, required this.surface});
  final AeroNavAction action;
  final double size;
  final AeroStyle surface;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final glass = surface.glass != null;
    return AeroGlassTouch(
      enabled: glass && action.onPressed != null,
      child: AeroPressable(
        onPressed: action.onPressed,
        haptic: action.haptic,
        semanticLabel: action.semanticLabel,
        scale: glass ? 1.05 : 0.9,
        focusRadius: BorderRadius.circular(surface.radius?.resolve(theme.radii) ?? 0),
        child: SizedBox.square(
          dimension: size,
          child: buildAeroBox(
            context,
            surface,
            child: Center(
              // Only the icon dims when disabled: fading glass would lose its blur.
              child: Opacity(
                opacity: action.onPressed == null ? 0.45 : 1,
                child: IconTheme.merge(
                  data: const IconThemeData(size: 26),
                  child: ExcludeSemantics(child: action.icon),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.enabled,
    required this.showLabel,
    required this.neutral,
    required this.onTap,
  });

  final AeroNavItem<Object?> item;
  final bool selected;
  final bool enabled;
  final bool showLabel;
  final bool neutral;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final color = selected
        ? c.accent
        : neutral
        ? c.foreground
        : c.foreground.withValues(alpha: 0.75);
    final label = item.semanticLabel ?? item.label;
    final hasCount = (item.badgeCount ?? 0) > 0;
    // A surface-colored rim lifts the badge off the icon.
    const rim = AeroStyle(borderWidth: 1.5, borderColor: AeroColor.surface);
    final numeric = item.badge == null ? null : int.tryParse(item.badge!);
    final Widget? badge = item.badge != null
        ? (numeric != null && numeric >= 0
              ? AeroBadge.count(numeric, size: AeroBadgeSize.sm, style: rim)
              : AeroBadge(
                  item.badge!,
                  size: AeroBadgeSize.sm,
                  style: AeroBadge.solidStyle(AeroBadgeVariant.destructive).merge(rim),
                ))
        : hasCount
        ? AeroBadge.count(item.badgeCount!, size: AeroBadgeSize.sm, style: rim)
        : item.dot
        ? const AeroBadge.dot(size: AeroBadgeSize.sm, style: rim)
        : null;
    final spoken =
        item.badge ??
        (hasCount
            ? (item.badgeCount! > 99 ? '99+' : '${item.badgeCount}')
            : item.dot
            ? 'new'
            : null);

    final icon = Stack(
      clipBehavior: Clip.none,
      children: [
        IconTheme.merge(
          data: IconThemeData(color: color, size: 24),
          child: selected ? (item.activeIcon ?? item.icon) : item.icon,
        ),
        if (badge != null)
          PositionedDirectional(
            top: item.badge == null && !hasCount ? 0 : -4,
            start: item.badge == null && !hasCount ? 18 : 14,
            child: badge,
          ),
      ],
    );

    return Semantics(
      container: true,
      role: SemanticsRole.tab,
      selected: selected,
      enabled: enabled,
      label: spoken == null ? label : '$label, $spoken',
      onTap: enabled ? onTap : null,
      child: ExcludeSemantics(
        child: AeroPressable(
          onPressed: enabled ? onTap : null,
          isButton: false,
          scale: 0.9,
          focusRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: AeroNavBar.barHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 2,
              children: [
                icon,
                if (showLabel)
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography
                        .textStyle(color: color, size: AeroTextSize.xs)
                        .copyWith(fontSize: 10, fontWeight: selected || neutral ? FontWeight.w600 : FontWeight.w500),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
