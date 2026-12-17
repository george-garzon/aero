import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Word-sized trends beside their numbers: line, area and bars.
class SparklineTrendsDemo extends StatelessWidget {
  const SparklineTrendsDemo({super.key});

  static const _rows = [
    ('Fares to Kyoto', '€1,580', AeroSparklineType.area, AeroColor.destructive, [1204, 1260, 1232, 1310, 1402, 1388, 1580]),
    ('Bookings', '312', AeroSparklineType.line, AeroColor.success, [180, 210, 196, 240, 260, 288, 312]),
    ('Delays', '7', AeroSparklineType.bar, AeroColor.warning, [3, 5, 2, 8, 4, 6, 7]),
  ];

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroCard(
        variant: AeroCardVariant.outlined,
        child: AeroBox(
          className: 'gap-4 items-stretch',
          children: [
            for (final (label, value, type, color, values) in _rows)
              AeroBox(
                className: 'row gap-3 items-center',
                children: [
                  Expanded(
                    child: AeroBox(
                      className: 'gap-0.5',
                      children: [
                        AeroText(label, className: 'text-sm text-muted'),
                        AeroText(value, className: 'text-lg font-semibold'),
                      ],
                    ),
                  ),
                  AeroSparkline(
                    values: values,
                    type: type,
                    color: color,
                    width: 96,
                    height: 32,
                    showLast: type != AeroSparklineType.bar,
                    semanticLabel: label,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
