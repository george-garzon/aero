import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A floating glass navigation bar over scrolling content.
class NavBarFloatingDemo extends StatefulWidget {
  const NavBarFloatingDemo({super.key});

  @override
  State<NavBarFloatingDemo> createState() => _NavBarFloatingDemoState();
}

class _NavBarFloatingDemoState extends State<NavBarFloatingDemo> {
  int tab = 0;

  static const titles = ['Explore', 'Trips', 'Saved', 'Profile'];
  static const places = [
    ('Moraine Lake', 'moraine-lake', Alignment.center),
    ('Palm Coast', 'coast', Alignment.center),
    ('Half Dome', 'half-dome', Alignment.center),
    ('Lake shore', 'moraine-lake', Alignment.bottomCenter),
    ('The shallows', 'coast', Alignment.topCenter),
    ('Yosemite forest', 'half-dome', Alignment.bottomCenter),
  ];

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ListView.separated(
          // Leaves room so the last card can scroll clear of the bar.
          padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 16, 16, AeroNavBar.heightOf(context) + 16),
          itemCount: places.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            if (i == 0) return AeroText(titles[tab], className: 'text-3xl font-bold tracking-tight');
            final (place, photo, alignment) = places[(i - 1 + tab) % places.length];
            return Container(
              constraints: const BoxConstraints(minHeight: 150),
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
              child: AeroText(place, className: 'text-xl font-bold text-white'),
            );
          },
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AeroNavBar<int>(
            value: tab,
            onChanged: (t) => setState(() => tab = t),
            semanticLabel: 'Main',
            items: const [
              AeroNavItem(value: 0, icon: Icon(Icons.explore_outlined), activeIcon: Icon(Icons.explore), label: 'Explore'),
              AeroNavItem(value: 1, icon: Icon(Icons.luggage_outlined), activeIcon: Icon(Icons.luggage), label: 'Trips', badge: '2'),
              AeroNavItem(value: 2, icon: Icon(Icons.favorite_border), activeIcon: Icon(Icons.favorite), label: 'Saved'),
              AeroNavItem(value: 3, icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profile'),
            ],
          ),
        ),
      ],
    );
  }
}
