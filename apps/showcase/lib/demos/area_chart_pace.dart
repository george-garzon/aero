import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Reading time today against a usual day and a goal. Today's line stops at
/// the current hour.
class AreaChartPaceDemo extends StatelessWidget {
  const AreaChartPaceDemo({super.key});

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
                AeroText('Reading today', className: 'font-semibold'),
                AeroText('34 min so far, 9 behind a usual day', className: 'text-sm text-muted'),
              ],
            ),
            AeroAreaChart<_Hour>(
              data: _hours,
              x: (h) => h.label,
              semanticLabel: 'Minutes read today',
              height: 200,
              strokeWidth: 2.5,
              fillOpacity: 0.14,
              padding: const EdgeInsets.only(top: 8),
              xAxis: const AeroChartXAxis(
                tickInterval: 6,
                labelAlign: AeroChartLabelAlign.start,
                grid: true,
              ),
              yAxis: const AeroChartYAxis(tickCount: 4, side: AeroChartAxisSide.trailing),
              tooltip: AeroChartTooltip(valueFormat: (v) => '$v min'),
              referenceLines: [
                AeroChartReferenceLine(value: 50, label: 'Goal', color: AeroColor.success.withOpacity(0.5)),
              ],
              series: [
                AeroChartSeries(
                  label: 'Usual day',
                  value: (h) => h.usual,
                  color: AeroColor.muted,
                  dashed: true,
                  filled: false,
                  strokeWidth: 1.5,
                ),
                AeroChartSeries(
                  label: 'Today',
                  value: (h) => h.today,
                  color: AeroColor.success,
                  endDot: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Minutes read by each hour of the day. Hours still to come have no value
/// for today.
const _hours = [
  _Hour('12 AM', 0, 0),
  _Hour('1 AM', 0, 0),
  _Hour('2 AM', 0, 0),
  _Hour('3 AM', 0, 0),
  _Hour('4 AM', 0, 0),
  _Hour('5 AM', 0, 0),
  _Hour('6 AM', 0, 0),
  _Hour('7 AM', 3, 2),
  _Hour('8 AM', 10, 7),
  _Hour('9 AM', 13, 9),
  _Hour('10 AM', 15, 10),
  _Hour('11 AM', 17, 11),
  _Hour('12 PM', 19, 13),
  _Hour('1 PM', 25, 17),
  _Hour('2 PM', 29, 19),
  _Hour('3 PM', 31, 20),
  _Hour('4 PM', 33, 22),
  _Hour('5 PM', 36, 26),
  _Hour('6 PM', 40, 31),
  _Hour('7 PM', 43, 34),
  _Hour('8 PM', 49, null),
  _Hour('9 PM', 55, null),
  _Hour('10 PM', 57, null),
  _Hour('11 PM', 58, null),
];

class _Hour {
  const _Hour(this.label, this.usual, this.today);
  final String label;
  final int usual;
  final int? today;
}
