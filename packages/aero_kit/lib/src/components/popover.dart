// AeroPopover: anchored placement and a floating panel next to a trigger.
//
// Installed by `aero add popover`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

// ── Placement ─────────────────────────────────────────────────────────────

/// Which side of its anchor a floating panel prefers.
enum AeroPlacement {
  /// Below the anchor, flipped above when there is more room there.
  auto,

  /// Above the anchor, flipped below when it does not fit and below has more room.
  above,

  /// Below the anchor, flipped above when it does not fit and above has more room.
  below,

  /// Before the anchor in reading order (left in LTR), flipped when needed.
  start,

  /// After the anchor in reading order (right in LTR), flipped when needed.
  end,
}

/// Where [aeroPlaceAnchored] put a panel.
@immutable
class AeroAnchoredPlacement {
  const AeroAnchoredPlacement({required this.rect, required this.side, required this.origin});

  /// The panel's rectangle, in the same coordinates as the anchor.
  final Rect rect;

  /// The side it ended up on: [AeroPlacement.above], `below`, `start` or `end`.
  /// Never `auto`.
  final AeroPlacement side;

  /// The point of the panel closest to the anchor, as an alignment inside the
  /// panel. Scale and slide from here so the panel grows out of its trigger.
  final Alignment origin;

  /// A unit vector pointing from the anchor towards the panel.
  Offset direction(TextDirection textDirection) {
    final ltr = textDirection == TextDirection.ltr;
    return switch (side) {
      AeroPlacement.above => const Offset(0, -1),
      AeroPlacement.start => Offset(ltr ? -1 : 1, 0),
      AeroPlacement.end => Offset(ltr ? 1 : -1, 0),
      _ => const Offset(0, 1),
    };
  }

  @override
  String toString() => 'AeroAnchoredPlacement($rect, $side, $origin)';
}

/// The area a floating panel may use inside [area]: the safe area
/// ([padding]) and the keyboard ([viewInsets], bottom only) removed, then
/// [margin] on every side.
Rect aeroAnchoredBounds(
  Size area, {
  EdgeInsets padding = EdgeInsets.zero,
  EdgeInsets viewInsets = EdgeInsets.zero,
  double margin = 12,
}) {
  final left = padding.left + margin;
  final top = padding.top + margin;
  final right = math.max(left, area.width - padding.right - margin);
  final bottom = math.max(top, area.height - math.max(padding.bottom, viewInsets.bottom) - margin);
  return Rect.fromLTRB(left, top, right, bottom);
}

bool _isHorizontal(AeroPlacement p) => p == AeroPlacement.start || p == AeroPlacement.end;

/// The largest panel that can sit next to [anchor] inside [bounds]: its
/// height is capped by the roomier of the two vertical sides (its width by
/// the roomier horizontal side for `start`/`end`), so content past that
/// should scroll.
BoxConstraints aeroAnchoredConstraints({
  required Rect anchor,
  required Rect bounds,
  AeroPlacement placement = AeroPlacement.auto,
  double gap = 8,
}) {
  if (_isHorizontal(placement)) {
    final room = math.max(anchor.left - gap - bounds.left, bounds.right - anchor.right - gap);
    return BoxConstraints(maxWidth: math.max(0, room), maxHeight: bounds.height);
  }
  final room = math.max(anchor.top - gap - bounds.top, bounds.bottom - anchor.bottom - gap);
  return BoxConstraints(maxWidth: bounds.width, maxHeight: math.max(0, room));
}

/// Places a panel of [size] next to [anchor], inside [bounds].
///
/// The preferred side from [placement] is used when the panel fits there;
/// otherwise the panel flips to the opposite side if that side has more room.
/// Along the other axis the panel is centered on the anchor and clamped into
/// [bounds]. A panel larger than [bounds] is pinned to its top-left corner;
/// size it with [aeroAnchoredConstraints] first so that never happens.
///
/// A pure function: use it to place anything, or test placements without a
/// widget tree.
AeroAnchoredPlacement aeroPlaceAnchored({
  required Rect anchor,
  required Size size,
  required Rect bounds,
  AeroPlacement placement = AeroPlacement.auto,
  double gap = 8,
  TextDirection textDirection = TextDirection.ltr,
}) {
  double clampTo(double v, double lo, double hi) => hi < lo ? lo : v.clamp(lo, hi);
  double frac(double v, double extent) => extent <= 0 ? 0 : ((v / extent) * 2 - 1).clamp(-1.0, 1.0);

  if (_isHorizontal(placement)) {
    final ltr = textDirection == TextDirection.ltr;
    final roomLeft = anchor.left - gap - bounds.left;
    final roomRight = bounds.right - anchor.right - gap;
    final wantsLeft = (placement == AeroPlacement.start) == ltr;
    final preferred = wantsLeft ? roomLeft : roomRight;
    final other = wantsLeft ? roomRight : roomLeft;
    final left = size.width <= preferred || preferred >= other ? wantsLeft : !wantsLeft;
    final x = clampTo(left ? anchor.left - gap - size.width : anchor.right + gap, bounds.left, bounds.right - size.width);
    final y = clampTo(anchor.center.dy - size.height / 2, bounds.top, bounds.bottom - size.height);
    final side = left == ltr ? AeroPlacement.start : AeroPlacement.end;
    return AeroAnchoredPlacement(
      rect: Offset(x, y) & size,
      side: side,
      origin: Alignment(left ? 1 : -1, frac(anchor.center.dy - y, size.height)),
    );
  }

  final roomAbove = anchor.top - gap - bounds.top;
  final roomBelow = bounds.bottom - anchor.bottom - gap;
  final wantsAbove = placement == AeroPlacement.above;
  final preferred = wantsAbove ? roomAbove : roomBelow;
  final other = wantsAbove ? roomBelow : roomAbove;
  final above = size.height <= preferred || preferred >= other ? wantsAbove : !wantsAbove;
  final y = clampTo(above ? anchor.top - gap - size.height : anchor.bottom + gap, bounds.top, bounds.bottom - size.height);
  final x = clampTo(anchor.center.dx - size.width / 2, bounds.left, bounds.right - size.width);
  return AeroAnchoredPlacement(
    rect: Offset(x, y) & size,
    side: above ? AeroPlacement.above : AeroPlacement.below,
    origin: Alignment(frac(anchor.center.dx - x, size.width), above ? 1 : -1),
  );
}

/// The rectangle of [anchor]'s render box in [ancestor]'s coordinates
/// (by default the root of the nearest navigator's overlay).
Rect aeroAnchorRect(BuildContext anchor, {RenderObject? ancestor}) {
  final box = anchor.findRenderObject() as RenderBox?;
  if (box == null || !box.attached || !box.hasSize) return Rect.zero;
  final target = ancestor ?? Navigator.maybeOf(anchor)?.overlay?.context.findRenderObject();
  if (target != null && !target.attached) return Rect.zero;
  return MatrixUtils.transformRect(box.getTransformTo(target), Offset.zero & box.size);
}

/// Fills its parent and positions [child] next to [anchor] with
/// [aeroPlaceAnchored], avoiding the safe area and the keyboard.
///
/// The child gets at most the room [aeroAnchoredConstraints] allows, so give
/// it scrollable content to cope with tall panels. While [scale] is below 1
/// the child is drawn shrunk towards its anchor, and [slide] draws it that
/// many pixels closer to the anchor: drive both from an animation for an
/// entrance that grows out of the trigger.
class AeroAnchoredLayout extends SingleChildRenderObjectWidget {
  const AeroAnchoredLayout({
    super.key,
    required this.anchor,
    this.placement = AeroPlacement.auto,
    this.gap = 8,
    this.margin = 12,
    this.scale = 1,
    this.slide = 0,
    this.onPlaced,
    super.child,
  });

  /// In this widget's coordinates.
  final Rect anchor;
  final AeroPlacement placement;

  /// Space between the anchor and the panel.
  final double gap;

  /// Space kept free around the safe area's edge.
  final double margin;
  final double scale;
  final double slide;

  /// Called after each layout with where the child went.
  final ValueChanged<AeroAnchoredPlacement>? onPlaced;

  @override
  RenderObject createRenderObject(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    return RenderAeroAnchored(
      anchor: anchor,
      placement: placement,
      gap: gap,
      margin: margin,
      scale: scale,
      slide: slide,
      padding: media?.padding ?? EdgeInsets.zero,
      viewInsets: media?.viewInsets ?? EdgeInsets.zero,
      textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
      onPlaced: onPlaced,
    );
  }

  @override
  void updateRenderObject(BuildContext context, RenderAeroAnchored renderObject) {
    final media = MediaQuery.maybeOf(context);
    renderObject
      ..anchor = anchor
      ..placement = placement
      ..gap = gap
      ..margin = margin
      ..scale = scale
      ..slide = slide
      ..padding = media?.padding ?? EdgeInsets.zero
      ..viewInsets = media?.viewInsets ?? EdgeInsets.zero
      ..textDirection = Directionality.maybeOf(context) ?? TextDirection.ltr
      ..onPlaced = onPlaced;
  }
}

/// The render object of [AeroAnchoredLayout].
class RenderAeroAnchored extends RenderShiftedBox {
  // Plain parameters, not private initializing formals: installs may target
  // an older Dart than this repo.
  // ignore_for_file: prefer_initializing_formals
  RenderAeroAnchored({
    required Rect anchor,
    required AeroPlacement placement,
    required double gap,
    required double margin,
    required double scale,
    required double slide,
    required EdgeInsets padding,
    required EdgeInsets viewInsets,
    required TextDirection textDirection,
    this.onPlaced,
  })  : _anchor = anchor,
        _placement = placement,
        _gap = gap,
        _margin = margin,
        _scale = scale,
        _slide = slide,
        _padding = padding,
        _viewInsets = viewInsets,
        _textDirection = textDirection,
        super(null);

  ValueChanged<AeroAnchoredPlacement>? onPlaced;
  AeroAnchoredPlacement? _placed;

  Rect _anchor;
  set anchor(Rect v) {
    if (v == _anchor) return;
    _anchor = v;
    markNeedsLayout();
  }

  AeroPlacement _placement;
  set placement(AeroPlacement v) {
    if (v == _placement) return;
    _placement = v;
    markNeedsLayout();
  }

  double _gap;
  set gap(double v) {
    if (v == _gap) return;
    _gap = v;
    markNeedsLayout();
  }

  double _margin;
  set margin(double v) {
    if (v == _margin) return;
    _margin = v;
    markNeedsLayout();
  }

  EdgeInsets _padding;
  set padding(EdgeInsets v) {
    if (v == _padding) return;
    _padding = v;
    markNeedsLayout();
  }

  EdgeInsets _viewInsets;
  set viewInsets(EdgeInsets v) {
    if (v == _viewInsets) return;
    _viewInsets = v;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection v) {
    if (v == _textDirection) return;
    _textDirection = v;
    markNeedsLayout();
  }

  double _scale;
  set scale(double v) {
    if (v == _scale) return;
    _scale = v;
    markNeedsPaint();
  }

  double _slide;
  set slide(double v) {
    if (v == _slide) return;
    _slide = v;
    markNeedsPaint();
  }

  @override
  void performLayout() {
    size = constraints.biggest;
    final c = child;
    if (c == null) return;
    final bounds = aeroAnchoredBounds(size, padding: _padding, viewInsets: _viewInsets, margin: _margin);
    c.layout(aeroAnchoredConstraints(anchor: _anchor, bounds: bounds, placement: _placement, gap: _gap), parentUsesSize: true);
    final placed = aeroPlaceAnchored(
      anchor: _anchor,
      size: c.size,
      bounds: bounds,
      placement: _placement,
      gap: _gap,
      textDirection: _textDirection,
    );
    _placed = placed;
    (c.parentData! as BoxParentData).offset = placed.rect.topLeft;
    final cb = onPlaced;
    if (cb != null) {
      // Report after the frame: listeners may rebuild.
      WidgetsBinding.instance.addPostFrameCallback((_) => cb(placed));
    }
  }

  bool get _identity => _scale == 1 && _slide == 0;

  Matrix4 _transform() {
    final p = _placed;
    if (p == null || _identity) return Matrix4.identity();
    final o = p.origin.withinRect(p.rect);
    final d = p.direction(_textDirection) * -_slide;
    return Matrix4.identity()
      ..translateByDouble(o.dx + d.dx, o.dy + d.dy, 0, 1)
      ..scaleByDouble(_scale, _scale, 1, 1)
      ..translateByDouble(-o.dx, -o.dy, 0, 1);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_identity) {
      layer = null;
      return super.paint(context, offset);
    }
    layer = context.pushTransform(needsCompositing, offset, _transform(), super.paint, oldLayer: layer as TransformLayer?);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    if (_identity) return super.hitTestChildren(result, position: position);
    return result.addWithPaintTransform(
      transform: _transform(),
      position: position,
      hitTest: (result, position) => super.hitTestChildren(result, position: position),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (!_identity) transform.multiply(_transform());
    super.applyPaintTransform(child, transform);
  }
}

// ── Popover ───────────────────────────────────────────────────────────────

/// Shows [builder]'s content in a floating panel next to [anchor] and
/// resolves with the value it is popped with.
///
/// ```dart
/// AeroButton('Fare details', onPressed: () {
///   showAeroPopover<void>(
///     context: context,
///     builder: (context) => const FareDetails(),
///   );
/// })
/// ```
///
/// [anchor] is a `BuildContext` (the trigger; defaults to [context]) or a
/// `Rect` in global coordinates. The panel sits below the anchor unless
/// [placement] says otherwise, flips to the side with more room, stays 12px
/// inside the safe area and above the keyboard, and scrolls when it is taller
/// than the room it has.
///
/// The barrier is almost transparent: tapping outside, Escape and the screen
/// reader's dismiss gesture close the popover, and focus goes back to what
/// had it before. It scales in from the anchor on the theme's snappy spring;
/// under reduced motion it only fades.
Future<T?> showAeroPopover<T>({
  required BuildContext context,
  Object? anchor,
  required WidgetBuilder builder,
  AeroPlacement placement = AeroPlacement.auto,
  bool glass = true,
  double maxWidth = 320,
  double gap = 8,
  String? semanticLabel,
  String? className,
  AeroStyle? style,
  bool dismissible = true,
  bool useRootNavigator = true,
}) {
  assert(anchor == null || anchor is BuildContext || anchor is Rect, 'anchor must be a BuildContext or a Rect');
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  final overlayBox = navigator.overlay?.context.findRenderObject() as RenderBox?;
  final Rect rect = switch (anchor) {
    final Rect r => overlayBox == null ? r : MatrixUtils.transformRect(Matrix4.tryInvert(overlayBox.getTransformTo(null)) ?? Matrix4.identity(), r),
    final BuildContext c => aeroAnchorRect(c, ancestor: overlayBox),
    _ => aeroAnchorRect(context, ancestor: overlayBox),
  };
  final theme = AeroTheme.maybeOf(navigator.context) == null ? AeroTheme.of(context) : null;
  final previousFocus = FocusManager.instance.primaryFocus;
  final future = navigator.push(
    AeroPopoverRoute<T>(
      builder: builder,
      anchor: rect,
      placement: placement,
      glass: glass,
      maxWidth: maxWidth,
      gap: gap,
      semanticLabel: semanticLabel,
      className: className,
      style: style,
      dismissible: dismissible,
      theme: theme,
      barrier: _faint(AeroTheme.of(context).colors.scrim),
    ),
  );
  return future.whenComplete(() => aeroRestoreFocus(previousFocus));
}

/// Gives focus back to [node] if it is still in the tree. Popovers, menus
/// and context menus call it when they close.
void aeroRestoreFocus(FocusNode? node) {
  if (node == null || node.context == null || !node.canRequestFocus) return;
  // After the route's own focus handling for the pop has run.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (node.context != null && node.canRequestFocus) node.requestFocus();
  });
}

Color _faint(Color scrim) => scrim.withValues(alpha: scrim.a * 0.12);

/// The route behind [showAeroPopover]. Push it yourself for custom navigation;
/// [anchor] is in the navigator overlay's coordinates.
class AeroPopoverRoute<T> extends PopupRoute<T> {
  AeroPopoverRoute({
    required this.builder,
    required this.anchor,
    required this.barrier,
    this.placement = AeroPlacement.auto,
    this.glass = true,
    this.maxWidth = 320,
    this.minWidth = 0,
    this.gap = 8,
    this.semanticLabel,
    this.className,
    this.style,
    this.dismissible = true,
    this.theme,
    this.padded = true,
    this.scrollable = true,
    super.settings,
  });

  final WidgetBuilder builder;
  final Rect anchor;
  final Color barrier;
  final AeroPlacement placement;
  final bool glass;
  final double maxWidth;
  final double minWidth;
  final double gap;
  final String? semanticLabel;
  final String? className;
  final AeroStyle? style;
  final bool dismissible;
  final AeroThemeData? theme;

  /// Pad the panel's content. Menus turn this off and pad their rows.
  final bool padded;

  /// Wrap the content in a scroll view. Turn off when the content scrolls
  /// itself, as menus do.
  final bool scrollable;

  @override
  Color? get barrierColor => barrier;

  @override
  bool get barrierDismissible => dismissible;

  @override
  String? get barrierLabel => 'Dismiss';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 220);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 150);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    Widget page = _AeroPopoverBody(route: this);
    if (theme != null) page = AeroTheme(data: theme!, child: page);
    return page;
  }
}

class _AeroPopoverBody extends StatefulWidget {
  const _AeroPopoverBody({required this.route});
  final AeroPopoverRoute<dynamic> route;

  @override
  State<_AeroPopoverBody> createState() => _AeroPopoverBodyState();
}

class _AeroPopoverBodyState extends State<_AeroPopoverBody> with SingleTickerProviderStateMixin {
  late final AnimationController _grow = AnimationController.unbounded(vsync: this, value: 0);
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
      final motion = AeroTheme.of(context).motion;
      if (aeroReduceMotion(context)) {
        _grow.value = 1;
      } else {
        _grow.springTo(1, motion.snappy);
      }
    }
  }

  void _onStatus(AnimationStatus s) {
    if (s == AnimationStatus.reverse && mounted && !aeroReduceMotion(context)) {
      _grow.springTo(0, AeroTheme.of(context).motion.snappy, velocity: _grow.velocity);
    }
  }

  @override
  void dispose() {
    _route?.removeStatusListener(_onStatus);
    _grow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.route;
    final route = _route ?? kAlwaysCompleteAnimation;
    final fade = CurvedAnimation(parent: route, curve: Curves.easeOut, reverseCurve: Curves.easeIn);
    final panel = AeroPopoverPanel(
      glass: r.glass,
      maxWidth: r.maxWidth,
      minWidth: r.minWidth,
      padded: r.padded,
      scrollable: r.scrollable,
      className: r.className,
      style: r.style,
      child: Builder(builder: r.builder),
    );
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: r.semanticLabel ?? 'Popover',
      child: AnimatedBuilder(
        animation: Listenable.merge([_grow, route]),
        child: panel,
        builder: (context, child) {
          final g = _grow.value;
          return AeroAnchoredLayout(
            anchor: r.anchor,
            placement: r.placement,
            gap: r.gap,
            scale: 0.86 + 0.14 * g,
            slide: 6 * (1 - g).clamp(0.0, 1.0),
            child: FadeTransition(opacity: fade, child: child),
          );
        },
      ),
    );
  }
}

/// The floating surface popovers and menus draw: regular glass by default, or
/// an elevated solid panel. Its content scrolls when the panel is given less
/// height than it needs.
class AeroPopoverPanel extends StatelessWidget {
  const AeroPopoverPanel({
    super.key,
    required this.child,
    this.glass = true,
    this.maxWidth = 320,
    this.minWidth = 0,
    this.padded = true,
    this.scrollable = true,
    this.className,
    this.style,
  });

  final Widget child;
  final bool glass;
  final double maxWidth;
  final double minWidth;

  /// Pad the content (`p-4`).
  final bool padded;

  /// Wrap [child] in a scroll view. Turn off when the child scrolls itself.
  final bool scrollable;

  /// Utility classes over the defaults (`rounded-2xl`, plus `glass` or
  /// `bg-elevated border shadow-lg`).
  final String? className;
  final AeroStyle? style;

  @override
  Widget build(BuildContext context) {
    final s = resolveAeroStyle(
      context,
      base: AeroStyle(
        radius: const AeroCorner.token(AeroRadius.xl2),
        foreground: AeroColor.foreground,
        clip: true,
      ).merge(glass
          ? const AeroStyle(glass: AeroGlassMaterial.regular)
          : const AeroStyle(
              background: AeroColor.elevated,
              borderWidth: 1,
              borderColor: AeroColor.border,
              elevation: AeroElevation.lg,
            )),
      className: className,
      style: style,
    );
    final padding = padded ? const EdgeInsets.all(16) : EdgeInsets.zero;
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: minWidth, maxWidth: math.max(minWidth, maxWidth)),
      child: buildAeroBox(
        context,
        s,
        child: scrollable
            ? SingleChildScrollView(padding: padding, child: child)
            : Padding(padding: padding, child: child),
      ),
    );
  }
}
