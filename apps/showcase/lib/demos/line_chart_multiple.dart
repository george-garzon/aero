import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Two lines with dots and a dashed target. "Next half" swaps the data and
/// the lines morph to it.
class LineChartMultipleDemo extends StatefulWidget {
  const LineChartMultipleDemo({super.key});

  @override
  State<LineChartMultipleDemo> createState() => _LineChartMultipleDemoState();
}

class _LineChartMultipleDemoState extends State<LineChartMultipleDemo> {
  bool second = false;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroCard(
        variant: AeroCardVariant.outlined,
        className: 'p-5',
        child: AeroBox(
          className: 'gap-5 items-stretch',
          children: [
            AeroBox(
              className: 'row gap-3 items-center',
              children: [
                Expanded(
                  child: AeroBox(
                    className: 'gap-1',
                    children: [
                      const AeroText('Passengers', className: 'font-semibold'),
                      AeroText(second ? 'July – December' : 'January – June', className: 'text-sm text-muted'),
                    ],
                  ),
                ),
                AeroButton(
                  second ? 'First half' : 'Next half',
                  size: AeroButtonSize.sm,
                  variant: AeroButtonVariant.secondary,
                  onPressed: () => setState(() => second = !second),
                ),
              ],
            ),
            AeroLineChart<(String, int, int, int)>(
              data: second ? _second : _first,
              x: (r) => r.$1,
              dots: AeroChartDots.all,
              yAxis: const AeroChartYAxis(tickCount: 4),
              tooltip: const AeroChartTooltip(indicator: AeroChartIndicator.line),
              series: [
                AeroChartSeries(label: 'Lisbon', value: (r) => r.$2),
                AeroChartSeries(label: 'Porto', value: (r) => r.$3),
                AeroChartSeries(label: 'Target', value: (r) => r.$4, color: AeroColor.muted, dashed: true),
              ],
              legend: const AeroChartLegend(),
              semanticLabel: 'Passengers per month',
            ),
          ],
        ),
      ),
    );
  }
}

/// Month, Lisbon, Porto, target (thousands).
const _first = [
  ('Jan', 186, 80, 150), ('Feb', 305, 200, 170), ('Mar', 237, 120, 190),
  ('Apr', 273, 190, 210), ('May', 209, 130, 230), ('Jun', 314, 240, 250),
];
const _second = [
  ('Jul', 342, 260, 270), ('Aug', 380, 300, 290), ('Sep', 296, 210, 280),
  ('Oct', 248, 180, 260), ('Nov', 190, 120, 230), ('Dec', 260, 170, 220),
];
