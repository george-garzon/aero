import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Drag a thumb: with `glass: true` it swells into a clear lens.
class SliderGlassDemo extends StatefulWidget {
  const SliderGlassDemo({super.key});

  @override
  State<SliderGlassDemo> createState() => _SliderGlassDemoState();
}

class _SliderGlassDemoState extends State<SliderGlassDemo> {
  double brightness = 0.6;
  double low = 20;
  double high = 70;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: DecoratedBox(
        // Any photo or map: glass needs something behind it.
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          image: const DecorationImage(image: AssetImage('assets/photos/coast.webp'), fit: BoxFit.cover),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: AeroCard(
            variant: AeroCardVariant.glass,
            child: AeroBox(
              className: 'gap-1 items-stretch',
              children: [
                const AeroText('Brightness', className: 'text-sm font-medium'),
                AeroSlider(
                  value: brightness,
                  glass: true,
                  semanticLabel: 'Brightness',
                  onChanged: (v) => setState(() => brightness = v),
                ),
                const AeroText('Warmth', className: 'text-sm font-medium pt-2'),
                AeroRangeSlider(
                  start: low,
                  end: high,
                  min: 0,
                  max: 100,
                  glass: true,
                  semanticLabel: 'Warmth',
                  onChanged: (s, e) => setState(() {
                    low = s;
                    high = e;
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
