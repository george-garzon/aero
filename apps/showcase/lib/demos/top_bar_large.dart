import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A large title that collapses into the bar as you scroll. Photos blur and
/// fade as they slide under it, and the buttons float on glass.
class TopBarLargeDemo extends StatefulWidget {
  const TopBarLargeDemo({super.key});

  @override
  State<TopBarLargeDemo> createState() => _TopBarLargeDemoState();
}

class _TopBarLargeDemoState extends State<TopBarLargeDemo> {
  final scroll = ScrollController();

  static const albums = [
    ('Yosemite', 'January · 214 photos', 'half-dome', Alignment.center),
    ('Palm Coast', 'May · 98 photos', 'coast', Alignment.center),
    ('Moraine Lake', 'August · 301 photos', 'moraine-lake', Alignment.center),
    ('Night skies', 'January · 57 photos', 'half-dome', Alignment.topCenter),
    ('Reflections', 'August · 76 photos', 'moraine-lake', Alignment.bottomCenter),
    ('From above', 'May · 120 photos', 'coast', Alignment.topCenter),
  ];

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const variant = AeroTopBarStyle.large;
    return Stack(
      children: [
        ListView.separated(
          controller: scroll,
          // Start below the bar at rest; content then scrolls up under it.
          padding: EdgeInsets.fromLTRB(16, AeroTopBar.heightOf(context, variant: variant) + 8, 16, 32),
          itemCount: albums.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final (name, detail, photo, alignment) = albums[i];
            return Container(
              // Grows when large text wraps.
              constraints: const BoxConstraints(minHeight: 140),
              padding: const EdgeInsets.all(16),
              alignment: Alignment.bottomLeft,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                image: DecorationImage(
                  image: AssetImage('assets/photos/$photo.webp'),
                  fit: BoxFit.cover,
                  alignment: alignment,
                  // Slightly darker, so white text reads over bright parts.
                  colorFilter: const ColorFilter.mode(Color(0x38000000), BlendMode.srcATop),
                ),
              ),
              child: AeroBox(
                children: [
                  AeroText(name, className: 'text-xl font-bold text-white'),
                  AeroText(detail, className: 'text-sm text-white/80'),
                ],
              ),
            );
          },
        ),
        AeroTopBar(
          title: 'Albums',
          variant: variant,
          controller: scroll,
          leading: AeroTopBar.back(onPressed: () {}),
          actions: [
            AeroIconButton(
              icon: const Icon(Icons.add_rounded),
              semanticLabel: 'New album',
              variant: AeroButtonVariant.glass,
              size: AeroButtonSize.sm,
              className: 'rounded-full',
              onPressed: () {},
            ),
          ],
        ),
      ],
    );
  }
}
