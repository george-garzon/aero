import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A pie with a tooltip that shows each slice's share and value.
class PieChartBasicDemo extends StatelessWidget {
  const PieChartBasicDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroPieChart<(String, int)>(
        data: const [('Flights', 1240), ('Hotels', 860), ('Rail', 320), ('Food', 410)],
        label: (d) => d.$1,
        value: (d) => d.$2,
        size: 220,
        valueFormat: (v) => '€${AeroAnimatedNumber.groupDigits(v)}',
        legend: const AeroChartLegend(),
        semanticLabel: 'Trip spending',
      ),
    );
  }
}
