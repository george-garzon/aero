import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A week of reading. Days that reached the goal are strong, the others pale.
class BarChartGoalDemo extends StatelessWidget {
  const BarChartGoalDemo({super.key});

  static const _goal = 50;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroCard(
        className: 'p-4',
        child: AeroBox(
          className: 'gap-4 items-stretch',
          children: [
            const AeroBox(
              className: 'gap-1',
              children: [
                AeroText('Last 7 days', className: 'font-semibold'),
                AeroText('Goal of 50 min reached on 3 days', className: 'text-sm text-muted'),
              ],
            ),
            AeroBarChart<_Day>(
              data: _days,
              x: (d) => d.label,
              semanticLabel: 'Minutes read in the last 7 days',
              height: 180,
              groupGap: 0.4,
              padding: const EdgeInsets.only(top: 8),
              yAxis: const AeroChartYAxis(tickCount: 4, side: AeroChartAxisSide.trailing),
              tooltip: AeroChartTooltip(valueFormat: (v) => '$v min'),
              referenceLines: [
                AeroChartReferenceLine(value: _goal.toDouble(), label: 'Goal', dashed: true),
              ],
              series: [
                AeroChartSeries(
                  label: 'Read',
                  value: (d) => d.minutes,
                  color: AeroColor.success,
                  colorBy: (v) => v >= _goal ? AeroColor.success : AeroColor.success.withOpacity(0.25),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

const _days = [
  _Day('Wed', 38),
  _Day('Thu', 56),
  _Day('Fri', 44),
  _Day('Sat', 58),
  _Day('Sun', 47),
  _Day('Mon', 60),
  _Day('Tue', 34),
];

class _Day {
  const _Day(this.label, this.minutes);
  final String label;
  final int minutes;
}
