import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A donut with the total in its hole. Touch a slice to read it there; tap
/// to select it and it pops out.
class PieChartDonutDemo extends StatefulWidget {
  const PieChartDonutDemo({super.key});

  @override
  State<PieChartDonutDemo> createState() => _PieChartDonutDemoState();
}

class _PieChartDonutDemoState extends State<PieChartDonutDemo> {
  int? selected;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroCard(
        variant: AeroCardVariant.outlined,
        className: 'p-5',
        child: AeroBox(
          className: 'gap-4 items-stretch',
          children: [
            const AeroBox(
              className: 'gap-1',
              children: [
                AeroText('Trips by destination', className: 'font-semibold'),
                AeroText('January – June', className: 'text-sm text-muted'),
              ],
            ),
            AeroPieChart<(String, int)>(
              data: const [('Kyoto', 275), ('Lisbon', 200), ('Reykjavík', 187), ('Lima', 173), ('Other', 90)],
              label: (d) => d.$1,
              value: (d) => d.$2,
              innerRadius: 0.62,
              showTotal: true,
              centerLabel: 'Trips',
              tooltip: null,
              selected: selected,
              onSelect: (i) => setState(() => selected = i),
              legend: const AeroChartLegend(),
              semanticLabel: 'Trips by destination',
            ),
          ],
        ),
      ),
    );
  }
}
