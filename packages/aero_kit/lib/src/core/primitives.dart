// Aero layout and text primitives: AeroBox, AeroText, AeroSpinner.
//
// Part of the Aero core. Copied into your project by `aero init`; yours to edit.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'glass.dart';
import 'motion.dart';
import 'style.dart';
import 'theme.dart';
import 'tokens.dart';

/// Resolves a class string and a typed style against the current context:
/// theme, window width (only if a breakpoint variant is used) and the
/// interaction states of the nearest `AeroPressable` (only if a state variant is used).
///
/// Order, lowest priority first: [base] (component defaults), [className], [style].
AeroStyle resolveAeroStyle(
  BuildContext context, {
  AeroStyle? base,
  String? className,
  AeroStyle? style,
  Set<AeroState>? states,
}) {
  var s = base ?? AeroStyle.empty;
  if (className != null && className.isNotEmpty) s = s.merge(AeroStyle.parse(className));
  if (style != null) s = s.merge(style);
  if (s.variants.isEmpty) return s;
  final theme = AeroTheme.of(context);
  final ctx = AeroStyleContext(
    theme: theme,
    width: s.needsWidth ? MediaQuery.sizeOf(context).width : 0,
    states: states ?? (s.needsStates ? AeroInteraction.of(context) : const {}),
  );
  return s.flatten(ctx);
}

/// A styled flex container: the building block for layouts.
///
/// ```dart
/// AeroBox(
///   className: 'bg-surface rounded-2xl p-4 gap-2',
///   children: [
///     AeroText('Total distance', className: 'text-sm text-muted'),
///     AeroText('12,482 mi', className: 'text-3xl font-bold'),
///   ],
/// )
/// ```
///
/// Children run vertically unless `row` is set and hug their content
/// (`MainAxisSize.min`) unless a `justify-*` other than start asks for room.
/// Cross-axis alignment defaults to `start`, not CSS's `stretch`.
class AeroBox extends StatelessWidget {
  const AeroBox({
    super.key,
    this.className,
    this.style,
    this.child,
    this.children = const [],
  });

  final String? className;
  final AeroStyle? style;
  final Widget? child;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final s = resolveAeroStyle(context, className: className, style: style);
    return buildAeroBox(context, s, child: child, children: children);
  }
}

/// Builds the widget tree for a resolved (variant-free) style. Components use
/// this to render their own computed styles.
Widget buildAeroBox(BuildContext context, AeroStyle s, {Widget? child, List<Widget> children = const []}) {
  final theme = AeroTheme.of(context);
  final colors = theme.colors;
  final kids = child != null ? [child] : children;

  Widget? content;
  if (kids.length == 1 && s.direction == null && s.mainAxisAlignment == null && s.crossAxisAlignment == null && s.gap == null) {
    content = kids.single;
  } else if (kids.isNotEmpty) {
    final main = s.mainAxisAlignment ?? MainAxisAlignment.start;
    content = Flex(
      direction: s.direction ?? Axis.vertical,
      mainAxisAlignment: main,
      mainAxisSize: main == MainAxisAlignment.start ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: s.crossAxisAlignment ?? CrossAxisAlignment.start,
      textBaseline: s.crossAxisAlignment == CrossAxisAlignment.baseline ? TextBaseline.alphabetic : null,
      spacing: s.gap ?? 0,
      children: kids,
    );
  }

  if (s.hasText) {
    final textStyle = s.textStyle(theme);
    content = DefaultTextStyle.merge(
      style: textStyle,
      textAlign: s.textAlign,
      maxLines: s.maxLines,
      overflow: s.maxLines != null ? TextOverflow.ellipsis : null,
      child: IconTheme.merge(
        data: IconThemeData(color: textStyle.color, size: textStyle.fontSize == null ? null : textStyle.fontSize! * 1.25),
        child: content ?? const SizedBox.shrink(),
      ),
    );
  }

  final radius = s.radius?.resolve(theme.radii);
  final borderRadius = radius == null || radius == 0 ? null : BorderRadius.circular(radius);
  final hasBorder = (s.borderWidth ?? 0) > 0;
  final hasDecoration = s.background != null || hasBorder || (s.elevation != null && s.elevation!.index > 0);
  final decoration = hasDecoration
      ? BoxDecoration(
          color: s.background?.resolve(colors),
          borderRadius: borderRadius,
          border: hasBorder
              ? Border.all(color: (s.borderColor ?? AeroColor.border).resolve(colors), width: s.borderWidth!)
              : null,
          boxShadow: s.elevation == null ? null : theme.shadow(s.elevation!),
        )
      : null;

  if (s.clip == true && content != null) {
    content = borderRadius != null
        ? ClipRRect(borderRadius: borderRadius, child: content)
        : ClipRect(child: content);
  }

  final padding = s.padding?.resolve();
  Widget box;
  if (s.glass != null) {
    // Glass draws its own fill, rim and shadow; `bg-*` tints it.
    final bg = s.background;
    box = AeroGlass(
      material: s.glass!,
      borderRadius: borderRadius ?? BorderRadius.zero,
      tint: bg == null || bg == AeroColor.transparent ? null : bg,
      shadow: s.elevation != AeroElevation.none,
      padding: padding,
      child: content,
    );
  } else if (s.animate == true) {
    final reduce = aeroReduceMotion(context);
    box = AnimatedContainer(
      duration: reduce ? Duration.zero : theme.motion.normal,
      curve: theme.motion.standard,
      decoration: decoration ?? const BoxDecoration(),
      padding: padding,
      child: content,
    );
  } else {
    box = content ?? const SizedBox.shrink();
    if (padding != null && padding != EdgeInsetsDirectional.zero) box = Padding(padding: padding, child: box);
    if (decoration != null) box = DecoratedBox(decoration: decoration, child: box);
  }

  final hasConstraints = s.minWidth != null || s.minHeight != null || s.maxWidth != null || s.maxHeight != null;
  if (hasConstraints) {
    box = ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: s.minWidth ?? 0,
        minHeight: s.minHeight ?? 0,
        maxWidth: s.maxWidth ?? double.infinity,
        maxHeight: s.maxHeight ?? double.infinity,
      ),
      child: box,
    );
  }
  if (s.width != null || s.height != null) {
    box = SizedBox(width: s.width, height: s.height, child: box);
  }

  final margin = s.margin?.resolve();
  if (margin != null && margin != EdgeInsetsDirectional.zero) box = Padding(padding: margin, child: box);
  if (s.opacity != null && s.opacity! < 1) box = Opacity(opacity: s.opacity!, child: box);
  if (s.flex != null) box = Expanded(flex: s.flex!, child: box);
  return box;
}

/// Text with Aero styling. Inherits from the surrounding `AeroBox`.
///
/// ```dart
/// AeroText('12,482 mi', className: 'text-3xl font-bold tabular-nums')
/// ```
class AeroText extends StatelessWidget {
  const AeroText(
    this.data, {
    super.key,
    this.className,
    this.style,
    this.maxLines,
    this.semanticsLabel,
    this.textAlign,
  });

  final String data;
  final String? className;
  final AeroStyle? style;
  final int? maxLines;
  final String? semanticsLabel;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final s = resolveAeroStyle(context, className: className, style: style);
    final inherited = DefaultTextStyle.of(context);
    // Outside an AeroTheme the inherited style may be a host app's fallback
    // (no size, or the debug underline): start from the theme's body style.
    final i = inherited.style;
    final usable = i.fontSize != null && (i.decoration == null || i.decoration == TextDecoration.none);
    final base = usable ? i : theme.typography.textStyle(color: theme.colors.foreground);
    var textStyle = base.merge(s.textStyle(theme));
    if (s.fontWeight == null && s.display == true) {
      textStyle = textStyle.copyWith(fontWeight: theme.typography.strongWeight);
    }
    final lines = maxLines ?? s.maxLines;
    Widget text = Text(
      s.uppercase == true ? data.toUpperCase() : data,
      style: textStyle,
      textAlign: textAlign ?? s.textAlign,
      maxLines: lines,
      overflow: lines != null ? TextOverflow.ellipsis : null,
      semanticsLabel: semanticsLabel,
    );
    if (s.padding != null || s.margin != null || s.background != null || s.opacity != null || s.flex != null) {
      text = buildAeroBox(context, AeroStyle(
        padding: s.padding,
        margin: s.margin,
        background: s.background,
        radius: s.radius,
        opacity: s.opacity,
        flex: s.flex,
      ), child: text);
    }
    return text;
  }
}

/// A small activity indicator drawn with Aero colors. Spins at a constant
/// rate; under reduced motion it pulses instead of turning.
class AeroSpinner extends StatefulWidget {
  const AeroSpinner({super.key, this.size = 18, this.color, this.strokeWidth = 2, this.semanticsLabel = 'Loading'});

  final double size;
  final Color? color;
  final double strokeWidth;
  final String? semanticsLabel;

  @override
  State<AeroSpinner> createState() => _AeroSpinnerState();
}

class _AeroSpinnerState extends State<AeroSpinner> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? DefaultTextStyle.of(context).style.color ?? AeroTheme.of(context).colors.foreground;
    final reduce = aeroReduceMotion(context);
    return Semantics(
      label: widget.semanticsLabel,
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            painter: _SpinnerPainter(
              color: color,
              stroke: widget.strokeWidth,
              turn: reduce ? 0 : _c.value,
              opacity: reduce ? 0.45 + 0.55 * (0.5 + 0.5 * math.sin(_c.value * 2 * math.pi)) : 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpinnerPainter extends CustomPainter {
  _SpinnerPainter({required this.color, required this.stroke, required this.turn, required this.opacity});

  final Color color;
  final double stroke;
  final double turn;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = color.withValues(alpha: 0.2 * opacity);
    canvas.drawArc(r, 0, math.pi * 2, false, track);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: opacity);
    canvas.drawArc(r, turn * math.pi * 2 - math.pi / 2, math.pi * 0.6, false, arc);
  }

  @override
  bool shouldRepaint(_SpinnerPainter old) =>
      old.turn != turn || old.color != color || old.opacity != opacity || old.stroke != stroke;
}
