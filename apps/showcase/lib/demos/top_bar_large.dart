import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A large title that collapses into the bar as you scroll; the bar turns to
/// glass once the photos slide under it.
class TopBarLargeDemo extends StatefulWidget {
  const TopBarLargeDemo({super.key});

  @override
  State<TopBarLargeDemo> createState() => _TopBarLargeDemoState();
}

class _TopBarLargeDemoState extends State<TopBarLargeDemo> {
  final scroll = ScrollController();

  static const albums = [
    ('Iceland', 'March · 214 photos', [Color(0xFF0EA5E9), Color(0xFF6366F1)]),
    ('Lisbon', 'May · 98 photos', [Color(0xFFF97316), Color(0xFFEF4444)]),
    ('Kyoto', 'April · 301 photos', [Color(0xFFEC4899), Color(0xFFA855F7)]),
    ('Patagonia', 'January · 157 photos', [Color(0xFF22C55E), Color(0xFF0EA5E9)]),
    ('Marrakesh', 'October · 76 photos', [Color(0xFFF59E0B), Color(0xFFF97316)]),
    ('Oaxaca', 'November · 120 photos', [Color(0xFFA855F7), Color(0xFFEF4444)]),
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
            final (name, detail, colors) = albums[i];
            return Container(
              height: 140,
              padding: const EdgeInsets.all(16),
              alignment: Alignment.bottomLeft,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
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
              variant: AeroButtonVariant.ghost,
              onPressed: () {},
            ),
          ],
        ),
      ],
    );
  }
}
