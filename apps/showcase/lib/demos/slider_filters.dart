import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Flight filters: a price range and a stepped layover limit. Drag the
/// layover thumb to see it turn to glass while held.
class SliderFiltersDemo extends StatefulWidget {
  const SliderFiltersDemo({super.key});

  @override
  State<SliderFiltersDemo> createState() => _SliderFiltersDemoState();
}

class _SliderFiltersDemoState extends State<SliderFiltersDemo> {
  double low = 300;
  double high = 1100;
  double layover = 4;
  double brightness = 0.6;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-6 items-stretch',
        children: [
          AeroBox(
            className: 'gap-1 items-stretch',
            children: [
              _Header(title: 'Price', value: '€${low.round()} – €${high.round()}'),
              AeroRangeSlider(
                start: low,
                end: high,
                min: 0,
                max: 1500,
                divisions: 30,
                minSeparation: 100,
                semanticLabel: 'Price',
                semanticFormatter: (v) => '${v.round()} euros',
                onChanged: (s, e) => setState(() {
                  low = s;
                  high = e;
                }),
              ),
            ],
          ),
          AeroBox(
            className: 'gap-1 items-stretch',
            children: [
              _Header(title: 'Longest layover', value: '${layover.round()} h'),
              AeroSlider(
                value: layover,
                min: 1,
                max: 12,
                divisions: 11,
                glass: true,
                semanticLabel: 'Longest layover',
                semanticFormatter: (v) => '${v.round()} hours',
                onChanged: (v) => setState(() => layover = v),
              ),
            ],
          ),
          AeroBox(
            className: 'gap-1 items-stretch',
            children: [
              _Header(title: 'Map brightness', value: '${(brightness * 100).round()}%'),
              AeroSlider(
                value: brightness,
                size: AeroSliderSize.sm,
                semanticLabel: 'Map brightness',
                onChanged: (v) => setState(() => brightness = v),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.value});
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'row items-baseline justify-between gap-3',
      children: [
        AeroText(title, className: 'flex-1 font-medium'),
        AeroText(value, className: 'text-sm text-muted tabular-nums'),
      ],
    );
  }
}
