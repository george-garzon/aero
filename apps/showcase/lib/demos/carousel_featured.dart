import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Featured places that snap one at a time, with the next one peeking in.
/// It advances every five seconds and pauses while you touch it.
class CarouselFeaturedDemo extends StatelessWidget {
  const CarouselFeaturedDemo({super.key});

  static const places = [
    ('Kyoto', 'Temples and maple light', [Color(0xFFEC4899), Color(0xFFA855F7)]),
    ('Lisbon', 'Tiles, trams and sea air', [Color(0xFFF97316), Color(0xFFEF4444)]),
    ('Reykjavík', 'Northern lights season', [Color(0xFF0EA5E9), Color(0xFF6366F1)]),
    ('Oaxaca', 'Markets and mezcal', [Color(0xFFF59E0B), Color(0xFFF97316)]),
    ('Cape Town', 'Two oceans, one mountain', [Color(0xFF22C55E), Color(0xFF0EA5E9)]),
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
              final (name, line, colors) = places[i];
              return DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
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
