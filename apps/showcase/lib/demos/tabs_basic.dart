import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A segmented control driving an animated number. Drag the thumb, or use
/// the arrow keys once it has focus.
class TabsBasicDemo extends StatefulWidget {
  const TabsBasicDemo({super.key});

  @override
  State<TabsBasicDemo> createState() => _TabsBasicDemoState();
}

class _TabsBasicDemoState extends State<TabsBasicDemo> {
  String range = 'week';

  static const distance = {'week': 42.6, 'month': 184.1, 'year': 2140.8};

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-5 items-stretch',
        children: [
          AeroTabs<String>(
            value: range,
            onChanged: (v) => setState(() => range = v),
            semanticLabel: 'Range',
            tabs: const [
              AeroTab(value: 'week', label: 'Week'),
              AeroTab(value: 'month', label: 'Month'),
              AeroTab(value: 'year', label: 'Year'),
            ],
          ),
          AeroBox(
            className: 'items-center gap-1',
            children: [
              AeroAnimatedNumber(
                value: distance[range]!,
                fractionDigits: 1,
                style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w700, letterSpacing: -1.2),
              ),
              const AeroText('kilometres run', className: 'text-sm text-muted'),
            ],
          ),
        ],
      ),
    );
  }
}
