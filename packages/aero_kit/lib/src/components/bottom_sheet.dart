// AeroSheet: a modal bottom sheet with detents, springs and drag-to-dismiss.
//
// Installed by `aero add bottom-sheet`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// A resting height for a sheet.
@immutable
class AeroSheetDetent {
  /// A fraction of the available height (0–1).
  const AeroSheetDetent.fraction(double this.fraction)
    : assert(fraction > 0 && fraction <= 1);
  const AeroSheetDetent._content() : fraction = null;

  /// As tall as the content, up to the largest allowed height.
  static const content = AeroSheetDetent._content();
  static const medium = AeroSheetDetent.fraction(0.5);
  static const large = AeroSheetDetent.fraction(1);

  final double? fraction;

  @override
  bool operator ==(Object other) =>
      other is AeroSheetDetent && other.fraction == fraction;

  @override
  int get hashCode => fraction.hashCode;
}

/// Drives an open sheet from code: move it between detents or close it.
///
/// ```dart
/// final sheet = AeroSheetController();
/// showAeroSheet(context: context, controller: sheet, detents: const [
///   AeroSheetDetent.medium, AeroSheetDetent.large,
/// ], builder: (context) => const Filters());
/// sheet.expand();          // to the largest detent
/// sheet.close('applied');  // pops with a value
/// ```
///
/// Inside the sheet, [AeroSheetController.of] finds the sheet's controller,
/// whether you passed one or not. Listeners hear about every detent change.
/// Calls made while no sheet is attached do nothing.
class AeroSheetController extends ChangeNotifier {
  _AeroSheetState<Object?>? _state;
  int _detent = 0;

  /// The controller of the sheet around [context].
  static AeroSheetController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_SheetScope>();
    assert(scope != null, 'AeroSheetController.of() called outside an Aero sheet.');
    return scope!.controller;
  }

  /// The controller of the sheet around [context], or `null` outside one.
  static AeroSheetController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SheetScope>()?.controller;

  /// Whether a sheet is open and listening.
  bool get isAttached => _state != null;

  /// The index of the detent the sheet rests at (or is heading to).
  int get detent => _detent;

  /// How many detents the attached sheet has; 0 when detached.
  int get detentCount => _state?.route.detents.length ?? 0;

  /// Springs to the detent at [index] (clamped), keeping the current velocity.
  void snapTo(int index) {
    final st = _state;
    if (st == null || st._closing) return;
    st._settle(index.clamp(0, st.route.detents.length - 1), st._y.velocity);
  }

  /// To the largest detent.
  void expand() => snapTo(detentCount - 1);

  /// To the smallest detent.
  void collapse() => snapTo(0);

  /// Closes the sheet; `showAeroSheet` resolves with [result].
  void close([Object? result]) => _state?._close(result);

  void _set(int detent) {
    if (detent == _detent) return;
    _detent = detent;
    notifyListeners();
  }
}

class _SheetScope extends InheritedWidget {
  const _SheetScope({required this.controller, required super.child});
  final AeroSheetController controller;

  @override
  bool updateShouldNotify(_SheetScope old) => old.controller != controller;
}

/// Shows a modal bottom sheet and resolves with the value it is popped with.
///
/// ```dart
/// final seat = await showAeroSheet<String>(
///   context: context,
///   detents: const [AeroSheetDetent.medium, AeroSheetDetent.large],
///   builder: (context) => const SeatPicker(),
/// );
/// ```
///
/// Drag the sheet (or pull down from the top of its scrollable content) to
/// move between [detents]; fling or drag past the lowest one to dismiss.
/// Escape, the scrim and the screen reader's dismiss action close it too,
/// unless [dismissible] is false. [detents] is either `[AeroSheetDetent.content]`
/// or a list of fractions, smallest first.
///
/// With [glass], the sheet is thick frosted glass over a lighter scrim, so
/// the page shows through softly behind it. `className: 'glass-thick'` (or
/// any `glass*` utility) does the same.
///
/// [header] and [footer] stay put while the body scrolls: a title row above,
/// a primary action below (kept clear of the home indicator). A hairline
/// fades in under the header once the body scrolls, and over the footer
/// while there is more to scroll. [controller] moves or closes the sheet from
/// code; see [AeroSheetController].
///
/// [className] and [style] style the sheet's panel: `bg-*` (a tint on
/// glass), `rounded-*` for the top corners, and `glass*`.
Future<T?> showAeroSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  List<AeroSheetDetent> detents = const [AeroSheetDetent.content],
  int initialDetent = 0,
  bool dismissible = true,
  bool showHandle = true,
  String? semanticLabel,
  AeroHaptic snapHaptic = AeroHaptic.none,
  bool useRootNavigator = true,
  bool glass = false,
  WidgetBuilder? header,
  WidgetBuilder? footer,
  AeroSheetController? controller,
  String? className,
  AeroStyle? style,
}) {
  assert(detents.isNotEmpty);
  assert(
    detents.length == 1 || detents.every((d) => d.fraction != null),
    'Mix fractions only: AeroSheetDetent.content must be the only detent.',
  );
  assert(initialDetent >= 0 && initialDetent < detents.length);
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  // Carry the caller's theme over if the navigator sits above every AeroTheme.
  final theme = AeroTheme.maybeOf(navigator.context) == null
      ? AeroTheme.of(context)
      : null;
  final glassy = glass || style?.glass != null || (className != null && AeroStyle.parse(className).glass != null);
  return navigator.push(
    AeroSheetRoute<T>(
      builder: builder,
      detents: detents,
      initialDetent: initialDetent,
      dismissible: dismissible,
      showHandle: showHandle,
      semanticLabel: semanticLabel,
      snapHaptic: snapHaptic,
      theme: theme,
      glass: glass,
      header: header,
      footer: footer,
      controller: controller,
      className: className,
      style: style,
      // Glass sheets dim the page less, so it reads through the glass.
      scrim: glassy ? _lighter(AeroTheme.of(context).colors.scrim) : AeroTheme.of(context).colors.scrim,
    ),
  );
}

/// The route behind [showAeroSheet]. Push it yourself for custom navigation.
class AeroSheetRoute<T> extends PopupRoute<T> {
  AeroSheetRoute({
    required this.builder,
    this.detents = const [AeroSheetDetent.content],
    this.initialDetent = 0,
    this.dismissible = true,
    this.showHandle = true,
    this.semanticLabel,
    this.snapHaptic = AeroHaptic.none,
    this.theme,
    this.glass = false,
    required this.scrim,
    this.header,
    this.footer,
    AeroSheetController? controller,
    this.className,
    this.style,
    super.settings,
  })  : _ownController = controller == null ? AeroSheetController() : null,
        _controller = controller;

  final WidgetBuilder builder;
  final List<AeroSheetDetent> detents;
  final int initialDetent;
  final bool dismissible;
  final bool showHandle;
  final String? semanticLabel;
  final AeroHaptic snapHaptic;
  final AeroThemeData? theme;

  /// Draw the sheet as thick glass.
  final bool glass;
  final Color scrim;

  /// Pinned above the body, under the handle.
  final WidgetBuilder? header;

  /// Pinned below the body, above the home indicator.
  final WidgetBuilder? footer;

  /// The sheet panel's utilities: `bg-*`, `rounded-*`, `glass*`.
  final String? className;
  final AeroStyle? style;

  final AeroSheetController? _ownController;
  final AeroSheetController? _controller;

  /// The controller passed in, or one the route made for itself.
  AeroSheetController get sheetController => (_controller ?? _ownController)!;

  @override
  void dispose() {
    _ownController?.dispose();
    super.dispose();
  }

  @override
  Color? get barrierColor => scrim;

  @override
  bool get barrierDismissible => dismissible;

  @override
  String? get barrierLabel => 'Dismiss';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 380);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 240);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    Widget sheet = _SheetScope(controller: sheetController, child: _AeroSheet<T>(route: this));
    if (theme != null) sheet = AeroTheme(data: theme!, child: sheet);
    return sheet;
  }
}

class _AeroSheet<T> extends StatefulWidget {
  const _AeroSheet({super.key, required this.route});
  final AeroSheetRoute<T> route;

  @override
  State<_AeroSheet<T>> createState() => _AeroSheetState<T>();
}

class _AeroSheetState<T> extends State<_AeroSheet<T>>
    with SingleTickerProviderStateMixin {
  /// How far the sheet is pushed down from fully open, in logical pixels.
  late final AnimationController _y = AnimationController.unbounded(
    vsync: this,
  );
  double _sheetHeight = 0;
  double _available = 0;
  bool _placed = false;
  bool _closing = false;
  int _detent = 0;
  Animation<double>? _routeAnimation;

  // Drives the header and footer hairlines.
  final ValueNotifier<bool> _scrolledUnder = ValueNotifier(false);
  final ValueNotifier<bool> _moreBelow = ValueNotifier(false);

  AeroSheetRoute<T> get route => widget.route;
  bool get _reduce => aeroReduceMotion(context);

  @override
  void initState() {
    super.initState();
    _detent = route.initialDetent;
    _attach(route.sheetController);
  }

  void _attach(AeroSheetController c) {
    c._state = this as _AeroSheetState<Object?>;
    c._detent = _detent;
  }

  @override
  void didUpdateWidget(_AeroSheet<T> old) {
    super.didUpdateWidget(old);
    if (old.route.sheetController != route.sheetController) {
      if (old.route.sheetController._state == this) old.route.sheetController._state = null;
      _attach(route.sheetController);
    }
  }

  void _close(Object? result) {
    if (_closing || !mounted) return;
    final r = ModalRoute.of(context);
    if (r == null || !r.isActive) return;
    if (r.isCurrent) {
      Navigator.of(context).pop(result as T?);
    } else {
      Navigator.of(context).removeRoute(r);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final a = ModalRoute.of(context)?.animation;
    if (a != _routeAnimation) {
      _routeAnimation?.removeStatusListener(_onRouteStatus);
      _routeAnimation = a?..addStatusListener(_onRouteStatus);
    }
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_onRouteStatus);
    if (route.sheetController._state == this) route.sheetController._state = null;
    _scrolledUnder.dispose();
    _moreBelow.dispose();
    _y.dispose();
    super.dispose();
  }

  void _onRouteStatus(AnimationStatus status) {
    if (status == AnimationStatus.reverse && !_closing) _animateOut(0);
  }

  // ── Geometry ──

  /// The pushed-down offset at which [index] rests.
  double _offsetOf(int index) {
    final f = route.detents[index].fraction;
    if (f == null) return 0;
    return math.max(0, _sheetHeight - f * _available);
  }

  double get _topOffset => _offsetOf(route.detents.length - 1);
  double get _lowestOffset => _offsetOf(0);

  void _onMeasured(double height) {
    _sheetHeight = height;
    if (_placed) return;
    _placed = true;
    final target = _offsetOf(_detent);
    if (_reduce) {
      _y.value = target;
    } else {
      _y.value = _sheetHeight;
      _y.springTo(target, AeroTheme.of(context).motion.smooth);
    }
  }

  // ── Gestures ──

  void _dragBy(double dy) {
    if (_closing) return;
    _y.stop();
    var next = _y.value + dy;
    // Rubber band above the top detent.
    if (next < _topOffset) {
      final over = _topOffset - next;
      next = _topOffset - over / (1 + over / 60);
    }
    if (!route.dismissible) next = math.min(next, _lowestOffset + 40);
    _y.value = next;
  }

  void _release(double velocity) {
    if (_closing) return;
    // Where a flick would carry the sheet.
    final projected = _y.value + velocity * 0.18;
    final pastBottom =
        projected > _lowestOffset + (_sheetHeight - _lowestOffset) * 0.45;
    if (route.dismissible &&
        (pastBottom || (velocity > 1400 && _y.value > _lowestOffset - 1))) {
      _closing = true;
      _animateOut(velocity);
      Navigator.of(context).pop();
      return;
    }
    var best = 0;
    for (var i = 1; i < route.detents.length; i++) {
      if ((projected - _offsetOf(i)).abs() <
          (projected - _offsetOf(best)).abs()) {
        best = i;
      }
    }
    _settle(best, velocity);
  }

  void _settle(int index, [double velocity = 0]) {
    if (index != _detent) aeroHaptic(context, route.snapHaptic);
    _detent = index;
    route.sheetController._set(index);
    final target = _offsetOf(index);
    if (_reduce) {
      _y.value = target;
      return;
    }
    _y.springTo(
      target,
      AeroTheme.of(context).motion.smooth,
      velocity: velocity,
    );
  }

  void _animateOut(double velocity) {
    _closing = true;
    if (_reduce) return; // The route's fade does the work.
    _y.animateTo(
      _sheetHeight + 24,
      duration: route.reverseTransitionDuration,
      curve: velocity > 0
          ? Curves.easeOutCubic
          : AeroTheme.of(context).motion.exit,
    );
  }

  void _cycleDetent() {
    if (route.detents.length < 2) return;
    _settle(_detent == route.detents.length - 1 ? 0 : _detent + 1);
  }

  void _onMetrics(ScrollMetrics m) {
    if (m.axis != Axis.vertical) return;
    _scrolledUnder.value = m.pixels > m.minScrollExtent + 0.5;
    _moreBelow.value = m.extentAfter > 0.5;
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    if (n.depth == 0) _onMetrics(n.metrics);
    if (n is OverscrollNotification &&
        n.dragDetails != null &&
        n.overscroll < 0) {
      _dragBy(-n.overscroll);
    } else if (n is ScrollUpdateNotification &&
        n.dragDetails != null &&
        _y.value > _offsetOf(_detent) + 0.5) {
      // Content scrolls back up while the sheet is pulled down: bring the sheet up first.
      if ((n.scrollDelta ?? 0) > 0) _dragBy(-(n.scrollDelta ?? 0));
    } else if (n is ScrollEndNotification &&
        _y.value != _offsetOf(_detent) &&
        !_y.isAnimating) {
      _release(n.dragDetails?.primaryVelocity ?? 0);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final radius = Radius.circular(theme.radii.xl3);
    final hasFractions = route.detents.first.fraction != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final topGap = media.padding.top + 12;
        _available = math.max(0, constraints.maxHeight - topGap - keyboard);
        final maxFraction = route.detents
            .map((d) => d.fraction ?? 1)
            .reduce(math.max);
        final width = math.min(constraints.maxWidth, 640.0);

        Widget body = route.builder(context);
        body = ScrollConfiguration(
          // Clamping physics, so pulling down at the top of the content reaches the sheet.
          behavior: ScrollConfiguration.of(
            context,
          ).copyWith(physics: const ClampingScrollPhysics(), overscroll: false),
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: (n) {
              if (n.depth == 0) _onMetrics(n.metrics);
              return false;
            },
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: body,
            ),
          ),
        );

        final handle = route.showHandle
            ? Semantics(
                label: 'Sheet handle',
                hint: route.detents.length > 1 ? 'Double tap to resize' : null,
                onTap: route.detents.length > 1 ? _cycleDetent : null,
                child: SizedBox(
                  height: 22,
                  child: Center(
                    child: Container(
                      width: 36,
                      height: 5,
                      decoration: BoxDecoration(
                        color: c.muted.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              )
            : const SizedBox(height: 8);

        // With fractional detents the layout delegate sizes the sheet to its
        // visible height, so scrollable content is reachable at every detent.
        final fullHeight = hasFractions ? _available * maxFraction : null;
        if (fullHeight != null) _sheetHeight = fullHeight;

        Widget hairline(ValueNotifier<bool> show) => ValueListenableBuilder<bool>(
              valueListenable: show,
              builder: (context, on, _) => AnimatedOpacity(
                opacity: on ? 1 : 0,
                duration: _reduce ? Duration.zero : theme.motion.fast,
                child: Container(height: 0.5, color: c.border),
              ),
            );
        final footer = route.footer;
        final content = DefaultTextStyle(
            style: theme.typography.textStyle(color: c.foreground),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: route.detents.length > 1 ? _cycleDetent : null,
                  excludeFromSemantics: true,
                  child: handle,
                ),
                if (route.header != null) ...[
                  Builder(builder: route.header!),
                  hairline(_scrolledUnder),
                ],
                Flexible(
                  fit: hasFractions ? FlexFit.tight : FlexFit.loose,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: footer == null ? media.padding.bottom : 0),
                    child: body,
                  ),
                ),
                if (footer != null) ...[
                  hairline(_moreBelow),
                  Padding(
                    padding: EdgeInsets.only(bottom: media.padding.bottom),
                    child: Builder(builder: footer),
                  ),
                ],
              ],
            ),
          );
        // Defaults < className < style, for the panel.
        final s = resolveAeroStyle(
          context,
          base: AeroStyle(
            background: theme.isDark ? AeroColor.elevated : AeroColor.surface,
            radius: AeroCorner.value(radius.x),
            glass: route.glass ? AeroGlassMaterial.thick : null,
          ),
          className: route.className,
          style: route.style,
        );
        final glass = s.glass;
        final corner = Radius.circular(resolveAeroStyle(context, className: route.className, style: route.style).radius?.resolve(theme.radii) ?? (glass != null ? 34 : radius.x));
        // A glass sheet floats just off the edges of the screen, all four corners
        // round; a solid one stands on the bottom.
        final top = glass != null ? BorderRadius.all(corner) : BorderRadius.vertical(top: corner);
        // On glass, a `bg-*` from className or style tints it; the default
        // surface fill does not.
        final userBg = resolveAeroStyle(context, className: route.className, style: route.style).background;
        Widget sheet = Container(
          width: width,
          constraints: BoxConstraints(maxHeight: _available),
          decoration: glass != null
              ? null
              : BoxDecoration(
                  color: (s.background ?? AeroColor.surface).resolve(c),
                  borderRadius: top,
                  boxShadow: theme.shadow(AeroElevation.lg),
                ),
          padding: glass != null ? const EdgeInsets.fromLTRB(_float, 0, _float, _float) : null,
          clipBehavior: glass != null ? Clip.none : Clip.antiAlias,
          child: glass != null
              ? AeroGlass(
                  material: glass,
                  borderRadius: top,
                  tint: userBg == null || userBg == AeroColor.transparent ? null : userBg,
                  child: content,
                )
              : content,
        );

        sheet = Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: route.semanticLabel ?? 'Sheet',
          onDismiss: route.dismissible
              ? () => Navigator.of(context).maybePop()
              : null,
          child: sheet,
        );

        sheet = RawGestureDetector(
          behavior: HitTestBehavior.translucent,
          gestures: {
            VerticalDragGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  VerticalDragGestureRecognizer
                >(() => VerticalDragGestureRecognizer(debugOwner: this), (r) {
                  r.onUpdate = (d) {
                    _dragBy(d.delta.dy);
                  };
                  r.onEnd = (d) {
                    _release(d.velocity.pixelsPerSecond.dy);
                  };
                  r.onCancel = () {
                    _release(0);
                  };
                }),
          },
          excludeFromSemantics: true,
          child: sheet,
        );

        Widget positioned = CustomSingleChildLayout(
          delegate: _SheetLayout(
            offset: _y,
            keyboard: keyboard,
            onMeasured: _onMeasured,
            placed: () => _placed,
            fullHeight: fullHeight,
            lowestOffset: fullHeight == null ? 0 : _lowestOffset,
          ),
          child: sheet,
        );

        if (_reduce) {
          positioned = FadeTransition(
            opacity: _routeAnimation ?? kAlwaysCompleteAnimation,
            child: positioned,
          );
        }
        return positioned;
      },
    );
  }
}

/// Places the sheet. Content-sized sheets translate as a whole. Sheets with
/// fractional detents change height down to their lowest detent and only
/// translate below it (dismissing) or above the top (rubber band).
class _SheetLayout extends SingleChildLayoutDelegate {
  _SheetLayout({
    required this.offset,
    required this.keyboard,
    required this.onMeasured,
    required this.placed,
    required this.fullHeight,
    required this.lowestOffset,
  }) : super(relayout: offset);

  final AnimationController offset;
  final double keyboard;
  final void Function(double height) onMeasured;
  final bool Function() placed;
  final double? fullHeight;
  final double lowestOffset;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final loose = constraints.loosen();
    final full = fullHeight;
    if (full == null) return loose;
    final shrink = placed() ? offset.value.clamp(0.0, lowestOffset) : 0.0;
    return loose.tighten(
      height: (full - shrink).clamp(0.0, constraints.maxHeight),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final x = (size.width - childSize.width) / 2;
    if (!placed()) {
      // First layout: measure, start below the screen, and let the spring bring it up.
      final h = fullHeight ?? childSize.height;
      WidgetsBinding.instance.addPostFrameCallback((_) => onMeasured(h));
      return Offset(x, size.height);
    }
    // Content can change height while open; keep the geometry current.
    if (fullHeight == null) onMeasured(childSize.height);
    final y = offset.value;
    final shift = fullHeight == null
        ? y
        : (y < 0 ? y : math.max(0.0, y - lowestOffset));
    return Offset(
      x,
      size.height - keyboard - childSize.height + math.max(-40.0, shift),
    );
  }

  @override
  bool shouldRelayout(_SheetLayout old) =>
      old.keyboard != keyboard ||
      old.fullHeight != fullHeight ||
      old.lowestOffset != lowestOffset;
}

/// The gap between a glass sheet and the edges of the screen.
const double _float = 8;

Color _lighter(Color scrim) => scrim.withValues(alpha: scrim.a * 0.5);
