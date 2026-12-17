import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Utility classes and their typed twin. Both render the same card.
class StyleUtilitiesDemo extends StatelessWidget {
  const StyleUtilitiesDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: const AeroBox(
        className: 'gap-3 items-stretch',
        children: [
          // Utility classes…
          AeroBox(
            className: 'bg-surface rounded-2xl p-4 gap-2 shadow dark:bg-elevated ios:rounded-3xl',
            children: [
              AeroText('Total distance', className: 'text-sm text-muted'),
              AeroText('12,482 mi', className: 'text-3xl font-bold tabular-nums'),
            ],
          ),
          // …or the typed API, no strings involved.
          AeroBox(
            style: AeroStyle(
              background: AeroColor.surface,
              radius: AeroCorner.token(AeroRadius.xl2),
              padding: AeroInsets.all(16),
              gap: 8,
              elevation: AeroElevation.md,
              variants: [
                AeroVariant(AeroCondition.dark, AeroStyle(background: AeroColor.elevated)),
                AeroVariant(AeroCondition.ios, AeroStyle(radius: AeroCorner.token(AeroRadius.xl3))),
              ],
            ),
            children: [
              AeroText('Total distance', style: AeroStyle(textSize: AeroTextSize.sm, foreground: AeroColor.muted)),
              AeroText('12,482 mi', style: AeroStyle(textSize: AeroTextSize.xl3, fontWeight: FontWeight.w700, tabularFigures: true)),
            ],
          ),
        ],
      ),
    );
  }
}
