// AeroDialog, showAeroDialog, AeroFullScreenDialog and showAeroFullScreenDialog.
//
// Installed by `aero add dialog` (also installs `button`). Yours to edit.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'button.dart';

/// What kind of message a dialog carries. Anything but `neutral` adds a
/// tinted icon above the title that pops in and draws its glyph.
enum AeroDialogTone {
  neutral,

  /// An "i": something worth knowing.
  info,

  /// A check: it worked.
  success,

  /// An exclamation mark on the warning color: think before going on.
  warning,

  /// An exclamation mark on the destructive color: this cannot be undone.
  destructive,
}

/// A button in an [AeroDialog]. Pressing it runs [onPressed], then closes
/// the dialog with [value].
///
/// If [onPressed] returns a `Future`, the dialog waits for it: the button
/// shows a spinner, the other buttons are disabled and the dialog cannot be
/// dismissed. If the future throws, the dialog stays open, shakes, and shows
/// [errorMessage] above the buttons.
class AeroDialogAction<T> {
  const AeroDialogAction(this.label, {this.value, this.onPressed, this.variant = AeroButtonVariant.secondary, this.errorMessage});

  final String label;

  /// What `showAeroDialog` returns when this action is chosen.
  final T? value;

  /// Runs before the dialog closes. Return a `Future` to keep the dialog
  /// open, busy, until it completes.
  final FutureOr<void> Function()? onPressed;
  final AeroButtonVariant variant;

  /// Shown when [onPressed]'s future throws. Defaults to "Something went
  /// wrong. Try again."
  final String? errorMessage;
}

/// Shows a modal dialog and returns the chosen action's value, or `null`
/// when it is dismissed.
///
/// ```dart
/// final cancel = await showAeroDialog<bool>(
///   context: context,
///   tone: AeroDialogTone.destructive,
///   title: 'Cancel this trip?',
///   message: 'Your seats are released and the fare is refunded in 5–7 days.',
///   actions: [
///     const AeroDialogAction('Keep trip', value: false),
///     AeroDialogAction('Cancel trip', value: true, variant: AeroButtonVariant.destructive,
///         onPressed: () => api.cancelTrip(id)),  // a Future: the dialog waits
///   ],
/// );
/// ```
///
/// Escape, the scrim and the screen reader's dismiss gesture close it when
/// [dismissible], except while an action's future is running. Focus stays
/// inside until it closes.
Future<T?> showAeroDialog<T>({
  required BuildContext context,
  String? title,
  String? message,
  Widget? content,
  List<AeroDialogAction<T>> actions = const [],
  bool dismissible = true,
  bool useRootNavigator = true,
  AeroDialogTone tone = AeroDialogTone.neutral,
  Widget? icon,
  String? className,
  AeroStyle? style,
}) {
  final theme = AeroTheme.of(context);
  return Navigator.of(context, rootNavigator: useRootNavigator).push(
    AeroDialogRoute<T>(
      // Glass has to have some light to pass on.
      scrim: theme.colors.scrim.withValues(alpha: theme.colors.scrim.a * 0.5),
      dismissible: dismissible,
      builder: (context) => AeroDialog<T>(
        title: title,
        message: message,
        content: content,
        actions: actions,
        tone: tone,
        icon: icon,
        className: className,
        style: style,
      ),
    ),
  );
}

/// The route behind [showAeroDialog]: a scrim and a centered panel that
/// scales in. Under reduced motion it only fades.
class AeroDialogRoute<T> extends PopupRoute<T> {
  AeroDialogRoute({required this.builder, required this.scrim, this.dismissible = true, super.settings});

  final WidgetBuilder builder;
  final Color scrim;
  final bool dismissible;

  @override
  Color? get barrierColor => scrim;

  @override
  bool get barrierDismissible => dismissible;

  @override
  String? get barrierLabel => 'Dismiss';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 280);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 180);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    return Builder(builder: builder);
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    final reduce = aeroReduceMotion(context);
    if (reduce) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut, reverseCurve: Curves.easeIn),
        child: child,
      );
    }
    // Glass cannot read the page while it fades, so the fade is over quickly and
    // the scale does the rest.
    final fade = CurvedAnimation(parent: animation, curve: const Interval(0, 0.35), reverseCurve: Curves.easeIn);
    final scale = Tween<double>(
      begin: 1.08,
      end: 1,
    ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic));
    return FadeTransition(
      opacity: fade,
      child: ScaleTransition(scale: scale, child: child),
    );
  }
}

/// An underdamped spring for the "that didn't work" shake.
const SpringDescription _shakeSpring = SpringDescription(mass: 1, stiffness: 900, damping: 12);

const String _defaultError = 'Something went wrong. Try again.';

/// Animates [child]'s size changes; under reduced motion it just changes.
Widget _sized(BuildContext context, {required Widget child}) {
  if (aeroReduceMotion(context)) return child;
  final motion = AeroTheme.of(context).motion;
  return AnimatedSize(duration: motion.fast, curve: motion.standard, alignment: AlignmentDirectional.topStart, child: child);
}

/// The dialog panel: an optional tone icon, title, message or custom
/// content, and actions, on thick glass. Use it directly to build your own
/// route.
///
/// [className] and [style] style the panel: `bg-*` tints the glass,
/// `rounded-*` and `p-*` change its corners and padding, and `glass` or
/// `glass-thin` pick a lighter material.
class AeroDialog<T> extends StatefulWidget {
  const AeroDialog({
    super.key,
    this.title,
    this.message,
    this.content,
    this.actions = const [],
    this.tone = AeroDialogTone.neutral,
    this.icon,
    this.className,
    this.style,
  });

  final String? title;
  final String? message;
  final Widget? content;
  final List<AeroDialogAction<T>> actions;

  /// Adds a tinted icon for `info`, `success`, `warning` and `destructive`.
  final AeroDialogTone tone;

  /// Replaces the tone's glyph inside the tinted disc (usually an `Icon`).
  /// With a `neutral` tone it is shown on an accent tint.
  final Widget? icon;

  final String? className;
  final AeroStyle? style;

  @override
  State<AeroDialog<T>> createState() => _AeroDialogState<T>();
}

class _AeroDialogState<T> extends State<AeroDialog<T>> with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController.unbounded(vsync: this, value: 0);
  int? _busy;
  String? _error;

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  Future<void> _run(int i) async {
    if (_busy != null) return;
    final a = widget.actions[i];
    final navigator = Navigator.of(context);
    final result = a.onPressed?.call();
    if (result is Future) {
      setState(() {
        _busy = i;
        _error = null;
      });
      try {
        await result;
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _busy = null;
          _error = a.errorMessage ?? _defaultError;
        });
        aeroHaptic(context, AeroHaptic.medium);
        if (!aeroReduceMotion(context)) {
          _shake.value = 0;
          unawaited(_shake.springTo(0, _shakeSpring, velocity: 500));
        }
        return;
      }
      if (!mounted) return;
    }
    navigator.pop(a.value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final media = MediaQuery.of(context);
    final scale = media.textScaler.scale(1);
    final busy = _busy != null;
    final showIcon = widget.tone != AeroDialogTone.neutral || widget.icon != null;

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (showIcon)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _ToneIcon(tone: widget.tone, icon: widget.icon),
            ),
          ),
        if (widget.title != null)
          Semantics(
            header: true,
            child: Text(
              widget.title!,
              style: theme.typography
                  .textStyle(color: c.foreground, size: AeroTextSize.lg)
                  .copyWith(fontWeight: theme.typography.strongWeight),
            ),
          ),
        if (widget.message != null)
          Text(
            widget.message!,
            style: theme.typography.textStyle(color: c.foreground.withValues(alpha: 0.78), size: AeroTextSize.sm),
          ),
        ?widget.content,
      ],
    );

    Widget actionArea = const SizedBox.shrink();
    if (widget.actions.isNotEmpty) {
      actionArea = LayoutBuilder(
        builder: (context, constraints) {
          final buttons = [
            for (var i = 0; i < widget.actions.length; i++)
              AeroButton(
                widget.actions[i].label,
                variant: widget.actions[i].variant,
                className: 'rounded-full',
                // A veil, so the glass carries on through the quiet action.
                style: widget.actions[i].variant == AeroButtonVariant.secondary
                    ? AeroStyle(background: AeroColor.foreground.withOpacity(0.08))
                    : null,
                expand: true,
                loading: _busy == i,
                onPressed: busy && _busy != i ? null : () => _run(i),
              ),
          ];
          // Side by side only when two short labels fit at this text size.
          final longest = widget.actions.fold<int>(0, (m, a) => a.label.length > m ? a.label.length : m);
          final sideBySide = widget.actions.length == 2 && scale <= 1.3 && longest * 9.0 * scale < constraints.maxWidth / 2 - 24;
          return sideBySide
              ? Row(spacing: 10, children: [for (final b in buttons) Expanded(child: b)])
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: buttons.reversed.toList());
        },
      );
    }

    final s = resolveAeroStyle(
      context,
      base: AeroStyle(
        glass: AeroGlassMaterial.thick,
        radius: const AeroCorner.value(34),
        padding: const AeroInsets(start: 22, end: 22, top: 22, bottom: 18),
        width: double.infinity,
      ),
      className: widget.className,
      style: widget.style,
    );

    final panel = buildAeroBox(
      context,
      s,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          Flexible(child: SingleChildScrollView(child: body)),
          // Always in the tree, so the buttons keep their state when it shows.
          _sized(
            context,
            child: _error == null
                ? const SizedBox(width: double.infinity)
                : Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      style: theme.typography.textStyle(color: c.destructive, size: AeroTextSize.sm),
                    ),
                  ),
          ),
          if (widget.actions.isNotEmpty) actionArea,
        ],
      ),
    );

    return PopScope(
      canPop: !busy,
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: widget.title ?? 'Dialog',
        child: AnimatedPadding(
          // Rises above the keyboard when content has a text field.
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          duration: const Duration(milliseconds: 120),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: AnimatedBuilder(
                    animation: _shake,
                    builder: (context, child) => Transform.translate(offset: Offset(_shake.value, 0), child: child),
                    child: panel,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The tone's tinted disc. It pops in on a spring and draws its glyph;
/// under reduced motion it is simply there.
class _ToneIcon extends StatefulWidget {
  const _ToneIcon({required this.tone, this.icon});
  final AeroDialogTone tone;
  final Widget? icon;

  @override
  State<_ToneIcon> createState() => _ToneIconState();
}

class _ToneIconState extends State<_ToneIcon> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController.unbounded(vsync: this, value: 0);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (aeroReduceMotion(context)) {
      _t.value = 1;
    } else {
      _t.springTo(1, AeroTheme.of(context).motion.bouncy);
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AeroTheme.of(context).colors;
    final color = switch (widget.tone) {
      AeroDialogTone.neutral || AeroDialogTone.info => c.accent,
      AeroDialogTone.success => c.success,
      AeroDialogTone.warning => c.warning,
      AeroDialogTone.destructive => c.destructive,
    };
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _t,
        builder: (context, _) {
          final t = _t.value;
          return Transform.scale(
            scale: 0.6 + 0.4 * t,
            child: Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.16), shape: BoxShape.circle),
                child: widget.icon != null
                    ? Center(
                        child: IconTheme.merge(
                          data: IconThemeData(color: color, size: 24),
                          child: widget.icon!,
                        ),
                      )
                    : CustomPaint(
                        painter: _GlyphPainter(tone: widget.tone, color: color, progress: t.clamp(0.0, 1.0)),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Check, exclamation mark or "i", drawn as strokes so no icon font is needed.
/// [progress] draws them on.
class _GlyphPainter extends CustomPainter {
  _GlyphPainter({required this.tone, required this.color, required this.progress});
  final AeroDialogTone tone;
  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dot = Paint()..color = color.withValues(alpha: color.a * progress);
    switch (tone) {
      case AeroDialogTone.success:
        final path = Path()
          ..moveTo(w * 0.3, w * 0.52)
          ..lineTo(w * 0.44, w * 0.66)
          ..lineTo(w * 0.71, w * 0.37);
        for (final m in path.computeMetrics()) {
          canvas.drawPath(m.extractPath(0, m.length * progress), paint);
        }
      case AeroDialogTone.info:
        canvas.drawCircle(Offset(w / 2, w * 0.31), w * 0.05, dot);
        canvas.drawLine(Offset(w / 2, w * 0.45), Offset(w / 2, w * (0.45 + 0.27 * progress)), paint);
      case AeroDialogTone.neutral || AeroDialogTone.warning || AeroDialogTone.destructive:
        canvas.drawLine(Offset(w / 2, w * 0.27), Offset(w / 2, w * (0.27 + 0.27 * progress)), paint);
        canvas.drawCircle(Offset(w / 2, w * 0.7), w * 0.05, dot);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.tone != tone || old.color != color || old.progress != progress;
}

// ── Full screen ─────────────────────────────────────────────────────────────

/// Shows [AeroFullScreenDialog] in a route that slides up from the bottom
/// edge and covers the screen, and resolves with what its action returns,
/// or `null` when it is closed.
///
/// ```dart
/// final trip = await showAeroFullScreenDialog<Trip>(
///   context: context,
///   title: 'New trip',
///   actionLabel: 'Save',
///   onAction: () => api.createTrip(form.value),  // may be a Future
///   builder: (context) => const TripForm(),
/// );
/// ```
///
/// For a task that needs the whole screen: a form, a composer, a picker with
/// search. Under reduced motion the route fades instead of sliding.
Future<T?> showAeroFullScreenDialog<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
  String? actionLabel,
  FutureOr<T?> Function()? onAction,
  String closeLabel = 'Close',
  String? errorMessage,
  bool useRootNavigator = true,
  String? className,
  AeroStyle? style,
}) {
  return Navigator.of(context, rootNavigator: useRootNavigator).push(
    AeroFullScreenDialogRoute<T>(
      builder: (context) => AeroFullScreenDialog<T>(
        title: title,
        actionLabel: actionLabel,
        onAction: onAction,
        closeLabel: closeLabel,
        errorMessage: errorMessage,
        className: className,
        style: style,
        child: Builder(builder: builder),
      ),
    ),
  );
}

/// The route behind [showAeroFullScreenDialog]: opaque, sliding up from the
/// bottom edge, fading under reduced motion.
class AeroFullScreenDialogRoute<T> extends PageRoute<T> {
  AeroFullScreenDialogRoute({required this.builder, super.settings}) : super(fullscreenDialog: true);

  final WidgetBuilder builder;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool get opaque => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 420);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 260);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) => Builder(builder: builder);

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    if (aeroReduceMotion(context)) return FadeTransition(opacity: animation, child: child);
    final slide = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutQuart, reverseCurve: Curves.easeInCubic));
    return SlideTransition(position: slide, child: child);
  }
}

/// A dialog that takes the whole screen: a top bar with a close button, a
/// title and an optional action, over [child].
///
/// Pressing the action runs [onAction] and closes with its result. While a
/// returned `Future` runs, the action shows a spinner and the dialog cannot
/// be closed; if it throws, the dialog stays open and shows [errorMessage]
/// under the bar. Escape closes it. A hairline fades in under the bar once
/// [child] scrolls.
///
/// [className] and [style] style the page container (`bg-surface`, `p-4`).
class AeroFullScreenDialog<T> extends StatefulWidget {
  const AeroFullScreenDialog({
    super.key,
    required this.title,
    required this.child,
    this.actionLabel,
    this.onAction,
    this.closeLabel = 'Close',
    this.errorMessage,
    this.className,
    this.style,
  });

  final String title;
  final Widget child;

  /// The label of the action at the end of the bar ("Save", "Send").
  final String? actionLabel;

  /// Runs when the action is pressed; the dialog closes with its result.
  /// `null` disables the action.
  final FutureOr<T?> Function()? onAction;

  /// Read for the close button.
  final String closeLabel;

  /// Shown when [onAction] throws. Defaults to "Something went wrong. Try
  /// again."
  final String? errorMessage;

  final String? className;
  final AeroStyle? style;

  @override
  State<AeroFullScreenDialog<T>> createState() => _AeroFullScreenDialogState<T>();
}

class _AeroFullScreenDialogState<T> extends State<AeroFullScreenDialog<T>> {
  bool _busy = false;
  String? _error;
  final ValueNotifier<bool> _scrolled = ValueNotifier(false);

  @override
  void dispose() {
    _scrolled.dispose();
    super.dispose();
  }

  Future<void> _act() async {
    if (_busy || widget.onAction == null) return;
    final navigator = Navigator.of(context);
    T? value;
    try {
      final r = widget.onAction!();
      if (r is Future<T?>) {
        setState(() {
          _busy = true;
          _error = null;
        });
        value = await r;
      } else {
        value = r;
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = widget.errorMessage ?? _defaultError;
      });
      aeroHaptic(context, AeroHaptic.medium);
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    navigator.pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final media = MediaQuery.of(context);
    final reduce = aeroReduceMotion(context);

    final bar = ConstrainedBox(
      constraints: BoxConstraints(minHeight: math.max(52, theme.minTouchTarget)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            AeroIconButton(
              icon: const _CloseGlyph(),
              semanticLabel: widget.closeLabel,
              variant: AeroButtonVariant.ghost,
              onPressed: _busy ? null : () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.textStyle(color: c.foreground).copyWith(fontWeight: theme.typography.strongWeight),
                ),
              ),
            ),
            if (widget.actionLabel != null)
              AeroButton(widget.actionLabel!, size: AeroButtonSize.sm, loading: _busy, onPressed: widget.onAction == null ? null : _act)
            else
              SizedBox(width: theme.minTouchTarget),
          ],
        ),
      ),
    );

    final s = resolveAeroStyle(
      context,
      base: const AeroStyle(background: AeroColor.background, width: double.infinity, height: double.infinity),
      className: widget.className,
      style: widget.style,
    );

    final page = buildAeroBox(
      context,
      s.merge(const AeroStyle(padding: AeroInsets.all(0))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: media.padding.top),
          bar,
          ValueListenableBuilder<bool>(
            valueListenable: _scrolled,
            builder: (context, on, _) => AnimatedOpacity(
              opacity: on ? 1 : 0,
              duration: reduce ? Duration.zero : theme.motion.fast,
              child: Container(height: 0.5, color: c.border),
            ),
          ),
          _sized(
            context,
            child: _error == null
                ? const SizedBox(width: double.infinity)
                : Semantics(
                    liveRegion: true,
                    child: Container(
                      width: double.infinity,
                      color: c.destructive.withValues(alpha: 0.1),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Text(
                        _error!,
                        style: theme.typography.textStyle(color: c.destructive, size: AeroTextSize.sm),
                      ),
                    ),
                  ),
          ),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
                  _scrolled.value = n.metrics.pixels > n.metrics.minScrollExtent + 0.5;
                }
                return false;
              },
              child: Padding(padding: (s.padding ?? const AeroInsets()).resolve(), child: widget.child),
            ),
          ),
        ],
      ),
    );

    return PopScope(
      canPop: !_busy,
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
        child: Focus(
          autofocus: true,
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: widget.title,
            child: DefaultTextStyle(
              style: theme.typography.textStyle(color: c.foreground),
              child: page,
            ),
          ),
        ),
      ),
    );
  }
}

/// An "×" drawn in the icon color.
class _CloseGlyph extends StatelessWidget {
  const _CloseGlyph();

  @override
  Widget build(BuildContext context) {
    final icon = IconTheme.of(context);
    final size = icon.size ?? 18;
    return CustomPaint(size: Size.square(size), painter: _ClosePainter(icon.color ?? AeroTheme.of(context).colors.foreground));
  }
}

class _ClosePainter extends CustomPainter {
  _ClosePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final a = size.width * 0.22;
    final b = size.width * 0.78;
    canvas.drawLine(Offset(a, a), Offset(b, b), p);
    canvas.drawLine(Offset(b, a), Offset(a, b), p);
  }

  @override
  bool shouldRepaint(_ClosePainter old) => old.color != color;
}
