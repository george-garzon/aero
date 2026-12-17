// AeroCard.
//
// Installed by `aero add card`. Yours to edit.

import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// How a card separates itself from the page.
enum AeroCardVariant {
  /// Surface color and a soft shadow.
  elevated,

  /// Surface color and a hairline border.
  outlined,

  /// A quiet tinted fill, no border or shadow. For cards inside cards.
  filled,

  /// Frosted glass over whatever is behind the card: a photo, a map.
  glass,
}

/// A container for one piece of content: a trip, a workout, a stat.
///
/// Give it [onPressed] and it becomes one pressable target with spring
/// feedback and button semantics; otherwise it is a plain container.
///
/// ```dart
/// AeroCard(
///   onPressed: () => openTrip(trip),
///   child: TripSummary(trip),
/// )
/// AeroCard.media(
///   media: Image.asset('assets/kyoto.jpg', fit: BoxFit.cover),
///   child: const AeroText('Kyoto in autumn'),
/// )
/// ```
///
/// [selected] draws an accent ring and announces the card as selected, for
/// cards that are picked from a set (a fare, a seat class, a plan).
class AeroCard extends StatelessWidget {
  const AeroCard({
    super.key,
    required this.child,
    this.onPressed,
    this.onLongPress,
    this.variant = AeroCardVariant.elevated,
    this.className,
    this.style,
    this.semanticLabel,
    this.haptic = AeroHaptic.none,
    this.selected = false,
    this.enabled = true,
  })  : media = null,
        horizontal = false,
        mediaExtent = null;

  /// A card with a full-bleed [media] slot (an image, a map, a colored
  /// header) clipped to the card's corners, and [child] padded below it, or
  /// beside it when [horizontal].
  ///
  /// The card's padding (`p-*` in [className]) applies to [child] only.
  const AeroCard.media({
    super.key,
    required Widget this.media,
    required this.child,
    this.horizontal = false,
    this.mediaExtent,
    this.onPressed,
    this.onLongPress,
    this.variant = AeroCardVariant.elevated,
    this.className,
    this.style,
    this.semanticLabel,
    this.haptic = AeroHaptic.none,
    this.selected = false,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final AeroCardVariant variant;

  /// Utility classes over the defaults (`p-6 rounded-3xl`).
  final String? className;
  final AeroStyle? style;

  /// Read instead of the card's text when the card is pressable.
  final String? semanticLabel;
  final AeroHaptic haptic;

  /// Draws a 2 px accent ring, announces the card as selected and turns on
  /// `selected:` utilities in [className].
  final bool selected;

  /// `false` dims the card and, if it is pressable, disables it.
  final bool enabled;

  /// The full-bleed slot of [AeroCard.media]. `null` for a plain card.
  final Widget? media;

  /// Media at the start edge and content beside it, instead of media on top.
  final bool horizontal;

  /// The media's height (on top) or width (beside). Defaults to a 16:9
  /// header on top, or 112 wide beside.
  final double? mediaExtent;

  static AeroStyle variantStyle(AeroCardVariant v) => switch (v) {
        AeroCardVariant.elevated => const AeroStyle(
            background: AeroColor.surface,
            elevation: AeroElevation.md,
          ),
        AeroCardVariant.outlined => const AeroStyle(
            background: AeroColor.surface,
            borderWidth: 1,
            borderColor: AeroColor.border,
          ),
        AeroCardVariant.filled => const AeroStyle(background: AeroColor.subtle),
        AeroCardVariant.glass => const AeroStyle(glass: AeroGlassMaterial.regular),
      };

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final pressable = (onPressed != null || onLongPress != null) && enabled;
    final hasHandlers = onPressed != null || onLongPress != null;
    final radius = resolveAeroStyle(context, base: const AeroStyle(radius: AeroCorner.token(AeroRadius.xl2)), className: className, style: style)
        .radius!
        .resolve(theme.radii);

    Widget card = Builder(builder: (context) {
      final states = hasHandlers
          ? AeroInteraction.of(context)
          : <AeroState>{if (selected) AeroState.selected, if (!enabled) AeroState.disabled};
      final s = resolveAeroStyle(
        context,
        base: const AeroStyle(
          padding: AeroInsets.all(16),
          radius: AeroCorner.token(AeroRadius.xl2),
          foreground: AeroColor.foreground,
        ).merge(variantStyle(variant)),
        className: className,
        style: style,
        states: states,
      );
      if (media == null) return buildAeroBox(context, s, children: [child]);
      // Media cards: the box is unpadded and clipped; the padding moves to the body.
      final body = Padding(padding: (s.padding ?? const AeroInsets.all(16)).resolve(), child: child);
      final Widget content = horizontal
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: mediaExtent ?? 112, child: media),
                  Expanded(child: body),
                ],
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (mediaExtent != null)
                  SizedBox(height: mediaExtent, child: media)
                else
                  AspectRatio(aspectRatio: 16 / 9, child: media),
                body,
              ],
            );
      return buildAeroBox(context, s.merge(const AeroStyle(padding: AeroInsets.all(0), clip: true)), child: content);
    });

    // Always in the tree, so selecting a card never rebuilds its content's state.
    card = _SelectionRing(selected: selected, radius: radius, child: card);
    card = Opacity(opacity: enabled ? 1 : 0.5, child: card);

    if (!hasHandlers) {
      return selected ? Semantics(container: true, selected: true, child: card) : card;
    }
    return AeroPressable(
      onPressed: pressable ? onPressed : null,
      onLongPress: pressable ? onLongPress : null,
      semanticLabel: semanticLabel,
      haptic: haptic,
      selected: selected ? true : null,
      scale: theme.motion.pressScale + (1 - theme.motion.pressScale) * 0.4,
      focusRadius: BorderRadius.circular(radius),
      child: card,
    );
  }
}

/// The selected card's accent ring. Fades in and out; instant under reduced
/// motion.
class _SelectionRing extends StatelessWidget {
  const _SelectionRing({required this.selected, required this.radius, required this.child});

  final bool selected;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final reduce = aeroReduceMotion(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: selected ? 1 : 0),
      duration: reduce ? Duration.zero : theme.motion.fast,
      curve: theme.motion.standard,
      child: child,
      builder: (context, t, child) => CustomPaint(
        foregroundPainter: t == 0 ? null : _RingPainter(color: theme.colors.accent.withValues(alpha: theme.colors.accent.a * t), radius: radius),
        child: child,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(1);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular((radius - 1).clamp(0, double.infinity))),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color || old.radius != radius;
}
