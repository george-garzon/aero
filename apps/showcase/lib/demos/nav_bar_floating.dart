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
  static const tints = [Color(0xFF0EA5E9), Color(0xFFF97316), Color(0xFF22C55E), Color(0xFFA855F7), Color(0xFFEF4444)];
  static const places = ['Kyoto', 'Lisbon', 'Reykjavík', 'Oaxaca', 'Hoi An', 'Cape Town', 'Tbilisi', 'Valparaíso'];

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
            final place = places[(i - 1 + tab * 2) % places.length];
            return Container(
              height: 120,
              padding: const EdgeInsets.all(16),
              alignment: Alignment.bottomLeft,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [tints[i % tints.length], tints[(i + 1) % tints.length]],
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
