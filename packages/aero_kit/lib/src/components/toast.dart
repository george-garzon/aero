// AeroToast: showAeroToast and its overlay host.
//
// Installed by `aero add toast`. Yours to edit.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/motion.dart';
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
    message: message,
    description: description,
    icon: icon,
    tone: tone,
    actionLabel: actionLabel,
    onAction: onAction,
    duration: duration,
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

int _nextId = 0;
final Expando<_ToastQueue> _queues = Expando('aero toasts');

class _ToastQueue {
  _ToastQueue(this.position, this.bottomInset);
  AeroToastPosition position;
  double bottomInset;
  late OverlayEntry entry;
  final ValueNotifier<List<_ToastData>> toasts = ValueNotifier(const []);
  VoidCallback? onEmpty;

  void remove(_ToastData t) {
    toasts.value = [...toasts.value]..remove(t);
    if (toasts.value.isEmpty) onEmpty?.call();
  }
}

class _ToastData {
  _ToastData({
    required this.id,
    required this.message,
    required this.description,
    required this.icon,
    required this.tone,
    required this.actionLabel,
    required this.onAction,
    required this.duration,
  });

  final int id;
  final String message;
  final String? description;
  final Widget? icon;
  final AeroToastTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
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
  const _ToastView({super.key, required this.data, required this.top, required this.depth, required this.onGone});

  final _ToastData data;
  final bool top;
  final int depth;
  final VoidCallback onGone;

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView> with TickerProviderStateMixin {
  late final AnimationController _show = AnimationController.unbounded(vsync: this, value: 0);
  late final AnimationController _drag = AnimationController.unbounded(vsync: this, value: 0);
  late final AnimationController _depth = AnimationController.unbounded(vsync: this, value: widget.depth.toDouble());
  Timer? _timer;
  final Stopwatch _shown = Stopwatch();
  Duration _remaining = Duration.zero;
  bool _gone = false;

  bool get _reduce => aeroReduceMotion(context);

  @override
  void initState() {
    super.initState();
    widget.data.closing.addListener(_onClosing);
    _remaining = widget.data.duration;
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
  }

  @override
  void dispose() {
    widget.data.closing.removeListener(_onClosing);
    _timer?.cancel();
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
    final toneColor = switch (d.tone) {
      AeroToastTone.neutral => c.foreground,
      AeroToastTone.success => c.success,
      AeroToastTone.warning => c.warning,
      AeroToastTone.destructive => c.destructive,
    };
    final dir = widget.top ? -1.0 : 1.0;

    final card = AeroGlass(
      borderRadius: BorderRadius.circular(22),
      padding: EdgeInsetsDirectional.fromSTEB(16, 12, d.actionLabel == null ? 16 : 6, 12),
      child: Row(
        spacing: 12,
        children: [
          if (d.icon != null) IconTheme.merge(data: IconThemeData(color: toneColor, size: 22), child: ExcludeSemantics(child: d.icon!)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 1,
              children: [
                Text(d.message,
                    style: theme.typography.textStyle(color: c.foreground, size: AeroTextSize.sm).copyWith(fontWeight: FontWeight.w600)),
                if (d.description != null)
                  Text(d.description!, style: theme.typography.textStyle(color: c.muted, size: AeroTextSize.sm)),
              ],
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
                    child: Text(d.actionLabel!,
                        style: theme.typography.textStyle(color: c.accent, size: AeroTextSize.sm).copyWith(fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return Semantics(
      liveRegion: true,
      container: true,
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
            animation: Listenable.merge([_show, _drag, _depth]),
            builder: (context, child) {
              final t = _show.value;
              final depth = _depth.value;
              final opacity = (t * (1 - depth * 0.25)).clamp(0.0, 1.0);
              if (_reduce) return Opacity(opacity: t.clamp(0.0, 1.0), child: child);
              final y = dir * (1 - t) * 90 + _drag.value - dir * depth * 10;
              return Opacity(
                opacity: opacity,
                child: Transform.translate(
                  offset: Offset(0, y),
                  child: Transform.scale(scale: 1 - depth * 0.05, child: child),
                ),
              );
            },
            child: card,
          ),
        ),
      ),
    );
  }
}
