import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Key numbers that count up, with deltas, sparklines and a compact row.
/// Tap "Refresh" to see the values count from where they are.
class StatTilesDemo extends StatefulWidget {
  const StatTilesDemo({super.key});

  @override
  State<StatTilesDemo> createState() => _StatTilesDemoState();
}

class _StatTilesDemoState extends State<StatTilesDemo> {
  bool later = false;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-3 items-stretch',
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AeroStat(
                  label: 'Steps',
                  value: later ? 9120 : 8432,
                  delta: later ? 21 : 12,
                  deltaLabel: 'vs last week',
                  icon: const Icon(Icons.directions_walk_rounded),
                  spark: const [6100, 7020, 6800, 7400, 8100, 7900, 8432],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AeroStat(
                  label: 'Pace',
                  value: later ? 5.2 : 5.6,
                  fractionDigits: 1,
                  format: (v) => '${v.toStringAsFixed(1)} min/km',
                  delta: -4,
                  higherIsBetter: false,
                  spark: const [6.2, 6.0, 5.9, 6.1, 5.8, 5.7, 5.6],
                  sparkType: AeroSparklineType.line,
                ),
              ),
            ],
          ),
          AeroStat(
            label: 'Fare to Kyoto',
            value: later ? 1402 : 1580,
            format: (v) => '€${AeroAnimatedNumber.groupDigits(v)}',
            delta: later ? -11 : 31,
            higherIsBetter: false,
            spark: const [1204, 1260, 1232, 1310, 1402, 1388, 1580],
            sparkType: AeroSparklineType.bar,
            variant: AeroStatVariant.compact,
          ),
          AeroButton(
            'Refresh',
            variant: AeroButtonVariant.secondary,
            onPressed: () => setState(() => later = !later),
          ),
        ],
      ),
    );
  }
}
