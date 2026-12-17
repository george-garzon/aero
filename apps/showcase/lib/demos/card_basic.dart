import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A pressable trip card and a plain stat card, composed from utilities.
class CardBasicDemo extends StatelessWidget {
  const CardBasicDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-4',
        children: [
          AeroCard(
            onPressed: () {},
            semanticLabel: 'Lisbon to Kyoto, departs in 12 days',
            child: const AeroBox(
              className: 'row gap-3 items-center',
              children: [
                AeroBox(
                  className: 'size-11 rounded-xl bg-accent/10 text-accent center',
                  child: Icon(Icons.flight_takeoff_rounded),
                ),
                AeroBox(
                  className: 'flex-1 gap-0.5',
                  children: [
                    AeroText('Lisbon → Kyoto', className: 'text-base font-semibold'),
                    AeroText('Departs in 12 days · Seat 14A', className: 'text-sm text-muted'),
                  ],
                ),
                Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const AeroCard(
            variant: AeroCardVariant.outlined,
            child: AeroBox(
              className: 'gap-1',
              children: [
                AeroText('Total distance', className: 'text-sm text-muted'),
                AeroText('12,482 mi', className: 'text-3xl font-bold tracking-tight tabular-nums'),
                AeroText('+8% from last year', className: 'text-sm text-success font-medium'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
