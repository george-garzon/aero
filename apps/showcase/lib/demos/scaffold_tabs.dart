import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A whole page: a large-title top bar, a list that scrolls under both bars,
/// and a floating navigation bar.
class ScaffoldTabsDemo extends StatefulWidget {
  const ScaffoldTabsDemo({super.key});

  @override
  State<ScaffoldTabsDemo> createState() => _ScaffoldTabsDemoState();
}

class _ScaffoldTabsDemoState extends State<ScaffoldTabsDemo> {
  int tab = 0;

  static const titles = ['Trips', 'Saved', 'Profile'];
  static const trips = [
    ('Lisbon', 'Fri 14 Mar · 2 nights'),
    ('Kyoto', 'Sat 5 Apr · 6 nights'),
    ('Reykjavík', 'Thu 22 May · 4 nights'),
    ('Oaxaca', 'Mon 9 Jun · 5 nights'),
    ('Cape Town', 'Wed 2 Jul · 8 nights'),
    ('Tbilisi', 'Sun 17 Aug · 3 nights'),
    ('Hoi An', 'Tue 9 Sep · 7 nights'),
    ('Valparaíso', 'Fri 3 Oct · 4 nights'),
  ];

  @override
  Widget build(BuildContext context) {
    return AeroScaffold(
      topBar: AeroTopBar(
        title: titles[tab],
        variant: AeroTopBarStyle.large,
        actions: [
          AeroIconButton(
            icon: const Icon(Icons.search_rounded),
            semanticLabel: 'Search',
            variant: AeroButtonVariant.ghost,
            onPressed: () {},
          ),
        ],
      ),
      // No padding here: the list pads itself by the bars' height.
      body: ListView.separated(
        itemCount: trips.length,
        separatorBuilder: (_, _) => const AeroBox(className: 'h-px bg-border ms-4'),
        itemBuilder: (context, i) {
          final (city, dates) = trips[(i + tab * 3) % trips.length];
          return AeroBox(
            className: 'row items-center gap-3 px-4 py-3',
            children: [
              AeroBox(
                className: 'w-11 h-11 rounded-xl bg-accent/10 items-center justify-center',
                child: const Icon(Icons.flight_takeoff_rounded, size: 20),
              ),
              Expanded(
                child: AeroBox(
                  children: [
                    AeroText(city, className: 'font-semibold'),
                    AeroText(dates, className: 'text-sm text-muted'),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      navBar: AeroNavBar<int>(
        value: tab,
        onChanged: (t) => setState(() => tab = t),
        semanticLabel: 'Main',
        items: const [
          AeroNavItem(value: 0, icon: Icon(Icons.luggage_outlined), activeIcon: Icon(Icons.luggage), label: 'Trips'),
          AeroNavItem(value: 1, icon: Icon(Icons.favorite_border), activeIcon: Icon(Icons.favorite), label: 'Saved'),
          AeroNavItem(value: 2, icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
