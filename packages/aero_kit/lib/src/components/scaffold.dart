// AeroScaffold.
//
// Installed by `aero add scaffold`. Yours to edit.

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../core/primitives.dart';
import '../core/style.dart';
import 'nav_bar.dart';
import 'top_bar.dart';

/// A page: an optional top bar, the body and an optional bottom bar, with
/// the body scrolling under both so it shows through their glass.
///
/// ```dart
/// AeroScaffold(
///   topBar: const AeroTopBar(title: 'Trips', variant: AeroTopBarStyle.large),
///   body: ListView(children: trips),
///   navBar: AeroNavBar(value: tab, onChanged: select, items: items),
/// )
/// ```
///
/// The body fills the screen behind the bars. Its `MediaQuery` padding is
/// raised by the space the bars cover, so a `ListView` or `CustomScrollView`
/// without its own padding starts below the top bar and ends above the
/// bottom bar, and `SafeArea` and `MediaQuery.paddingOf` in the body account
/// for the bars. Read that padding when you pad a scroll view yourself.
///
/// The scaffold also tells an [AeroTopBar] without a `controller` how far
/// the body's vertical scroll view has scrolled (through
/// [AeroTopBarScrollScope]), so its glass fades in and its large title
/// collapses without wiring a controller.
///
/// When the on-screen keyboard opens, the body shrinks to sit above it
/// (unless [resizeToAvoidKeyboard] is false) and the bottom bar stays behind
/// the keyboard.
class AeroScaffold extends StatefulWidget {
  const AeroScaffold({
    super.key,
    required this.body,
    this.topBar,
    this.navBar,
    this.extendBody = true,
    this.resizeToAvoidKeyboard = true,
    this.className,
    this.style,
  });

  /// The page content. Usually a scroll view.
  final Widget body;

  /// Usually an [AeroTopBar]. Any other widget is measured after layout.
  final Widget? topBar;

  /// Usually an [AeroNavBar]. Any other widget is measured after layout.
  final Widget? navBar;

  /// Lay the body out behind the bars (the default) so it scrolls under
  /// their glass. When false, the body sits between them.
  final bool extendBody;

  /// Shrink the body to stay above the on-screen keyboard.
  final bool resizeToAvoidKeyboard;

  /// Utility classes over the page. Defaults to `bg-background`.
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroScaffold> createState() => _AeroScaffoldState();
}

class _AeroScaffoldState extends State<AeroScaffold> {
  final ValueNotifier<double> _offset = ValueNotifier(0);
  double? _measuredTop;
  double? _measuredBottom;

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    if (n is ScrollUpdateNotification || n is ScrollEndNotification || n is OverscrollNotification) {
      _offset.value = n.metrics.pixels - n.metrics.minScrollExtent;
    }
    return false;
  }

  bool _onMetrics(ScrollMetricsNotification n) {
    if (n.metrics.axis == Axis.vertical) _offset.value = n.metrics.pixels - n.metrics.minScrollExtent;
    return false;
  }

  void _measured(bool top, double h) {
    if ((top ? _measuredTop : _measuredBottom) == h) return;
    void apply() {
      if (!mounted) return;
      setState(() => top ? _measuredTop = h : _measuredBottom = h);
    }

    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.idle) {
      apply();
    } else {
      SchedulerBinding.instance.addPostFrameCallback((_) => apply());
    }
  }

  double _topHeight(BuildContext context) {
    final bar = widget.topBar;
    if (bar == null) return 0;
    if (bar is AeroTopBar) return AeroTopBar.heightOf(context, variant: bar.variant);
    return _measuredTop ?? 0;
  }

  double _bottomHeight(BuildContext context) {
    final bar = widget.navBar;
    if (bar == null) return 0;
    if (bar is AeroNavBar) return AeroNavBar.heightOf(context, style: bar.style);
    return _measuredBottom ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final s = resolveAeroStyle(
      context,
      base: const AeroStyle(background: AeroColor.background),
      className: widget.className,
      style: widget.style,
    );
    final mq = MediaQuery.of(context);
    final keyboard = widget.resizeToAvoidKeyboard ? mq.viewInsets.bottom : 0.0;
    final top = _topHeight(context);
    final bottom = _bottomHeight(context);
    final extend = widget.extendBody;

    // The body sees the bars as safe-area padding.
    final padding = mq.padding.copyWith(
      top: widget.topBar == null ? null : (extend ? top : 0),
      bottom: keyboard > 0 ? 0 : (widget.navBar == null ? null : (extend ? bottom : 0)),
    );
    Widget body = MediaQuery(
      data: mq.copyWith(
        padding: padding,
        viewInsets: widget.resizeToAvoidKeyboard ? mq.viewInsets.copyWith(bottom: 0) : mq.viewInsets,
      ),
      child: widget.body,
    );
    body = NotificationListener<ScrollMetricsNotification>(
      onNotification: _onMetrics,
      child: NotificationListener<ScrollNotification>(onNotification: _onScroll, child: body),
    );
    body = Positioned(
      left: 0,
      right: 0,
      top: extend ? 0 : top,
      bottom: keyboard > 0 ? keyboard : (extend ? 0 : bottom),
      child: body,
    );

    Widget? topBar = widget.topBar;
    if (topBar != null && topBar is! AeroTopBar) {
      topBar = _SizeReporter(onSize: (size) => _measured(true, size.height), child: topBar);
    }
    Widget? navBar = widget.navBar;
    if (navBar != null && navBar is! AeroNavBar) {
      navBar = _SizeReporter(onSize: (size) => _measured(false, size.height), child: navBar);
    }

    final page = Stack(
      children: [
        body,
        if (navBar != null) Positioned(left: 0, right: 0, bottom: 0, child: navBar),
        if (topBar != null) Positioned(left: 0, right: 0, top: 0, child: topBar),
      ],
    );

    return AeroTopBarScrollScope(
      offset: _offset,
      child: buildAeroBox(context, s.merge(const AeroStyle(width: double.infinity, height: double.infinity)), child: page),
    );
  }
}

/// Reports its child's size after each layout that changes it.
class _SizeReporter extends SingleChildRenderObjectWidget {
  const _SizeReporter({required this.onSize, super.child});

  final ValueChanged<Size> onSize;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSizeReporter(onSize);

  @override
  void updateRenderObject(BuildContext context, _RenderSizeReporter renderObject) => renderObject.onSize = onSize;
}

class _RenderSizeReporter extends RenderProxyBox {
  _RenderSizeReporter(this.onSize);

  ValueChanged<Size> onSize;
  Size? _last;

  @override
  void performLayout() {
    super.performLayout();
    if (size != _last) {
      _last = size;
      onSize(size);
    }
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<Size>('reported', _last));
  }
}
