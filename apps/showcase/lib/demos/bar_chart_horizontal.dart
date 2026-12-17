import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Horizontal bars with a value axis, and a stacked version with negative
/// values: what each route earned and lost.
class BarChartHorizontalDemo extends StatelessWidget {
  const BarChartHorizontalDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-8 items-stretch',
        children: [
          AeroBarChart<(String, int)>(
            data: const [('Lisbon', 420), ('Porto', 310), ('Madrid', 268), ('Paris', 190), ('Rome', 122)],
            x: (r) => r.$1,
            direction: Axis.horizontal,
            height: 220,
            yAxis: const AeroChartYAxis(tickCount: 4),
            grid: false,
            series: [AeroChartSeries(label: 'Seats sold', value: (r) => r.$2, color: AeroColor.chart2)],
            semanticLabel: 'Seats sold by city',
          ),
          AeroBarChart<(String, int, int)>(
            data: const [('Q1', 120, -40), ('Q2', 180, -60), ('Q3', 90, -110), ('Q4', 210, -30)],
            x: (r) => r.$1,
            stack: AeroChartStack.stacked,
            yAxis: AeroChartYAxis(format: (v) => '${v.round()}k'),
            tooltip: AeroChartTooltip(valueFormat: (v) => '€${v.round()}k'),
            series: [
              AeroChartSeries(label: 'Revenue', value: (r) => r.$2, color: AeroColor.success),
              AeroChartSeries(label: 'Refunds', value: (r) => r.$3, color: AeroColor.destructive),
            ],
            legend: const AeroChartLegend(),
            semanticLabel: 'Revenue and refunds by quarter',
          ),
        ],
      ),
    );
  }
}
