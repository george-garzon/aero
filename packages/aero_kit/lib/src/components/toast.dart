// AeroToast: showAeroToast and its overlay host.
//
// Installed by `aero add toast`. Yours to edit.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// The color of a toast's icon.
enum AeroToastTone { neutral, success, warning, destructive }

/// Which edge toasts arrive from.
enum AeroToastPosition { top, bottom }

/// Returned by [showAeroToast] so you can close the toast early.
class AeroToastHandle {
  AeroToastHandle._(this._data);
  final _ToastData _data;

  /// Animates the toast out. Safe to call more than once.
  void dismiss() => _data.closing.value = true;

  /// Whether the toast is still showing (or on its way out).
  bool get isClosing => _data.closing.value;

  /// Changes the toast in place: the text cross-fades and the card resizes
  /// on a spring. Omitted arguments keep their value.
  ///
  /// Turning [loading] off restarts the timer with [duration] (or the
  /// toast's own) and pops in a drawn check, cross or exclamation mark for
  /// the new [tone] when the toast has no custom icon.
  void update({String? message, String? description, AeroToastTone? tone, Widget? icon, bool? loading, Duration? duration}) {
    final c = _data.content.value;
    if (duration != null) _data.duration = duration;
    _data.content.value = _ToastContent(
      message: message ?? c.message,
      description: description ?? c.description,
      tone: tone ?? c.tone,
      icon: icon ?? c.icon,
      loading: loading ?? c.loading,
      glyph: c.glyph || (c.loading && loading == false),
    );
  }
}

/// Shows a short, non-blocking message over the app.
///
/// ```dart
/// showAeroToast(
///   context,
///   'Seat 14A saved',
///   tone: AeroToastTone.success,
///   actionLabel: 'Undo',
///   onAction: undoSeat,
/// );
/// ```
///
/// Newer toasts stack over older ones; at most three show at once. Swipe one
/// toward its edge to dismiss it; holding it pauses its timer. Screen readers
/// announce it; while one is running, toasts with an action stay until
/// dismissed so the action can be reached.
///
/// [bottomInset] lifts bottom toasts clear of a navigation bar.
///
/// With [loading], the toast shows a spinner and stays until you call
/// [AeroToastHandle.update] with `loading: false` (or dismiss it). For a
/// `Future`, [showAeroLoadingToast] does that for you.
///
/// [className] and [style] style the card: `bg-*` tints the glass,
/// `rounded-*` sets its corners, `glass-thin`/`glass-thick` its material.
AeroToastHandle showAeroToast(
  BuildContext context,
  String message, {
  String? description,
  Widget? icon,
  AeroToastTone tone = AeroToastTone.neutral,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 4),
  AeroToastPosition position = AeroToastPosition.top,
  double bottomInset = 0,
  bool loading = false,
  String? className,
  AeroStyle? style,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  var queue = _queues[overlay];
  if (queue == null) {
    final q = _ToastQueue(position, bottomInset);
    q.entry = OverlayEntry(builder: (_) => _ToastHost(queue: q));
    _queues[overlay] = q;
    overlay.insert(q.entry);
    queue = q;
  }
  queue.position = position;
  queue.bottomInset = bottomInset;
  final data = _ToastData(
    id: _nextId++,
    content: _ToastContent(message: message, description: description, icon: icon, tone: tone, loading: loading),
    actionLabel: actionLabel,
    onAction: onAction,
    duration: duration,
    className: className,
    style: style,
  );
  queue.toasts.value = [...queue.toasts.value, data];
  // Only the newest three stay; older ones leave.
  final live = queue.toasts.value.where((t) => !t.closing.value).toList();
  for (final old in live.take(math.max(0, live.length - 3))) {
    old.closing.value = true;
  }
  queue.onEmpty = () {
    queue!.entry.remove();
    _queues[overlay] = null;
  };
  return AeroToastHandle._(data);
}

/// Shows a loading toast while [future] runs, then turns it into a success
/// or error toast in place.
///
/// ```dart
/// showAeroLoadingToast<Trip>(
///   context,
///   api.saveTrip(draft),
///   loading: 'Saving trip…',
///   success: (trip) => '${trip.name} saved',
///   error: (e) => 'Couldn't save the trip',
/// );
/// ```
///
/// The spinner gives way to a drawn check (success) or cross (error) that
/// pops in on a spring; the text cross-fades and the card resizes. Then the
/// toast leaves after [duration]. Errors from [future] are caught here; await
/// [future] yourself as well if you need its result. Under reduced motion
/// the swap is instant.
AeroToastHandle showAeroLoadingToast<T>(
  BuildContext context,
  Future<T> future, {
  required String loading,
  required String Function(T value) success,
  required String Function(Object error) error,
  String? description,
  String? Function(T value)? successDescription,
  String? Function(Object error)? errorDescription,
  Duration duration = const Duration(seconds: 3),
  AeroToastPosition position = AeroToastPosition.top,
  double bottomInset = 0,
  String? className,
  AeroStyle? style,
}) {
  final handle = showAeroToast(
    context,
    loading,
    description: description,
    loading: true,
    duration: duration,
    position: position,
    bottomInset: bottomInset,
    className: className,
    style: style,
  );
  final haptics = AeroTheme.of(context);
  future.then(
    (value) {
      if (handle.isClosing) return;
      handle.update(
        message: success(value),
        description: successDescription?.call(value) ?? '',
        tone: AeroToastTone.success,
        loading: false,
      );
      _resolvedHaptic(haptics, success: true);
    },
    onError: (Object e) {
      if (handle.isClosing) return;
      handle.update(
        message: error(e),
        description: errorDescription?.call(e) ?? '',
        tone: AeroToastTone.destructive,
        loading: false,
      );
      _resolvedHaptic(haptics, success: false);
    },
  );
  return handle;
}

void _resolvedHaptic(AeroThemeData theme, {required bool success}) {
  if (!theme.hapticsEnabled) return;
  if (theme.platform != TargetPlatform.iOS && theme.platform != TargetPlatform.android) return;
  success ? HapticFeedback.lightImpact() : HapticFeedback.mediumImpact();
}

int _nextId = 0;

/// The card resizes smoothly as its text changes; under reduced motion it
/// just changes.
Widget _maybeAnimatedSize(bool reduce, AeroThemeData theme, Widget child) => reduce
    ? child
    : AnimatedSize(
        duration: theme.motion.normal,
        curve: theme.motion.standard,
        alignment: AlignmentDirectional.centerStart,
        child: child,
      );
final Expando<_ToastQueue> _queues = Expando('aero toasts');

class _ToastQueue {
  _ToastQueue(this.position, this.bottomInset);
  AeroToastPosition position;
  double bottomInset;
  late OverlayEntry entry;
  final ValueNotifier<List<_ToastData>> toasts = ValueNotifier(const []);
  VoidCallback? onEmpty;

  /// The newest toast's height. Those behind it take it on, so only an even
  /// sliver of each shows.
  final ValueNotifier<double> front = ValueNotifier(0);

  void remove(_ToastData t) {
    toasts.value = [...toasts.value]..remove(t);
    if (toasts.value.isEmpty) onEmpty?.call();
  }
}

@immutable
class _ToastContent {
  const _ToastContent({
    required this.message,
    this.description,
    this.icon,
    this.tone = AeroToastTone.neutral,
    this.loading = false,
    this.glyph = false,
  });

  final String message;

  /// `''` and `null` both mean none.
  final String? description;
  final Widget? icon;
  final AeroToastTone tone;
  final bool loading;

  /// Draw the tone's glyph when there is no [icon]: set once a loading
  /// toast resolves.
  final bool glyph;
}

class _ToastData {
  _ToastData({
    required this.id,
    required _ToastContent content,
    required this.actionLabel,
    required this.onAction,
    required this.duration,
    this.className,
    this.style,
  }) : content = ValueNotifier(content);

  final int id;
  final ValueNotifier<_ToastContent> content;
  final String? actionLabel;
  final VoidCallback? onAction;
  Duration duration;
  final String? className;
  final AeroStyle? style;
  final ValueNotifier<bool> closing = ValueNotifier(false);
}

class _ToastHost extends StatelessWidget {
  const _ToastHost({required this.queue});
  final _ToastQueue queue;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final top = queue.position == AeroToastPosition.top;
    return ValueListenableBuilder<List<_ToastData>>(
      valueListenable: queue.toasts,
      builder: (context, toasts, _) {
        final live = toasts.where((t) => !t.closing.value).toList();
        return Positioned(
          left: 12 + media.padding.left,
          right: 12 + media.padding.right,
          top: top ? media.padding.top + 8 : null,
          bottom: top ? null : media.padding.bottom + media.viewInsets.bottom + 12 + queue.bottomInset,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
                children: [
                  for (final t in toasts)
                    _ToastView(
                      key: ValueKey(t.id),
                      data: t,
                      top: top,
                      // 0 is the newest; closing toasts keep their last depth.
                      depth: math.max(0, live.length - 1 - live.indexOf(t)),
                      front: queue.front,
                      onGone: () => queue.remove(t),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ToastView extends StatefulWidget {
  const _ToastView({
    super.key,
    required this.data,
    required this.top,
    required this.depth,
    required this.front,
    required this.onGone,
  });

  final _ToastData data;
  final bool top;
  final int depth;
  final ValueNotifier<double> front;
  final VoidCallback onGone;

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView> with TickerProviderStateMixin {
  late final AnimationController _show = AnimationController.unbounded(vsync: this, value: 0);
  late final AnimationController _drag = AnimationController.unbounded(vsync: this, value: 0);
  late final AnimationController _depth = AnimationController.unbounded(vsync: this, value: widget.depth.toDouble());

  // 0 → 1 as a resolved glyph pops in and draws itself.
  late final AnimationController _glyph = AnimationController.unbounded(vsync: this, value: 1);
  bool _wasLoading = false;
  Timer? _timer;
  final Stopwatch _shown = Stopwatch();
  Duration _remaining = Duration.zero;
  bool _gone = false;

  bool get _reduce => aeroReduceMotion(context);

  @override
  void initState() {
    super.initState();
    widget.data.closing.addListener(_onClosing);
    widget.data.content.addListener(_onContent);
    _wasLoading = widget.data.content.value.loading;
    _remaining = widget.data.duration;
  }

  /// The height this toast has when it is in front.
  double _ownHeight = 0;

  void _onHeight(double height) {
    if (!mounted || height == _ownHeight) return;
    setState(() => _ownHeight = height);
    _tellHeight();
  }

  /// Tells the toasts behind how tall the front one is.
  void _tellHeight() {
    if (mounted && widget.depth == 0 && !_gone && _ownHeight > 0) widget.front.value = _ownHeight;
  }

  void _onContent() {
    final loading = widget.data.content.value.loading;
    if (_wasLoading && !loading && !widget.data.closing.value) {
      _remaining = widget.data.duration;
      _timer?.cancel();
      _timer = null;
      _startTimer();
      if (_reduce) {
        _glyph.value = 1;
      } else {
        _glyph.value = 0;
        _glyph.springTo(1, AeroTheme.of(context).motion.bouncy);
      }
    }
    _wasLoading = loading;
    setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_show.value == 0 && !_show.isAnimating) {
      _animate(_show, 1);
      _startTimer();
    }
  }

  @override
  void didUpdateWidget(_ToastView old) {
    super.didUpdateWidget(old);
    if (old.depth != widget.depth) _animate(_depth, widget.depth.toDouble());
    if (widget.depth == 0 && old.depth != 0) WidgetsBinding.instance.addPostFrameCallback((_) => _tellHeight());
  }

  @override
  void dispose() {
    widget.data.closing.removeListener(_onClosing);
    widget.data.content.removeListener(_onContent);
    _timer?.cancel();
    _glyph.dispose();
    _show.dispose();
    _drag.dispose();
    _depth.dispose();
    super.dispose();
  }

  void _animate(AnimationController c, double to) {
    if (_reduce) {
      c.value = to;
      return;
    }
    c.springTo(to, AeroTheme.of(context).motion.smooth, velocity: c.velocity);
  }

  void _startTimer() {
    // Loading toasts wait for their result.
    if (widget.data.content.value.loading) return;
    final waitsForReader = MediaQuery.accessibleNavigationOf(context) && widget.data.actionLabel != null;
    if (waitsForReader) return;
    _shown
      ..reset()
      ..start();
    _timer = Timer(_remaining, () => widget.data.closing.value = true);
  }

  void _pause() {
    if (_timer == null) return;
    _timer!.cancel();
    _timer = null;
    _remaining -= _shown.elapsed;
    if (_remaining < const Duration(milliseconds: 800)) _remaining = const Duration(milliseconds: 800);
  }

  void _resume() {
    if (_timer == null && !widget.data.closing.value) _startTimer();
  }

  Future<void> _onClosing() async {
    if (!widget.data.closing.value || _gone) return;
    _gone = true;
    _timer?.cancel();
    if (_reduce) {
      _show.value = 0;
    } else {
      await _show.animateTo(0, duration: const Duration(milliseconds: 220), curve: Curves.easeIn);
    }
    if (mounted) widget.onGone();
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final d = widget.data;
    final content = d.content.value;
    final reduce = _reduce;
    final toneColor = switch (content.tone) {
      AeroToastTone.neutral => c.foreground,
      AeroToastTone.success => c.success,
      AeroToastTone.warning => c.warning,
      AeroToastTone.destructive => c.destructive,
    };
    final dir = widget.top ? -1.0 : 1.0;
    final description = content.description == null || content.description!.isEmpty ? null : content.description;
    final switchDuration = reduce ? Duration.zero : theme.motion.fast;

    final Widget? leading = content.loading
        ? AeroSpinner(size: 20, color: c.muted, semanticsLabel: null)
        : content.icon != null
        ? IconTheme.merge(
            data: IconThemeData(color: toneColor, size: 22),
            child: ExcludeSemantics(child: content.icon!),
          )
        : content.glyph && content.tone != AeroToastTone.neutral
        ? AnimatedBuilder(
            animation: _glyph,
            builder: (context, _) => _ToneGlyph(tone: content.tone, color: toneColor, t: _glyph.value),
          )
        : null;

    final s = resolveAeroStyle(
      context,
      base: const AeroStyle(glass: AeroGlassMaterial.regular, radius: AeroCorner.value(22)),
      className: d.className,
      style: d.style,
    );
    final bg = s.background;

    final material = s.glass ?? AeroGlassMaterial.regular;
    final tint = bg == null || bg == AeroColor.transparent ? null : bg;
    final corners = BorderRadius.circular(s.radius?.resolve(theme.radii) ?? 26);
    final body = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(16, 12, d.actionLabel == null ? 16 : 6, 12),
      child: _maybeAnimatedSize(
        reduce,
        theme,
        Row(
          spacing: 12,
          children: [
            if (leading != null)
              SizedBox.square(
                dimension: 22,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: switchDuration,
                    child: KeyedSubtree(key: ValueKey(content.loading), child: leading),
                  ),
                ),
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: switchDuration,
                layoutBuilder: (current, previous) =>
                    Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, ?current]),
                child: Column(
                  key: ValueKey('${content.message}\u0000$description'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 1,
                  children: [
                    Text(
                      content.message,
                      style: theme.typography
                          .textStyle(color: c.foreground, size: AeroTextSize.sm)
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (description != null)
                      Text(
                        description,
                        style: theme.typography.textStyle(color: c.foreground.withValues(alpha: 0.78), size: AeroTextSize.sm),
                      ),
                  ],
                ),
              ),
            ),
            if (d.actionLabel != null)
              AeroPressable(
                onPressed: () {
                  d.onAction?.call();
                  d.closing.value = true;
                },
                focusRadius: BorderRadius.circular(999),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: theme.minTouchTarget, minWidth: theme.minTouchTarget),
                  child: Center(
                    widthFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        d.actionLabel!,
                        style: theme.typography
                            .textStyle(color: c.accent, size: AeroTextSize.sm)
                            .copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    return Semantics(
      liveRegion: true,
      container: true,
      // Read as busy while loading; the new text is announced when it lands.
      hint: content.loading ? 'Loading' : null,
      onDismiss: () => d.closing.value = true,
      child: Listener(
        onPointerDown: (_) => _pause(),
        onPointerUp: (_) => _resume(),
        onPointerCancel: (_) => _resume(),
        child: GestureDetector(
          excludeFromSemantics: true,
          onVerticalDragStart: (_) => _drag.stop(),
          onVerticalDragUpdate: (u) {
            final dy = _drag.value + u.delta.dy;
            // Free toward the edge, resisted away from it.
            _drag.value = dy * dir > 0 ? dy : dy * 0.4;
          },
          onVerticalDragEnd: (e) {
            final v = e.velocity.pixelsPerSecond.dy * dir;
            if (_drag.value * dir > 36 || v > 500) {
              d.closing.value = true;
            } else {
              _animate(_drag, 0);
            }
          },
          child: AnimatedBuilder(
            animation: Listenable.merge([_show, _drag, _depth, widget.front]),
            builder: (context, child) {
              final t = _show.value;
              // Behind the newest, a toast is only an edge: it takes the front
              // one's height, its text fades, and the part that is covered is
              // cut away so nothing doubles up in the glass on top.
              final depth = _depth.value.clamp(0.0, 3.0);
              final behind = depth.clamp(0.0, 1.0);
              final front = widget.front.value;
              Widget card = AeroGlass(
                material: material,
                tint: tint,
                borderRadius: corners,
                // One shape of tree at every depth, so the content keeps its state.
                child: SizedBox(
                  height: behind == 0 || front == 0 || _ownHeight == 0 ? null : ui.lerpDouble(_ownHeight, front, behind),
                  child: ClipRect(
                    clipBehavior: behind == 0 ? Clip.none : Clip.hardEdge,
                    child: OverflowBox(
                      minHeight: 0,
                      maxHeight: double.infinity,
                      alignment: Alignment.topCenter,
                      fit: OverflowBoxFit.deferToChild,
                      child: Opacity(opacity: (1 - behind * 1.6).clamp(0.0, 1.0), child: child),
                    ),
                  ),
                ),
              );
              if (behind > 0.6 && front > 0) {
                card = ClipRect(clipper: _Sliver(front - 14, widget.top), child: card);
              }
              if (_reduce) return Opacity(opacity: t.clamp(0.0, 1.0), child: card);
              // It slides in from past the edge. No fade: glass cannot read the
              // page inside one.
              final y = dir * (1 - t) * ((_ownHeight == 0 ? 64 : _ownHeight) + 72) + _drag.value - dir * depth * 9;
              return Transform.translate(
                offset: Offset(0, y),
                child: Transform.scale(
                  scale: 1 - depth * 0.06,
                  alignment: widget.top ? Alignment.bottomCenter : Alignment.topCenter,
                  child: card,
                ),
              );
            },
            child: _Measured(onHeight: _onHeight, child: body),
          ),
        ),
      ),
    );
  }
}

/// Reports its height after a layout that changed it.
class _Measured extends SingleChildRenderObjectWidget {
  const _Measured({required this.onHeight, super.child});
  final ValueChanged<double> onHeight;

  @override
  _RenderMeasured createRenderObject(BuildContext context) => _RenderMeasured(onHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderMeasured renderObject) => renderObject.onHeight = onHeight;
}

class _RenderMeasured extends RenderProxyBox {
  _RenderMeasured(this.onHeight);
  ValueChanged<double> onHeight;
  double? _last;

  @override
  void performLayout() {
    super.performLayout();
    if (size.height == _last) return;
    final height = _last = size.height;
    WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(height));
  }
}

/// Keeps the part of a toast that shows past the one in front of it.
class _Sliver extends CustomClipper<Rect> {
  const _Sliver(this.covered, this.top);
  final double covered;
  final bool top;

  @override
  Rect getClip(Size size) => top
      ? Rect.fromLTRB(-40, covered, size.width + 40, size.height + 40)
      : Rect.fromLTRB(-40, -40, size.width + 40, size.height - covered);

  @override
  bool shouldReclip(_Sliver old) => old.covered != covered || old.top != top;
}

/// The resolved glyph in a tinted disc: a check for success, a cross for
/// destructive, an exclamation mark for warning. [t] pops it in (overshooting
/// past 1 on a bouncy spring) and draws the strokes on.
class _ToneGlyph extends StatelessWidget {
  const _ToneGlyph({required this.tone, required this.color, required this.t});
  final AeroToastTone tone;
  final Color color;
  final double t;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Transform.scale(
        scale: 0.5 + 0.5 * t,
        child: Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: CustomPaint(
            size: const Size.square(22),
            painter: _ToneGlyphPainter(tone: tone, color: color, progress: t.clamp(0.0, 1.0)),
          ),
        ),
      ),
    );
  }
}

class _ToneGlyphPainter extends CustomPainter {
  _ToneGlyphPainter({required this.tone, required this.color, required this.progress});
  final AeroToastTone tone;
  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    canvas.drawCircle(Offset(w / 2, w / 2), w / 2, Paint()..color = color);
    final ink = Paint()
      ..color = AeroThemeData.onColor(color)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    switch (tone) {
      case AeroToastTone.success:
        path
          ..moveTo(w * 0.28, w * 0.52)
          ..lineTo(w * 0.44, w * 0.68)
          ..lineTo(w * 0.73, w * 0.36);
      case AeroToastTone.destructive:
        path
          ..moveTo(w * 0.34, w * 0.34)
          ..lineTo(w * 0.66, w * 0.66)
          ..moveTo(w * 0.66, w * 0.34)
          ..lineTo(w * 0.34, w * 0.66);
      case AeroToastTone.warning || AeroToastTone.neutral:
        path
          ..moveTo(w / 2, w * 0.26)
          ..lineTo(w / 2, w * 0.56);
        canvas.drawCircle(Offset(w / 2, w * 0.73), 1.4 * progress, Paint()..color = ink.color);
    }
    for (final m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * progress), ink);
    }
  }

  @override
  bool shouldRepaint(_ToneGlyphPainter old) => old.tone != tone || old.color != color || old.progress != progress;
}
