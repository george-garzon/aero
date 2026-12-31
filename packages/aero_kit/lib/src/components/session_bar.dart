// AeroSessionBar, AeroSessionTime and AeroSessionController.
//
// Installed by `aero add session-bar`. Yours to edit.

import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// A stopwatch for one session: a run, a reading hour, a practice.
///
/// It stores moments, not ticks, so the time is still right after the app was
/// in the background. It notifies on [start], [pause] and [reset] only; the
/// widgets that show the time refresh themselves once a second.
///
/// To carry a session across launches, save [elapsed] and pass it back as
/// `initial`.
class AeroSessionController extends ChangeNotifier {
  AeroSessionController({Duration initial = Duration.zero, bool running = true, DateTime Function()? now})
      : _now = now ?? DateTime.now,
        _banked = initial {
    if (running) _since = _now();
  }

  final DateTime Function() _now;

  /// Time collected before the current stretch.
  Duration _banked;

  /// When the current stretch began; `null` while paused.
  DateTime? _since;

  bool get isRunning => _since != null;

  /// Running time so far, without the pauses.
  Duration get elapsed {
    final since = _since;
    if (since == null) return _banked;
    final stretch = _now().difference(since);
    // A device clock set backwards must not eat into the session.
    return stretch.isNegative ? _banked : _banked + stretch;
  }

  /// Starts or resumes. Does nothing while running.
  void start() {
    if (isRunning) return;
    _since = _now();
    notifyListeners();
  }

  /// Holds the time where it is. Does nothing while paused.
  void pause() {
    if (!isRunning) return;
    _banked = elapsed;
    _since = null;
    notifyListeners();
  }

  void toggle() => isRunning ? pause() : start();

  /// Back to zero. A running session keeps running from there.
  void reset() {
    _banked = Duration.zero;
    if (isRunning) _since = _now();
    notifyListeners();
  }
}

/// The elapsed time of a session as text: `18:41`, or `1:04:09` past an hour.
///
/// Use it alone in a session screen's header; [AeroSessionBar] has one built
/// in. Figures are tabular, so the text does not jitter, and each second
/// repaints this text and nothing around it.
///
/// ```dart
/// AeroSessionTime(controller: session, className: 'text-lg font-semibold text-accent')
/// ```
class AeroSessionTime extends StatefulWidget {
  const AeroSessionTime({super.key, required this.controller, this.className, this.semanticFormat});

  final AeroSessionController controller;

  /// Text utilities; the rest is inherited from the surroundings.
  final String? className;

  /// What screen readers read. Defaults to English: "18 minutes 41 seconds",
  /// then ", paused" while paused.
  final String Function(Duration elapsed, bool running)? semanticFormat;

  /// `18:41`, `1:04:09`.
  static String format(Duration elapsed) {
    String two(int n) => n.toString().padLeft(2, '0');
    final h = elapsed.inHours, m = elapsed.inMinutes % 60, s = elapsed.inSeconds % 60;
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '$m:${two(s)}';
  }

  static String _speak(Duration elapsed, bool running) {
    String unit(int n, String name) => '$n $name${n == 1 ? '' : 's'}';
    final h = elapsed.inHours, m = elapsed.inMinutes % 60, s = elapsed.inSeconds % 60;
    final time = [
      if (h > 0) unit(h, 'hour'),
      if (m > 0) unit(m, 'minute'),
      if (s > 0 || (h == 0 && m == 0)) unit(s, 'second'),
    ].join(' ');
    return running ? time : '$time, paused';
  }

  @override
  State<AeroSessionTime> createState() => _AeroSessionTimeState();
}

class _AeroSessionTimeState extends State<AeroSessionTime> {
  Timer? _timer;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Tickers are off in hidden routes and tabs: no need to count there.
    _visible = TickerMode.valuesOf(context).enabled;
    _schedule();
  }

  @override
  void didUpdateWidget(AeroSessionTime old) {
    super.didUpdateWidget(old);
    if (old.controller == widget.controller) return;
    old.controller.removeListener(_onChange);
    widget.controller.addListener(_onChange);
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.controller.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    setState(() {});
    _schedule();
  }

  /// Wakes just as the next second begins, so no second is skipped or late.
  void _schedule() {
    _timer?.cancel();
    _timer = null;
    if (!_visible || !widget.controller.isRunning) return;
    final into = widget.controller.elapsed.inMicroseconds % Duration.microsecondsPerSecond;
    _timer = Timer(Duration(microseconds: Duration.microsecondsPerSecond - into), _onChange);
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = widget.controller.elapsed;
    final text = AeroSessionTime.format(elapsed);
    final s = resolveAeroStyle(context, base: const AeroStyle(tabularFigures: true), className: widget.className);

    // An unseen template holds the size, which changes only when a digit is
    // added. The live text fills it, so a tick is laid out and painted alone.
    return Semantics(
      label: (widget.semanticFormat ?? AeroSessionTime._speak)(elapsed, widget.controller.isRunning),
      excludeSemantics: true,
      child: buildAeroBox(
        context,
        s,
        child: Stack(
          children: [
            Opacity(opacity: 0, child: _line(text.replaceAll(RegExp(r'\d'), '8'))),
            Positioned.fill(child: RepaintBoundary(child: _line(text))),
          ],
        ),
      ),
    );
  }

  // Clock times read left to right in every language.
  Widget _line(String text) => Text(
        text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
        textAlign: TextAlign.left,
        textDirection: TextDirection.ltr,
      );
}

/// A slim floating capsule for something in progress: what it is, how long it
/// has run, pause, and discard.
///
/// Place it above the bottom navigation, on every screen but the session's
/// own. It fills the width it is given and adds no outer margin.
///
/// ```dart
/// AeroSessionBar(
///   title: 'Evening reading',
///   controller: session,
///   leading: const Icon(Icons.menu_book_rounded),
///   onPressed: openSession,
///   onDiscard: confirmDiscard,
/// )
/// ```
///
/// [onDiscard] fires at once; ask before throwing work away. The caller owns
/// [controller] and disposes it.
class AeroSessionBar extends StatelessWidget {
  const AeroSessionBar({
    super.key,
    required this.title,
    required this.controller,
    this.leading,
    this.onPressed,
    this.onDiscard,
    this.discardLabel = 'Discard session',
    this.pauseLabel = 'Pause',
    this.resumeLabel = 'Resume',
    this.semanticLabel,
    this.semanticFormat,
    this.className,
    this.boxStyle,
  });

  final String title;
  final AeroSessionController controller;

  /// A 30 × 30 thumbnail, clipped to rounded corners, or an `Icon`.
  /// Decorative: screen readers skip it.
  final Widget? leading;

  /// Opens the session. `null` makes the body plain text, not a button.
  final VoidCallback? onPressed;

  /// Shows the discard button. `null` hides it.
  final VoidCallback? onDiscard;

  /// Read by screen readers on the discard button.
  final String discardLabel;

  /// Read by screen readers on the pause button, while running.
  final String pauseLabel;

  /// Read by screen readers on the same button, while paused.
  final String resumeLabel;

  /// Replaces [title] for screen readers. The time is always read after it.
  final String? semanticLabel;

  /// How the time is read; see [AeroSessionTime.semanticFormat].
  final String Function(Duration elapsed, bool running)? semanticFormat;

  /// Utility classes over the capsule, which defaults to
  /// `glass rounded-full`. `bg-*` tints the glass.
  final String? className;

  /// A typed style applied after [className].
  final AeroStyle? boxStyle;

  /// Height at normal text sizes.
  static const double barHeight = 48;

  static const double _leadingSize = 30;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final s = resolveAeroStyle(
      context,
      base: const AeroStyle(
        glass: AeroGlassMaterial.regular,
        radius: AeroCorner.token(AeroRadius.full),
        foreground: AeroColor.foreground,
        minHeight: barHeight,
      ),
      className: className,
      style: boxStyle,
    );

    Widget body = Row(
      children: [
        SizedBox(width: leading == null ? 18 : 12),
        if (leading != null) ...[
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(theme.radii.sm),
              child: SizedBox.square(
                dimension: _leadingSize,
                child: IconTheme.merge(
                  data: IconThemeData(color: theme.colors.accent, size: 22),
                  child: Center(child: leading),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: AeroText(title, className: 'text-sm font-semibold', maxLines: 1, semanticsLabel: semanticLabel),
        ),
        const SizedBox(width: 12),
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) => AeroSessionTime(
            controller: controller,
            semanticFormat: semanticFormat,
            className: controller.isRunning ? 'text-sm font-semibold' : 'text-sm font-semibold text-muted',
          ),
        ),
        // Keeps the focus ring off the figures.
        const SizedBox(width: 8),
      ],
    );
    body = onPressed == null
        ? Semantics(container: true, child: body)
        : AeroPressable(
            onPressed: onPressed,
            showFocusRing: false,
            child: _FocusInset(child: body),
          );

    // Room for one line at up to 1.5×; past that the bar would cover the page.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.5,
      child: buildAeroBox(
        context,
        s,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: body),
              ListenableBuilder(
                listenable: controller,
                builder: (context, _) => _BarButton(
                  label: controller.isRunning ? pauseLabel : resumeLabel,
                  onPressed: controller.toggle,
                  child: _PausePlayGlyph(paused: !controller.isRunning),
                ),
              ),
              if (onDiscard != null)
                _BarButton(
                  label: discardLabel,
                  onPressed: onDiscard!,
                  child: CustomPaint(
                    size: const Size.square(20),
                    painter: _TrashPainter(theme.colors.destructive),
                  ),
                ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({required this.label, required this.onPressed, required this.child});

  final String label;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final target = AeroTheme.of(context).minTouchTarget;
    return AeroPressable(
      onPressed: onPressed,
      semanticLabel: label,
      scale: 0.88,
      showFocusRing: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: target, minHeight: target),
        child: _FocusInset(child: Center(widthFactor: 1, child: child)),
      ),
    );
  }
}

/// A focus ring drawn inside the target. The glass clips to its capsule, so
/// a ring outside the target would be cut off.
class _FocusInset extends StatelessWidget {
  const _FocusInset({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final focused = AeroInteraction.of(context).contains(AeroState.focused);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        if (focused)
          Positioned.fill(
            child: IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AeroTheme.of(context).colors.accent, width: 2),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Two bars that fold into a triangle, on a spring.
class _PausePlayGlyph extends StatefulWidget {
  const _PausePlayGlyph({required this.paused});

  final bool paused;

  @override
  State<_PausePlayGlyph> createState() => _PausePlayGlyphState();
}

class _PausePlayGlyphState extends State<_PausePlayGlyph> with SingleTickerProviderStateMixin {
  /// 0 shows pause, 1 shows play.
  late final AnimationController _c = AnimationController.unbounded(vsync: this, value: widget.paused ? 1 : 0);

  @override
  void didUpdateWidget(_PausePlayGlyph old) {
    super.didUpdateWidget(old);
    if (old.paused == widget.paused) return;
    final target = widget.paused ? 1.0 : 0.0;
    if (aeroReduceMotion(context)) {
      _c.value = target;
    } else {
      _c.springTo(target, AeroTheme.of(context).motion.snappy, velocity: _c.velocity);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          size: const Size.square(20),
          painter: _PausePlayPainter(_c, IconTheme.of(context).color ?? AeroTheme.of(context).colors.foreground),
        ),
      );
}

class _PausePlayPainter extends CustomPainter {
  _PausePlayPainter(this.t, this.color) : super(repaint: t);

  final Animation<double> t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = t.value.clamp(0.0, 1.0);
    double mix(double a, double b) => a + (b - a) * p;
    canvas.scale(size.width / 20, size.height / 20);
    // The halves of a triangle from (5.5, 3.5) to (16.5, 10) to (5.5, 16.5).
    // They overlap a little at the seam so no hairline shows.
    final path = Path()
      ..addPolygon([
        Offset(mix(5.2, 5.5), mix(4, 3.5)),
        Offset(mix(8.6, 11.1), mix(4, 6.81)),
        Offset(mix(8.6, 11.1), mix(16, 13.19)),
        Offset(mix(5.2, 5.5), mix(16, 16.5)),
      ], true)
      ..addPolygon([
        Offset(mix(11.4, 11), mix(4, 6.75)),
        Offset(mix(14.8, 16.5), mix(4, 10)),
        Offset(mix(14.8, 16.5), mix(16, 10)),
        Offset(mix(11.4, 11), mix(16, 13.25)),
      ], true);
    canvas.drawPath(path, Paint()..color = color);
    // Softens the corners.
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PausePlayPainter old) => old.color != color || old.t != t;
}

class _TrashPainter extends CustomPainter {
  const _TrashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 20, size.height / 20);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      // Lid and handle.
      ..moveTo(3.2, 5)
      ..lineTo(16.8, 5)
      ..moveTo(7.4, 5)
      ..lineTo(7.4, 3.6)
      ..quadraticBezierTo(7.4, 2.4, 8.6, 2.4)
      ..lineTo(11.4, 2.4)
      ..quadraticBezierTo(12.6, 2.4, 12.6, 3.6)
      ..lineTo(12.6, 5)
      // Can.
      ..moveTo(4.7, 5)
      ..lineTo(5.4, 15.8)
      ..quadraticBezierTo(5.5, 17.6, 7.3, 17.6)
      ..lineTo(12.7, 17.6)
      ..quadraticBezierTo(14.5, 17.6, 14.6, 15.8)
      ..lineTo(15.3, 5)
      // Ribs.
      ..moveTo(8.3, 8.2)
      ..lineTo(8.5, 14.4)
      ..moveTo(11.7, 8.2)
      ..lineTo(11.5, 14.4);
    canvas.drawPath(path, pen);
  }

  @override
  bool shouldRepaint(_TrashPainter old) => old.color != color;
}
