import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Stacked areas filled with a gradient that fades toward the baseline.
class AreaChartGradientDemo extends StatelessWidget {
  const AreaChartGradientDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: AeroCard(
        variant: AeroCardVariant.outlined,
        className: 'p-6',
        child: AeroBox(
          className: 'gap-6 items-stretch',
          children: [
            const AeroBox(
              className: 'gap-1.5',
              children: [
                AeroText('Area Chart - Gradient', className: 'font-semibold'),
                AeroText('Showing total visitors for the last 6 months', className: 'text-sm text-muted'),
              ],
            ),
            AeroAreaChart<_Visitors>(
              data: _data,
              x: (v) => v.month,
              xAxis: AeroChartXAxis(format: (m) => m.substring(0, 3)),
              stack: AeroChartStack.stacked,
              fill: AeroChartFill.gradient,
              series: [
                AeroChartSeries(label: 'Mobile', value: (v) => v.mobile, color: AeroColor.chart2),
                AeroChartSeries(label: 'Desktop', value: (v) => v.desktop, color: AeroColor.chart1),
              ],
            ),
            const AeroBox(
              className: 'gap-2',
              children: [
                AeroBox(
                  className: 'row items-center gap-2',
                  children: [
                    Flexible(child: AeroText('Trending up by 5.2% this month', className: 'text-sm font-medium')),
                    Icon(Icons.trending_up_rounded, size: 16),
                  ],
                ),
                AeroText('January - June 2024', className: 'text-sm text-muted'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

const _data = [
  _Visitors('January', 186, 80),
  _Visitors('February', 305, 200),
  _Visitors('March', 237, 120),
  _Visitors('April', 73, 190),
  _Visitors('May', 209, 130),
  _Visitors('June', 214, 140),
];

class _Visitors {
  const _Visitors(this.month, this.desktop, this.mobile);
  final String month;
  final int desktop;
  final int mobile;
}
