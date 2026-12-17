// AeroAlert: an inline message about the current screen.
//
// Installed by `aero add alert`. Yours to edit.

import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// What an alert says about the situation. `info` uses the accent color.
enum AeroAlertTone { neutral, info, success, warning, destructive }

/// How an alert sits on the page.
enum AeroAlertVariant {
  /// A rounded, tinted panel. The default.
  soft,

  /// A rounded surface with a tone-colored hairline.
  outline,

  /// Edge to edge with square corners: at the top of a screen or a sheet.
  banner,

  /// No fill; a tone-colored bar at the leading edge. For form-level
  /// messages next to the fields they are about.
  inline,
}

/// A message about the screen it sits on: offline, a delay, a failed payment.
///
/// ```dart
/// AeroAlert(
///   tone: AeroAlertTone.warning,
///   icon: const Icon(Icons.schedule_rounded),
///   title: 'Flight AE 212 is delayed',
///   description: 'New departure 19:05. Your connection is still protected.',
///   action: AeroButton('View options', size: AeroButtonSize.sm, onPressed: openOptions),
///   onDismiss: () => setState(() => showDelay = false),
/// )
/// ```
///
/// It grows in and fades when first built; under reduced motion it only
/// fades. With [onDismiss] it shows a close button (a real pressable with a
/// full-size hit area); pressing it collapses the alert, then calls
/// [onDismiss], where you remove it from the tree.
///
/// Set [liveRegion] when the alert appears in response to something (a
/// failed request), so screen readers announce it. Screen readers hear the
/// tone before the title ("Warning, Flight AE 212 is delayed").
class AeroAlert extends StatefulWidget {
  const AeroAlert({
    super.key,
    required this.title,
    this.description,
    this.icon,
    this.action,
    this.onDismiss,
    this.tone = AeroAlertTone.neutral,
    this.variant = AeroAlertVariant.soft,
    this.liveRegion = false,
    this.animateIn = true,
    this.dismissLabel = 'Dismiss',
    this.toneLabel,
    this.className,
    this.style,
  });

  final String title;
  final String? description;

  /// Usually an `Icon`; tinted with the tone color.
  final Widget? icon;

  /// A small button or link under the description.
  final Widget? action;

  /// Shows a close button. Called after the collapse animation.
  final VoidCallback? onDismiss;
  final AeroAlertTone tone;
  final AeroAlertVariant variant;

  /// Announce the alert when it appears.
  final bool liveRegion;

  /// Grow and fade in when first built. Turn off for alerts present when
  /// the screen opens.
  final bool animateIn;

  /// The close button's screen reader label.
  final String dismissLabel;

  /// Read before the title. Defaults to "Info", "Success", "Warning" or
  /// "Error"; neutral alerts have none.
  final String? toneLabel;
  final String? className;
  final AeroStyle? style;

  /// The role color of a tone.
  static AeroColorRole toneRole(AeroAlertTone tone) => switch (tone) {
    AeroAlertTone.neutral => AeroColorRole.foreground,
    AeroAlertTone.info => AeroColorRole.accent,
    AeroAlertTone.success => AeroColorRole.success,
    AeroAlertTone.warning => AeroColorRole.warning,
    AeroAlertTone.destructive => AeroColorRole.destructive,
  };

  /// Visual style per variant and tone.
  static AeroStyle variantStyle(AeroAlertVariant variant, AeroAlertTone tone) {
    final role = toneRole(tone);
    final neutral = tone == AeroAlertTone.neutral;
    final tint = neutral ? AeroColor.subtle : AeroColor.role(role, 0.12);
    return switch (variant) {
      AeroAlertVariant.soft => AeroStyle(
        background: tint,
        radius: const AeroCorner.token(AeroRadius.xl),
        padding: const AeroInsets.all(14),
      ),
      AeroAlertVariant.outline => AeroStyle(
        background: AeroColor.surface,
        borderWidth: 1,
        borderColor: neutral ? AeroColor.border : AeroColor.role(role, 0.45),
        radius: const AeroCorner.token(AeroRadius.xl),
        padding: const AeroInsets.all(14),
      ),
      AeroAlertVariant.banner => AeroStyle(
        background: tint,
        radius: const AeroCorner.token(AeroRadius.none),
        padding: const AeroInsets.symmetric(horizontal: 16, vertical: 12),
        width: double.infinity,
      ),
      AeroAlertVariant.inline => const AeroStyle(
        background: AeroColor.transparent,
        padding: AeroInsets(start: 12, top: 2, bottom: 2),
      ),
    };
  }

  @override
  State<AeroAlert> createState() => _AeroAlertState();
}

class _AeroAlertState extends State<AeroAlert> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  bool _started = false;
  bool _dismissing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motion = AeroTheme.of(context).motion;
    _c.duration = aeroReduceMotion(context) ? motion.fast : motion.slow;
    _c.reverseDuration = aeroReduceMotion(context) ? motion.fast : motion.normal;
    if (_started) return;
    _started = true;
    if (widget.animateIn) {
      _c.forward();
    } else {
      _c.value = 1;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    if (_dismissing) return;
    _dismissing = true;
    await _c.reverse();
    if (mounted) widget.onDismiss?.call();
  }

  String? get _toneLabel =>
      widget.toneLabel ??
      switch (widget.tone) {
        AeroAlertTone.neutral => null,
        AeroAlertTone.info => 'Info',
        AeroAlertTone.success => 'Success',
        AeroAlertTone.warning => 'Warning',
        AeroAlertTone.destructive => 'Error',
      };

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final type = theme.typography;
    final toneColor = c.resolve(AeroAlert.toneRole(widget.tone));
    var s = resolveAeroStyle(
      context,
      base: const AeroStyle(
        foreground: AeroColor.foreground,
      ).merge(AeroAlert.variantStyle(widget.variant, widget.tone)),
      className: widget.className,
      style: widget.style,
    );
    final fg = s.foreground?.resolve(c) ?? c.foreground;
    final dismissible = widget.onDismiss != null;
    final inline = widget.variant == AeroAlertVariant.inline;
    final iconSize = inline ? 18.0 : 20.0;
    final label = _toneLabel;
    // The close button's full-size target sits partly in the padding: take
    // that room from the top and end padding and give it back to the text.
    const lend = 10.0;
    final pad = s.padding;
    if (dismissible && pad != null) {
      s = s.merge(
        AeroStyle(
          padding: AeroInsets(
            top: ((pad.top ?? 0) - lend).clamp(0.0, double.infinity),
            end: ((pad.end ?? 0) - lend).clamp(0.0, double.infinity),
          ),
        ),
      );
    }
    final lent = dismissible && pad != null ? (pad.top ?? 0).clamp(0.0, lend) : 0.0;

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        Text(
          widget.title,
          semanticsLabel: label == null ? null : '$label, ${widget.title}',
          style: type.textStyle(color: fg, size: AeroTextSize.sm).copyWith(fontWeight: type.strongWeight),
        ),
        if (widget.description != null)
          Text(
            widget.description!,
            style: type.textStyle(color: c.muted, size: AeroTextSize.sm),
          ),
        if (widget.action != null) Padding(padding: const EdgeInsets.only(top: 8), child: widget.action!),
      ],
    );

    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        if (widget.icon != null)
          Padding(
            padding: EdgeInsets.only(top: lent),
            child: ExcludeSemantics(
              child: IconTheme.merge(
                data: IconThemeData(color: toneColor, size: iconSize),
                child: widget.icon!,
              ),
            ),
          ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: lent),
            child: text,
          ),
        ),
        if (dismissible) _DismissButton(label: widget.dismissLabel, color: c.muted, onPressed: _dismiss),
      ],
    );

    Widget body = buildAeroBox(context, s, child: row);
    if (inline) {
      body = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: BorderDirectional(start: BorderSide(color: toneColor, width: 3)),
        ),
        child: body,
      );
    }
    body = Semantics(container: true, liveRegion: widget.liveRegion, child: body);

    final reduce = aeroReduceMotion(context);
    final curve = CurvedAnimation(parent: _c, curve: theme.motion.standard, reverseCurve: theme.motion.exit);
    if (reduce) return FadeTransition(opacity: curve, child: body);
    return SizeTransition(
      sizeFactor: curve,
      alignment: AlignmentDirectional.topCenter,
      child: FadeTransition(opacity: curve, child: body),
    );
  }
}

class _DismissButton extends StatelessWidget {
  const _DismissButton({required this.label, required this.color, required this.onPressed});

  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final target = theme.minTouchTarget;
    return AeroPressable(
      onPressed: onPressed,
      semanticLabel: label,
      focusRadius: BorderRadius.circular(target),
      child: SizedBox.square(
        dimension: target,
        child: Center(
          child: CustomPaint(size: const Size.square(12), painter: _CrossPainter(color)),
        ),
      ),
    );
  }
}

class _CrossPainter extends CustomPainter {
  _CrossPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset.zero, Offset(size.width, size.height), p);
    canvas.drawLine(Offset(size.width, 0), Offset(0, size.height), p);
  }

  @override
  bool shouldRepaint(_CrossPainter old) => old.color != color;
}
