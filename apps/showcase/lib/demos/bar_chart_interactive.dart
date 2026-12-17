import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Grouped columns with a legend. Scrub to read a month; tap one to select
/// it, and the others fade back.
class BarChartInteractiveDemo extends StatefulWidget {
  const BarChartInteractiveDemo({super.key});

  @override
  State<BarChartInteractiveDemo> createState() => _BarChartInteractiveDemoState();
}

class _BarChartInteractiveDemoState extends State<BarChartInteractiveDemo> {
  int? selected;

  @override
  Widget build(BuildContext context) {
    final pick = selected;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroCard(
        variant: AeroCardVariant.outlined,
        className: 'p-5',
        child: AeroBox(
          className: 'gap-5 items-stretch',
          children: [
            AeroBox(
              className: 'gap-1',
              children: [
                const AeroText('Bookings', className: 'font-semibold'),
                AeroText(
                  pick == null
                      ? 'January – June. Tap a month to select it.'
                      : '${_data[pick].month}: ${_data[pick].online + _data[pick].agent} bookings',
                  className: 'text-sm text-muted',
                ),
              ],
            ),
            AeroBarChart<_Month>(
              data: _data,
              x: (m) => m.month,
              xAxis: AeroChartXAxis(format: (m) => m.substring(0, 3)),
              series: [
                AeroChartSeries(label: 'Online', value: (m) => m.online),
                AeroChartSeries(label: 'Agent', value: (m) => m.agent),
              ],
              selected: selected,
              onSelect: (i) => setState(() => selected = i),
              legend: const AeroChartLegend(),
              semanticLabel: 'Bookings per month',
            ),
          ],
        ),
      ),
    );
  }
}

class _Month {
  const _Month(this.month, this.online, this.agent);
  final String month;
  final int online;
  final int agent;
}

const _data = [
  _Month('January', 186, 80),
  _Month('February', 305, 200),
  _Month('March', 237, 120),
  _Month('April', 73, 190),
  _Month('May', 209, 130),
  _Month('June', 214, 140),
];
