import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Every badge tone, then badges doing their job in a flight row.
class BadgeVariantsDemo extends StatelessWidget {
  const BadgeVariantsDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: const AeroBox(
        className: 'gap-5',
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AeroBadge('Neutral'),
              AeroBadge('New', variant: AeroBadgeVariant.accent),
              AeroBadge('On time', variant: AeroBadgeVariant.success),
              AeroBadge('Delayed', variant: AeroBadgeVariant.warning),
              AeroBadge('Cancelled', variant: AeroBadgeVariant.destructive),
              AeroBadge('Outline', variant: AeroBadgeVariant.outline),
            ],
          ),
          AeroCard(
            variant: AeroCardVariant.outlined,
            child: AeroBox(
              className: 'row items-center gap-3',
              children: [
                AeroBox(
                  className: 'flex-1 gap-1',
                  children: [
                    AeroText('TP 1406 · Lisbon → Doha', className: 'font-semibold truncate'),
                    AeroText('Departs 14:05', className: 'text-sm text-muted'),
                  ],
                ),
                AeroBadge(
                  'On time',
                  variant: AeroBadgeVariant.success,
                  icon: Icon(Icons.check_rounded),
                  semanticLabel: 'Flight status: on time',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
