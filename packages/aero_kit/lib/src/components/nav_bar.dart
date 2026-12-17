// AeroNavBar.
//
// Installed by `aero add nav-bar`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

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

/// A prominent action in the middle of an [AeroNavBar], such as "New trip".
/// It is a button, not a destination: it never becomes the selected item.
class AeroNavAction {
  const AeroNavAction({required this.icon, required this.semanticLabel, required this.onPressed, this.haptic = AeroHaptic.light});

  /// Usually an `Icon`; drawn in the accent's `on` color.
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
/// Tapping the selected item again calls [onReselect]: scroll to top there.
/// Give it [hideOnScroll] and it slides away while the user scrolls down and
/// springs back as soon as they scroll up. [centerAction] adds a raised
/// accent button between the middle items.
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
    this.className,
    this.boxStyle,
  }) : assert(items.length >= 2 && items.length <= 6, 'AeroNavBar needs two to six items.');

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

  /// A raised accent button in the middle of the bar.
  final AeroNavAction? centerAction;

  /// Utility classes over the bar's container. Floating defaults to
  /// `glass rounded-full px-1`; docked to thick glass, no shadow. `bg-*`
  /// tints the glass.
  final String? className;

  /// A typed style applied after [className]. (Named `boxStyle` because
  /// [style] already picks floating or docked.)
  final AeroStyle? boxStyle;

  /// Bar height without the safe-area inset.
  static const double barHeight = 64;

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
    if (old.value != widget.value) {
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
              animation: _pos,
              builder: (context, _) {
                final p = _pos.value.clamp(-0.2, n - 1 + 0.2);
                final stretch = math.min(0.35, _pos.velocity.abs() * 0.04);
                final w = (itemW - 8) * (1 + stretch);
                final slot = slotOf(p);
                final x = (rtl ? (slots - 1 - slot) : slot) * itemW + (itemW - w) / 2;
                return Positioned(
                  left: x,
                  top: 6,
                  bottom: 6,
                  width: w,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.accent.withValues(alpha: theme.isDark ? 0.22 : 0.12),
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
                      onTap: () => _select(i),
                    ),
                  ),
                ],
              ],
            ),
          ],
        );
        return SizedBox(
          height: AeroNavBar.barHeight,
          child: Stack(
            children: [
              Positioned.fill(
                child: Semantics(
                  container: true,
                  role: SemanticsRole.tabBar,
                  label: widget.semanticLabel,
                  explicitChildNodes: true,
                  child: tabs,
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

    // Arrow keys move between destinations once one has focus.
    bar = Shortcuts(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.arrowLeft): DirectionalFocusIntent(TraversalDirection.left),
        SingleActivator(LogicalKeyboardKey.arrowRight): DirectionalFocusIntent(TraversalDirection.right),
      },
      child: FocusTraversalGroup(child: bar),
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
      result = Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, math.max(safe, 12)),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: buildAeroBox(context, s, child: bar),
          ),
        ),
      );
    } else {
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
            child: bar,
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
            decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle, boxShadow: theme.shadow(AeroElevation.md)),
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

class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.selected, required this.enabled, required this.showLabel, required this.onTap});

  final AeroNavItem<Object?> item;
  final bool selected;
  final bool enabled;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final color = selected ? c.accent : c.muted;
    final label = item.semanticLabel ?? item.label;
    final hasCount = (item.badgeCount ?? 0) > 0;
    // A surface-colored rim lifts the badge off the icon.
    const rim = AeroStyle(borderWidth: 1.5, borderColor: AeroColor.surface);
    final numeric = item.badge == null ? null : int.tryParse(item.badge!);
    final Widget? badge = item.badge != null
        ? (numeric != null && numeric >= 0
              ? AeroBadge.count(numeric, size: AeroBadgeSize.sm, style: rim)
              : AeroBadge(item.badge!, size: AeroBadgeSize.sm, style: AeroBadge.solidStyle(AeroBadgeVariant.destructive).merge(rim)))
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
                        .copyWith(fontSize: 11, fontWeight: selected ? FontWeight.w600 : FontWeight.w500),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
