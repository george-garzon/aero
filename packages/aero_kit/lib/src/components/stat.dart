// AeroStat.
//
// Installed by `aero add stat`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'card.dart';
import 'sparkline.dart';

/// Which way a stat moved.
enum AeroStatTrend { up, down, flat }

/// How a stat presents itself.
enum AeroStatVariant {
  /// No container: for stats inside your own layout.
  plain,

  /// An elevated card.
  card,

  /// Frosted glass, for stats over a photo or a map.
  glass,

  /// One dense row: label and value, a small sparkline, the delta. For lists.
  compact,
}

/// A key number with its label, change and recent trend.
///
/// ```dart
/// AeroStat(
///   label: 'Steps',
///   value: 8432,
///   delta: 12,
///   deltaLabel: 'vs last week',
///   spark: const [6100, 7020, 6800, 7400, 8100, 7900, 8432],
/// )
/// ```
///
/// The value counts up from zero when first shown and counts from where it
/// is when it changes (via [AeroAnimatedNumber]); under reduced motion it
/// shows the final value at once. [trend] follows the sign of [delta] unless
/// you set it. The delta badge is success-colored when the change is good
/// and destructive when bad; set [higherIsBetter] to false for numbers that
/// should fall, like a fare or a pace.
///
/// Screen readers hear one sentence: "Steps, 8,432, up 12% vs last week".
class AeroStat extends StatefulWidget {
  const AeroStat({
    super.key,
    required this.label,
    required this.value,
    this.format,
    this.fractionDigits = 0,
    this.delta,
    this.deltaFormat,
    this.deltaLabel,
    this.trend,
    this.higherIsBetter = true,
    this.icon,
    this.spark,
    this.sparkType = AeroSparklineType.area,
    this.variant = AeroStatVariant.card,
    this.onPressed,
    this.countUp = true,
    this.className,
    this.style,
    this.semanticLabel,
  });

  final String label;
  final num value;

  /// Turns the value, including in-between values while counting, into
  /// text: `(v) => '${v.toStringAsFixed(1)} km'`. Defaults to grouped digits
  /// with [fractionDigits] decimals.
  final String Function(num value)? format;
  final int fractionDigits;

  /// The change to show in the badge. By default a percentage: `12` → `12%`.
  final num? delta;

  /// Formats the size of [delta] (always positive; the arrow shows the sign).
  final String Function(num delta)? deltaFormat;

  /// Follows the badge: "vs last week".
  final String? deltaLabel;

  /// Overrides the direction derived from [delta].
  final AeroStatTrend? trend;

  /// Whether up is good news (success) or bad news (destructive).
  final bool higherIsBetter;

  /// Shown in a small tinted tile next to the label.
  final Widget? icon;

  /// Recent values, drawn as a sparkline under the number (beside it in
  /// [AeroStatVariant.compact]).
  final List<num>? spark;
  final AeroSparklineType sparkType;
  final AeroStatVariant variant;

  /// Makes the whole stat one pressable target.
  final VoidCallback? onPressed;

  /// Count up from zero on first build. Value changes always count.
  final bool countUp;

  /// Utility classes over the container defaults.
  final String? className;
  final AeroStyle? style;

  /// Read instead of the generated sentence.
  final String? semanticLabel;

  /// The direction shown: [trend], else the sign of [delta].
  AeroStatTrend get effectiveTrend =>
      trend ??
      switch (delta) {
        null => AeroStatTrend.flat,
        final d when d > 0 => AeroStatTrend.up,
        final d when d < 0 => AeroStatTrend.down,
        _ => AeroStatTrend.flat,
      };

  String formatValue(num v) => format?.call(v) ?? AeroAnimatedNumber.groupDigits(v, fractionDigits);

  String formatDelta(num d) => deltaFormat?.call(d.abs()) ?? '${AeroSparkline.formatValue(d.abs())}%';

  /// The one sentence screen readers hear.
  String describe() {
    final b = StringBuffer('$label, ${formatValue(value)}');
    if (delta != null) {
      final t = effectiveTrend;
      b.write(
        t == AeroStatTrend.flat ? ', no change' : ', ${t == AeroStatTrend.up ? 'up' : 'down'} ${formatDelta(delta!)}',
      );
      if (deltaLabel != null) b.write(' $deltaLabel');
    }
    return b.toString();
  }

  @override
  State<AeroStat> createState() => _AeroStatState();
}

class _AeroStatState extends State<AeroStat> {
  late num _shown = widget.value;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.countUp || aeroReduceMotion(context)) return;
    // Build once at zero, then hand the real value to AeroAnimatedNumber,
    // which counts from wherever it is.
    _shown = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _shown = widget.value);
    });
  }

  @override
  void didUpdateWidget(AeroStat old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _shown = widget.value;
  }

  AeroColor get _tone {
    final t = widget.effectiveTrend;
    if (t == AeroStatTrend.flat) return AeroColor.muted;
    final good = (t == AeroStatTrend.up) == widget.higherIsBetter;
    return good ? AeroColor.success : AeroColor.destructive;
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final glass = widget.variant == AeroStatVariant.glass;
    final compact = widget.variant == AeroStatVariant.compact;
    // On glass, secondary text is foreground at 78%, not muted, for contrast.
    final secondary = glass ? theme.colors.foreground.withValues(alpha: 0.78) : theme.colors.muted;
    final typo = theme.typography;
    final pressable = widget.onPressed != null;

    final labelText = Text(
      widget.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: typo.textStyle(color: secondary, size: AeroTextSize.sm).copyWith(fontWeight: FontWeight.w500),
    );

    final number = AeroAnimatedNumber(
      value: _shown,
      format: widget.formatValue,
      style: typo
          .textStyle(color: theme.colors.foreground, size: compact ? AeroTextSize.lg : AeroTextSize.xl2)
          .copyWith(
            fontFamily: typo.displayFamily ?? typo.fontFamily,
            fontWeight: compact ? typo.strongWeight : FontWeight.w700,
          ),
    );
    final value = FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: number);

    final badge = widget.delta == null
        ? null
        : _DeltaBadge(text: widget.formatDelta(widget.delta!), trend: widget.effectiveTrend, tone: _tone);

    final iconTile = widget.icon == null
        ? null
        : Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.colors.accent.withValues(alpha: glass ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(theme.radii.md),
            ),
            child: IconTheme.merge(
              data: IconThemeData(color: theme.colors.accent, size: 18),
              child: widget.icon!,
            ),
          );

    final sparkColor = widget.delta == null ? AeroColor.accent : (_tone == AeroColor.muted ? AeroColor.accent : _tone);

    final Widget content;
    if (compact) {
      content = Row(
        children: [
          if (iconTile != null) ...[iconTile, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [labelText, value],
            ),
          ),
          if (widget.spark != null) ...[
            const SizedBox(width: 12),
            AeroSparkline(values: widget.spark!, type: widget.sparkType, color: sparkColor, width: 64, height: 28),
          ],
          if (badge != null) ...[const SizedBox(width: 12), badge],
        ],
      );
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (iconTile != null) ...[iconTile, const SizedBox(width: 8)],
              Expanded(child: labelText),
            ],
          ),
          SizedBox(height: iconTile != null ? 8 : 4),
          value,
          if (badge != null) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                badge,
                if (widget.deltaLabel != null)
                  Text(
                    widget.deltaLabel!,
                    style: typo.textStyle(color: secondary, size: AeroTextSize.xs),
                  ),
              ],
            ),
          ],
          if (widget.spark != null) ...[
            const SizedBox(height: 12),
            AeroSparkline(values: widget.spark!, type: widget.sparkType, color: sparkColor, height: 36),
          ],
        ],
      );
    }

    final label = widget.semanticLabel ?? widget.describe();
    final quiet = ExcludeSemantics(child: content);

    switch (widget.variant) {
      case AeroStatVariant.card:
      case AeroStatVariant.glass:
        final card = AeroCard(
          variant: glass ? AeroCardVariant.glass : AeroCardVariant.elevated,
          onPressed: widget.onPressed,
          semanticLabel: label,
          className: widget.className,
          style: widget.style,
          child: quiet,
        );
        return pressable ? card : Semantics(container: true, label: label, child: card);
      case AeroStatVariant.plain:
      case AeroStatVariant.compact:
        Widget box = Builder(
          builder: (context) {
            final s = resolveAeroStyle(
              context,
              base: compact ? const AeroStyle(padding: AeroInsets.symmetric(vertical: 8)) : AeroStyle.empty,
              className: widget.className,
              style: widget.style,
              states: pressable ? AeroInteraction.of(context) : const {},
            );
            return buildAeroBox(context, s, child: quiet);
          },
        );
        if (!pressable) return Semantics(container: true, label: label, child: box);
        box = ConstrainedBox(
          constraints: BoxConstraints(minHeight: theme.minTouchTarget),
          child: Align(alignment: AlignmentDirectional.centerStart, widthFactor: 1, heightFactor: 1, child: box),
        );
        return AeroPressable(
          onPressed: widget.onPressed,
          semanticLabel: label,
          scale: theme.motion.pressScale + (1 - theme.motion.pressScale) * 0.4,
          child: box,
        );
    }
  }
}

class _DeltaBadge extends StatelessWidget {
  const _DeltaBadge({required this.text, required this.trend, required this.tone});

  final String text;
  final AeroStatTrend trend;
  final AeroColor tone;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final flat = tone == AeroColor.muted;
    final fg = flat ? theme.colors.foreground : tone.resolve(theme.colors);
    final bg = flat ? theme.colors.subtle : fg.withValues(alpha: 0.14);
    final style = theme.typography
        .textStyle(color: fg, size: AeroTextSize.xs)
        .copyWith(fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()]);
    final arrow = 8 * MediaQuery.textScalerOf(context).scale(1);
    return DecoratedBox(
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(
              size: Size.square(arrow),
              painter: _ArrowPainter(trend: trend, color: fg),
            ),
            const SizedBox(width: 4),
            Text(text, maxLines: 1, style: style),
          ],
        ),
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter({required this.trend, required this.color});

  final AeroStatTrend trend;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final w = size.width;
    final h = size.height;
    switch (trend) {
      case AeroStatTrend.flat:
        final t = math.max(1.5, h * 0.2);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, (h - t) / 2, w, t), Radius.circular(t / 2)), paint);
      case AeroStatTrend.up:
      case AeroStatTrend.down:
        final up = trend == AeroStatTrend.up;
        final path = Path()
          ..moveTo(w / 2, up ? h * 0.1 : h * 0.9)
          ..lineTo(w, up ? h * 0.85 : h * 0.15)
          ..lineTo(0, up ? h * 0.85 : h * 0.15)
          ..close();
        canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.trend != trend || old.color != color;
}
