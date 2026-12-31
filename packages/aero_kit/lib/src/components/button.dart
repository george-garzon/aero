// AeroButton, AeroIconButton and AeroButtonGroup.
//
// Installed by `aero add button`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// How prominent a button is.
enum AeroButtonVariant {
  /// The main action on a screen. Accent fill.
  primary,

  /// Secondary actions. Quiet fill.
  secondary,

  /// Hairline outline, no fill.
  outline,

  /// Text only; fill appears while pressed.
  ghost,

  /// Irreversible actions.
  destructive,

  /// Frosted glass, for buttons floating over photos, maps and video.
  /// Grows slightly while pressed instead of shrinking.
  glass,
}

/// What a button's action means, independent of how prominent it is.
///
/// `destructive` recolors the quieter variants: an `outline` button gets a
/// destructive label and border, `ghost`, `secondary` and `glass` a
/// destructive label, and `primary` a destructive fill (the same as
/// [AeroButtonVariant.destructive]).
enum AeroButtonTone { neutral, destructive }

/// Button heights. The hit area never drops below the theme's touch target.
enum AeroButtonSize {
  sm(36, 12, AeroTextSize.sm, 16),
  md(44, 16, AeroTextSize.base, 18),
  lg(52, 20, AeroTextSize.lg, 20),

  /// 28 tall, for dense toolbars and inline actions. The hit area is still
  /// padded out to the touch target.
  xs(28, 10, AeroTextSize.xs, 14);

  const AeroButtonSize(this.height, this.paddingX, this.text, this.icon);
  final double height;
  final double paddingX;
  final AeroTextSize text;
  final double icon;
}

/// Visual style per variant. Shared by [AeroButton] and [AeroIconButton].
///
/// [tone] recolors the variant for destructive actions; see [AeroButtonTone].
AeroStyle aeroButtonStyle(AeroButtonVariant variant, {AeroButtonTone tone = AeroButtonTone.neutral}) {
  final base = switch (variant) {
    AeroButtonVariant.primary => const AeroStyle(
        background: AeroColor.accent,
        foreground: AeroColor.onAccent,
      ),
    AeroButtonVariant.secondary => const AeroStyle(
        background: AeroColor.subtle,
        foreground: AeroColor.foreground,
      ),
    AeroButtonVariant.outline => const AeroStyle(
        background: AeroColor.transparent,
        foreground: AeroColor.foreground,
        borderWidth: 1,
        borderColor: AeroColor.border,
      ).when(AeroCondition.pressed, const AeroStyle(background: AeroColor.subtle)),
    AeroButtonVariant.ghost => const AeroStyle(
        background: AeroColor.transparent,
        foreground: AeroColor.accent,
      ).when(AeroCondition.pressed, const AeroStyle(background: AeroColor.subtle))
          .when(AeroCondition.hovered, const AeroStyle(background: AeroColor.subtle)),
    AeroButtonVariant.destructive => const AeroStyle(
        background: AeroColor.destructive,
        foreground: AeroColor.onDestructive,
      ),
    AeroButtonVariant.glass => const AeroStyle(
        glass: AeroGlassMaterial.regular,
        foreground: AeroColor.foreground,
      ),
  };
  if (tone == AeroButtonTone.neutral) return base;
  return base.merge(switch (variant) {
    AeroButtonVariant.primary || AeroButtonVariant.destructive => const AeroStyle(
        background: AeroColor.destructive,
        foreground: AeroColor.onDestructive,
      ),
    AeroButtonVariant.outline => const AeroStyle(
        foreground: AeroColor.destructive,
        borderColor: AeroColor.role(AeroColorRole.destructive, 0.5),
      ).when(AeroCondition.pressed, const AeroStyle(background: AeroColor.role(AeroColorRole.destructive, 0.1))),
    AeroButtonVariant.ghost || AeroButtonVariant.secondary || AeroButtonVariant.glass =>
      const AeroStyle(foreground: AeroColor.destructive),
  });
}

/// Glass tinted with [tint], with a label that stays readable on it.
AeroStyle _glassTint(AeroThemeData theme, AeroColor tint) {
  final fg = switch (tint.role) {
    AeroColorRole.accent => AeroColor.onAccent,
    AeroColorRole.destructive => AeroColor.onDestructive,
    AeroColorRole.surface => AeroColor.foreground,
    _ => AeroColor.value(AeroThemeData.onColor(tint.resolve(theme.colors).withValues(alpha: 1))),
  };
  return AeroStyle(background: tint, foreground: fg);
}

/// Glass swells under the finger; solid buttons sink.
double? _pressScale(AeroButtonVariant variant) => variant == AeroButtonVariant.glass ? 1.05 : null;

/// The shared style every button adds when it sits in an [AeroButtonGroup]:
/// square corners and no border of its own (the group draws both).
const AeroStyle _segmentStyle = AeroStyle(radius: AeroCorner.value(0), borderWidth: 0);

/// An accent ring drawn inside a grouped segment, where an outside ring
/// would be clipped by the group's corners.
Widget _segmentFocusRing(BuildContext context, Set<AeroState> states, Widget child) {
  if (!states.contains(AeroState.focused)) return child;
  return DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(border: Border.all(color: AeroTheme.of(context).colors.accent, width: 2)),
    child: child,
  );
}

/// A button with a text label and optional icons.
///
/// ```dart
/// AeroButton('Book flight', onPressed: book)
/// AeroButton('Cancel', variant: AeroButtonVariant.ghost, onPressed: close)
/// AeroButton('Paying…', loading: true, onPressed: pay)
/// AeroButton('Delete trip', variant: AeroButtonVariant.outline, tone: AeroButtonTone.destructive, onPressed: delete)
/// ```
///
/// While [loading], the button keeps its width, shows a spinner, ignores
/// presses and tells screen readers it is busy. With `onPressed: null` it is
/// disabled.
class AeroButton extends StatelessWidget {
  const AeroButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.variant = AeroButtonVariant.primary,
    this.size = AeroButtonSize.md,
    this.leading,
    this.trailing,
    this.loading = false,
    this.expand = false,
    this.haptic = AeroHaptic.light,
    this.className,
    this.style,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.tone = AeroButtonTone.neutral,
    this.glassTint,
  });

  final String label;
  final VoidCallback? onPressed;
  final AeroButtonVariant variant;
  final AeroButtonSize size;

  /// Usually an `Icon`. Sized and colored to match the label.
  final Widget? leading;
  final Widget? trailing;
  final bool loading;

  /// Fill the available width.
  final bool expand;
  final AeroHaptic haptic;

  /// Utility classes applied over the variant (`rounded-full px-6`).
  final String? className;

  /// A typed style applied last.
  final AeroStyle? style;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final bool autofocus;

  /// `destructive` recolors the variant for actions that delete or cancel.
  final AeroButtonTone tone;

  /// Tints the [AeroButtonVariant.glass] variant (passed to `AeroGlass.tint`);
  /// the label switches to a readable color on it. Ignored by other variants.
  final AeroColor? glassTint;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final grouped = _AeroButtonGroupScope.of(context);
    final enabled = onPressed != null && !loading;
    final radius = theme.platform == TargetPlatform.android ? AeroRadius.full : AeroRadius.lg;

    final button = AeroPressable(
      onPressed: enabled ? onPressed : null,
      haptic: haptic,
      scale: grouped ? 1 : _pressScale(variant),
      semanticLabel: semanticLabel,
      semanticHint: loading ? 'Loading' : null,
      focusNode: focusNode,
      autofocus: autofocus,
      showFocusRing: !grouped,
      focusRadius: BorderRadius.circular(theme.radii.resolve(radius)),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: theme.minTouchTarget, minWidth: theme.minTouchTarget),
        child: _centerUnlessGrouped(
          grouped,
          Builder(builder: (context) {
            final states = AeroInteraction.of(context);
            var base = AeroStyle(
              // A minimum, not a fixed height: large text sizes grow the button.
              minHeight: grouped ? math.max(size.height, theme.minTouchTarget) : size.height,
              width: expand ? double.infinity : null,
              padding: AeroInsets.symmetric(horizontal: size.paddingX),
              radius: AeroCorner.token(radius),
              textSize: size.text,
              fontWeight: theme.typography.strongWeight,
              animate: true,
            ).merge(aeroButtonStyle(variant, tone: tone));
            if (variant == AeroButtonVariant.glass && glassTint != null) base = base.merge(_glassTint(theme, glassTint!));
            if (grouped) base = base.merge(_segmentStyle);
            final s = resolveAeroStyle(context, base: base, className: className, style: style, states: states);
            final fg = s.foreground?.resolve(theme.colors) ?? theme.colors.foreground;
            final content = Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                ?leading,
                Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
                ?trailing,
              ],
            );
            Widget box = buildAeroBox(
              context,
              s,
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: IconTheme.merge(
                  data: IconThemeData(color: fg, size: size.icon),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // The label keeps its space while loading, so the width never jumps.
                      Visibility.maintain(visible: !loading, child: content),
                      if (loading) AeroSpinner(size: size.icon, color: fg, semanticsLabel: null),
                    ],
                  ),
                ),
              ),
            );
            if (grouped) box = _segmentFocusRing(context, states, box);
            return Opacity(opacity: onPressed == null ? 0.45 : 1, child: box);
          }),
        ),
      ),
    );
    return _touchable(variant, grouped, onPressed, button);
  }
}

/// Glass buttons give under the finger; see [AeroGlassTouch].
Widget _touchable(AeroButtonVariant variant, bool grouped, VoidCallback? onPressed, Widget button) =>
    variant == AeroButtonVariant.glass && !grouped ? AeroGlassTouch(enabled: onPressed != null, child: button) : button;

/// Outside a group a button centers in its hit area; inside one it fills its
/// segment, so its fill reaches the dividers.
Widget _centerUnlessGrouped(bool grouped, Widget child) =>
    grouped ? child : Center(widthFactor: 1, heightFactor: 1, child: child);

/// A square button with only an icon. [semanticLabel] is required: an icon
/// alone tells a screen reader nothing.
///
/// While [loading] it shows a spinner in place of the icon, ignores presses
/// and adds the hint "Loading".
class AeroIconButton extends StatelessWidget {
  const AeroIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.variant = AeroButtonVariant.secondary,
    this.size = AeroButtonSize.md,
    this.haptic = AeroHaptic.light,
    this.className,
    this.style,
    this.loading = false,
    this.focusNode,
    this.autofocus = false,
    this.tone = AeroButtonTone.neutral,
    this.glassTint,
  });

  final Widget icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final AeroButtonVariant variant;
  final AeroButtonSize size;
  final AeroHaptic haptic;
  final String? className;
  final AeroStyle? style;
  final bool loading;
  final FocusNode? focusNode;
  final bool autofocus;

  /// As on [AeroButton].
  final AeroButtonTone tone;

  /// As on [AeroButton]: tints the glass variant.
  final AeroColor? glassTint;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final grouped = _AeroButtonGroupScope.of(context);
    final enabled = onPressed != null && !loading;
    final hit = math.max(size.height, theme.minTouchTarget);
    final visual = grouped ? hit : size.height;
    final button = AeroPressable(
      onPressed: enabled ? onPressed : null,
      haptic: haptic,
      scale: grouped ? 1 : _pressScale(variant),
      semanticLabel: semanticLabel,
      semanticHint: loading ? 'Loading' : null,
      focusNode: focusNode,
      autofocus: autofocus,
      showFocusRing: !grouped,
      focusRadius: BorderRadius.circular(999),
      child: ConstrainedBox(
        constraints: grouped ? BoxConstraints(minWidth: hit, minHeight: hit) : BoxConstraints.tightFor(width: hit, height: hit),
        child: _centerUnlessGrouped(
          grouped,
          Builder(builder: (context) {
            final states = AeroInteraction.of(context);
            var base = AeroStyle(
              width: visual,
              height: grouped ? null : visual,
              minHeight: grouped ? hit : null,
              radius: const AeroCorner.token(AeroRadius.full),
              animate: true,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
            ).merge(aeroButtonStyle(variant, tone: tone));
            if (variant == AeroButtonVariant.glass && glassTint != null) base = base.merge(_glassTint(theme, glassTint!));
            if (grouped) base = base.merge(_segmentStyle);
            final s = resolveAeroStyle(context, base: base, className: className, style: style, states: states);
            final fg = s.foreground?.resolve(theme.colors) ?? theme.colors.foreground;
            Widget box = buildAeroBox(
              context,
              s,
              child: IconTheme.merge(
                data: IconThemeData(color: fg, size: size.icon),
                child: loading
                    ? AeroSpinner(size: size.icon, color: fg, semanticsLabel: null)
                    : ExcludeSemantics(child: icon),
              ),
            );
            if (grouped) box = _segmentFocusRing(context, states, box);
            return Opacity(opacity: onPressed == null ? 0.45 : 1, child: box);
          }),
        ),
      ),
    );
    return _touchable(variant, grouped, onPressed, button);
  }
}

/// Tells buttons they are segments of an [AeroButtonGroup].
class _AeroButtonGroupScope extends InheritedWidget {
  const _AeroButtonGroupScope({required super.child});

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_AeroButtonGroupScope>() != null;

  @override
  bool updateShouldNotify(_AeroButtonGroupScope old) => false;
}

/// Buttons joined into one control: a shared border and corner radius, with
/// hairline dividers between them.
///
/// ```dart
/// AeroButtonGroup(
///   semanticLabel: 'Zoom',
///   children: [
///     AeroIconButton(icon: const Icon(Icons.remove), semanticLabel: 'Zoom out', variant: AeroButtonVariant.ghost, onPressed: zoomOut),
///     AeroButton('Fit', variant: AeroButtonVariant.ghost, onPressed: fit),
///     AeroIconButton(icon: const Icon(Icons.add), semanticLabel: 'Zoom in', variant: AeroButtonVariant.ghost, onPressed: zoomIn),
///   ],
/// )
/// ```
///
/// Put [AeroButton]s and [AeroIconButton]s in [children]. Inside a group
/// they drop their own corners and border, fill the group's height (at least
/// the touch target, so `sm` and `xs` segments are as tall as the group), do
/// not scale when pressed, and show their focus ring inside their bounds.
/// Each keeps its own variant, so a `secondary` segment reads as the selected
/// one among `ghost` segments.
class AeroButtonGroup extends StatelessWidget {
  const AeroButtonGroup({
    super.key,
    required this.children,
    this.expand = false,
    this.semanticLabel,
    this.className,
    this.style,
  });

  final List<Widget> children;

  /// Fill the available width, sharing it equally between the buttons.
  final bool expand;

  /// Names the group for screen readers ("Text alignment").
  final String? semanticLabel;

  /// Utility classes for the group's container (`rounded-full border-accent`).
  final String? className;
  final AeroStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final radius = theme.platform == TargetPlatform.android ? AeroRadius.full : AeroRadius.lg;
    final s = resolveAeroStyle(
      context,
      base: AeroStyle(
        radius: AeroCorner.token(radius),
        borderWidth: 1,
        borderColor: AeroColor.border,
        width: expand ? double.infinity : null,
      ),
      className: className,
      style: style,
    );
    final r = s.radius?.resolve(theme.radii) ?? 0;
    final borderRadius = BorderRadius.circular(r);
    final borderColor = (s.borderColor ?? AeroColor.border).resolve(theme.colors);
    final borderWidth = s.borderWidth ?? 0;

    final row = IntrinsicHeight(
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(width: math.max(borderWidth, 1), child: ColoredBox(color: borderColor)),
            if (expand) Expanded(child: children[i]) else children[i],
          ],
        ],
      ),
    );

    // The border is painted over the clipped segments, so their fills never
    // poke past the rounded corners.
    final body = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        border: borderWidth > 0 ? Border.all(color: borderColor, width: borderWidth) : null,
      ),
      child: ClipRRect(borderRadius: borderRadius, child: _AeroButtonGroupScope(child: row)),
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: buildAeroBox(context, s.merge(const AeroStyle(borderWidth: 0)), child: body),
    );
  }
}
