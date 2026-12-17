// AeroContextMenu: long-press for a menu over a lifted preview.
//
// Installed by `aero add context-menu` (also installs `menu` and `popover`).
// Yours to edit.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'menu.dart';
import 'popover.dart';

/// Opens a menu of [items] for [child]: long-press on touch, secondary
/// click with a mouse, or Shift+F10 / the context-menu key while something
/// inside [child] has keyboard focus.
///
/// ```dart
/// AeroContextMenu<String>(
///   items: const [
///     AeroMenuItem(label: 'Share', value: 'share'),
///     AeroMenuItem(label: 'Pin to top', value: 'pin'),
///     AeroMenuDivider(),
///     AeroMenuItem(label: 'Delete', value: 'delete', destructive: true),
///   ],
///   onSelected: handle,
///   child: TripCard(trip),
/// )
/// ```
///
/// A long-press (or the keyboard) lifts [child]: a copy of it (or of
/// [preview]) springs up to [previewScale] with a shadow while the screen
/// behind it blurs and dims, and the menu grows out from under it. When the
/// preview and menu do not fit where [child] sits, the preview moves (and, if
/// it must, shrinks) so both stay inside the safe area. Closing springs the
/// preview back into place. A secondary click opens the menu at the pointer,
/// without the lift.
///
/// Tapping outside, tapping the preview, Escape and the screen reader's
/// dismiss gesture close the menu; focus returns to what had it. The menu
/// rows behave as in `showAeroMenu`. [haptic] plays when the preview lifts.
/// Under reduced motion nothing scales or springs: the backdrop and menu
/// fade, and the preview only moves if it has to.
///
/// The preview is a second copy of [child], so state inside [child] (a
/// running animation, a text field's text) is not carried over to it.
class AeroContextMenu<T> extends StatefulWidget {
  const AeroContextMenu({
    super.key,
    required this.items,
    required this.child,
    this.onSelected,
    this.preview,
    this.previewScale = 1.04,
    this.previewRadius,
    this.glass = true,
    this.haptic = AeroHaptic.medium,
    this.enabled = true,
    this.minWidth = 220,
    this.maxWidth = 280,
    this.semanticLabel,
    this.actionLabel = 'Show menu',
    this.className,
    this.style,
  });

  final List<AeroMenuEntry<T>> items;
  final Widget child;

  /// Called with the chosen item's value, after the item's own `onSelected`.
  final ValueChanged<T>? onSelected;

  /// Drawn in place of [child] while lifted, at [child]'s size.
  final Widget? preview;

  /// How much the preview grows when it lifts.
  final double previewScale;

  /// Rounds the preview's corners. Defaults to the theme's `xl` radius.
  final BorderRadius? previewRadius;

  /// Draw the menu on glass.
  final bool glass;

  /// Played when the preview lifts. The theme can turn haptics off.
  final AeroHaptic haptic;

  /// `false` leaves [child] alone: no gestures, keys or semantics action.
  final bool enabled;
  final double minWidth;
  final double maxWidth;

  /// Names the menu for screen readers. Defaults to `Menu`.
  final String? semanticLabel;

  /// The custom screen-reader action that opens the menu.
  final String actionLabel;

  /// Utility classes over the menu panel's defaults (see `AeroPopoverPanel`).
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroContextMenu<T>> createState() => _AeroContextMenuState<T>();
}

class _AeroContextMenuState<T> extends State<AeroContextMenu<T>> {
  bool _open = false;
  bool _lifted = false;

  Future<void> _show({Offset? pointer}) async {
    if (_open || !widget.enabled || widget.items.isEmpty || !mounted) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    final overlayBox = navigator.overlay?.context.findRenderObject() as RenderBox?;
    if (overlayBox == null) return;
    final childRect = aeroAnchorRect(context, ancestor: overlayBox);
    final lift = pointer == null;
    final theme = AeroTheme.of(context);
    final previousFocus = FocusManager.instance.primaryFocus;
    if (lift) aeroHaptic(context, widget.haptic);

    final preview = widget.preview ?? widget.child;
    final route = _AeroContextMenuRoute<T>(
      childRect: childRect,
      pointer: pointer == null ? null : overlayBox.globalToLocal(pointer),
      preview: lift ? preview : null,
      previewScale: widget.previewScale,
      previewRadius: widget.previewRadius ?? BorderRadius.circular(theme.radii.xl),
      items: widget.items,
      glass: widget.glass,
      minWidth: math.min(widget.minWidth, widget.maxWidth),
      maxWidth: widget.maxWidth,
      semanticLabel: widget.semanticLabel ?? 'Menu',
      className: widget.className,
      style: widget.style,
      scrim: theme.colors.scrim,
      theme: AeroTheme.maybeOf(navigator.context) == null ? theme : null,
    );
    setState(() {
      _open = true;
      _lifted = lift;
    });
    void settle() {
      if (mounted && _lifted) setState(() => _lifted = false);
    }

    final future = navigator.push(route);
    // Show the child again in the frame the preview goes away.
    route.animation?.addStatusListener((s) {
      if (s == AnimationStatus.dismissed) settle();
    });
    unawaited(route.completed.whenComplete(settle));
    final value = await future;
    aeroRestoreFocus(previousFocus);
    if (mounted) setState(() => _open = false);
    if (value != null) widget.onSelected?.call(value);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!widget.enabled || event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final shift = HardwareKeyboard.instance.isShiftPressed;
    if (key == LogicalKeyboardKey.contextMenu || (key == LogicalKeyboardKey.f10 && shift)) {
      _show();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    // The lifted copy stands in for the child while the menu is open.
    Widget child = Opacity(opacity: _lifted ? 0 : 1, child: widget.child);
    child = Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: child,
    );
    child = GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onLongPress: _show,
      onSecondaryTapUp: (d) => _show(pointer: d.globalPosition),
      child: child,
    );
    return Semantics(
      container: true,
      onLongPress: _show,
      customSemanticsActions: {CustomSemanticsAction(label: widget.actionLabel): _show},
      child: child,
    );
  }
}

// ── Route ─────────────────────────────────────────────────────────────────

class _AeroContextMenuRoute<T> extends PopupRoute<T> {
  _AeroContextMenuRoute({
    required this.childRect,
    required this.pointer,
    required this.preview,
    required this.previewScale,
    required this.previewRadius,
    required this.items,
    required this.glass,
    required this.minWidth,
    required this.maxWidth,
    required this.semanticLabel,
    required this.scrim,
    this.className,
    this.style,
    this.theme,
  });

  /// In the overlay's coordinates.
  final Rect childRect;
  final Offset? pointer;
  final Widget? preview;
  final double previewScale;
  final BorderRadius previewRadius;
  final List<AeroMenuEntry<T>> items;
  final bool glass;
  final double minWidth;
  final double maxWidth;
  final String semanticLabel;
  final Color scrim;
  final String? className;
  final AeroStyle? style;
  final AeroThemeData? theme;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Dismiss';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 260);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 300);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    Widget page = _AeroContextMenuBody<T>(route: this);
    if (theme != null) page = AeroTheme(data: theme!, child: page);
    return page;
  }
}

class _AeroContextMenuBody<T> extends StatefulWidget {
  const _AeroContextMenuBody({super.key, required this.route});
  final _AeroContextMenuRoute<T> route;

  @override
  State<_AeroContextMenuBody<T>> createState() => _AeroContextMenuBodyState<T>();
}

class _AeroContextMenuBodyState<T> extends State<_AeroContextMenuBody<T>> with SingleTickerProviderStateMixin {
  late final AnimationController _lift = AnimationController.unbounded(vsync: this, value: 0);
  Animation<double>? _route;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final a = ModalRoute.of(context)?.animation;
    if (a != _route) {
      _route?.removeStatusListener(_onStatus);
      _route = a?..addStatusListener(_onStatus);
    }
    if (!_started) {
      _started = true;
      if (aeroReduceMotion(context)) {
        _lift.value = 1;
      } else {
        _lift.springTo(1, AeroTheme.of(context).motion.bouncy);
      }
    }
  }

  void _onStatus(AnimationStatus s) {
    if (s == AnimationStatus.reverse && mounted && !aeroReduceMotion(context)) {
      _lift.springTo(0, AeroTheme.of(context).motion.snappy, velocity: _lift.velocity);
    }
  }

  @override
  void dispose() {
    _route?.removeStatusListener(_onStatus);
    _lift.dispose();
    super.dispose();
  }

  void _choose(BuildContext context, AeroMenuItem<T> item) {
    Navigator.of(context).pop(item.value);
    item.onSelected?.call();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.route;
    final theme = AeroTheme.of(context);
    final media = MediaQuery.of(context);
    final reduce = aeroReduceMotion(context);
    final route = _route ?? kAlwaysCompleteAnimation;
    final fade = CurvedAnimation(parent: route, curve: Curves.easeOut, reverseCurve: Curves.easeIn);

    final menu = AeroPopoverPanel(
      glass: r.glass,
      padded: false,
      scrollable: false,
      minWidth: r.minWidth,
      maxWidth: r.maxWidth,
      className: r.className,
      style: r.style,
      child: Builder(
        builder: (context) => AeroMenuList<T>(
          items: r.items,
          glass: r.glass,
          onActivate: (item) => _choose(context, item),
        ),
      ),
    );

    final children = <Widget>[];
    final preview = r.preview;
    if (preview != null) {
      final shadows = theme.shadow(AeroElevation.lg);
      children.add(GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: () => Navigator.of(context).maybePop(),
        child: ExcludeSemantics(
          child: AnimatedBuilder(
            animation: _lift,
            builder: (context, child) {
              final t = _lift.value.clamp(0.0, 1.0);
              return DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: r.previewRadius,
                  boxShadow: [
                    for (final s in shadows) s.copyWith(color: s.color.withValues(alpha: s.color.a * t)),
                  ],
                ),
                child: child,
              );
            },
            child: ClipRRect(borderRadius: r.previewRadius, child: IgnorePointer(child: preview)),
          ),
        ),
      ));
    }
    children.add(FadeTransition(opacity: fade, child: menu));

    final backdrop = IgnorePointer(
      child: AnimatedBuilder(
        animation: fade,
        builder: (context, _) {
          final v = fade.value;
          final dim = ColoredBox(color: r.scrim.withValues(alpha: r.scrim.a * 0.3 * v));
          if (preview == null) return dim;
          return BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14 * v, sigmaY: 14 * v),
            child: dim,
          );
        },
      ),
    );

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: r.semanticLabel,
      child: Stack(
        fit: StackFit.expand,
        children: [
          backdrop,
          Flow(
            delegate: _ContextMenuFlow(
              lift: _lift,
              childRect: r.childRect,
              pointer: r.pointer,
              hasPreview: preview != null,
              previewScale: reduce ? 1 : r.previewScale,
              menuMaxWidth: r.maxWidth,
              padding: media.padding,
              viewInsets: media.viewInsets,
              textDirection: Directionality.of(context),
              reduce: reduce,
            ),
            children: children,
          ),
        ],
      ),
    );
  }
}

/// Where the preview and the menu go once the preview has lifted.
@immutable
class _ContextMenuGeometry {
  const _ContextMenuGeometry({this.preview, required this.menu, required this.origin});

  final Rect? preview;
  final Rect menu;

  /// The menu's corner nearest the preview or pointer, to grow from.
  final Alignment origin;
}

class _ContextMenuFlow extends FlowDelegate {
  _ContextMenuFlow({
    required this.lift,
    required this.childRect,
    required this.pointer,
    required this.hasPreview,
    required this.previewScale,
    required this.menuMaxWidth,
    required this.padding,
    required this.viewInsets,
    required this.textDirection,
    required this.reduce,
  }) : super(repaint: lift);

  final Animation<double> lift;
  final Rect childRect;
  final Offset? pointer;
  final bool hasPreview;
  final double previewScale;
  final double menuMaxWidth;
  final EdgeInsets padding;
  final EdgeInsets viewInsets;
  final TextDirection textDirection;
  final bool reduce;

  static const double _gap = 12;

  Rect _bounds(Size area) => aeroAnchoredBounds(area, padding: padding, viewInsets: viewInsets, margin: 12);

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) {
    final bounds = _bounds(constraints.biggest);
    if (hasPreview && i == 0) return BoxConstraints.tight(childRect.size);
    return BoxConstraints(
      maxWidth: math.min(menuMaxWidth, bounds.width),
      maxHeight: hasPreview ? bounds.height * 0.55 : bounds.height,
    );
  }

  _ContextMenuGeometry _geometry(Size area, Size menuSize) {
    final bounds = _bounds(area);
    double clampTo(double v, double lo, double hi) => hi < lo ? lo : v.clamp(lo, hi);
    final ltr = textDirection == TextDirection.ltr;

    if (!hasPreview) {
      final p = pointer ?? childRect.center;
      var x = ltr ? p.dx : p.dx - menuSize.width;
      if (x + menuSize.width > bounds.right) x = p.dx - menuSize.width;
      if (x < bounds.left) x = ltr ? bounds.left : math.min(p.dx, bounds.right - menuSize.width);
      x = clampTo(x, bounds.left, bounds.right - menuSize.width);
      var y = p.dy;
      if (y + menuSize.height > bounds.bottom) y = p.dy - menuSize.height;
      y = clampTo(y, bounds.top, bounds.bottom - menuSize.height);
      return _ContextMenuGeometry(
        menu: Offset(x, y) & menuSize,
        origin: Alignment(x < p.dx - 1 ? 1 : -1, y < p.dy - 1 ? 1 : -1),
      );
    }

    final size = childRect.size;
    var s = previewScale;
    final room = bounds.height - _gap - menuSize.height;
    if (size.height > 0 && size.height * s > room) s = math.max(0.3, room / size.height);
    if (size.width > 0 && size.width * s > bounds.width) s = math.min(s, bounds.width / size.width);
    final w = size.width * s, h = size.height * s;
    final px = clampTo(childRect.center.dx - w / 2, bounds.left, bounds.right - w);
    final py = clampTo(childRect.center.dy - h / 2, bounds.top, bounds.bottom - _gap - menuSize.height - h);
    final preview = Rect.fromLTWH(px, py, w, h);

    // Line the menu up with the preview's edge nearer the middle of the screen.
    final alignLeft = childRect.center.dx <= area.width / 2;
    final mx = clampTo(alignLeft ? preview.left : preview.right - menuSize.width, bounds.left, bounds.right - menuSize.width);
    final my = clampTo(preview.bottom + _gap, bounds.top, bounds.bottom - menuSize.height);
    return _ContextMenuGeometry(
      preview: preview,
      menu: Offset(mx, my) & menuSize,
      origin: Alignment(alignLeft ? -1 : 1, -1),
    );
  }

  @override
  void paintChildren(FlowPaintingContext context) {
    final menuIndex = hasPreview ? 1 : 0;
    final g = _geometry(context.size, context.getChildSize(menuIndex) ?? Size.zero);
    final t = lift.value;

    final target = g.preview;
    if (target != null) {
      final size = context.getChildSize(0) ?? childRect.size;
      double lerp(double a, double b) => a + (b - a) * t;
      final left = lerp(childRect.left, target.left);
      final top = lerp(childRect.top, target.top);
      final sx = size.width == 0 ? 1.0 : lerp(childRect.width, target.width) / size.width;
      final sy = size.height == 0 ? 1.0 : lerp(childRect.height, target.height) / size.height;
      context.paintChild(
        0,
        transform: Matrix4.identity()
          ..translateByDouble(left, top, 0, 1)
          ..scaleByDouble(sx, sy, 1, 1),
      );
    }

    final m = g.menu;
    final o = g.origin.alongSize(m.size);
    final scale = reduce ? 1.0 : 0.55 + 0.45 * t;
    context.paintChild(
      menuIndex,
      transform: Matrix4.identity()
        ..translateByDouble(m.left + o.dx, m.top + o.dy, 0, 1)
        ..scaleByDouble(scale, scale, 1, 1)
        ..translateByDouble(-o.dx, -o.dy, 0, 1),
    );
  }

  @override
  bool shouldRepaint(_ContextMenuFlow old) =>
      old.lift != lift ||
      old.childRect != childRect ||
      old.pointer != pointer ||
      old.previewScale != previewScale ||
      old.padding != padding ||
      old.viewInsets != viewInsets ||
      old.textDirection != textDirection ||
      old.reduce != reduce;

  @override
  bool shouldRelayout(_ContextMenuFlow old) =>
      old.childRect != childRect ||
      old.hasPreview != hasPreview ||
      old.menuMaxWidth != menuMaxWidth ||
      old.padding != padding ||
      old.viewInsets != viewInsets;
}
