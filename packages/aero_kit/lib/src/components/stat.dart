// AeroStat and AeroStatRow.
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
import 'progress.dart';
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

/// How large an [AeroStat] draws its number.
enum AeroStatNumberSize {
  /// The everyday tile.
  md,

  /// The one number a card is about, often with a goal.
  lg,

  /// An extra heavy numeral that fills the tile, like a streak.
  xl,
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
/// Give it a [unit] and a [goal] to track progress toward a target:
///
/// ```dart
/// AeroStat(
///   label: 'Today',
///   value: 6240,
///   unit: 'steps',
///   goal: 9000,
///   goalDetail: '1,120 behind usual',
///   numberSize: AeroStatNumberSize.lg,
/// )
/// ```
///
/// Screen readers hear one sentence: "Steps, 8,432, up 12% vs last week", or
/// "Today, 6,240 of 9,000 steps, 2,760 to go, 1,120 behind usual".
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
    this.unit,
    this.goal,
    this.goalLabel,
    this.goalDetail,
    this.goalColor = AeroColor.success,
    this.numberSize = AeroStatNumberSize.md,
    this.iconColor = AeroColor.accent,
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

  /// A small word on the number's baseline: "steps", "weeks".
  final String? unit;

  /// The target for [value]. Adds a progress bar under the number.
  final num? goal;

  /// Under the start of the bar. Defaults to what is left ("2,760 to go"),
  /// or "Goal reached". Only shown with a [goal].
  final String? goalLabel;

  /// Under the end of the bar: "1,120 behind usual". Only shown with a [goal].
  final String? goalDetail;

  /// The fill of the goal bar.
  final AeroColor goalColor;

  /// How large the number is.
  final AeroStatNumberSize numberSize;

  /// Tints [icon] and its tile.
  final AeroColor iconColor;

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

  /// The text under the start of the goal bar, or `null` without a [goal].
  String? get effectiveGoalLabel {
    final g = goal;
    if (g == null) return null;
    return goalLabel ?? (value >= g ? 'Goal reached' : '${formatValue(g - value)} to go');
  }

  /// The one sentence screen readers hear.
  String describe() {
    final b = StringBuffer('$label, ${formatValue(value)}');
    if (goal != null) b.write(' of ${formatValue(goal!)}');
    if (unit != null) b.write(' $unit');
    if (delta != null) {
      final t = effectiveTrend;
      b.write(
        t == AeroStatTrend.flat ? ', no change' : ', ${t == AeroStatTrend.up ? 'up' : 'down'} ${formatDelta(delta!)}',
      );
      if (deltaLabel != null) b.write(' $deltaLabel');
    }
    if (goal != null) {
      b.write(', $effectiveGoalLabel');
      if (goalDetail != null) b.write(', $goalDetail');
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

  /// The number's style; `md` is the tile's (or the compact row's) own size.
  TextStyle _numberStyle(AeroThemeData theme, {required bool compact}) {
    final typo = theme.typography;
    final color = theme.colors.foreground;
    final family = typo.displayFamily ?? typo.fontFamily;
    TextStyle large(double scale, FontWeight weight, double tracking) {
      final size = typo.metrics(AeroTextSize.xl5).fontSize * scale;
      return typo
          .textStyle(color: color, size: AeroTextSize.xl5)
          .copyWith(
            fontFamily: family,
            fontSize: size,
            height: 1,
            letterSpacing: size * tracking,
            fontWeight: weight,
          );
    }

    return switch (widget.numberSize) {
      AeroStatNumberSize.md =>
        typo
            .textStyle(color: color, size: compact ? AeroTextSize.lg : AeroTextSize.xl2)
            .copyWith(fontFamily: family, fontWeight: compact ? typo.strongWeight : FontWeight.w700),
      AeroStatNumberSize.lg => large(0.71, FontWeight.w700, -0.03),
      AeroStatNumberSize.xl => large(1.4, FontWeight.w900, -0.06),
    };
  }

  /// The bar toward the goal, with what is left and the detail at its ends.
  Widget _goal(AeroThemeData theme, Color secondary) {
    final goal = widget.goal!;
    final style = theme.typography
        .textStyle(color: secondary, size: AeroTextSize.sm)
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Follows the number, so the bar grows while it counts up.
        AeroProgress(
          value: goal <= 0 ? 1 : (_shown / goal).clamp(0.0, 1.0).toDouble(),
          size: AeroProgressSize.sm,
          color: widget.goalColor,
        ),
        const SizedBox(height: 8),
        // Side by side, or stacked when large text needs the room.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(widget.effectiveGoalLabel!, style: style),
            if (widget.goalDetail != null) Text(widget.goalDetail!, style: style),
          ],
        ),
      ],
    );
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
    final size = widget.numberSize;
    final large = size != AeroStatNumberSize.md;

    final labelText = Text(
      widget.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: typo.textStyle(color: secondary, size: AeroTextSize.sm).copyWith(fontWeight: large ? FontWeight.w600 : FontWeight.w500),
    );

    final numberStyle = _numberStyle(theme, compact: compact);
    final number = AeroAnimatedNumber(
      value: _shown,
      format: widget.formatValue,
      style: numberStyle,
    );
    Widget value = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: large ? AlignmentDirectional.bottomStart : AlignmentDirectional.centerStart,
      child: widget.unit == null
          ? number
          : Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                number,
                SizedBox(width: large ? 6 : 4),
                Text(
                  widget.unit!,
                  maxLines: 1,
                  style: typo
                      .textStyle(color: secondary, size: large ? AeroTextSize.lg : AeroTextSize.sm)
                      .copyWith(fontWeight: FontWeight.w600, height: large ? 1 : null),
                ),
              ],
            ),
    );

    if (large) {
      // Keep the full line height when a wide number scales down, so tiles
      // side by side stay level.
      value = SizedBox(height: MediaQuery.textScalerOf(context).scale(numberStyle.fontSize!), child: value);
    }

    final badge = widget.delta == null
        ? null
        : _DeltaBadge(text: widget.formatDelta(widget.delta!), trend: widget.effectiveTrend, tone: _tone);

    final tile = size == AeroStatNumberSize.lg ? 40.0 : 32.0;
    final tint = widget.iconColor.resolve(theme.colors);
    final iconTile = widget.icon == null
        ? null
        : Container(
            width: tile,
            height: tile,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: glass ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(theme.radii.md),
            ),
            child: IconTheme.merge(
              data: IconThemeData(color: tint, size: tile == 40 ? 24 : 18),
              child: widget.icon!,
            ),
          );

    final sparkColor = widget.delta == null ? AeroColor.accent : (_tone == AeroColor.muted ? AeroColor.accent : _tone);

    final Widget content;
    if (compact) {
      final row = Row(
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
      content = widget.goal == null
          ? row
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [row, const SizedBox(height: 8), _goal(theme, secondary)],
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
          SizedBox(
            height: switch (size) {
              AeroStatNumberSize.md => iconTile != null ? 8 : 4,
              AeroStatNumberSize.lg => iconTile != null ? 12 : 8,
              AeroStatNumberSize.xl => 28,
            },
          ),
          value,
          if (widget.goal != null) ...[SizedBox(height: large ? 10 : 8), _goal(theme, secondary)],
          if (badge != null) ...[
            SizedBox(height: widget.goal == null ? 6 : 10),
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

/// One column of an [AeroStatRow].
@immutable
class AeroStatRowItem {
  const AeroStatRowItem({required this.value, required this.label, this.color});

  /// Already formatted: "8", "7h 36m".
  final String value;

  /// What the value counts, under it: "days on track".
  final String label;

  /// The value's color. Defaults to the foreground.
  final AeroColor? color;
}

/// A few small figures side by side, each value over its label. For the
/// summary line of a card, where full [AeroStat] tiles would be too much.
///
/// ```dart
/// AeroStatRow(
///   items: const [
///     AeroStatRowItem(value: '8', label: 'days on track'),
///     AeroStatRowItem(value: '3', label: 'in a row'),
///     AeroStatRowItem(value: '7h 36m', label: 'slept'),
///   ],
/// )
/// ```
///
/// Columns share the width evenly. A value that is too wide scales down;
/// labels wrap to a second line. Screen readers hear one phrase per column:
/// "8 days on track".
class AeroStatRow extends StatelessWidget {
  const AeroStatRow({super.key, required this.items, this.divided = false, this.className, this.style});

  /// Two to four read best on a phone.
  final List<AeroStatRowItem> items;

  /// Draws a hairline between the columns.
  final bool divided;

  /// Utility classes over the defaults.
  final String? className;
  final AeroStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final typo = theme.typography;

    Widget column(AeroStatRowItem item) => Semantics(
      container: true,
      label: '${item.value} ${item.label}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                item.value,
                maxLines: 1,
                style: typo
                    .textStyle(color: (item.color ?? AeroColor.foreground).resolve(theme.colors))
                    .copyWith(fontWeight: typo.strongWeight, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ),
            Text(
              item.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: typo.textStyle(color: theme.colors.muted, size: AeroTextSize.xs),
            ),
          ],
        ),
      ),
    );

    Widget row = Row(
      crossAxisAlignment: divided ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
      children: [
        for (final (i, item) in items.indexed) ...[
          if (divided && i > 0) SizedBox(width: 1, child: ColoredBox(color: theme.colors.border)),
          Expanded(child: column(item)),
        ],
      ],
    );
    if (divided) row = IntrinsicHeight(child: row);
    return buildAeroBox(context, resolveAeroStyle(context, className: className, style: style), child: row);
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
