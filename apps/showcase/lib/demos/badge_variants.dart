import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Every badge tone, counts and dots (one pulsing), then badges doing their
/// job in a flight row and on an inbox icon.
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
          Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AeroBadge.count(3),
              AeroBadge.count(120, semanticLabel: '120 unread'),
              AeroBadge.count(8, variant: AeroBadgeVariant.accent, size: AeroBadgeSize.sm),
              AeroBadge.dot(variant: AeroBadgeVariant.success, pulse: true, semanticLabel: 'Live'),
              AeroBadgeAnchor(
                badge: AeroBadge.count(4, size: AeroBadgeSize.sm, semanticLabel: '4 unread'),
                child: Icon(Icons.mail_outline_rounded, size: 28),
              ),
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
