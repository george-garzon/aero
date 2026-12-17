// AeroRefresh.
//
// Installed by `aero add refresh`. Yours to edit.

import 'dart:async';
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

/// Where an [AeroRefresh] is in a pull.
enum AeroRefreshStatus {
  /// Nothing is happening.
  idle,

  /// Being pulled, not far enough yet.
  pulling,

  /// Pulled far enough: letting go refreshes.
  armed,

  /// Waiting for `onRefresh` to finish.
  refreshing,
}

/// Pull-to-refresh for any vertical scroll view.
///
/// ```dart
/// AeroRefresh(
///   onRefresh: () => inbox.reload(),
///   child: ListView(children: messages),
/// )
/// ```
///
/// Pull down from the top and a small glass disc slides out from the top
/// edge, its ring filling as you pull. When the ring closes the disc pops
/// and plays [haptic]; let go and it springs to a resting spot and spins
/// until the future from [onRefresh] completes, then springs away. It works
/// with bouncing (iOS) and clamping (Android) scroll physics; with clamping
/// physics the content stays put and the disc follows a rubber band.
///
/// The disc starts below [edgeOffset], which defaults to the top
/// `MediaQuery` padding, so inside an `AeroScaffold` it slides out from
/// under the top bar.
///
/// Not everyone can pull: the scroll view gets a "Refresh" screen-reader
/// action, F5 or Ctrl+R (Cmd+R on Apple platforms) refreshes while focus is
/// inside it, and `GlobalKey<AeroRefreshState>` lets you call
/// [AeroRefreshState.refresh] from a button. "Refreshing" is announced while
/// it runs. Under reduced motion the disc moves without springs or the pop.
class AeroRefresh extends StatefulWidget {
  const AeroRefresh({
    super.key,
    required this.child,
    required this.onRefresh,
    this.triggerDistance = 72,
    this.edgeOffset,
    this.haptic = AeroHaptic.medium,
    this.semanticLabel = 'Refresh',
    this.refreshingLabel = 'Refreshing',
    this.notificationPredicate = defaultPredicate,
    this.enabled = true,
    this.className,
    this.style,
  }) : assert(triggerDistance > 0);

  /// The scroll view. Its scroll notifications drive the pull.
  final Widget child;

  /// Reloads. The indicator spins until the future completes.
  final Future<void> Function() onRefresh;

  /// How far the disc travels before letting go refreshes.
  final double triggerDistance;

  /// Where the disc appears from. Defaults to the top `MediaQuery` padding.
  final double? edgeOffset;

  /// Played once when the pull passes [triggerDistance].
  final AeroHaptic haptic;

  /// The screen-reader action's name.
  final String semanticLabel;

  /// Announced while refreshing.
  final String refreshingLabel;

  /// Which scroll notifications count. Defaults to the outermost vertical
  /// scroll view.
  final bool Function(ScrollNotification) notificationPredicate;

  /// When false, pulling does nothing and the action is gone.
  final bool enabled;

  /// Utility classes over the disc. `text-*` colors the ring and spinner
  /// (accent by default); `bg-*` tints the glass.
  final String? className;
  final AeroStyle? style;

  static bool defaultPredicate(ScrollNotification n) => n.depth == 0 && n.metrics.axis == Axis.vertical;

  /// The disc's diameter.
  static const double indicatorSize = 40;

  @override
  State<AeroRefresh> createState() => AeroRefreshState();
}

class AeroRefreshState extends State<AeroRefresh> with TickerProviderStateMixin {
  /// How far the disc has travelled out from the edge, in pixels.
  late final AnimationController _travel = AnimationController.unbounded(vsync: this, value: 0);

  /// 0 below the trigger, 1 at or past it; springs for the pop.
  late final AnimationController _arm = AnimationController.unbounded(vsync: this, value: 0);

  AeroRefreshStatus _status = AeroRefreshStatus.idle;
  double _raw = 0; // finger travel past the top with clamping physics

  /// Where the pull is right now.
  AeroRefreshStatus get status => _status;

  double get _rest => math.min(AeroRefresh.indicatorSize + 16, widget.triggerDistance);

  @override
  void dispose() {
    _travel.dispose();
    _arm.dispose();
    super.dispose();
  }

  void _setStatus(AeroRefreshStatus s) {
    if (s == _status) return;
    final wasArmed = _status == AeroRefreshStatus.armed;
    setState(() => _status = s);
    if (s == AeroRefreshStatus.armed) {
      aeroHaptic(context, widget.haptic);
      _springArm(1);
    } else if (wasArmed && s == AeroRefreshStatus.pulling) {
      _springArm(0);
    }
  }

  void _springArm(double to) {
    if (aeroReduceMotion(context)) {
      _arm.value = to;
    } else {
      _arm.springTo(to, AeroTheme.of(context).motion.bouncy, velocity: _arm.velocity);
    }
  }

  void _follow(double travel) {
    _travel.stop();
    _travel.value = math.max(0.0, travel);
    final armed = _travel.value >= widget.triggerDistance;
    _setStatus(armed ? AeroRefreshStatus.armed : AeroRefreshStatus.pulling);
  }

  /// Clamping physics: the content doesn't move, so the disc follows a
  /// rubber band of the finger's travel.
  double _rubber(double raw) {
    final max = widget.triggerDistance * 2;
    return max * (1 - math.exp(-raw * 0.6 / max));
  }

  void _springTravel(double to) {
    if (aeroReduceMotion(context)) {
      _travel.value = to;
    } else {
      _travel.springTo(to, AeroTheme.of(context).motion.smooth, velocity: _travel.velocity);
    }
  }

  void _release() {
    if (_status == AeroRefreshStatus.armed) {
      unawaited(refresh());
    } else {
      _setStatus(AeroRefreshStatus.idle);
      _arm.value = 0;
      _springTravel(0);
    }
    _raw = 0;
  }

  /// Shows the spinner and runs `onRefresh`, as if the user had pulled.
  /// Does nothing if a refresh is already running.
  Future<void> refresh() async {
    if (_status == AeroRefreshStatus.refreshing || !mounted) return;
    _setStatus(AeroRefreshStatus.refreshing);
    _arm.value = 1;
    _springTravel(_rest);
    unawaited(SemanticsService.sendAnnouncement(View.of(context), widget.refreshingLabel, Directionality.of(context)));
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        _setStatus(AeroRefreshStatus.idle);
        _springTravel(0);
        _arm.value = 0;
      }
    }
  }

  bool _onNotification(ScrollNotification n) {
    if (!widget.enabled || !widget.notificationPredicate(n)) return false;
    if (_status == AeroRefreshStatus.refreshing) return false;
    final m = n.metrics;
    if (m.axisDirection != AxisDirection.down) return false;
    final active = _status == AeroRefreshStatus.pulling || _status == AeroRefreshStatus.armed;

    if (n is ScrollStartNotification) {
      if (n.dragDetails != null && m.extentBefore == 0) {
        _raw = 0;
        _follow(m.minScrollExtent - m.pixels);
      }
    } else if (n is ScrollUpdateNotification) {
      if (!active) return false;
      if (n.dragDetails == null) {
        // The finger lifted; bouncing physics are now settling.
        _release();
      } else if (m.pixels < m.minScrollExtent) {
        _follow(m.minScrollExtent - m.pixels);
      } else if (_raw > 0) {
        _raw = math.max(0.0, _raw - (n.scrollDelta ?? 0));
        _follow(_rubber(_raw));
      } else if (m.extentBefore > 0) {
        _release();
      } else {
        _follow(0);
      }
    } else if (n is OverscrollNotification) {
      if (active && n.dragDetails != null && n.overscroll < 0) {
        _raw -= n.overscroll;
        _follow(_rubber(_raw));
      }
    } else if (n is ScrollEndNotification) {
      if (active) _release();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final reduce = aeroReduceMotion(context);
    final s = resolveAeroStyle(
      context,
      base: const AeroStyle(foreground: AeroColor.accent),
      className: widget.className,
      style: widget.style,
    );
    final color = (s.foreground ?? AeroColor.accent).resolve(c);
    final edge = widget.edgeOffset ?? MediaQuery.paddingOf(context).top;
    const size = AeroRefresh.indicatorSize;
    final refreshing = _status == AeroRefreshStatus.refreshing;
    final apple = theme.platform == TargetPlatform.iOS || theme.platform == TargetPlatform.macOS;

    Widget content = NotificationListener<ScrollNotification>(onNotification: _onNotification, child: widget.child);

    if (widget.enabled) {
      content = Semantics(
        container: true,
        customSemanticsActions: {CustomSemanticsAction(label: widget.semanticLabel): refresh},
        child: content,
      );
      content = CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.f5): refresh,
          SingleActivator(LogicalKeyboardKey.keyR, control: !apple, meta: apple): refresh,
        },
        child: content,
      );
    }

    final indicator = AnimatedBuilder(
      animation: Listenable.merge([_travel, _arm]),
      builder: (context, _) {
        final travel = _travel.value;
        if (travel <= 0.5 && !refreshing) return const SizedBox.shrink();
        final progress = (travel / widget.triggerDistance).clamp(0.0, 1.0);
        final appear = (travel / size).clamp(0.0, 1.0);
        final pop = reduce ? 1.0 : 0.86 + 0.14 * _arm.value;
        Widget disc = SizedBox.square(
          dimension: size,
          child: refreshing
              ? Center(
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    child: AeroSpinner(size: 22, color: color, strokeWidth: 2.4, semanticsLabel: widget.refreshingLabel),
                  ),
                )
              : ExcludeSemantics(
                  child: CustomPaint(
                    painter: _RingPainter(
                      progress: progress,
                      armed: _arm.value.clamp(0.0, 1.0),
                      color: color,
                      track: c.muted.withValues(alpha: 0.25),
                      turn: reduce ? 0 : progress * 0.35,
                    ),
                  ),
                ),
        );
        disc = AeroGlass(
          material: AeroGlassMaterial.thin,
          borderRadius: BorderRadius.circular(size),
          tint: s.background,
          child: disc,
        );
        return Positioned(
          top: edge + travel - size,
          left: 0,
          right: 0,
          child: Center(
            child: Opacity(
              opacity: appear,
              child: Transform.scale(scale: pop * (0.5 + 0.5 * appear), child: disc),
            ),
          ),
        );
      },
    );

    return Stack(
      children: [
        content,
        Positioned.fill(child: IgnorePointer(child: Stack(clipBehavior: Clip.none, children: [indicator]))),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.armed, required this.color, required this.track, required this.turn});

  final double progress;
  final double armed;
  final Color color;
  final Color track;
  final double turn;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 2.4;
    final r = (Offset.zero & size).deflate(9 + stroke / 2);
    canvas.drawArc(r, 0, math.pi * 2, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(r, -math.pi / 2 + turn * math.pi * 2, math.pi * 2 * progress.clamp(0.0, 1.0), false, arc);
    // Once armed, the centre fills in.
    if (armed > 0) {
      canvas.drawCircle(r.center, (r.width / 2 - stroke * 1.5) * armed.clamp(0.0, 1.0), Paint()..color = color.withValues(alpha: 0.9));
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.armed != armed || old.color != color || old.track != track || old.turn != turn;
}
