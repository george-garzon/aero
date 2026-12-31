// AeroSectionHeader: the row above a card or list that names it.
//
// Installed by `aero add section_header`. Yours to edit.

import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// How loudly a section header speaks.
enum AeroSectionHeaderVariant {
  /// Muted text, inset to line up with the content inside the card below.
  quiet,

  /// Larger foreground text, aligned with the edge of the card below.
  prominent,
}

/// Names the card or list below it, with an optional trailing [detail] and a
/// small pill action.
///
/// ```dart
/// const AeroSectionHeader(title: 'Today', detail: '3 of 7')
/// AeroSectionHeader(
///   title: 'My routes',
///   variant: AeroSectionHeaderVariant.prominent,
///   actionLabel: 'New',
///   actionIcon: const Icon(Icons.add_rounded),
///   onAction: createRoute,
/// )
/// ```
///
/// The header carries its own space to the content below, so put it directly
/// above a card. Long titles wrap to two lines, then ellipsize; [detail] and
/// the action keep to one line.
///
/// Screen readers hear [title] as a heading, and the action together with the
/// title it belongs to: "See all, Recent runs".
class AeroSectionHeader extends StatelessWidget {
  const AeroSectionHeader({
    super.key,
    required this.title,
    this.detail,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.variant = AeroSectionHeaderVariant.quiet,
    this.className,
    this.style,
    this.semanticLabel,
    this.actionSemanticLabel,
  }) : assert(
         actionIcon == null || actionLabel != null || actionSemanticLabel != null,
         'An icon-only action needs an actionSemanticLabel.',
       );

  final String title;

  /// Trailing muted text: a count, a date range.
  final String? detail;

  /// The pill's text. The pill shows when this or [actionIcon] is set.
  final String? actionLabel;

  /// Shown before [actionLabel], in the same color.
  final Widget? actionIcon;

  /// `null` disables the action.
  final VoidCallback? onAction;
  final AeroSectionHeaderVariant variant;

  /// Utility classes over the variant's defaults. `text-*` and `font-*` style
  /// the title, `p*-*` the row, `gap-*` the space before the trailing part.
  final String? className;
  final AeroStyle? style;

  /// Read instead of [title].
  final String? semanticLabel;

  /// Read instead of "[actionLabel], [title]".
  final String? actionSemanticLabel;

  bool get _hasAction => actionLabel != null || actionIcon != null;

  /// The defaults [className] and [style] are merged over.
  static AeroStyle variantStyle(AeroSectionHeaderVariant variant, {bool hasAction = false}) {
    // The action's hit area already adds space around its pill.
    final bottom = hasAction ? 4.0 : 8.0;
    return switch (variant) {
      AeroSectionHeaderVariant.quiet => AeroStyle(
        padding: AeroInsets(start: 16, end: 16, bottom: bottom),
        foreground: AeroColor.muted,
        textSize: AeroTextSize.base,
      ),
      AeroSectionHeaderVariant.prominent => AeroStyle(
        padding: AeroInsets(bottom: bottom),
        foreground: AeroColor.foreground,
        textSize: AeroTextSize.lg,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final typo = theme.typography;
    final s = resolveAeroStyle(
      context,
      base: variantStyle(variant, hasAction: _hasAction),
      className: className,
      style: style,
    );
    final gap = s.gap ?? 12;

    final titleText = Semantics(
      container: true,
      header: true,
      child: Text(
        s.uppercase == true ? title.toUpperCase() : title,
        semanticsLabel: semanticLabel ?? title,
        maxLines: s.maxLines ?? 2,
        overflow: TextOverflow.ellipsis,
        textAlign: s.textAlign,
        style: typo.textStyle().copyWith(fontWeight: typo.strongWeight).merge(s.textStyle(theme)),
      ),
    );

    final detailText = detail == null
        ? null
        : Semantics(
            container: true,
            child: Text(
              detail!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typo
                  .textStyle(color: theme.colors.muted)
                  .copyWith(fontWeight: typo.strongWeight, fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          );

    final action = _hasAction
        ? _ActionPill(
            label: actionLabel,
            icon: actionIcon,
            onPressed: onAction,
            semanticLabel: actionSemanticLabel ?? '$actionLabel, ${semanticLabel ?? title}',
          )
        : null;

    final row = LayoutBuilder(
      builder: (context, constraints) {
        // The title gives way first; these caps only bite on very long
        // trailing text, so the row can never overflow.
        final width = constraints.maxWidth;
        final both = detailText != null && action != null;
        final room = width.isFinite ? (width - gap * (both ? 2 : 1)).clamp(0.0, double.infinity) : width;
        Widget cap(double share, Widget child) => ConstrainedBox(
          constraints: BoxConstraints(maxWidth: room * share),
          child: child,
        );
        return Row(
          mainAxisSize: width.isFinite ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: action == null ? CrossAxisAlignment.baseline : CrossAxisAlignment.center,
          textBaseline: TextBaseline.alphabetic,
          spacing: gap,
          children: [
            if (width.isFinite) Expanded(child: titleText) else titleText,
            if (detailText != null) cap(both ? 0.3 : 0.65, detailText),
            if (action != null) cap(both ? 0.45 : 0.65, action),
          ],
        );
      },
    );

    return buildAeroBox(context, s, child: row);
  }
}

/// A small surface capsule with an accent label, inside a full-size hit area.
class _ActionPill extends StatelessWidget {
  const _ActionPill({required this.label, required this.icon, required this.onPressed, required this.semanticLabel});

  final String? label;
  final Widget? icon;
  final VoidCallback? onPressed;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final iconSize = MediaQuery.textScalerOf(context).scale(16);

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        if (icon != null)
          IconTheme.merge(
            data: IconThemeData(color: theme.colors.accent, size: iconSize),
            child: icon!,
          ),
        if (label != null)
          Flexible(
            child: Text(
              label!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography
                  .textStyle(color: theme.colors.accent, size: AeroTextSize.sm)
                  .copyWith(fontWeight: theme.typography.strongWeight),
            ),
          ),
      ],
    );

    return AeroPressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      // The ring is drawn below, around the pill instead of the hit area.
      showFocusRing: false,
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: theme.minTouchTarget, minHeight: theme.minTouchTarget),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            widthFactor: 1,
            heightFactor: 1,
            child: Builder(
              builder: (context) {
                final states = AeroInteraction.of(context);
                final active = states.contains(AeroState.pressed) || states.contains(AeroState.hovered);
                final focused = states.contains(AeroState.focused);
                return Opacity(
                  opacity: onPressed == null ? 0.5 : 1,
                  child: AnimatedContainer(
                    duration: aeroReduceMotion(context) ? Duration.zero : theme.motion.fast,
                    curve: theme.motion.standard,
                    constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                    padding: EdgeInsets.symmetric(horizontal: label == null ? 7 : 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: active ? theme.colors.subtle : theme.colors.surface,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: theme.shadow(AeroElevation.sm),
                    ),
                    foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: focused
                          ? Border.all(color: theme.colors.accent, width: 2, strokeAlign: BorderSide.strokeAlignOutside)
                          : null,
                    ),
                    child: content,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
