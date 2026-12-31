// AeroTopBar.
//
// Installed by `aero add top-bar`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'button.dart';

/// How an [AeroTopBar] lays out its title.
enum AeroTopBarStyle {
  /// One row: leading, title, actions.
  standard,

  /// A big title under the row that collapses into the row's title as the
  /// content scrolls.
  large,

  /// A glass capsule inset from the edges, floating over the content.
  floating,

  /// No fill and no hairline at rest, for bars over a photo or a map. The
  /// title fades in once content scrolls under the bar.
  transparent,
}

/// When an [AeroTopBar] draws itself on glass.
enum AeroTopBarGlass {
  /// Never: a solid page-colored bar (`standard`, `large`), a solid capsule
  /// (`floating`) or nothing at all (`transparent`).
  never,

  /// Always on glass, even with nothing under it.
  always,

  /// Clear until content scrolls under the bar, then the glass and the
  /// hairline fade in.
  onScroll,
}

/// Gives the [AeroTopBar]s below it a scroll offset to follow when they have
/// no `controller`. [AeroScaffold] provides one from its body's scrolling.
class AeroTopBarScrollScope extends InheritedWidget {
  const AeroTopBarScrollScope({super.key, required this.offset, required super.child});

  /// How far the primary content has scrolled from its top, in pixels.
  /// Negative while overscrolled past the top.
  final ValueListenable<double> offset;

  static ValueListenable<double>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AeroTopBarScrollScope>()?.offset;

  @override
  bool updateShouldNotify(AeroTopBarScrollScope old) => old.offset != offset;
}

/// The bar at the top of a screen: a title, a leading button and actions.
///
/// Put it over your content in a `Stack` (or use [AeroScaffold], which does
/// that for you) and pad the content by [AeroTopBar.heightOf], so content can
/// scroll under the bar and show through its glass.
///
/// ```dart
/// AeroTopBar(
///   title: 'Inbox',
///   variant: AeroTopBarStyle.large,
///   controller: scroll,
///   leading: AeroTopBar.back(),
///   actions: [AeroIconButton(icon: Icon(Icons.edit), semanticLabel: 'Compose', onPressed: compose)],
/// )
/// ```
///
/// The bar reads its scroll offset from [controller], or else from the
/// nearest [AeroTopBarScrollScope]. When content scrolls under it, the glass
/// and a hairline fade in on a spring (instantly under reduced motion). With
/// [AeroTopBarStyle.large], the big title collapses into the row as you
/// scroll and stretches a little when you pull past the top.
///
/// It pads itself below the status bar. On iOS and macOS the title is
/// centered; elsewhere it starts at the leading edge. The title is announced
/// as a heading.
class AeroTopBar extends StatefulWidget {
  const AeroTopBar({
    super.key,
    this.title,
    this.leading,
    this.actions = const [],
    this.variant = AeroTopBarStyle.standard,
    this.glass = AeroTopBarGlass.onScroll,
    this.controller,
    this.centerTitle,
    this.className,
    this.style,
  });

  final String? title;

  /// Usually [AeroTopBar.back] or an [AeroIconButton].
  final Widget? leading;

  /// Icon buttons at the trailing edge.
  final List<Widget> actions;
  final AeroTopBarStyle variant;
  final AeroTopBarGlass glass;

  /// The scroll view under the bar. Without one, the bar follows the nearest
  /// [AeroTopBarScrollScope], else it stays at rest.
  final ScrollController? controller;

  /// Centers the title. Defaults to true on iOS and macOS.
  final bool? centerTitle;

  /// Utility classes over the defaults. `bg-*` paints a solid fill under the
  /// bar instead of glass; `text-*` colors the title and icons.
  final String? className;
  final AeroStyle? style;

  /// The height of the big title in [AeroTopBarStyle.large].
  static const double largeTitleHeight = 52;

  /// The row's height: 44 on iOS and macOS, 56 elsewhere.
  static double toolbarHeightOf(BuildContext context) {
    final p = AeroTheme.of(context).platform;
    return p == TargetPlatform.iOS || p == TargetPlatform.macOS ? 44 : 56;
  }

  /// How much of the top edge the bar covers at rest, status bar included.
  /// Pad scrolling content by this much.
  static double heightOf(BuildContext context, {AeroTopBarStyle variant = AeroTopBarStyle.standard}) {
    final safe = MediaQuery.paddingOf(context).top;
    final bar = toolbarHeightOf(context);
    return switch (variant) {
      AeroTopBarStyle.large => safe + bar + largeTitleHeight,
      AeroTopBarStyle.floating => safe + 8 + bar + 8,
      _ => safe + bar,
    };
  }

  /// A back button: a chevron labelled "Back" that pops the current route.
  /// Pass [onPressed] to do something else.
  static Widget back({Key? key, VoidCallback? onPressed, String semanticLabel = 'Back'}) =>
      _AeroBackButton(key: key, onPressed: onPressed, semanticLabel: semanticLabel);

  @override
  State<AeroTopBar> createState() => _AeroTopBarState();
}

class _AeroTopBarState extends State<AeroTopBar> with SingleTickerProviderStateMixin {
  late final AnimationController _under = AnimationController.unbounded(vsync: this, value: 0);
  Listenable? _source;
  double _offset = 0;
  double? _target;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attach();
  }

  @override
  void didUpdateWidget(AeroTopBar old) {
    super.didUpdateWidget(old);
    _attach();
    if (old.glass != widget.glass || old.variant != widget.variant) _sync(instant: true);
  }

  @override
  void dispose() {
    _source?.removeListener(_onScroll);
    _under.dispose();
    super.dispose();
  }

  void _attach() {
    final next = widget.controller ?? AeroTopBarScrollScope.maybeOf(context);
    if (next == _source) return;
    _source?.removeListener(_onScroll);
    _source = next;
    _source?.addListener(_onScroll);
    _offset = _read();
    _sync(instant: _target == null);
  }

  double _read() {
    final s = _source;
    if (s is ScrollController) {
      if (!s.hasClients || s.positions.length != 1) return 0;
      final p = s.position;
      if (!p.hasPixels || !p.hasContentDimensions) return 0;
      return p.pixels - p.minScrollExtent;
    }
    if (s is ValueListenable<double>) return s.value;
    return 0;
  }

  /// Content is under the bar once it scrolls past the big title.
  double get _restExtent => widget.variant == AeroTopBarStyle.large ? AeroTopBar.largeTitleHeight : 0;

  void _onScroll() {
    final o = _read();
    if (o == _offset) return;
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      // Notified mid-layout: catch up after the frame.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onScroll();
      });
      return;
    }
    _offset = o;
    // Only the large title follows every pixel; other bars rebuild when the
    // glass animates.
    if (widget.variant == AeroTopBarStyle.large) setState(() {});
    _sync();
  }

  void _sync({bool instant = false}) {
    final target = _offset > _restExtent + 0.5 ? 1.0 : 0.0;
    if (target == _target && !instant) return;
    _target = target;
    if (instant || aeroReduceMotion(context)) {
      _under.value = target;
    } else {
      _under.springTo(target, AeroTheme.of(context).motion.smooth, velocity: _under.velocity);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final reduce = aeroReduceMotion(context);
    final safeTop = MediaQuery.paddingOf(context).top;
    final barH = AeroTopBar.toolbarHeightOf(context);
    final apple = theme.platform == TargetPlatform.iOS || theme.platform == TargetPlatform.macOS;
    final center = widget.centerTitle ?? apple;
    final v = widget.variant;
    final large = v == AeroTopBarStyle.large;
    final s = resolveAeroStyle(context, base: const AeroStyle(foreground: AeroColor.foreground), className: widget.className, style: widget.style);
    final fg = (s.foreground ?? AeroColor.foreground).resolve(c);
    final fill = s.background?.resolve(c);

    return AnimatedBuilder(
      animation: _under,
      builder: (context, _) {
        final under = _under.value.clamp(0.0, 1.0);
        final o = _offset;
        final collapse = large ? (o / AeroTopBar.largeTitleHeight).clamp(0.0, 1.0) : 1.0;
        final stretch = large && o < 0 ? -o : 0.0;
        final largeH = large ? (AeroTopBar.largeTitleHeight - math.max(0.0, o)).clamp(0.0, AeroTopBar.largeTitleHeight) + stretch : 0.0;

        // Which title is the heading right now.
        final largeSpeaks = large && collapse < 0.5;
        final inlineOpacity = switch (v) {
          AeroTopBarStyle.large => ((collapse - 0.7) / 0.3).clamp(0.0, 1.0),
          AeroTopBarStyle.transparent => widget.glass == AeroTopBarGlass.never ? 1.0 : under,
          _ => 1.0,
        };

        Widget? title;
        if (widget.title != null) {
          title = Text(
            widget.title!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography
                .textStyle(color: fg, size: AeroTextSize.base)
                .copyWith(fontWeight: theme.typography.strongWeight),
          );
          title = Opacity(opacity: inlineOpacity, child: title);
          title = largeSpeaks || inlineOpacity == 0
              ? ExcludeSemantics(child: title)
              : Semantics(header: true, child: title);
        }

        final Widget row = SizedBox(
          height: barH,
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: 8, end: v == AeroTopBarStyle.floating ? 4 : 8),
            child: NavigationToolbar(
              leading: widget.leading == null
                  ? null
                  : _BarButtons(
                      // Glass does not go on glass, or on a painted bar.
                      glass: v != AeroTopBarStyle.floating && fill == null && widget.glass != AeroTopBarGlass.never,
                      child: widget.leading!,
                    ),
              middle: title,
              trailing: widget.actions.isEmpty
                  ? null
                  : Row(mainAxisSize: MainAxisSize.min, children: widget.actions),
              centerMiddle: center,
              middleSpacing: 8,
            ),
          ),
        );

        if (v == AeroTopBarStyle.floating) {
          return _theme(
            fg,
            Padding(
              padding: EdgeInsets.fromLTRB(12, safeTop + 8, 12, 0),
              child: AeroGlass(
                borderRadius: BorderRadius.circular(999),
                quality: widget.glass == AeroTopBarGlass.never ? AeroGlassQuality.solid : null,
                tint: s.background,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: row,
              ),
            ),
          );
        }

        final glassOpacity = fill != null
            ? 0.0
            : switch (widget.glass) {
                AeroTopBarGlass.always => 1.0,
                AeroTopBarGlass.onScroll => under,
                AeroTopBarGlass.never => 0.0,
              };
        final solid = fill ?? (widget.glass == AeroTopBarGlass.never && v != AeroTopBarStyle.transparent ? c.background : null);
        final hairline = v == AeroTopBarStyle.transparent && widget.glass == AeroTopBarGlass.never ? 0.0 : under;

        Widget? largeTitle;
        if (large && widget.title != null) {
          final scale = reduce ? 1.0 : 1.0 + math.min(stretch / 500, 0.08);
          Widget t = Text(
            widget.title!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography
                .textStyle(color: fg, size: AeroTextSize.xl3)
                .copyWith(fontSize: 32, height: 1.2, fontWeight: FontWeight.w700, letterSpacing: -0.6),
          );
          t = Transform.scale(scale: scale, alignment: AlignmentDirectional.bottomStart.resolve(Directionality.of(context)), child: t);
          t = largeSpeaks ? Semantics(header: true, child: t) : ExcludeSemantics(child: t);
          largeTitle = ClipRect(
            child: SizedBox(
              height: largeH,
              child: OverflowBox(
                alignment: AlignmentDirectional.bottomStart,
                minHeight: AeroTopBar.largeTitleHeight,
                maxHeight: AeroTopBar.largeTitleHeight,
                child: Opacity(
                  opacity: (1 - collapse * 1.4).clamp(0.0, 1.0),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 6),
                    child: Align(alignment: AlignmentDirectional.bottomStart, child: FittedBox(fit: BoxFit.scaleDown, child: t)),
                  ),
                ),
              ),
            ),
          );
        }

        final barBottom = safeTop + barH + largeH;
        final Widget content = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [SizedBox(height: safeTop), row, ?largeTitle],
        );

        return _theme(
          fg,
          Stack(
            clipBehavior: Clip.none,
            children: [
              if (solid != null) Positioned.fill(child: ColoredBox(color: solid)),
              if (glassOpacity > 0.001)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  bottom: -_softEdge,
                  child: AeroSoftEdge(
                    edge: AxisDirection.up,
                    strength: glassOpacity,
                    color: AeroColor.background,
                    hold: math.max(0, (barBottom - 12) / (barBottom + _softEdge)),
                  ),
                ),
              if (solid != null && hairline > 0.001)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 0.5,
                  child: ColoredBox(color: c.border.withValues(alpha: c.border.a * hairline)),
                ),
              content,
            ],
          ),
        );
      },
    );
  }

  Widget _theme(Color fg, Widget child) {
    // Bars keep their size: text grows up to 1.3×, then stops.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: fg),
        child: IconTheme.merge(data: IconThemeData(color: fg), child: Semantics(container: true, explicitChildNodes: true, child: child)),
      ),
    );
  }
}

/// How far the blur of a bar reaches past it, so it ends without a line.
const double _softEdge = 28;

/// Tells the back button whether to bring its own glass.
class _BarButtons extends InheritedWidget {
  const _BarButtons({required this.glass, required super.child});

  final bool glass;

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_BarButtons>()?.glass ?? false;

  @override
  bool updateShouldNotify(_BarButtons old) => old.glass != glass;
}

class _AeroBackButton extends StatelessWidget {
  const _AeroBackButton({super.key, this.onPressed, required this.semanticLabel});

  final VoidCallback? onPressed;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final apple = theme.platform == TargetPlatform.iOS || theme.platform == TargetPlatform.macOS;
    final glass = _BarButtons.of(context);
    return AeroIconButton(
      icon: Builder(
        builder: (context) => CustomPaint(
          size: Size.square(glass ? 18 : 22),
          painter: _BackPainter(
            color: IconTheme.of(context).color ?? theme.colors.accent,
            chevron: apple,
            rtl: Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      ),
      semanticLabel: semanticLabel,
      variant: glass ? AeroButtonVariant.glass : AeroButtonVariant.ghost,
      className: glass ? 'rounded-full' : null,
      size: glass ? AeroButtonSize.sm : AeroButtonSize.md,
      haptic: AeroHaptic.none,
      onPressed: onPressed ?? () => Navigator.maybeOf(context)?.maybePop(),
    );
  }
}

/// A chevron on iOS and macOS, an arrow elsewhere; mirrored right-to-left.
class _BackPainter extends CustomPainter {
  _BackPainter({required this.color, required this.chevron, required this.rtl});

  final Color color;
  final bool chevron;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final w = size.width, h = size.height;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = chevron ? 2.6 : 2.2;
    final path = Path();
    if (chevron) {
      path
        ..moveTo(w * 0.62, h * 0.14)
        ..lineTo(w * 0.28, h * 0.5)
        ..lineTo(w * 0.62, h * 0.86);
    } else {
      path
        ..moveTo(w * 0.5, h * 0.18)
        ..lineTo(w * 0.18, h * 0.5)
        ..lineTo(w * 0.5, h * 0.82)
        ..moveTo(w * 0.2, h * 0.5)
        ..lineTo(w * 0.84, h * 0.5);
    }
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_BackPainter old) => old.color != color || old.chevron != chevron || old.rtl != rtl;
}
