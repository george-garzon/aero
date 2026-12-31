// AeroCarousel and AeroPageDots.
//
// Installed by `aero add carousel`. Yours to edit.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// Swipeable slides that snap one at a time, with the neighbours peeking in
/// at the sides and page dots underneath.
///
/// ```dart
/// AeroCarousel(
///   itemCount: places.length,
///   itemBuilder: (context, i) => PlaceCard(places[i]),
///   semanticLabel: 'Featured places',
/// )
/// ```
///
/// Each slide takes [viewportFraction] of the width, so the next one peeks
/// in; slides away from the centre shrink a little as they move off. With
/// [autoplayInterval] the carousel advances by itself and wraps to the
/// start. Autoplay pauses while a finger, the mouse or keyboard focus is on
/// the carousel, and never runs under reduced motion or while a screen
/// reader is in use.
///
/// For screen readers the carousel is one adjustable element ("Featured
/// places, 2 of 5"): swipe up or down to change slides. With keyboard focus,
/// Left and Right change slides (mirrored right-to-left), Home and End jump
/// to the ends.
class AeroCarousel extends StatefulWidget {
  const AeroCarousel({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.controller,
    this.initialPage = 0,
    this.onPageChanged,
    this.viewportFraction = 0.86,
    this.height,
    this.aspectRatio = 4 / 3,
    this.spacing = 12,
    this.inactiveScale = 0.92,
    this.showDots = true,
    this.autoplayInterval,
    this.haptic = AeroHaptic.none,
    this.semanticLabel,
    this.focusNode,
    this.className,
    this.style,
  })  : assert(itemCount >= 0),
        assert(viewportFraction > 0 && viewportFraction <= 1),
        assert(inactiveScale > 0 && inactiveScale <= 1);

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Drives and reports the page. When given, its own `viewportFraction`
  /// and `initialPage` apply instead of this widget's.
  final PageController? controller;
  final int initialPage;
  final ValueChanged<int>? onPageChanged;

  /// How much of the width one slide takes. Below 1 the neighbours peek in.
  final double viewportFraction;

  /// The slides' height. Defaults to the slide width over [aspectRatio].
  final double? height;
  final double aspectRatio;

  /// The gap between slides.
  final double spacing;

  /// How small a slide gets one page away from the centre. 1 turns it off.
  final double inactiveScale;

  /// Page dots under the slides.
  final bool showDots;

  /// Advance by one slide this often. `null` (the default) never advances.
  final Duration? autoplayInterval;

  /// Played when the page changes by a swipe, a key or a dot.
  final AeroHaptic haptic;

  /// Names the carousel for screen readers, e.g. `Featured places`.
  final String? semanticLabel;
  final FocusNode? focusNode;

  /// Utility classes for each slide's frame. Defaults to `rounded-2xl
  /// overflow-hidden`.
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroCarousel> createState() => _AeroCarouselState();
}

class _NextIntent extends Intent {
  const _NextIntent(this.delta);
  final int delta;
}

class _EdgeIntent extends Intent {
  const _EdgeIntent(this.last);
  final bool last;
}

class _AeroCarouselState extends State<AeroCarousel> {
  PageController? _own;
  late int _page;
  Timer? _timer;
  bool _touching = false;
  bool _hovered = false;
  bool _focused = false;

  PageController get _controller => widget.controller ?? _own!;

  @override
  void initState() {
    super.initState();
    _page = widget.controller?.initialPage ?? widget.initialPage;
    if (widget.controller == null) _makeController();
  }

  void _makeController() {
    final old = _own;
    _own = PageController(viewportFraction: widget.viewportFraction, initialPage: _page);
    if (old != null) {
      // Dispose after the PageView has let go of it.
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _schedule();
  }

  @override
  void didUpdateWidget(AeroCarousel old) {
    super.didUpdateWidget(old);
    if (widget.controller == null &&
        (old.controller != null || old.viewportFraction != widget.viewportFraction)) {
      _makeController();
    } else if (widget.controller != null && old.controller == null) {
      final own = _own;
      _own = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => own?.dispose());
    }
    if (_page >= widget.itemCount) _page = math.max(0, widget.itemCount - 1);
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _own?.dispose();
    super.dispose();
  }

  bool get _canAutoplay =>
      widget.autoplayInterval != null &&
      widget.itemCount > 1 &&
      !aeroReduceMotion(context) &&
      !MediaQuery.accessibleNavigationOf(context) &&
      TickerMode.valuesOf(context).enabled &&
      !_touching &&
      !_hovered &&
      !_focused;

  void _schedule() {
    _timer?.cancel();
    _timer = null;
    if (!mounted || !_canAutoplay) return;
    _timer = Timer(widget.autoplayInterval!, () {
      if (!mounted) return;
      _go((_page + 1) % widget.itemCount, user: false);
    });
  }

  void _go(int page, {bool user = true}) {
    if (widget.itemCount == 0) return;
    final target = page.clamp(0, widget.itemCount - 1);
    if (!_controller.hasClients) return;
    if (user && target != _page) aeroHaptic(context, widget.haptic);
    if (aeroReduceMotion(context)) {
      _controller.jumpToPage(target);
      _schedule();
      return;
    }
    final distance = (target - (_controller.page ?? _page.toDouble())).abs();
    final ms = (320 + 80 * math.min(distance, 4)).round();
    _controller
        .animateToPage(target, duration: Duration(milliseconds: ms), curve: AeroTheme.of(context).motion.standard)
        .then((_) => _schedule());
  }

  void _onPageChanged(int page) {
    setState(() => _page = page);
    widget.onPageChanged?.call(page);
  }

  void _setTouching(bool v) {
    _touching = v;
    _schedule();
  }

  double _pageValue() {
    final c = _controller;
    if (c.hasClients && c.positions.length == 1 && c.position.hasContentDimensions && c.position.haveDimensions) {
      return c.page ?? _page.toDouble();
    }
    return _page.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final reduce = aeroReduceMotion(context);
    final n = widget.itemCount;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final frame = resolveAeroStyle(
      context,
      base: const AeroStyle(radius: AeroCorner.token(AeroRadius.xl2), clip: true),
      className: widget.className,
      style: widget.style,
    );
    final vf = widget.controller?.viewportFraction ?? widget.viewportFraction;

    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.hasBoundedWidth ? constraints.maxWidth : MediaQuery.sizeOf(context).width;
      final slideW = w * vf - widget.spacing;
      final h = widget.height ?? math.max(1.0, slideW / widget.aspectRatio);

      Widget pages = PageView.builder(
        controller: _controller,
        // Mice and trackpads can drag slides too.
        scrollBehavior: ScrollConfiguration.of(context).copyWith(dragDevices: _dragDevices),
        itemCount: n,
        onPageChanged: _onPageChanged,
        itemBuilder: (context, i) {
          final slide = Padding(
            padding: EdgeInsets.symmetric(horizontal: widget.spacing / 2),
            child: Semantics(
              container: true,
              child: buildAeroBox(
                context,
                frame.merge(const AeroStyle(width: double.infinity, height: double.infinity)),
                child: widget.itemBuilder(context, i),
              ),
            ),
          );
          if (reduce || widget.inactiveScale == 1) return slide;
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final d = (_pageValue() - i).abs().clamp(0.0, 1.0);
              return Transform.scale(scale: 1 - (1 - widget.inactiveScale) * d, child: child);
            },
            child: slide,
          );
        },
      );

      pages = Listener(
        onPointerDown: (_) => _setTouching(true),
        onPointerUp: (_) => _setTouching(false),
        onPointerCancel: (_) => _setTouching(false),
        child: MouseRegion(
          onEnter: (_) {
            _hovered = true;
            _schedule();
          },
          onExit: (_) {
            _hovered = false;
            _schedule();
          },
          child: SizedBox(height: h, child: pages),
        ),
      );

      // Focus ring around the centre slide.
      pages = Stack(
        children: [
          pages,
          if (_focused)
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: SizedBox(
                    width: slideW,
                    height: h,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular((frame.radius?.resolve(theme.radii) ?? 0) + 2),
                        border: Border.all(color: theme.colors.accent, width: 2, strokeAlign: BorderSide.strokeAlignOutside),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );

      final towardNext = rtl ? -1 : 1;
      pages = FocusableActionDetector(
        focusNode: widget.focusNode,
        enabled: n > 1,
        onShowFocusHighlight: (f) {
          setState(() => _focused = f);
          _schedule();
        },
        shortcuts: <ShortcutActivator, Intent>{
          const SingleActivator(LogicalKeyboardKey.arrowRight): _NextIntent(towardNext),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): _NextIntent(-towardNext),
          const SingleActivator(LogicalKeyboardKey.home): const _EdgeIntent(false),
          const SingleActivator(LogicalKeyboardKey.end): const _EdgeIntent(true),
        },
        actions: <Type, Action<Intent>>{
          _NextIntent: CallbackAction<_NextIntent>(onInvoke: (i) {
            _go(_page + i.delta);
            return null;
          }),
          _EdgeIntent: CallbackAction<_EdgeIntent>(onInvoke: (i) {
            _go(i.last ? n - 1 : 0);
            return null;
          }),
        },
        child: pages,
      );

      final current = n == 0 ? 0 : _page.clamp(0, n - 1) + 1;
      pages = Semantics(
        container: true,
        explicitChildNodes: true,
        label: widget.semanticLabel,
        value: n == 0 ? null : '$current of $n',
        increasedValue: current < n ? '${current + 1} of $n' : null,
        decreasedValue: current > 1 ? '${current - 1} of $n' : null,
        onIncrease: current < n ? () => _go(_page + 1) : null,
        onDecrease: current > 1 ? () => _go(_page - 1) : null,
        child: pages,
      );

      if (!widget.showDots || n < 2) return pages;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          pages,
          const SizedBox(height: 4),
          ExcludeSemantics(
            child: AeroPageDots(
              count: n,
              index: _page,
              controller: _controller,
              focusable: false,
              onChanged: (p) => _go(p),
            ),
          ),
        ],
      );
    });
  }
}

/// A row of page dots. The current dot stretches into a pill, and the
/// stretch follows a swipe as it happens.
///
/// ```dart
/// AeroPageDots(count: 5, index: page, onChanged: (p) => setState(() => page = p))
/// ```
///
/// Give it a [controller] (the `PageController` of a `PageView`) and the
/// dots follow the pages continuously; otherwise they spring to [index].
/// Like iOS page controls, tapping left or right of the current dot goes
/// one page back or forward. The tap area is at least the theme's touch
/// target tall.
///
/// With [onChanged] set, screen readers get one adjustable element ("Page,
/// 2 of 5") and keyboard users Left and Right; without it the dots are read
/// as the page number only.
class AeroPageDots extends StatefulWidget {
  const AeroPageDots({
    super.key,
    required this.count,
    this.index = 0,
    this.controller,
    this.onChanged,
    this.glass = false,
    this.activeColor = AeroColor.foreground,
    this.color,
    this.dotSize = 7,
    this.activeWidth = 20,
    this.semanticLabel = 'Page',
    this.focusable = true,
    this.focusNode,
    this.className,
    this.style,
  }) : assert(count >= 0);

  final int count;

  /// The current page, used when there is no [controller] or it has no
  /// page view yet.
  final int index;

  /// A page view's controller to follow, page fraction by page fraction.
  final PageController? controller;

  /// Called with the page to go to. `null` makes the dots display only.
  final ValueChanged<int>? onChanged;

  /// Draw the dots on a small glass capsule, for dots over a photo.
  final bool glass;
  final AeroColor activeColor;

  /// Inactive dots. Defaults to the muted color at reduced opacity, or
  /// a faint foreground on glass.
  final AeroColor? color;
  final double dotSize;

  /// The width of the current dot's pill.
  final double activeWidth;
  final String semanticLabel;

  /// Take keyboard focus (when [onChanged] is set).
  final bool focusable;
  final FocusNode? focusNode;

  /// Utility classes over the row's container.
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroPageDots> createState() => _AeroPageDotsState();
}

class _AeroPageDotsState extends State<AeroPageDots> with SingleTickerProviderStateMixin {
  late final AnimationController _pos = AnimationController.unbounded(vsync: this, value: widget.index.toDouble());
  bool _focused = false;

  static const double _gap = 6;

  @override
  void didUpdateWidget(AeroPageDots old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      if (aeroReduceMotion(context)) {
        _pos.value = widget.index.toDouble();
      } else {
        _pos.springTo(widget.index.toDouble(), AeroTheme.of(context).motion.smooth, velocity: _pos.velocity);
      }
    }
  }

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  bool get _following {
    final c = widget.controller;
    return c != null && c.hasClients && c.positions.length == 1 && c.position.haveDimensions && c.page != null;
  }

  double get _value => _following ? widget.controller!.page! : _pos.value;

  int get _current => widget.count == 0 ? 0 : _value.round().clamp(0, widget.count - 1);

  double get _width => widget.count == 0 ? 0 : (widget.count - 1) * (widget.dotSize + _gap) + widget.activeWidth;

  void _step(int delta) {
    final on = widget.onChanged;
    if (on == null) return;
    final target = (_current + delta).clamp(0, widget.count - 1);
    if (target != _current) on(target);
  }

  void _onTap(TapUpDetails d, double left) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final x = d.localPosition.dx - left;
    final center = _DotsPainter.centerOf(_current, _value, widget.count, widget.dotSize, widget.activeWidth, _gap, _width, rtl);
    final before = x < center;
    _step(before == rtl ? 1 : -1);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final s = resolveAeroStyle(context, className: widget.className, style: widget.style);
    final active = widget.activeColor.resolve(c);
    final inactive = widget.color?.resolve(c) ?? (widget.glass ? c.foreground.withValues(alpha: 0.35) : c.muted.withValues(alpha: 0.4));
    final interactive = widget.onChanged != null && widget.count > 1;
    final hitH = theme.minTouchTarget;
    final padX = widget.glass ? 10.0 : 8.0;

    final listenable = Listenable.merge([_pos, ?widget.controller]);
    Widget dots = AnimatedBuilder(
      animation: listenable,
      builder: (context, _) => CustomPaint(
        size: Size(_width, widget.dotSize),
        painter: _DotsPainter(
          page: _value,
          count: widget.count,
          dot: widget.dotSize,
          activeWidth: widget.activeWidth,
          gap: _gap,
          active: active,
          inactive: inactive,
          rtl: rtl,
        ),
        child: SizedBox(width: _width, height: widget.dotSize),
      ),
    );

    dots = Padding(padding: EdgeInsets.symmetric(horizontal: padX, vertical: widget.glass ? 7 : 0), child: dots);
    if (widget.glass) {
      dots = AeroGlass(material: AeroGlassMaterial.thin, borderRadius: BorderRadius.circular(999), shadow: false, child: dots);
    }
    if (_focused) {
      dots = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: c.accent, width: 2, strokeAlign: BorderSide.strokeAlignOutside),
        ),
        child: dots,
      );
    }

    // Tall enough to tap, as wide as the dots.
    dots = SizedBox(height: math.max(hitH, widget.dotSize + 14), child: Align(widthFactor: 1, child: dots));

    if (interactive) {
      dots = GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapUp: (d) => _onTap(d, padX),
        child: dots,
      );
      dots = FocusableActionDetector(
        enabled: widget.focusable,
        focusNode: widget.focusNode,
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (f) => setState(() => _focused = f),
        shortcuts: <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.arrowRight): _NextIntent(rtl ? -1 : 1),
          SingleActivator(LogicalKeyboardKey.arrowLeft): _NextIntent(rtl ? 1 : -1),
        },
        actions: <Type, Action<Intent>>{
          _NextIntent: CallbackAction<_NextIntent>(onInvoke: (i) {
            _step(i.delta);
            return null;
          }),
        },
        child: dots,
      );
    }

    final n = widget.count;
    final cur = _current + 1;
    dots = Semantics(
      container: true,
      label: widget.semanticLabel,
      value: n == 0 ? null : '$cur of $n',
      increasedValue: interactive && cur < n ? '${cur + 1} of $n' : null,
      decreasedValue: interactive && cur > 1 ? '${cur - 1} of $n' : null,
      onIncrease: interactive && cur < n ? () => _step(1) : null,
      onDecrease: interactive && cur > 1 ? () => _step(-1) : null,
      child: ExcludeSemantics(child: dots),
    );

    return buildAeroBox(context, s, child: dots);
  }
}

class _DotsPainter extends CustomPainter {
  _DotsPainter({
    required this.page,
    required this.count,
    required this.dot,
    required this.activeWidth,
    required this.gap,
    required this.active,
    required this.inactive,
    required this.rtl,
  });

  final double page;
  final int count;
  final double dot;
  final double activeWidth;
  final double gap;
  final Color active;
  final Color inactive;
  final bool rtl;

  /// How much dot [i] is the current one, 0 to 1.
  static double _weight(int i, double page) => (1 - (page - i).abs()).clamp(0.0, 1.0);

  static double centerOf(int i, double page, int count, double dot, double activeWidth, double gap, double width, bool rtl) {
    var x = 0.0;
    for (var k = 0; k < i; k++) {
      x += dot + (activeWidth - dot) * _weight(k, page) + gap;
    }
    x += (dot + (activeWidth - dot) * _weight(i, page)) / 2;
    return rtl ? width - x : x;
  }

  @override
  void paint(Canvas canvas, Size size) {
    var x = 0.0;
    final cy = size.height / 2;
    for (var i = 0; i < count; i++) {
      final t = _weight(i, page);
      final w = dot + (activeWidth - dot) * t;
      final left = rtl ? size.width - x - w : x;
      canvas.drawRRect(
        RRect.fromLTRBR(left, cy - dot / 2, left + w, cy + dot / 2, Radius.circular(dot / 2)),
        Paint()..color = Color.lerp(inactive, active, t)!,
      );
      x += w + gap;
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) =>
      old.page != page ||
      old.count != count ||
      old.dot != dot ||
      old.activeWidth != activeWidth ||
      old.active != active ||
      old.inactive != inactive ||
      old.rtl != rtl;
}

const Set<PointerDeviceKind> _dragDevices = {
  PointerDeviceKind.touch,
  PointerDeviceKind.mouse,
  PointerDeviceKind.trackpad,
  PointerDeviceKind.stylus,
};
