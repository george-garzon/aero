import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Featured places that snap one at a time, with the next one peeking in.
/// It advances every five seconds and pauses while you touch it.
class CarouselFeaturedDemo extends StatelessWidget {
  const CarouselFeaturedDemo({super.key});

  static const places = [
    ('Moraine Lake', 'First light on the peaks', 'moraine-lake', Alignment.center),
    ('Palm Coast', 'Warm sand, long waves', 'coast', Alignment.center),
    ('Half Dome', 'Snow and stars', 'half-dome', Alignment.center),
    ('Lake shore', 'Still water at dawn', 'moraine-lake', Alignment.bottomRight),
    ('Yosemite forest', 'Pines under the cliffs', 'half-dome', Alignment.bottomLeft),
  ];

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-3',
        children: [
          const AeroText('Featured', className: 'text-lg font-semibold px-1'),
          AeroCarousel(
            itemCount: places.length,
            semanticLabel: 'Featured places',
            autoplayInterval: const Duration(seconds: 5),
            haptic: AeroHaptic.selection,
            itemBuilder: (context, i) {
              final (name, line, photo, alignment) = places[i];
              return DecoratedBox(
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage('assets/photos/$photo.webp'),
                    fit: BoxFit.cover,
                    alignment: alignment,
                    // Slightly darker, so white text reads over bright parts.
                    colorFilter: const ColorFilter.mode(Color(0x38000000), BlendMode.srcATop),
                  ),
                ),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: AeroBox(
                    className: 'p-4',
                    children: [
                      AeroText(name, className: 'text-2xl font-bold text-white'),
                      AeroText(line, className: 'text-sm text-white/80', maxLines: 1),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
